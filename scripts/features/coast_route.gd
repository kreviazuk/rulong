extends RefCounted

# Sidewalk stations use (x, z), a facing angle and an activity. Station 3 is sheltered.
const STATIONS=[
 [[9.82,-1.95,-1.53,"Arranging flowers"],[8.57,4.2,.53,"Waiting for customers"],[8.64,-9.56,1.16,"Checking the stall"],[10.16,2.04,-1.3,"Keeping flowers dry"]],
 [[8.97,-43.,1.12,"Checking house numbers"],[8.56,-33.85,-1.54,"Waiting for pickup"],[9.14,-52.21,-.62,"Checking a parcel"],[9.64,-49.76,-1.14,"Sheltering under a tree"]],
 [[-8.76,-23.,1.56,"Painting sailboats"],[-8.02,-18.78,1.25,"Watching waves"],[-8.86,-29.6,1.76,"Sketching the pier"],[-7.91,-26.27,1.68,"Packing away sketches"]]]
const TRAVEL=["Delivering flowers","Making a delivery","Looking for a view"]
const LANES=[Vector2(8.33,10.21),Vector2(8.35,9.73),Vector2(-8.93,-7.76)]
var pos:Vector2
var yaw:float
var walking=false
var activity=""
var gesture="look"
var speed=0.
var who=0
var index=0
var arrived=false
var stamp=-1
var timer=0.
var steps=0
var wave=0.
var cooldown=0.

func _period(mins):
 return 2 if mins<360 or mins>=1020 else (1 if mins>=720 else 0)

func _target():
 var row=STATIONS[who][index]
 return Vector2(row[0],row[1])

func _arrive(wet):
 var row=STATIONS[who][index]
 arrived=true
 walking=false
 speed=0.
 activity=row[3]
 gesture="look" if index==1 else "work"
 timer=4.1+fposmod(steps*1.73+who*1.44+index*.77,4.7)
 if wet and index==3:timer+=4.

func setup(person,day,minutes,wet):
 who=person
 index=3 if wet else (_period(minutes)+day-1)%3
 pos=_target()
 yaw=STATIONS[who][index][2]
 stamp=day*6+_period(minutes)+(3 if wet else 0)
 _arrive(wet)

func advance(dt,day,minutes,wet,adult,child,engaged):
 var delta=(adult+child)*.5-pos
 if engaged:
  walking=false
  speed=0.
  gesture="look"
  yaw=lerp_angle(yaw,atan2(-delta.x,-delta.y),1.-exp(-dt*7.))
  return
 var part=_period(minutes)
 var key=day*6+part+(3 if wet else 0)
 if stamp!=key:
  stamp=key
  index=3 if wet else (part+day-1)%3
  arrived=false
  timer=0.
  wave=0.
 cooldown-=dt
 timer-=dt
 var near=adult if adult==child else Geometry2D.get_closest_point_to_segment(pos,adult,child)
 if timer<=0.:
  if arrived:
   arrived=false
   steps+=1
   # After each sheltered stop, vary the errand. Otherwise the rain schedule
   # can spend an entire afternoon repeating the same short walk.
   if wet:index=3 if index!=3 else (steps+part+day+who)%3
   else:index=(index+1+(part+day+who)%2)%3
  var goal=_target()
  if absf(pos.y-near.y)<1.45 and absf(pos.x-near.x)<.83:
   var zone=LANES[who]
   var mid=(adult.x+child.x)*.5
   goal.x=zone.x if mid-zone.x>zone.y-mid else zone.y
   # Complete the sideways step before passing, then resume the route.
   goal.y=move_toward(pos.y,goal.y,.55 if absf(goal.x-pos.x)>.40 else 1.65)
  var old=pos
  pos=pos.move_toward(goal,dt*(.91+.13*who+(.1 if wet else 0.)))
  var stride=pos-old
  yaw=lerp_angle(yaw,atan2(-stride.x,-stride.y),1.-exp(-dt*7.))
  walking=true
  speed=stride.length()/maxf(.001,dt)
  activity=TRAVEL[who]
  gesture="walk"
  if abs(pos.y-_target().y)<.03:_arrive(wet)
 else:
  if near.distance_squared_to(pos)<.45:
   var zone=LANES[who]
   var away=zone.x if pos.x<near.x else zone.y
   pos.x=move_toward(pos.x,away,dt*1.16)
  if delta.length()<3.8 and cooldown<=0.:
   wave=1.35
   cooldown=13.
  wave-=dt
  var looking=wave>0.
  gesture="wave" if looking else ("look" if index==1 else "work")
  var angle=atan2(-delta.x,-delta.y) if looking else STATIONS[who][index][2]
  yaw=lerp_angle(yaw,angle,1.-exp(-dt*5.))

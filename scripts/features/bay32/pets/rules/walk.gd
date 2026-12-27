extends RefCounted

# All positions are coast XZ, in metres. The pet never calls can_stand()
# (which changes the family's traffic offset), requests a light or logs steps.
const FAN=[0.,.43,-.43,.87,-.87,1.36,-1.36,1.92,-1.92,2.48,-2.48,PI]
const TURN=[0.,.54,-.54,1.12,-1.12,1.54,-1.54]
# The four low timber edgings in tools/coast_study/park.gd are decorative
# for Alex. Reserve a paw-width around them without changing stage blockers.
const BEDS=[Vector4(78.4,-37.,2.55,1.35),Vector4(93.4,-38.8,2.65,1.35),
 Vector4(75.6,-27.8,2.25,1.25),Vector4(93.6,-26.8,2.65,1.45)]
const ROAD_EDGE=6.68
const PAW_STEP=.13
var pos:=Vector2.ZERO
var yaw:=0.
var speed:=0.
var last:=Vector2.INF
var young:=false
var growth:=0
var cat:=false
var trust:=0.
var visible:=false
var heel:=false
var delay:=0.
var previous:=""
var stuck:=0.
var side:=-1.
var people:Array[Vector2]=[]
var circles=[]
var boxes:Array[Rect2]=[]
var center:=Vector2.INF
var counts:=Vector2i.ZERO

func reset(_g,f,profile:Dictionary):
 young=profile.get("young",false)
 growth=profile.get("growth",0)
 cat=profile.get("species","dog")=="cat"
 trust=clampf(float(profile.get("bond",0))*.01,0.,1.)
 previous=""
 last=f.point
 center=Vector2.INF
 speed=0.
 stuck=0.
 delay=0.
 heel=false
 side=-1.
 _scan(f)
 var start=_slot(f,false)
 visible=start.is_finite()
 pos=start if visible else f.point
 yaw=f.heading+PI

func _remember(actor,owner:Vector2):
 if not actor or not is_instance_valid(actor.body) or not actor.body.visible:return
 var at:Vector3=actor.body.position
 var p=Vector2(at.x,at.z)
 if p.distance_squared_to(owner)<64.:people.append(p)

func _scan(f):
 people.clear()
 var family=f.stage.family
 for actor in f.town.actors:_remember(actor,f.point)
 for actor in f.neighbors.actors.values():_remember(actor,f.point)
 for actor in f.neighbors.crowd.active.values():_remember(actor,f.point)
 for actor in family.crowd:_remember(actor,f.point)
 _remember(f.stage.mia,f.point)
 for i in family.family.size():
  if i>0 or family.walk_leader:_remember(family.family[i],f.point)
 for escort in [f.stroll.escort,f.stroll.pupil]:
  if escort.adult!=family.walk_leader:_remember(escort.adult,f.point)
  if escort.child!=family.walk_leader:_remember(escort.child,f.point)
 # Keep the same collision primitives as the player, but only check those
 # within reach. Refresh when plot changes add a stall or a street prop.
 var size=Vector2i(f.stage.obstacles.size(),f.stage.clip_boxes.size())
 if center.distance_squared_to(f.point)<2.25 and size==counts:return
 center=f.point
 counts=size
 circles.clear()
 boxes.clear()
 for item in f.stage.obstacles:
  if item[0].distance_squared_to(center)<=128.+2.*item[1]:circles.append(item)
 for box in f.stage.clip_boxes:
  if box.grow(8.).has_point(center):boxes.append(box)

func _clear(f,p:Vector2)->bool:
 if not f.stage.district.contains(p):return false
 for item in circles:
  if item[0].distance_squared_to(p)<item[1]:return false
 for box in boxes:
  if box.has_point(p):return false
 return absf(p.x)>8. or not f.stage.traffic.blocks(p)

func in_bed(p:Vector2)->bool:
 if p.x<72. or p.x>97. or p.y< -41. or p.y> -24.:return false
 for bed in BEDS:
  var offset=(p-Vector2(bed.x,bed.y))/(Vector2(bed.z,bed.w)+Vector2.ONE*.32)
  if offset.length_squared()<1.:return true
 return false

func _open(f,p:Vector2)->bool:
 if in_bed(p):return false
 if p.distance_squared_to(f.point)<(.26 if young else .38):return false
 if f.mode=="wait" and absf(p.x)<7.:return false
 if f.mode=="cross" and absf(p.y-f.town.STRIPES)>1.43:return false
 # Never step off the kerb ahead of the player, even while turning.
 if absf(f.point.x)>=ROAD_EDGE and absf(p.x)<ROAD_EDGE:return false
 for other in people:
  if p.distance_squared_to(other)<(.25 if young else .35):return false
 return _clear(f,p)

# The line to the harness must not cut a corner, even if both feet are safe.
# Also test the play lane for people before the toy leaves the owner's hand.
func _line(f,a:Vector2,b:Vector2,play=false)->bool:
 var n=maxi(1,ceili(a.distance_to(b)/.19))
 for i in range(1,n):
  var p=a.lerp(b,float(i)/n)
  if not _clear(f,p):return false
  if play:
   if in_bed(p):return false
   for other in people:
    if p.distance_squared_to(other)<.42:return false
 return true

func _slot(f,close:bool)->Vector2:
 var forward=Vector2(-sin(f.heading),-cos(f.heading))
 var right=Vector2(cos(f.heading),-sin(f.heading))
 var span=(.70 if young else .84)+(.08 if cat else 0.)-.06*trust
 var back=(.46 if cat else .31)+.15*(1.-trust)
 if close:
  span=.66 if young else .80
  back=-.13
 if f.mode in ["wait","cross"]:
  span=.72
  back=.17
 var offset=right*side*span-forward*back
 for angle in FAN:
  var delta=offset.rotated(angle*side)
  var goal:Vector2=f.point+delta
  if not _open(f,goal) or not _line(f,f.point,goal):continue
  # Keep a chosen shoulder until the street narrows or a companion blocks it.
  if delta.dot(right)*side<-.38:side=-side
  return goal
 return Vector2.INF

func safe_throw(_g,f,from:Vector2,aim:Vector2)->Vector2:
 if not aim.is_finite() or not visible or f.mode!="walk":return from
 if from.distance_squared_to(f.point)>.04 or in_bed(from):return from
 var district=f.stage.district
 var park=district.name_at(from)
 if park not in ["Maple Park","Flower Island Park"]:return from
 _scan(f)
 var ray=(aim-from).limit_length((2.35+.48*growth if young else 4.7)+trust*.44)
 if ray.length()<1.12:return from
 # Try the requested throw first, then fan out or shorten it around a bench.
 # Both chase and return have a clear lane. No path crosses the fountain.
 for scale_by in [1.,.82,.64,.46]:
  if ray.length()*scale_by<1.12:break
  for turn in FAN:
   var end=from+ray.rotated(turn)*scale_by
   if district.name_at(end)!=park or not _open(f,end):continue
   if not _line(f,from,end,true) or not _line(f,pos,end,true):continue
   return end
 return from

func _move(f,goal:Vector2,budget:float):
 while budget>.001:
  var delta=(goal-pos).limit_length(minf(budget,PAW_STEP))
  if delta.length_squared()<.000001:break
  var moved=false
  for turn in TURN:
   var next=pos+delta.rotated(turn)
   if not _open(f,next):continue
   pos=next
   moved=true
   break
  if not moved:break
  budget-=delta.length()

func step(_g,f,dt:float,command:String,target:Vector2)->Dictionary:
 dt=clampf(dt,0.,.14)
 var old=pos
 var gap=last.distance_to(f.point)
 var recovered=gap>1.1 or not visible
 _scan(f)
 if command!=previous:
  previous=command
  heel=false
  delay=((.25 if cat else .13)+(.07 if young else 0.))*(1.-trust) if command=="come" else 0.
 var waiting=f.mode=="wait"
 var crossing=waiting or f.mode=="cross"
 var owner:Vector2=f.point
 var distance=pos.distance_to(owner)
 if command=="stay" and (distance>(1.73 if young else 2.2) or crossing or recovered):heel=true
 var hold=command=="stay" and not heel
 var fetch=command=="fetch" and not crossing and target.is_finite() and owner.distance_to(target)<5.6
 var close=command in ["come","pet","return"] and not crossing
 var goal=_slot(f,close)
 if fetch:
  # Stop at muzzle length. Preserve that offset while the toy is lifted.
  var nose=(.36 if cat else .43)*(.71+.085*growth if young else 1.)
  var stand=target+target.direction_to(owner)*nose
  if _open(f,stand):goal=stand
  else:fetch=false
 if hold and _open(f,pos) and _line(f,owner,pos):goal=pos
 # Obey the assisted signal. A manual departure on red leaves the pet on
 # the pavement until the owner returns or safely reaches the other bank.
 var junction=f.stage.traffic.junction
 var red=absf(owner.y-f.town.STRIPES)<1.78 and absf(owner.x)<ROAD_EDGE and junction.phase!=junction.WALK and not crossing
 if red and (absf(pos.x)>=ROAD_EDGE or not visible):
  waiting=true
  goal=pos if visible and distance<2.2 and _open(f,pos) else Vector2.INF
 visible=goal.is_finite()
 if not visible:
  speed=0.
 elif recovered or distance>(6.15 if fetch or close else 2.72):
  pos=goal
  recovered=true
  speed=0.
  stuck=0.
 else:
  var speed_limit=(4.45+.29*growth if young else (5.15 if cat else 5.8))+.62*trust
  var owner_speed=gap/maxf(.001,dt)
  var left=pos.distance_to(goal)
  var want=minf(speed_limit,owner_speed+left*5.+.22)
  if owner_speed>3.5 or distance>1.65 and not fetch:want=maxf(want,minf(7.,owner_speed+1.4))
  if left<.002 or delay>0.:want=0.
  delay=maxf(0.,delay-dt)
  speed=move_toward(speed,want,dt*(17. if young else 23.))
  _move(f,goal,speed*dt)
  # If the owner turns onto the pet's paws, carry the previous separation
  # one step forward. Re-form at a clear heel only as a last resort.
  if not _open(f,pos) and _open(f,old+owner-last):pos=old+owner-last
  var remaining=pos.distance_to(goal)
  stuck=stuck+dt if remaining>.1 and remaining>=left-.001 and delay<=0. else 0.
  if stuck>.58 or not _open(f,pos) or not _line(f,owner,pos):
   pos=_slot(f,close)
   visible=pos.is_finite()
   if not visible:pos=old
   recovered=true
   speed=0.
   stuck=0.
 last=owner
 var moved=pos-old
 var pace=moved.length()/maxf(.001,dt) if visible and not recovered else 0.
 var arrived=visible and pos.distance_squared_to(goal)<.0049
 var look=moved
 if pace<.09 or arrived and (fetch or close):
  look=(target if fetch else owner)-pos
  if crossing:look=Vector2(-sin(f.heading),-cos(f.heading))
 if look.length_squared()>.000001:
  var desired=atan2(look.x,look.y)
  yaw=desired if recovered else lerp_angle(yaw,desired,1.-exp(-dt*(15. if close or fetch else 10.)))
  if fetch or close:arrived=arrived and delay<=0. and absf(angle_difference(yaw,desired))<.28
 if command=="fetch" and not fetch:arrived=false
 return {"pos":pos,"yaw":yaw,"speed":pace,"waiting":waiting,"arrived":arrived,
  "visible":visible,"recovered":recovered,"heel":heel}

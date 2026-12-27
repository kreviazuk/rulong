extends RefCounted

# Reproducible pilot for --auto and regression only. Read the same live
# telemetry as the HUD and operate two pointers; no pose or phase writes.
var h
var leg=""
var laps=0
var marks=[]
var nearest=[INF,INF]
var _braking=false
const STICK=6
const POWER=11

func _init(host):
 h=host

func key(code,down):
 var e=InputEventKey.new()
 e.keycode=code
 e.pressed=down
 h.get_viewport().push_input(e,true)

func press(code):
 key(code,true)
 key(code,false)

func touch(id,p,down,cancel=false):
 var e=InputEventScreenTouch.new()
 e.index=id
 e.position=p
 e.pressed=down
 e.canceled=cancel
 h.get_viewport().push_input(e,true)

func drag(id,p):
 var e=InputEventScreenDrag.new()
 e.index=id
 e.position=p
 h.get_viewport().push_input(e,true)

func tap(p):
 touch(2,p,true)
 touch(2,p,false)

func zone(name):
 return h.pilot.hud.zones.get(name,Rect2())

func begin():
 leg="departure"
 laps=0
 marks=[]
 nearest=[INF,INF]
 _braking=false
 touch(STICK,zone("stick").get_center(),true)
 touch(POWER,zone("throttle").get_center(),true)

func controls(stick,power):
 var pad=zone("stick")
 var slider=zone("throttle")
 drag(STICK,pad.get_center()+Vector2(stick.x,-stick.y)*pad.size.x*.5)
 drag(POWER,Vector2(slider.get_center().x,slider.end.y-power*slider.size.y))

func stop():
 touch(STICK,zone("stick").get_center(),false)
 touch(POWER,zone("throttle").get_center(),false)
 if _braking:key(KEY_SPACE,false)

func _aim(s,point):
 var p=s.position
 var target=Vector2(point.x-p.x,point.y-p.z).normalized()
 var bearing=atan2(target.x-s.wind/s.speed,-target.y)
 return clampf(3.6*angle_difference(s.heading,bearing),-1.,1.)

func command(s):
 var p=s.position
 if s.phase in ["taxi","roll"]:
  return [Vector2(0,1) if s.phase=="roll" else Vector2.ZERO,1.]
 if s.phase=="landed":return [Vector2.ZERO,0.]
 if s.phase!="air":return [Vector2.ZERO,0.]
 for i in 2:
  var site=[Vector2(-55,-9),Vector2(-75,176)][i]
  nearest[i]=minf(nearest[i],Vector2(p.x,p.z).distance_to(site))
 if leg=="departure" and p.z< -75.:leg="tower"
 if leg=="tower" and p.z> -15.:leg="downwind"
 if leg=="downwind" and p.z>153.:leg="base"
 if leg=="base" and s.heading<0 and s.heading> -1.0:leg="align"
 if leg=="align" and s.approach and absf(s.offset)<14. and absf(s.heading)<.39 and p.z<137.:leg="final"
 var stick=Vector2(0.,clampf((38.-p.y)*.27,-1.,1.))
 var power=.50
 match leg:
  "departure":
   power=1. if p.z> -50. else .5
  "tower":
   stick.x=_aim(s,Vector2(-55,-9))
   stick.y=clampf(stick.y,-.55,.55)
  "downwind":
   stick.x=_aim(s,Vector2(-68,153))
  "base":
   stick.x=1.
  "align":
   stick.x=_aim(s,Vector2(-120,79))
   stick.y=-.78
  "final":
   stick=Vector2.ZERO
   if not s.guided:
    # Hand-fly the descent against the crosswind with guidance disabled.
    var heading=asin(clampf((-s.offset*.63-s.wind)/s.speed,-.33,.33))
    stick.x=clampf((heading-s.heading)*4.,-.7,.7)
    stick.y=clampf(-.47-.14*s.glide,-.86,.6)
   if p.z<20. and laps==0:
    leg="departure"
    laps+=1
    return [Vector2(0,1),1.,true]
 return [stick.limit_length(),power]

func fly(rate,until="parked",observe=Callable()):
 begin()
 var steps=0
 var old=""
 var s=h.pilot.snapshot()
 while steps<rate*160:
  if s.phase!=old:
   old=s.phase
   marks.append(old)
  if s.phase in ["parked","retry",until]:break
  if observe.is_valid():await observe.call(s)
  var input=command(s)
  if input.size()>2:press(KEY_G)
  if s.phase=="landed" and not _braking:
   key(KEY_SPACE,true)
   _braking=true
  controls(input[0],input[1])
  h.advance(1./rate)
  steps+=1
  if steps%rate==0:await h.get_tree().process_frame
  s=h.pilot.snapshot()
 stop()
 print("Route ",rate," Hz ",marks," at ",s.position," after %.2f s"%(float(steps)/rate),
  " go-around=",s.go_arounds," nearest=",nearest," touchdown=%.2f sink=%.2f"%[s.landing_speed,s.sink]," ",s.reason)
 return s

extends RefCounted

const Art=preload("res://scripts/features/quay/wheel_art.gd")
const Rules=preload("res://scripts/features/quay/wheel_rules.gd")
const Ui=preload("res://scripts/features/quay/wheel_ui.gd")

const DURATION={"boarding":1.2,"rising":18.0,"summit":6.0,"falling":18.0,"returning":0.8,"landing":1.2}
const NEXT={"boarding":"rising","rising":"summit","summit":"falling","falling":"landing","returning":"landing","landing":"done"}

var art=Art.new()
var rules=Rules.new()
var ui=Ui.new()
var score:int=0
var done:bool=false
var phase:String="ready"
var hunt:bool=false
var low_motion:bool=false
var slow:bool=false
var angle:float=0.0
var yaw:float=0.0
var fade:float=0.0
var notice:String=""
var notice_time:float=0.0
var elapsed:float=0.0
var _mounted=false
var _phase_time=0.0
var _aim=0.0

func mount(h,g):
 if _mounted:release()
 var minutes=int(h.s.get("time",720)) if h.s is Dictionary else 720
 # Match the coast's night sky. Time stays fixed throughout the ride.
 art.mount(g,minutes<360 or minutes>=1170)
 _mounted=true
 restart()

func restart():
 ui.reset()
 rules.reset()
 score=0
 done=false
 phase="ready"
 hunt=false
 slow=false
 angle=0.0
 yaw=0.0
 _aim=0.0
 _phase_time=0.0
 elapsed=0.0
 fade=0.0
 notice=""
 notice_time=0.0
 if _mounted:art.sync(angle,yaw,low_motion,elapsed)

func release():
 if not _mounted:return
 _mounted=false
 art.release()
 low_motion=false
 restart()

func draw(h):
 if not _mounted:return
 art.paint(h)
 ui.draw(h,self)

func _riding()->bool:
 return phase=="rising" or phase=="summit" or phase=="falling"

func input(_h,kind,p):
 if not _mounted or done:return
 var action=ui.input(self,kind,p)
 if kind=="cancel":
  _aim=yaw
  return
 if phase=="returning" or phase=="landing":return
 if action=="motion":
  low_motion=not low_motion
  art.sync(angle,yaw,low_motion,elapsed)
 elif phase=="ready":
  if action=="ride" or action=="hunt":
   hunt=action=="hunt"
   phase="boarding"
 elif action=="end":
  ui.reset()
  phase="returning"
  _phase_time=0.0
  notice_time=0.0
 elif _riding():
  match action:
   "left":_turn(-deg_to_rad(10.0))
   "right":_turn(deg_to_rad(10.0))
   "slow":slow=not slow
   "snap":_photo()

func _photo():
 notice_time=1.8
 ui.preview=null
 if not hunt or rules.found.size()==Rules.NAMES.size():
  var view=Rules.target(art.camera)
  ui.snapshot(art.view,false)
  notice="A lovely view of Maple Bay!" if view<0 else Rules.NAMES[view]+" · Nice shot!"
  return
 var id=rules.snap(art.camera)
 if id<0:
  notice="Center a landmark in the frame."
 elif score==rules.score:
  notice=Rules.NAMES[id]+" · Already captured"
 else:
  ui.snapshot(art.view,true)
  notice=Rules.NAMES[id]+"  +100"
  if rules.found.size()==Rules.NAMES.size():notice+=" · All three!"
  score=rules.score

func _turn(delta:float):
 _aim=clampf(_aim+delta,-Rules.YAW_LIMIT,Rules.YAW_LIMIT)

func _look(dt:float):
 var speed=deg_to_rad(21.0 if low_motion else 35.0)
 _turn(ui.take_drag()+ui.turn*dt*speed)
 # Cap turns even if the entire swipe arrives between two frames.
 var weight=1.0-exp(-dt*(8.0 if low_motion else 14.0))
 yaw=move_toward(yaw,lerpf(yaw,_aim,weight),dt*speed*1.8)

func tick(_h,dt:float):
 if not _mounted or done or phase=="ready" or ui.confirming or dt<=0.0:return
 ui.step(dt)
 if notice_time>0.0:
  notice_time=maxf(0.0,notice_time-dt)
  if notice_time==0.0:ui.preview=null
 # Carry leftover time across stops, including at low frame rates.
 while dt>0.0 and not done:
  var rate=1.0
  if _riding():
   if low_motion:rate*=0.65
   if slow:rate*=0.4
  var duration:float=DURATION[phase]
  var remaining=(duration-_phase_time)/rate
  var step=minf(dt,remaining)
  if _riding():_look(step)
  elapsed+=step
  _phase_time+=step*rate
  if dt+1e-8<remaining:
   _pose(_phase_time/duration)
   break
  _pose(1.0)
  dt-=remaining
  _phase_time=0.0
  phase=NEXT[phase]
  if phase=="landing":
   ui.reset()
   angle=TAU
   # Only cut to the platform while the view is completely covered.
   if fade>0.0:yaw=0.0
  done=phase=="done"
 art.sync(angle,yaw,low_motion,elapsed)

func _pose(progress:float):
 match phase:
  "rising":angle=Rules.orbit(progress)
  "summit":angle=PI
  "falling":angle=PI+Rules.orbit(progress)
  "returning":fade=smoothstep(0.0,0.85,progress)
  "landing":
   if fade>0.0:fade=1.0-smoothstep(0.0,0.7,progress)

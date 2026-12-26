extends RefCounted

# One round per booth. The host owns pausing, the result screen and records.
const Rules=preload("res://scripts/features/quay/rings_rules.gd")
const FACE_OFFSET=Vector2(0,27)
const GAIN=Vector2(1.51,1.29)
const PAD=Rect2(408,340,184,110)
const DECK=Rect2(100,52,800,308)
var stage=preload("res://scripts/features/quay/rings_art.gd").new()
var ui=preload("res://scripts/features/quay/rings_ui.gd").new()
var score=0
var done=false
var phase="ready"
var left=Rules.COUNT
var streak=0
var rings={}
var ring_colors={}
var clock=0.
var elapsed=0.
var origin=Vector2.ZERO
var from_ring=false
var armed=false
var goal=Vector2.ZERO
var duration=0.
var outcome=""
var winner=-1
var target=-1
var earned=0
var _mounted=false
var _drift=Vector2.ZERO
var _hop=0.

func mount(h,g):
 if _mounted:release()
 stage.mount(h,g)
 _mounted=true
 restart()

func release():
 if not _mounted:return
 _mounted=false
 ui.release()
 stage.release()
 restart()

func restart():
 score=0
 done=false
 left=Rules.COUNT
 streak=0
 rings.clear()
 ring_colors.clear()
 clock=0.
 elapsed=0.
 _clear_contact()
 _reset_aim()
 if _mounted:stage.sync(self)

func _clear_contact():
 outcome=""
 winner=-1
 target=-1
 earned=0
 _drift=Vector2.ZERO
 _hop=0.

func _reset_aim():
 phase="ready"
 armed=false
 origin=Vector2.ZERO
 from_ring=false
 goal=Vector2.ZERO
 duration=0.

func spot(i:int)->Vector2:
 return rings[i] if rings.has(i) else Rules.spot(i,clock)

func _aim(p:Vector2):
 # Dragging from the counter puts the shadow ahead of the thumb.
 # Pressing a toy directly puts the landing plane at its feet.
 var pixel=p+FACE_OFFSET
 if from_ring:pixel=Rules.screen(Rules.START)+(p-origin)*GAIN
 goal=Rules.aim(pixel)
 duration=Rules.travel(goal)
 armed=DECK.has_point(p)
 if from_ring:
  # Even from the very bottom of the pad, leave room for the near row
  # (72 units of lift). Returning to the starting point always cancels.
  var lift=clampf(origin.y-DECK.end.y,30.,55.)
  armed=origin.y-p.y>lift and Rect2(100,52,800,398).has_point(p)

func input(_h,kind,p):
 if not _mounted or done:return
 if kind=="cancel" or not p is Vector2 or not p.is_finite():
  if phase=="aim":_reset_aim()
  return
 if phase=="ready" and kind=="down":
  from_ring=PAD.has_point(p)
  if not from_ring and not DECK.has_point(p):return
  origin=p
  phase="aim"
  _aim(p)
 elif phase=="aim" and kind in ["move","up"]:
  _aim(p)
  if kind=="move":return
  if not armed:
   _reset_aim()
   return
  # Leave aim before spending the ring. A duplicate up cannot fire again.
  phase="air"
  armed=false
  elapsed=0.
  left-=1
  _clear_contact()

func _land():
 phase="rest"
 elapsed=0.
 var result=Rules.resolve(goal,clock,rings,streak)
 outcome=result.outcome
 target=result.target
 earned=result.earned
 if outcome=="hit":
  winner=target
  rings[winner]=spot(winner)
  ring_colors[winner]=Rules.COUNT-left-1
  streak+=1
  score+=earned
  return
 streak=0
 # Save the deflection at contact. A moving toy cannot steer a loose hoop.
 var incoming=(goal-Vector2(Rules.START.x,Rules.START.z)).normalized()
 var normal=(goal-spot(target)).normalized() if target>=0 else incoming
 match outcome:
  "graze":
   _drift=normal*.31+incoming*.12
   _hop=.32
  "bounce":
   _drift=normal*.76
   _hop=.59
  "repeat":
   _drift=-incoming*.17
   _hop=.39
  "miss":
   _drift=incoming*.28
   _hop=.16

func ring_position()->Vector3:
 if phase=="air":return Rules.position_at(goal,elapsed)
 if phase!="rest":return Rules.START
 if winner>=0:
  return Rules.contact(goal.lerp(spot(winner),smoothstep(0.,.16,elapsed)))
 var u=minf(1.,elapsed/Rules.REST)
 var position=Rules.contact(Rules.rebound(goal+_drift*(u*(2.-u))))
 var t=minf(elapsed,_hop)
 position.y+=.5*Rules.GRAVITY*t*(_hop-t)
 return position

func _advance(dt:float,limit:float)->float:
 var span=limit-elapsed
 # A frame that ends exactly on the boundary can round just short of it.
 if dt+1.e-8<span:
  elapsed+=dt
  clock+=dt
  return 0.
 elapsed=limit
 clock+=span
 return maxf(0.,dt-span)

func tick(_h,dt):
 if not _mounted or done or dt<=0. or not is_finite(dt):return
 if phase=="ready" and left==Rules.COUNT and clock==0.:return
 # Split even a long frame at the exact contact time and end of the hop.
 # Only the time actually spent in this round advances the moving rail.
 if phase=="air":
  dt=_advance(dt,duration)
  if elapsed<duration:return
  _land()
 if phase=="rest":
  dt=_advance(dt,Rules.REST)
  if elapsed<Rules.REST:return
  if left==0:
   phase="done"
   done=true
   return
  phase="ready"
  elapsed=0.
 clock+=dt

func draw(h):
 if not _mounted:return
 stage.sync(self)
 ui.sync(self)
 stage.paint(h)
 ui.draw(h,self)

extends RefCounted

# One transient circuit per outdoor stage. The host still owns the camera,
# pedestrian transforms, clock, travel and input. No player data is mutated.
const Flight=preload("rules/flight.gd")
const Aircraft=preload("art/aircraft.gd")
const Signals=preload("feedback/signals.gd")
const STEP=1./60.
const RANGE=[90.,235.,335.]
const STREET=["walk","photo","motor","wait","cross"]

var root:Node3D
var aircraft:Node3D
var time_scale=1.
var _flight
var _model
var _signals
var _frame={}
var _paused=false
var _remainder=0.

func attach(g,f):
 release()
 if not is_instance_valid(f.stage):return
 var s=f.stage
 root=Node3D.new()
 root.name="BayFlights"
 s.add_child(root)
 aircraft=Node3D.new()
 aircraft.name="SkipperFlight"
 root.add_child(aircraft)
 _flight=Flight.new()
 _model=Aircraft.new()
 _model.build(aircraft,s.quality)
 _signals=Signals.new()
 _signals.build(root,aircraft,_model.sockets(),s.quality)
 _present(s,_flight.occupied(g,f),0.)

func suspend():
 _paused=true

func resume():
 _paused=false

func tick(g,f,dt:float):
 if not is_instance_valid(root) or not is_instance_valid(f.stage) or root.get_parent()!=f.stage:
  release()
  return
 var s=f.stage
 if _paused or not f.active or g.page!=f.PAGE or f.mode not in STREET:return
 if not root.is_inside_tree() or root.get_tree().paused or s.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED:return
 if not is_finite(dt) or dt<0. or not is_finite(time_scale):return
 # Evaluate right of way after the host has moved the whole walking party.
 # A clock multiplier is for the demo only. Bound catch-up on resume and
 # sample the wake at least every four substeps even during fast playback.
 var blocked=_flight.occupied(g,f)
 _remainder+=minf(dt,.25)*clampf(time_scale,0.,20.)
 var steps=floori(_remainder/STEP+1.e-8)
 _remainder=maxf(0.,_remainder-steps*STEP)
 if steps==0:_present(s,blocked,0.)
 while steps>0:
  var count=mini(steps,4)
  for i in count:_flight.step(STEP,blocked)
  _present(s,blocked,STEP*count)
  steps-=count

func _present(s,blocked:bool,elapsed:float):
 _frame=_flight.sample()
 _frame.blocked=blocked
 _frame.quality=s.quality
 var limit:float=RANGE[s.quality]
 aircraft.visible=s.cam.position.distance_squared_to(_frame.position)<limit*limit
 aircraft.position=_frame.position
 _model.animate(_frame,elapsed)
 _signals.update(s,_frame,elapsed)
 _frame.visible=aircraft.visible
 _frame.trail_points=_signals.trail_points

# Read-only by value for the standalone camera and regression checks.
func snapshot()->Dictionary:
 return _frame.duplicate()

func release():
 if _signals:_signals.release()
 if _model:_model.release()
 if is_instance_valid(root):
  # A departing stage already owns the destruction of its subtree.
  if root.is_inside_tree() or root.get_parent()==null:root.free()
  else:root.queue_free()
 root=null
 aircraft=null
 _signals=null
 _model=null
 _flight=null
 _frame={}
 _paused=false
 _remainder=0.

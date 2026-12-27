extends "res://tools/bay33/pilot/play.gd"

const Flight=preload("res://scripts/features/bay33/pilot/rules/flight.gd")
const Course=preload("res://scripts/features/bay33/pilot/course.gd")
const SHOTS=["airport","taxi","runway","lesson","tower","bridge","final","missed","parked","low","night"]
var output_dir=""
var shots=[]
var street={}
var peak=0
var bridge_checked=false

func run():
 visual="--visual" in OS.get_cmdline_user_args()
 if not await open_game(true):return
 if visual:
  var size=DisplayServer.window_get_size()
  output_dir="res://docs/screenshots/bay33/pilot/%dx%d/"%[size.x,size.y]
  check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))==OK,"screenshot directory")
 await _capture("airport")
 _rules()
 _bad_finals()
 for pair in [[0.,1.5],[.6,3.],[1.2,5.],[2.,2.]]:
  _follow_hud(pair[0],pair[1])
 check(await _sessions()==true,"all sessions completed")
 if visual:
  for name in SHOTS:check(name in shots,"real render "+name)
  print("Captures ",output_dir," count=",shots.size()," peak sampled flight draws=",peak)
 check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"JSON after last flight")
 await finish("Pilot tests")

func _sessions():
 # Let the original air service start taxiing before requesting the strip.
 for i in 40:f.outdoors.air.tick(g,f,.1)
 check(f.outdoors.air.snapshot().phase=="taxi_out","live background departure")
 var p=h.entry.get_center()
 driver.touch(4,p,true)
 driver.touch(4,p,false,true)
 check(h.pilot==null and g.tap_id<0,"canceled boarding")
 if not await _enter(1):return false
 await _controls()
 await _return("ground")
 # A paid Sky Tickets checkpoint and an unavailable save must be immaterial.
 # Only the isolated in-memory copy receives this existing-schema fixture.
 g.s.extensions.get_or_add("lights",{}).trips={"p":3,"d":1,"b":[0,2],"st":1,"c1":-1,
  "step":0,"sp":[0,0,0],"m":[],"tr":0,"rd":0,"rc":0}
 check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"valid legacy ticket in progress")
 var source=g.sim.source
 g.sim.source="blocked"
 g.sim.saved=false
 if not await _enter(1):return false
 var s=await driver.fly(30,"air")
 check(s.phase=="air" and s.speed>=Flight.ROTATE,"manual rotation")
 _retry()
 driver.press(KEY_R)
 var reset=h.pilot.snapshot()
 check(reset.phase=="taxi" and reset.seen==0 and reset.throttle==0. and reset.speed==0.,"repeat reset in flight")
 var panel=h.pilot.stage.viewport.find_child("InstrumentPanel",true,false)
 check(is_instance_valid(panel) and not panel.visible,"hidden cockpit on the apron")
 driver.press(KEY_C)
 var instruments=_read_panel(panel)
 driver.press(KEY_END)
 driver.key(KEY_UP,true)
 for i in 300:
  h.advance(.05)
  if h.pilot.snapshot().position.y>8.:break
 var raised=_read_panel(panel)
 driver.key(KEY_UP,false)
 var airborne=h.pilot.snapshot()
 check(airborne.phase=="air" and airborne.position.y>8.,"keyboard takeoff")
 for id in ["Airspeed","Altimeter","ArtificialHorizon","Throttle","ControlYoke"]:
  check(raised.has(id) and instruments.has(id) and not instruments[id].is_equal_approx(raised[id]),"live cockpit "+id)
 driver.press(KEY_C)
 check(is_instance_valid(panel) and not panel.visible,"chase camera hides cockpit geometry")
 var old=h.pilot.stage.viewport
 h.focus_event(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 var lens=h.pilot.stage.camera.global_transform
 driver.press(KEY_END)
 driver.press(KEY_ESCAPE)
 h.advance(1.)
 check(h.pilot!=null and h.pilot.snapshot().position==airborne.position and h.pilot.stage.camera.global_transform==lens,"airborne focus loss")
 h.focus_event(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 f.quality=0
 h.advance(0.)
 await frame()
 check(not is_instance_valid(old) and h.pilot.snapshot().quality==0 and _views()==street.views+1,"quality change rebuilds only one flight view")
 check(airborne.position==h.pilot.snapshot().position,"quality rebuild preserves position")
 await _return("air")
 check(not g.sim.saved and g.sim.source=="blocked","no write attempted to blocked slot")
 g.sim.source=source
 g.sim.saved=true
 if not await _enter(2):return false
 # Wait out any departure with power at zero to show the unobstructed apron.
 for i in 16:
  if not h.pilot.snapshot().blocked:break
  h.advance(.25)
 var ready=h.pilot.snapshot()
 check(not ready.blocked and not ready.cockpit and ready.phase=="taxi" and ready.speed==0.,"clear stand in chase view")
 await _capture("taxi")
 var complete=await driver.fly(30,"parked",_observe)
 _route(complete,"parked")
 check(bridge_checked,"bridge turn reached before final")
 check(complete.speed==0. and complete.position.z>Flight.END,"stopped before threshold")
 await _capture("parked")
 await _return("parked")
 if not await _enter(0):return false
 driver.press(KEY_H)
 check(not h.pilot.snapshot().guided,"free flight")
 var low=await driver.fly(20,"parked",_observe)
 _route(low,"parked")
 check(not low.guided and absf(low.landing_speed-complete.landing_speed)<1.,"manual landing in low quality")
 await _return("free flight")
 # Preview the real street's clear-night lighting before mounting the flight.
 f.stage.weather_light(2,"Clear",g.sky.current_season(g.s))
 if not await _enter(1):return false
 var landed=await driver.fly(60,"landed",_observe)
 _route(landed,"landed")
 check(landed.speed>9. and absf(landed.landing_speed-complete.landing_speed)<.2,"touchdown before braking at 60 Hz")
 await _return("touchdown")
 f.sync_light(g)
 return true

func _read_panel(panel):
 var reading={}
 check(is_instance_valid(panel) and panel.is_visible_in_tree(),"cockpit panel visible")
 if not is_instance_valid(panel):return reading
 for id in ["Airspeed","Altimeter","ArtificialHorizon","Throttle","ControlYoke"]:
  var part=panel.find_child(id,true,false)
  if part is MeshInstance3D and part.is_visible_in_tree() and part.mesh and part.mesh.get_surface_count()>0:
   reading[id]=part.transform
 return reading

func _retry():
 # Keep both fingers down through an out-of-bounds failure. The retry
 # button must discard their captures and clear the old wingtip trail.
 driver.begin()
 driver.controls(Vector2(0,1),1.)
 for i in 360:
  h.advance(.05)
  if h.pilot.snapshot().phase=="retry":break
 var failed_run=h.pilot.snapshot()
 var view=h.pilot.stage.viewport
 var wake=view.find_child("WingtipVortices",true,false)
 check(failed_run.phase=="retry" and failed_run.reason=="boundary","missed turn requires retry")
 check(is_instance_valid(wake) and wake.visible,"airborne wake before retry")
 driver.tap(driver.zone("reset").get_center())
 driver.controls(Vector2(1,0),1.)
 h.advance(.1)
 var reset=h.pilot.snapshot()
 wake=view.find_child("WingtipVortices",true,false)
 check(reset.phase=="taxi" and reset.reason=="" and reset.stick==Vector2.ZERO and reset.throttle==0. and reset.speed==0.,"late drags ignored after retry")
 check(is_instance_valid(wake) and not wake.visible and h.pilot.stage._signals.trail_points==0,"old trail cleared")
 driver.stop()

func _route(s,phase):
 check(s.phase==phase and driver.marks.slice(0,4)==["taxi","roll","air","landed"],"taxi, roll, takeoff, landing, "+phase)
 check(s.seen==3 and driver.nearest[0]<12. and driver.nearest[1]<18.,"crossed both observation points")
 check(s.go_arounds==1 and driver.laps==1,"one requested missed approach")
 check(s.landing_speed>=Flight.MIN_TOUCH and s.landing_speed<=Flight.MAX_TOUCH and s.sink<=Flight.MAX_SINK,"safe contact speed and sink")
 check(absf(s.offset)<1. and is_equal_approx(s.wind,.6),"fixed crosswind and runway alignment")

func _views():
 return g.find_children("*","SubViewport",true,false).size()

func _pose():
 var stage=f.stage
 return [f.point,f.heading,g.pos,g.room,stage.orbit,stage.elevation,stage.zoom,
  stage.cam.global_transform,stage.cam.fov,stage.family.family[0].body.global_transform]

func _render():
 var result=[f.stage.viewport.render_target_update_mode]
 if is_instance_valid(f.stage.reflection):result.append(f.stage.reflection.render_target_update_mode)
 return result

func _enter(quality):
 f.quality=quality
 street={"views":_views(),"nodes":get_node_count(),"pose":_pose(),"save":g.s.duplicate(true),
  "service":f.outdoors.air.snapshot(),"render":_render(),"quality":quality}
 if not await board():return false
 check(h.pilot.snapshot().quality==quality and _views()==street.views+1,"single activity viewport at quality "+str(quality))
 check(_render().all(func(mode):return mode==SubViewport.UPDATE_DISABLED),"street and reflections suspended")
 check(not g.is_processing_input() and not g.is_processing(),"street cannot receive player controls")
 check(_pose()==street.pose and f.outdoors.air.snapshot()==street.service,"boarding preserves location and background")
 print("Mount quality=",quality," nodes=",street.nodes," -> ",get_node_count()," views=",street.views," -> ",_views())
 for id in ["stick","throttle","go","brake","camera","reset","guide","help","exit","language"]:
  var zone=driver.zone(id)
  check(zone.has_area() and h.pilot.field.encloses(zone),"control fits "+id)
 return true

func _return(label):
 var lesson=h.pilot
 var view=lesson.stage.viewport
 check(_pose()==street.pose,"no street motion during "+label)
 check(f.outdoors.air.snapshot()==street.service,"background plane frozen during "+label)
 if label=="air":leave_airport()
 elif label=="touchdown":
  g.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
  h.focus_event(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
  await frame()
 else:driver.tap(driver.zone("exit").get_center())
 check(h.pilot==null,"exit after "+label)
 if h.pilot:h.leave()
 lesson.release()
 lesson.release()
 await frame()
 await frame()
 check(not is_instance_valid(view) and _views()==street.views and get_node_count()==street.nodes,"no residual view or node after "+label)
 check(h.available() and f.point==f.guide.goal(f.stage.district,19) and _pose()==street.pose,"station and camera restored after "+label)
 check(_render()==street.render and g.is_processing_input() and g.tap_id<0 and g.joystick_id<0 and g.held.is_empty(),"street rendering and input restored")
 check(g.s==street.save and g.s.cash==street.save.cash and g.s.extensions.get("lights",{}).get("trips")==street.save.extensions.get("lights",{}).get("trips"),"unchanged life, time, money and ticket after "+label)
 driver.key(KEY_W,true)
 check(g.held.has("up"),"street key reaches original handler after "+label)
 driver.key(KEY_W,false)
 for i in 40:f.outdoors.air.tick(g,f,.1)
 check(f.outdoors.air.snapshot().position!=street.service.position,"background service moving after "+label)
 print("Return ",label," nodes=",get_node_count()," views=",_views()," service=",f.outdoors.air.snapshot().phase)

func _controls():
 var lesson=h.pilot
 var start=lesson.snapshot()
 # Another tap on the original boarding area must not create a second flight.
 var before_views=_views()
 driver.tap(h.size-Vector2(130,48))
 check(h.pilot==lesson and _views()==before_views,"no duplicate session")
 check(start.blocked and start.phase=="taxi" and start.wind==.6,"runway reserved by old service")
 # Exercise the activity's one-pointer interface independently of _input.
 var center=driver.zone("stick").get_center()
 var deflected=center+Vector2(-36,-28)
 lesson.input(h,"down",center)
 lesson.input(h,"move",deflected)
 check(lesson.snapshot().stick.x<-.3 and lesson.snapshot().stick.y>.25,"activity drag steers")
 lesson.input(h,"cancel",deflected)
 lesson.input(h,"move",deflected)
 check(lesson.snapshot().stick==Vector2.ZERO,"activity cancel discards late movement")
 driver.begin()
 driver.controls(Vector2(.55,.45),.84)
 h.advance(.1)
 var state=lesson.snapshot()
 check(state.stick.x>.35 and state.stick.y>.3 and state.throttle>.7,"simultaneous stick and throttle")
 check(state.position==start.position and state.speed==0. and state.warning=="occupied","hold position while occupied")
 driver.touch(Circuit.STICK,driver.zone("stick").get_center(),false,true)
 driver.drag(Circuit.STICK,Vector2.ZERO)
 var slider=driver.zone("throttle")
 driver.drag(Circuit.POWER,slider.get_center())
 state=lesson.snapshot()
 check(state.stick==Vector2.ZERO and absf(state.throttle-.5)<.02,"cancel one finger, keep the other")
 driver.touch(Circuit.POWER,slider.get_center(),false,true)
 driver.drag(Circuit.POWER,slider.position)
 check(lesson.snapshot().throttle==state.throttle,"late drag cannot reclaim throttle")
 driver.key(KEY_SPACE,true)
 driver.key(KEY_RIGHT,true)
 h.advance(.1)
 check(lesson.snapshot().brake and lesson.snapshot().stick.x>0.,"keyboard brake and bank")
 g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 h.focus_event(Node.NOTIFICATION_APPLICATION_PAUSED)
 h.focus_event(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 h.focus_event(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 var frozen=lesson.snapshot()
 for i in 32:h.advance(.2)
 check(frozen.paused and not frozen.brake and frozen.stick==Vector2.ZERO and lesson.snapshot()==frozen,"background clears controls and freezes flight")
 check(lesson.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"hidden pilot view frozen")
 g.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 h.focus_event(Node.NOTIFICATION_APPLICATION_RESUMED)
 check(not lesson.snapshot().paused and lesson.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"app resumes")
 driver.tap(driver.zone("help").get_center())
 var help=lesson.snapshot()
 var throttle=help.throttle
 driver.press(KEY_END)
 driver.press(KEY_R)
 h.advance(.25)
 check(help.help and lesson.snapshot().hold==help.hold and lesson.snapshot().throttle==throttle,"lesson sheet pauses controls and clock")
 driver.tap(driver.zone("language").get_center())
 check(g.language.chinese,"Chinese subtitles")
 await _capture("lesson")
 driver.tap(driver.zone("help").get_center())
 check(not lesson.snapshot().help,"resume after replay")
 driver.press(KEY_L)
 check(not g.language.chinese,"English restored")
 driver.press(KEY_END)
 for i in 40:h.advance(.1)
 check(not lesson.snapshot().blocked and lesson.snapshot().speed>0.,"runway clears and taxi rolls")
 var mouse=InputEventMouseButton.new()
 mouse.position=driver.zone("camera").get_center()
 mouse.button_index=MOUSE_BUTTON_LEFT
 for down in [true,false]:
  mouse.pressed=down
  root.push_input(mouse,true)
 check(lesson.snapshot().cockpit,"cockpit selected with mouse")
 driver.press(KEY_C)
 check(not lesson.snapshot().cockpit,"chase view selected")
 check(g.held.is_empty() and g.joystick_id<0 and g.tap_id<0,"no escaped gestures")

func _observe(s):
 var p=s.position
 if not bridge_checked and s.goal=="base" and p.z>145. and s.seen==3:
  bridge_checked=true
  check(s.target.y>=32. and p.y>=32.,"stay above the bridge towers through the turn")
 if not visual:return
 if s.quality==1:
  if "night" not in shots and s.go_arounds==1 and s.approach and p.z<36.:
   var lamps=h.pilot.stage.viewport.find_child("Approach",true,false)
   check(is_instance_valid(lamps) and lamps.visible and lamps.material_override.get_shader_parameter("conditions").y>.98,"powered night approach lights")
   await _capture("night")
  return
 if s.quality==0:
  if "low" not in shots and s.phase=="air" and p.z>32. and s.seen==1:await _capture("low")
  return
 if s.phase=="roll" and s.speed>6. and "runway" not in shots:
  driver.press(KEY_C)
  await _capture("runway")
  driver.press(KEY_C)
 if s.phase!="air":return
 if "tower" not in shots and p.z> -63. and p.z< -60. and absf(s.heading)>2.5:
  driver.press(KEY_L)
  await _capture("tower")
 if "bridge" not in shots and p.z>115.:
  await _capture("bridge")
 if "final" not in shots and s.approach and p.z<47.:
  driver.press(KEY_C)
  await _capture("final")
  driver.press(KEY_C)
 if "missed" not in shots and s.go_arounds==1 and p.z< -6.:
  await _capture("missed")

func _capture(name):
 if not visual:return
 await frame()
 await frame()
 var img=root.get_texture().get_image()
 check(img!=null and img.get_size()==DisplayServer.window_get_size() and img.save_jpg(output_dir+name+".jpg",.94)==OK,"native screenshot "+name)
 shots.append(name)
 if not h.pilot:return
 var vp=h.pilot.stage.viewport
 if name=="lesson":
  check(vp.render_target_update_mode==SubViewport.UPDATE_DISABLED,"lesson on frozen frame")
  return
 var visible=vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
 var shadow=vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
 var geometry=vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
 peak=maxi(peak,visible+shadow)
 print("Render ",name," q=",f.quality," size=",vp.size," visible=",visible," shadow=",shadow," primitives=",geometry)
 check(visible>0 and geometry>0,"rendered 3D in "+name)

func _rules():
 # Fixed integration must match across frame rates even outside the HUD.
 var same=[]
 for hz in [20,30,60,120]:
  var rule=Flight.new()
  rule.reset(-.65)
  var input={"pitch":1.,"roll":0.,"throttle":1.,"brake":false,"guided":false}
  for i in hz*10:rule.step(1./hz,input,false)
  same.append(rule.sample())
  check(same[-1].phase=="air" and same[-1].position.x<Flight.X,"opposite crosswind at "+str(hz))
  input.throttle=0.
  var stalled=false
  for i in hz*8:
   rule.step(1./hz,input,false)
   stalled=stalled or rule.sample().warning=="stall"
  check(stalled,"stall warning at "+str(hz))
 for state in same:check(state==same[0],"identical cross-rate flight")
 for fault in ["overrun","off_strip","boundary"]:
  var rule=Flight.new()
  var input={"pitch":1. if fault=="boundary" else 0.,"roll":1. if fault=="off_strip" else 0.,"throttle":1.,"brake":false}
  var warned=false
  for i in 900:
   rule.step(1./30.,input,false)
   var state=rule.sample()
   if state.warning=="boundary":warned=true
   if state.phase=="retry":break
  check(rule.sample().reason==fault and (fault!="boundary" or warned),"safe retry after "+fault)
  rule.reset()
  check(rule.sample().phase=="taxi" and rule.sample().reason=="","fault reset "+fault)

func _bad_finals():
 # Re-fly from the apron, changing one input near the runway each time.
 # No positions, velocities or internal phases are assigned.
 for fault in ["fast","hard","short","occupied","overrun"]:
  var rule=Flight.new()
  var route=Circuit.new(null)
  route.leg="departure"
  route.laps=1 # Attempt the first approach without requesting a go-around.
  for i in 30*85:
   var state=rule.sample()
   state.guided=true
   if state.phase=="retry" or state.go_arounds>0 and state.position.y>14.:break
   var input=route.command(state)
   var axes={"pitch":input[0].y,"roll":input[0].x,"throttle":input[1],"brake":false}
   var busy=false
   if route.leg=="final" and state.approach:
    var z=state.position.z
    if fault=="fast" and z<50.:
     axes.throttle=1.
     axes.pitch=-.47
    if (fault=="hard" and z< -3.) or (fault=="short" and z<28.):
     axes.pitch=-1.
    busy=fault=="occupied" and z<26.
   rule.step(1./30.,axes,busy)
  var last=rule.sample()
  if fault=="occupied":
   check(last.phase=="air" and last.go_arounds==1 and last.climb>0. and last.position.y>14.,"obstructed approach goes around")
  else:
   check(last.phase=="retry" and last.reason==fault,"reject "+fault+" landing")

func _follow_hud(delay,gain):
 # Unlike the input circuit, this pilot has no waypoints of its own.
 # Follow each new HUD target after a short delay at the two turns.
 var flight=Flight.new()
 flight.reset()
 var course=Course.new()
 var latest=""
 var used=""
 var hold=0.
 var target=Vector3.ZERO
 var goals=[]
 for i in 1600:
  var s=flight.sample()
  course.track(s)
  if s.phase in ["parked","retry"]:break
  if latest!=course.goal:
   latest=course.goal
   goals.append(latest)
   hold=delay if latest in ["base","tower"] else 0.
  if hold>0.:
   hold-=.1
  else:
   used=latest
   target=course.target
  var stick=Vector2.ZERO
  match used:
   "climb","roll":stick.y=1.
   "tower","bridge","base","downwind":
    var v=target-s.position
    stick.x=clampf(angle_difference(s.heading,atan2(v.x,-v.z))*gain,-1.,1.)
    stick.y=clampf(v.y*.28,-1.,1.)
   "final":
    if not s.assist and (absf(s.heading)>.45 or absf(s.offset)>12. or s.glide>18.):
     stick.x=clampf((atan2(-s.offset,25.)-s.heading)*gain,-1.,1.)
     stick.y=clampf(-s.glide*.2,-1.,1.)
    if s.position.z<20. and s.go_arounds==0:flight.go_around()
  stick=stick.limit_length()
  flight.step(.1,{"throttle":1. if s.phase in ["taxi","roll"] else .5,
   "pitch":stick.y,"roll":stick.x,"brake":s.phase=="landed"},false)
 var last=flight.sample()
 var label="HUD %.1fs gain %.1f"%[delay,gain]
 print(label," ",goals," -> ",last.phase," ",last.reason)
 check(course.seen==3 and "tower" in goals and "bridge" in goals and "base" in goals,label+" both sights")
 check(last.phase=="parked" and last.go_arounds==1 and goals.count("final")>=2,label+" go-around and park")

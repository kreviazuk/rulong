extends "res://tools/coast_test.gd"

var Host=load("res://tools/bay32/air/host.gd")
const Flight=preload("res://scripts/features/bay32/air/rules/flight.gd")
const PHASES=["parked","taxi_out","takeoff","climb","cruise","approach","landing","rollout","taxi_in"]
var host
var air
var out_dir=""
var shots={}

func run():
 var args=OS.get_cmdline_user_args()
 visual="--visual" in args
 if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name()=="headless"):
  quit(2)
  return
 seed(3202)
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 check(g.testing and not g.sim.local and not g.slots and g.language.path=="","in-memory solo game")
 if visual:
  var size=DisplayServer.window_get_size()
  out_dir=ProjectSettings.globalize_path("user://bay32-air/%dx%d"%[size.x,size.y])
  check(DirAccess.make_dir_recursive_absolute(out_dir)==OK,"visual output")
  print("Air captures ",out_dir)
 var obstacles=f.stage.clip_boxes.duplicate()
 var bay_air=f.stage.get_node("BayAir")
 var parked=bay_air.transform
 var horizon=f.stage.get_node("CoastHorizon")
 var original=horizon.get_child_count()
 host=Host.new()
 g.add_child(host)
 host.mount(g,true)
 air=host.air
 var save=g.s.duplicate(true)
 check(f.guide.NAMES.size()==33 and f.guide.goal(f.stage.district,19)==Vector2(-96,-34),"same airport and stations")
 check(air.root.get_parent()==f.stage and air.root.is_ancestor_of(air.aircraft),"dedicated air root")
 check(air.root.find_children("*","CollisionObject3D",true,false).is_empty(),"no new obstacles")
 check(f.stage.can_stand(Host.WATCH,f.heading) and not air.snapshot().blocked,"reachable clear observation point")
 check(f.stage.can_stand(Host.RUNWAY,f.heading),"player may enter runway")
 check(not f.stage.can_stand(Vector2(-112,-47.8),0.),"parked plane stays solid")
 var last_flying_step=_path()
 host.follow=true
 host.advance(0.)
 check(f.stage.cam.position.x<air.aircraft.position.x and f.stage.cam.is_position_in_frustum(air.aircraft.position+Vector3.UP),"initial follow camera west of terminal")
 await _capture("start",true)
 host.follow=false
 host.stage_pose()
 await _interruptions()
 _traffic()
 await _lap()
 await _missed_approach()
 _repeat_miss(-1)
 _repeat_miss(last_flying_step)
 check(g.s==save and g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"flight leaves game and save schema intact")
 check(horizon.get_child_count()==original and f.stage.clip_boxes==obstacles and bay_air.transform==parked,"unchanged horizon, obstacles and BayAir")
 await _quality()
 await _restart()
 if visual:
  for key in ["start","street","taxi","rotation","climb","trail","landing","go-around","threshold-clear","threshold-stop","panorama","traffic-load","menu-en","menu-zh","quality-0","quality-1","quality-2"]:
   check(shots.has(key),"visual evidence "+key)
 # Release script dependencies too. Batch and the UI share a preloaded font.
 g.queue_free()
 air=null
 host=null
 Host=null
 f=null
 g=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Air: ",checks," checks, captures=",shots.size() if visual else 0,", failures=",failed)
 quit(mini(failed,1))

func _path():
 # Sample the actual triangular height field, including the swept wingtips.
 var route=Flight.new()
 var terrain=f.stage.district.bay.highlands
 var prev=route.sample()
 var seen=[]
 var max_step=0.
 var max_turn=0.
 var max_bank=0.
 var max_pitch=0.
 var min_gap=INF
 var probes=0
 var max_taxi=0.
 var max_roll=0.
 var on_strip=true
 var elapsed=0.
 var last_flying_step=0
 for i in 9600:
  route.step(1./60.,false)
  elapsed+=1./60.
  var st=route.sample()
  if st.phase not in seen:seen.append(st.phase)
  if st.phase=="rollout" and prev.phase=="landing":last_flying_step=i
  var p=st.position
  max_step=maxf(max_step,p.distance_to(prev.position))
  max_turn=maxf(max_turn,absf(angle_difference(st.yaw,prev.yaw)))
  max_pitch=maxf(max_pitch,st.pitch)
  max_bank=maxf(max_bank,absf(st.bank))
  if st.phase in ["taxi_in","taxi_out"]:max_taxi=maxf(max_taxi,st.speed)
  if st.phase=="takeoff":max_roll=maxf(max_roll,st.speed)
  if st.grounded:
   on_strip=on_strip and absf(p.y-.17)<.05 and f.stage.district.contains(Vector2(p.x,p.z))
  if p.z< -101.:
   var basis=Basis.from_euler(Vector3(st.pitch,st.yaw,st.bank),EULER_ORDER_YXZ)
   for point in [Vector3.ZERO,Vector3(2.8,1,0),Vector3(-2.8,1,0),Vector3(0,1,-2.2),Vector3(0,1,2.2)]:
    var probe=p+basis*point
    var xz=Vector2(probe.x,probe.z)
    if Geometry2D.is_point_in_polygon(xz,terrain.shore):
     min_gap=minf(min_gap,probe.y-terrain.height(xz))
     probes+=1
  prev=st
  if st.cycles>0:break
 print("Air route ",seen," seconds=",elapsed," peak step=",max_step," yaw step=",max_turn," bank=",max_bank," pitch=",max_pitch," taxi=",max_taxi," roll=",max_roll," hill samples=",probes," minimum clearance=",min_gap)
 check(prev.cycles==1 and seen==PHASES,"complete ordered circuit")
 check(max_step<.84 and max_turn<.19 and on_strip,"no frame jumps or taxi off island")
 check(max_bank>.03 and max_pitch>.05 and max_taxi>0. and max_roll>max_taxi,"bank, rotate and accelerate")
 check(probes>0 and min_gap>4.,"northern terrain clearance")
 return last_flying_step

func _interruptions():
 # Use actual touch handling. Returning focus alone may not clear app pause.
 var joy=g.joy_origin()
 touch(9,joy,true)
 drag(9,joy+Vector2(38,0))
 check(g.joystick_id==9 and g.finger_axis.length()>.5,"live stick")
 var old=air.snapshot()
 host.focus_event(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 host.focus_event(Node.NOTIFICATION_APPLICATION_PAUSED)
 host.focus_event(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 check(g.joystick_id<0 and g.finger_axis==Vector2.ZERO,"cancel on background")
 for i in 20:host.advance(.2)
 check(air.snapshot()==old,"no background flight")
 g.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 host.focus_event(Node.NOTIFICATION_APPLICATION_RESUMED)
 f.menu(g)
 host.advance(.2)
 check(f.mode=="menu" and air.snapshot()==old,"menu pauses flight")
 check(not g.language.chinese and g.language.display("Bay Airport")=="Bay Airport","English airport")
 await _capture("menu-en",true)
 f.command(g,"language")
 check(g.language.chinese and g.language.display("Bay Airport")!="Bay Airport","translated airport")
 await _capture("menu-zh",true)
 f.command(g,"language")
 f.back(g)
 check(not g.language.chinese and f.mode=="walk","resume in original language")
 f.stage.set_rendering(false)
 for i in 20:host.advance(.2)
 f.stage.set_rendering(true)
 check(air.snapshot()==old,"hidden viewport paused")
 paused=true
 for i in 20:host.advance(.2)
 paused=false
 check(air.snapshot()==old,"tree pause")

func _traffic():
 var s=f.stage
 var edge=Vector2(-125.55,-30.)
 host.place(edge)
 f.heading=0.
 host.advance(.05)
 check(not air.snapshot().blocked,"leader outside strip")
 s.set_companion(true)
 s.update(.05,f.point,f.heading,false,true)
 host.advance(.05)
 check(air.snapshot().blocked,"Ruby alone inside strip")
 s.set_companion(false)
 host.place(Host.RUNWAY)
 for i in 80:host.advance(.1)
 var stopped=air.snapshot()
 check(stopped.blocked and stopped.grounded and stopped.waiting and stopped.speed<.01,"hold until clear")
 # Ordinary walking must continue across the entire strip even during a hold.
 var pose=[Host.WATCH,f.heading]
 for i in 94:pose=s.walk(pose[0],pose[1],Vector2.RIGHT.rotated(s.angle),.05)
 check(pose[0].x> -115.,"walk across runway")
 host.place(Host.WATCH)
 check(_seek("takeoff",45.),"release and accelerate")
 for i in 12:host.advance(.05)
 var before=air.snapshot()
 host.place(Host.RUNWAY)
 for i in 40:host.advance(.05)
 var waiting=air.snapshot()
 check(waiting.blocked and waiting.waiting and waiting.grounded and waiting.speed<.01,"sudden incursion stops ground roll")
 check(before.position.distance_to(waiting.position)<5.,"ground hold prevents penetration")
 host.place(Host.WATCH)
 check(_seek("climb",60.) and air.snapshot().cycles==0,"rejected takeoff clears the strip and restarts without a false cycle")
 host.detach()
 host.sync_stage()

func _seek(phase,limit):
 for i in ceili(limit/.05):
  if air.snapshot().phase==phase:return true
  host.advance(.05)
 return false

func _lap():
 var s=f.stage
 var pass_by=false
 var lifting=false
 var banked=false
 var landing=false
 var wake=false
 var initial_count=air.root.find_children("*","Node",true,false).size()
 var traveled=false
 var drive_changed=false
 var flap_changed=false
 var plane=air.aircraft.find_child("Skipper",true,false)
 var mat=plane.material_override if plane is MeshInstance3D else null
 check(mat is ShaderMaterial,"articulated aircraft shader")
 var drive=mat.get_shader_parameter("drive") if mat else null
 var surfaces=mat.get_shader_parameter("surfaces") if mat else null
 host.follow=true
 for i in 3000:
  host.advance(.05)
  var st=air.snapshot()
  if st.cycles==1:
   traveled=true
   break
  if mat and drive is Vector4 and surfaces is Vector4:
   var now=mat.get_shader_parameter("drive")
   drive_changed=drive_changed or (now.x!=drive.x and now.y!=drive.y)
   flap_changed=flap_changed or mat.get_shader_parameter("surfaces").x!=surfaces.x
  if st.phase=="taxi_out" and st.speed>1. and "taxi" not in shots:
   await _portrait("taxi",Vector3(-4.8,2.3,-5.1),0,"Clear")
  if st.phase=="takeoff" and st.position.z< -27.9 and not pass_by:
   pass_by=true
   host.stage_pose()
   host.air.tick(g,f,0.)
   await _capture("street",true)
  if st.pitch>.05 and st.position.y<1.1 and st.phase in ["takeoff","climb"] and not lifting:
   lifting=true
   await _portrait("rotation",Vector3(-5.6,1.55,-4.25),0,"Clear")
  if st.phase=="climb" and st.position.y>3. and "climb" not in shots:
   await _portrait("climb",Vector3(-6.5,3.65,-8.3),0,"Clear")
  if st.trail_points>0:wake=true
  if st.trail_points>4 and absf(st.bank)>.07 and st.position.y>10. and not banked:
   banked=true
   await _portrait("trail",Vector3(-14.,5.,-8.),1,"Clear")
  if st.trail_points>20 and st.yaw< -1.48 and "panorama" not in shots:
   s.weather_light(0,"Clear",1)
   host.frame_plane(st,Vector3(-46.,-2.8,-5.),-8.)
   air.tick(g,f,0.)
   check(_wake_in_view(),"aircraft and long wake in the panorama")
   await _capture("panorama")
   if visual:await _wake_pixels()
  if st.phase=="approach" and st.position.y<9. and "approach" not in shots:
   await _portrait("approach",Vector3(6.,3.4,9.),2,"Clear")
  if st.phase=="landing" and not landing and st.position.y<1.:
   landing=true
   await _portrait("landing",Vector3(4.6,1.6,-5.8),1,"Clear")
  if st.phase=="rollout" and "rollout" not in shots:
   await _portrait("rollout",Vector3(-5.,2.4,5.8),2,"Light rain")
 host.follow=false
 check(pass_by and lifting and banked and landing and traveled,"integrated taxi, rotation, departure, bank and touchdown")
 check(wake and air.snapshot().trail_points==0,"trail forms then fades before parking")
 check(drive_changed and flap_changed,"animated propeller, wheels and flaps")
 check(air.root.find_children("*","Node",true,false).size()==initial_count,"stable node count over cycle")
 print("Air stage nodes including root=",initial_count+1)
 s.weather_light(0,"Clear",1)

func _missed_approach():
 host.follow=true
 air.time_scale=8.
 check(_seek("approach",25.),"next arrival at accelerated clock")
 air.time_scale=1.
 for i in 600:
  var st=air.snapshot()
  if st.position.y<3. or st.phase=="landing":break
  host.advance(.05)
 var initial=air.snapshot()
 var approach_view=await _threshold(false)
 host.place(Host.RUNWAY)
 host.advance(.05)
 var abort=air.snapshot()
 var stop_view=await _threshold(true)
 if visual:_light_pixels(approach_view,stop_view)
 check(abort.blocked and abort.phase=="go_around" and abort.go_arounds==1,"abort on occupied final")
 check(abort.position.distance_to(initial.position)<2.,"no teleport on missed approach")
 var clear=true
 for i in 80:
  host.advance(.05)
  clear=clear and not air.snapshot().grounded
 check(clear and air.snapshot().position.y>initial.position.y,"positive climb on go-around")
 await _portrait("go-around",Vector3(6.8,3.,-8.3),1,"Cloudy")
 host.place(Host.WATCH)
 air.time_scale=10.
 check(_seek("rollout",30.),"return to land after clearing runway")
 check(air.snapshot().go_arounds==1,"single missed approach")
 air.time_scale=1.
 host.follow=false

# Use the unblocked lap to identify the last 60 Hz step before touchdown.
# For each case hold the strip through the second abort, then release it.
func _repeat_miss(at_step):
 var label="first final" if at_step<0 else "last airborne step"
 host.detach()
 host.place(Host.WATCH)
 host.sync_stage()
 var wake=air.root.find_child("WingtipVortices",true,false)
 var prev=air.snapshot()
 var calls=[]
 var climbs=[]
 var turns={}
 var roll_step=0.
 var yaw_step=0.
 var step_m=0.
 var max_spacing=0.
 var continuous=true
 var clear=false
 for i in 14400:
  if calls.is_empty() and (i==at_step or (at_step<0 and prev.phase=="approach")):
   check(prev.phase==("approach" if at_step<0 else "landing"),label+" trigger")
   host.place(Host.RUNWAY)
  air.tick(g,f,1./60.)
  var st=air.snapshot()
  if st.go_arounds>prev.go_arounds:
   calls.append([i,prev.position.y])
   check(st.phase=="go_around" and st.blocked,label+" missed arrival "+str(st.go_arounds))
  if not calls.is_empty() and not st.grounded:
   if i==calls[-1][0]+119:climbs.append(st.position.y-calls[-1][1])
   roll_step=maxf(roll_step,absf(angle_difference(prev.bank,st.bank)))
   yaw_step=maxf(yaw_step,absf(angle_difference(prev.yaw,st.yaw)))
   step_m=maxf(step_m,prev.position.distance_to(st.position))
   continuous=continuous and st.position.y>=Flight.DECK-.001
   if absf(st.bank)>.08 and st.trail_points>4 and i%6==0 and wake:
    # Validate both strips in world space. An old point that jumps back
    # to the previous approach would draw a line across the sky.
    var history=wake.material_override.get_shader_parameter("wake")
    if history is PackedVector4Array and history.size()>=st.trail_points*2:
     turns[st.go_arounds]=true
     for k in range(2,st.trail_points*2):
      var gap=history[k]-history[k-2]
      max_spacing=maxf(max_spacing,Vector3(gap.x,gap.y,gap.z).length())
   if st.go_arounds==2 and st.phase=="cruise" and not clear:
    host.place(Host.WATCH)
    clear=true
  if st.grounded and not calls.is_empty() and not clear:continuous=false
  prev=st
  if st.cycles>0:break
 print("Air ",label," twice: abort step/altitude=",calls," climb after 2s (m)=",climbs," max 60 Hz roll/yaw (rad)=",Vector2(roll_step,yaw_step)," step (m)=",step_m," max wingtip sample gap (m)=",max_spacing)
 check(clear and calls.size()==2 and prev.cycles==1 and continuous,label+" no landing while occupied")
 check(climbs.size()==2 and climbs.min()>1.,label+" positive recovery within two seconds")
 check(roll_step>.001 and roll_step<.04 and yaw_step>.001 and yaw_step<.015 and step_m<.5,label+" continuous turn")
 check(turns.has(1) and turns.has(2) and max_spacing>1. and max_spacing<3.5,label+" bounded trail spacing on both circuits")
 check(prev.trail_points==0,label+" wake expires before parking")

func _wake_in_view():
 var wake=air.root.find_child("WingtipVortices",true,false)
 if not wake or not wake.is_visible_in_tree():return false
 var points=wake.material_override.get_shader_parameter("wake")
 if not points is PackedVector4Array or points.size()<18:return false
 var cam=f.stage.cam
 for index in [0,1,16,17]:
  var point=points[index]
  if point.w<.5 or not cam.is_position_in_frustum(Vector3(point.x,point.y,point.z)):return false
 return true

# The street lens copies the opaque color buffer over earlier transparent
# draws. Check compositing order, then verify the final image, not just calls.
func _layers(s):
 if not s.lens_filter:return
 for key in ["WingtipVortices","Approach","PositionLights","ContactLight","PropellerSweep"]:
  var node=air.root.find_child(key,true,false)
  var mat=node.material_override if node else null
  check(mat and mat.render_priority==127 and mat.render_priority>s.lens_filter.render_priority,key+" after the street lens")

func _wake_pixels():
 var s=f.stage
 var wake=air.root.find_child("WingtipVortices",true,false)
 if not wake:return
 var points=wake.material_override.get_shader_parameter("wake")
 var on=s.viewport.get_texture().get_image()
 wake.visible=false
 await _draw()
 var off=s.viewport.get_texture().get_image()
 wake.visible=true
 # Both strips against the sky, 5 to 9 m aft of the plane. A small patch
 # allows for the shader's slight drift and downwash from the sampled point.
 var hits=[0,0]
 for i in range(3,6):
  for side in 2:
   var p=points[i*2+side]
   var pixel=Vector2i(s.cam.unproject_position(Vector3(p.x,p.y,p.z)))
   for y in range(pixel.y-4,pixel.y+6):
    for x in range(pixel.x-4,pixel.x+5):
     if not Rect2i(Vector2i.ZERO,on.get_size()).has_point(Vector2i(x,y)):continue
     if on.get_pixel(x,y).r-off.get_pixel(x,y).r>.025:hits[side]+=1
 print("Air panorama wake changed pixels (port, starboard)=",hits)
 check(hits.min()>9,"both trails visible after compositing")

func _threshold(stop):
 var s=f.stage
 s.weather_light(2,"Clear",1)
 # Place the real coast camera offshore, looking north along the centreline.
 host.frame_plane({"position":Vector3(-120.,.16,-9.),"yaw":0.},Vector3(-.66,3.3,15.))
 air.tick(g,f,0.)
 var lamps=air.root.get_node("Approach")
 var mat=lamps.material_override
 var label="threshold-stop" if stop else "threshold-clear"
 check(lamps.is_visible_in_tree() and mat.get_shader_parameter("approach")==1. and bool(mat.get_shader_parameter("conditions").w)==stop,label+" light command")
 await _capture(label)
 return s.viewport.get_texture().get_image() if visual else null

func _light_pixels(normal,stop):
 # The four rows of three inbound lamps switch from warm white to red.
 var switched=0
 for i in 4:
  for j in range(-1,2):
   var pos=Vector3(Flight.STRIP_X+.56*j,.306,-3.53+.99*i)
   var pixel=Vector2i(f.stage.cam.unproject_position(pos))
   var hits=0
   for y in range(pixel.y-4,pixel.y+4):
    for x in range(pixel.x-4,pixel.x+4):
     if not Rect2i(Vector2i.ZERO,stop.get_size()).has_point(Vector2i(x,y)):continue
     var red=stop.get_pixel(x,y)
     var warm=normal.get_pixel(x,y)
     if red.r-red.g>.15 and warm.g-red.g>.1:hits+=1
   if hits>=5:switched+=1
 print("Air threshold lamps changing from warm to red=",switched,"/12")
 check(switched>=6,"approach and runway incursion visibly distinct")

func _busy_view(s):
 # Dense high-quality view toward town, drawing terrain, water, airport,
 # the banked aircraft and both trails. Only our subtree changes between draws.
 air.time_scale=5.
 for i in 200:
  host.advance(.05)
  if air.snapshot().yaw< -1.0:break
 air.time_scale=1.
 var st=air.snapshot()
 host.frame_plane(st,Vector3(-36.,23.,-4.),-5.)
 air.tick(g,f,0.)
 check(absf(st.bank)>.08 and _wake_in_view(),"bank with trails above the bay")
 if not visual:return
 air.root.visible=false
 await _draw()
 var off=_cost(s.viewport)
 var mirror_off=_cost(s.reflection)
 air.root.visible=true
 await _capture("traffic-load")
 var on=_cost(s.viewport)
 var mirror_on=_cost(s.reflection)
 print("Air overhead turn quality=",s.quality," samples=",st.trail_points," viewport=",s.viewport.size," off=",off," on=",on," delta=",on-off," reflection=",s.reflection.size," off=",mirror_off," on=",mirror_on," delta=",mirror_on-mirror_off)
 check(on.x>=off.x+2 and on.y>off.y,"airframe and trail both rendered")

func _quality():
 for level in [1,0,2]:
  var old=air.root
  host.detach()
  f.quality=level
  f.rebuild(g)
  host.sync_stage()
  await process_frame
  var s=f.stage
  _layers(s)
  check(not is_instance_valid(old) and air.snapshot().quality==level,"quality rebuild "+str(level))
  check(s.find_children("BayFlights*","Node3D",true,false).size()==1,"single flight group")
  host.place(Host.WATCH)
  host.advance(.05)
  check(air.snapshot().visible,"visible near airport")
  s.weather_light(0,"Clear",1)
  host.frame_plane(air.snapshot(),Vector3(6.,3.3,-6.8))
  air.tick(g,f,0.)
  if visual:
   # Identical lens and moment, toggling only our subtree.
   air.root.visible=false
   await _draw()
   var off=_cost(s.viewport)
   air.root.visible=true
   await _capture("quality-"+str(level))
   var on=_cost(s.viewport)
   print("Air cost level=",level," stage=",s.viewport.size," before=",off," after=",on," delta=",on-off)
   check(on.x>off.x and on.y>off.y,"aircraft drawn on visible pass")
  if level==2:await _busy_view(s)
  if level==0:
   host.place(Vector2(9.04,0.))
   host.advance(.05)
   check(not air.snapshot().visible and not air.aircraft.visible,"far cull at low quality")
   host.place(Host.WATCH)
   host.follow=true
   air.time_scale=5.
   check(_seek("cruise",30.),"low quality cruise")
   for i in 25:host.advance(.05)
   check(air.snapshot().visible and air.snapshot().trail_points==0,"low quality close flight without trails")
   air.time_scale=1.
   host.follow=false

func _restart():
 var old=air.root
 var stage=f.stage
 host.detach()
 host.detach()
 f.close(g)
 await process_frame
 check(not is_instance_valid(old) and not is_instance_valid(stage),"clean release on exit")
 f.open(g)
 host.sync_stage()
 host.place(Host.WATCH)
 host.advance(.05)
 if visual:await _draw()
 check(air.snapshot().cycles==0 and air.snapshot().go_arounds==0 and air.snapshot().trail_points==0,"fresh re-entry")
 var previous=air.root
 # Reproduce a change made through the existing quality menu inside one frame.
 f.rebuild(g)
 host.sync_stage()
 await process_frame
 if visual:await _draw()
 check(not is_instance_valid(previous) and air.root.get_parent()==f.stage,"replace a queued stage")
 air.time_scale=12.
 check(_seek("takeoff",15.),"flight live after re-entry")
 for i in 260:
  host.advance(.05)
  if air.snapshot().cycles>0:break
 check(air.snapshot().cycles==1,"full circuit after re-entry")
 # Simulate an unannounced viewport teardown, with no prior detach or
 # call to tick. The tree_exiting callback must clean up by itself.
 old=air.root
 stage=f.stage
 g.ui.visible=false
 f.close(g)
 for i in 2:await process_frame
 check(not is_instance_valid(old) and not is_instance_valid(stage) and host.stage==null and air.snapshot().is_empty(),"unannounced teardown releases the entire flight")
 f.open(g)
 host.advance(.05)
 if visual:await _draw()
 check(air.snapshot().phase=="parked" and air.snapshot().cycles==0,"recover after unannounced teardown")
 host.detach()
 f.close(g)
 await process_frame

func _portrait(label,offset,hour,sky):
 var s=f.stage
 s.weather_light(hour,sky,1)
 s.update(.05,f.point,f.heading,false,true)
 host.frame_plane(air.snapshot(),offset)
 air.tick(g,f,0.)
 check(air.snapshot().visible and s.cam.is_position_in_frustum(air.aircraft.position+Vector3.UP),label+" in view")
 await _capture(label)

func _draw():
 g.ui.queue_redraw()
 for i in 3:
  await process_frame
  RenderingServer.force_draw(false)

func _cost(view):
 return Vector2i(view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))

func _capture(label,with_ui=false):
 shots[label]=true
 if not visual:return
 await _draw()
 var view=root if with_ui else f.stage.viewport
 var image=view.get_texture().get_image()
 check(not image.is_empty() and image.save_png(out_dir.path_join(label+".png"))==OK,"save "+label)
 print("Air shot ",label," ",air.snapshot().phase," ",air.snapshot().position," draw calls / primitives=",_cost(f.stage.viewport))

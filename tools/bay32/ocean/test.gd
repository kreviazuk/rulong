extends "res://tools/coast_test.gd"

# -- --smoke --coast [--visual]. The tour and the tests use a fresh solo life.
const SHIPS=["fishing","ferry","cargo"]
const OUT="res://docs/screenshots/bay32/ocean/"
var host
var ocean
var log_errors=Errors.new()
var prefix=""
var pictures=0
var wake_size=0

class Errors extends Logger:
 var clean=true
 func _log_error(_fn,_file,_line,_code,_why,_notify,kind,_traces):
  if kind in [ERROR_TYPE_SCRIPT,ERROR_TYPE_SHADER]:clean=false

func check(value,label):
 checks+=1
 if not value:
  failed+=1
  printerr("FAIL ",label)

func run():
 var args=OS.get_cmdline_user_args()
 visual="--visual" in args
 if not ("--smoke" in args and "--coast" in args) or (visual and DisplayServer.get_name()=="headless"):
  quit(2)
  return
 OS.add_logger(log_errors)
 seed(3201)
 host=load("res://tools/bay32/ocean/tour.gd").new()
 root.add_child(host)
 host.open(true)
 g=host.g
 f=host.f
 ocean=host.ocean
 check(g.testing and not g.sim.local and not g.slots and g.language.path=="","in-memory game")
 if visual:
  var size=DisplayServer.window_get_size()
  prefix=OUT+"%dx%d-"%[size.x,size.y]
  check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))==OK,"screenshot folder")
 check(f.active and f.mode=="walk" and f.guide.NAMES.size()==33,"original walk and guide")
 _routes()
 _container()
 var before=g.s.duplicate(true)
 _natural()
 for i in 3:await _scene(i)
 check(g.s==before,"no ocean write to game state")
 await _pause_and_language()
 await _pier()
 for level in [0,2]:
  await _rebuild(level)
  await _scene(0 if level==0 else 2)
 await _night()
 await _exit_and_return()
 await process_frame
 check(log_errors.clean,"script and shader log")
 OS.remove_logger(log_errors)
 print("Ocean: ",checks," checks, captures=",pictures,", failures=",failed)
 quit(mini(failed,1))

func _container():
 var s=f.stage
 check(ocean.root is Node3D and ocean.root.get_parent()==s,"direct stage child")
 check(not s.get_node("CoastHorizon").is_ancestor_of(ocean.root),"independent of horizon")
 check(ocean.root.find_children("*","CollisionObject3D",true,false).is_empty(),"scenery only")
 check(ocean.ships.size()==3 and ocean.wildlife is Node3D,"reusable ship and animal nodes")

func _routes():
 var navigation=ocean.routes
 var issues=navigation.audit()
 check(issues.is_empty(),"full hull clearance "+str(issues))
 for key in SHIPS:
  var length=navigation.length_of(key)
  var start=navigation.sample(key,0.)
  var last=navigation.sample(key,length-.01)
  check(length>80 and last.pos.distance_to(start.pos)<.02 and last.dir.dot(start.dir)>.99,key+" seamless circuit")
  var min_speed=INF
  var max_speed=0.
  var safe=true
  var half_span=navigation.SIZE[key].length()*.5
  for i in ceili(length*2.):
   var p=navigation.sample(key,i*.5)
   min_speed=minf(min_speed,p.speed)
   max_speed=maxf(max_speed,p.speed)
   safe=safe and p.pos.is_finite() and p.dir.is_normalized() and p.pos.distance_to(Vector2(-24,-32))>35.+half_span
   for slot_info in f.stage.floated:
    var at=slot_info[0].position
    safe=safe and p.pos.distance_to(Vector2(at.x,at.z))>half_span+5.
  check(safe,key+" no mooring or pier contact against real stage")
  check(min_speed>0. and min_speed<max_speed*.95,key+" decelerates")
  var distance=0.
  var circuit=false
  for i in 1000:
   var next=navigation.advance(key,distance,.2,[])
   if next<distance:
    circuit=true
    break
   distance=next
  check(circuit,key+" advances through a whole lap")
  print("Ocean route ",key," metres=",snappedf(length,.1)," speed=",snappedf(min_speed,.01),"..",snappedf(max_speed,.01))
 var unsafe=navigation.get_script().new()
 unsafe.curves.fishing.set_point_position(1,Vector2(-144,-21))
 check(not unsafe.audit().is_empty(),"reject deliberate mooring conflict")
 var a=navigation.sample("fishing",0.)
 var block={"pos":a.pos+a.dir*12.,"kind":"fishing","dir":a.dir,"speed":0.}
 var clear=navigation.advance("fishing",0.,.5,[])
 check(navigation.advance("fishing",0.,.5,[block])<clear*.5,"braking for boat ahead")
 block.pos=a.pos-a.dir*12.
 check(is_equal_approx(navigation.advance("fishing",0.,.5,[block]),clear),"can leave boat astern")

# Walk up to the west bank with no scripted cue. The first day should
# alternate a near pod with quiet water and an occasional distant spout.
func _natural():
 f.point=ocean.VIEWS.west.eye
 f.stage.update(0.,f.point,f.heading,false,true)
 var events=[]
 var interval=100.
 var last_end=-100.
 var seen=""
 var distant=false
 var curved=false
 for i in 1800:
  ocean.tick(g,f,.05)
  var kind=ocean.wildlife.kind
  if kind!="" and seen=="":
   interval=minf(interval,ocean.elapsed-last_end)
   events.append(kind)
  if kind=="" and seen!="":last_end=ocean.elapsed
  seen=kind
  if kind=="whale" and ocean.wildlife.blowing:distant=true
  var ship=ocean.ships.fishing
  if ship.visible and not curved:
   var trail=ship.trail
   if trail.size()>2:
    curved=absf(ship.heading.cross(trail[0]-trail[-1]))>.5
 check(events.size()>=3 and events[0]=="dolphin" and distant,"natural pod and offshore blow")
 check(interval>=10.,"quiet intervals")
 check(curved,"wake bends with actual stern history")
 print("Ocean 90s natural encounters=",events," shortest gap=",snappedf(interval,.01))

func _scene(i):
 var site=host.STOPS[i]
 host.visit(i)
 var label=site+" q"+str(f.quality)
 var ship=ocean.ships[SHIPS[i]]
 var animal=ocean.wildlife
 check(f.stage.can_stand(f.point,f.heading),label+" reachable")
 check(ship.is_visible_in_tree() and f.stage.cam.is_position_in_frustum(ship.global_position),label+" ship in view")
 var ship_start=ship.position
 var pool_size=ocean.root.find_children("*","Node",true,false).size()
 var maximum=0
 var spray=false
 var breath=false
 var peak=52 if i==1 else 31
 var at_peak=false
 var updates=0
 var pose=ocean._last_pose
 for step in range(1,181):
  ocean.tick(g,f,.05)
  if step<=60 and pose!=ocean._last_pose:updates+=1
  pose=ocean._last_pose
  maximum=maxi(maximum,animal.surfaced)
  spray=spray or animal.splashes>0
  breath=breath or animal.blowing
  if step==peak:
   at_peak=animal.kind==("whale" if i==1 else "dolphin") and animal.surfaced>0 and animal.is_visible_in_tree()
   _vessel(ship,ship_start,label)
   if i==1:
    check(animal.whale.is_visible_in_tree() and animal.blowing and animal.surf.drops.visible_instance_count>0,label+" whale spouting")
   else:
    var pod=animal.pod
    check(pod.size()==3 and pod[0].mesh==pod[1].mesh and pod[1].mesh==pod[2].mesh,label+" shared dolphin geometry")
    check(pod[0].position.y>0. and pod[1].position.y>0. and pod[0].basis.z.y<0. and pod[2].basis.z.y>0.,label+" staggered descent and ascent")
   if visual:
    await _cost(label)
    if f.quality==1:
     await _picture(site,true)
     if i==1:await _animal_close("breath")
     if i==0:await _animal_close("pod")
    elif f.quality==0:await _picture("low",true)
  if step==124 and i==1:
   var tail=animal.whale.to_global(Vector3(0,0,-5.1))
   check(animal.whale.is_visible_in_tree() and not animal.blowing and animal.whale.position.y<0. and tail.y>-.84,label+" flukes clear of water")
   if visual:await _animal_close("flukes")
  if step==80 and visual and f.quality!=0 and (i!=2 or f.quality==2):
   await _ship_close(ship,SHIPS[i])
 check(updates>0 and (updates<=45 if f.quality==0 else updates==60),label+" pose cadence")
 check(at_peak and maximum>=(1 if i==1 else 2),label+" surfaced together")
 check(spray and breath==(i==1),label+" timed splash and spout")
 check(animal.kind=="" and not animal.visible and animal.surfaced==0 and not animal.blowing and animal.splashes==0,label+" submerged and effects recalled")
 check(animal.surf.drops.visible_instance_count==0 and animal.surf.ripples.visible_instance_count==0,label+" spray and foam batches empty")
 check(pool_size==ocean.root.find_children("*","Node",true,false).size(),label+" stable node pool")
 print("Ocean ",label," peak=",maximum," spray=",spray," breath=",breath," pool=",pool_size)

func _vessel(ship,first,label):
 var dir=-ship.basis.z
 check(ship.position.distance_to(first)>.2 and is_equal_approx(ship.position.y,-.84),label+" moving at waterline")
 check(ship.heading.dot(Vector2(dir.x,dir.z))>.99,label+" bow matches course")
 check(ship.hull is MeshInstance3D and ship.hull.mesh.get_surface_count()>0,label+" geometry")
 check(ship.wake.is_visible_in_tree() and ship.wake.mesh.get_surface_count()>0 and ship.trail.size()>1,label+" foam geometry")
 var indices=ship.wake.mesh.surface_get_array_index_len(0)
 if f.quality==1:wake_size=indices
 if f.quality==0:check(indices>0 and indices<wake_size,label+" reduced ribbon")
 if ship.trail.size()>1:
  var stern=ship.trail[0]
  var rear=ship.trail[-1]
  check((stern-rear).dot(ship.heading)>.1 and (Vector2(ship.position.x,ship.position.z)-stern).dot(ship.heading)>0.,label+" wake trails stern")

func _pause_and_language():
 host.visit(0)
 for i in 28:host._process(.05)
 var elapsed=ocean.elapsed
 var pose=ocean.ships.fishing.transform
 touch(9,g.joy_origin(),true)
 drag(9,g.joy_origin()-Vector2(0,34))
 check(g.joystick_id==9,"street pointer down")
 g.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
 host.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
 host._process(.05)
 ocean.tick(g,f,.05)
 check(g.joystick_id<0 and host.stopped and elapsed==ocean.elapsed and pose==ocean.ships.fishing.transform,"background cancels stick and freezes ocean")
 g.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
 host.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
 paused=true
 ocean.tick(g,f,.05)
 paused=false
 check(elapsed==ocean.elapsed,"tree paused")
 f.stage.set_rendering(false)
 ocean.tick(g,f,.05)
 f.stage.set_rendering(true)
 check(elapsed==ocean.elapsed,"disabled street")
 host._process(.05)
 check(ocean.elapsed>elapsed and not host.stopped,"resume")
 elapsed=ocean.elapsed
 await tap(C+"menu")
 ocean.tick(g,f,.05)
 check(f.mode=="menu" and elapsed==ocean.elapsed and not g.language.chinese,"menu pauses ocean")
 if visual:await _picture("en",true)
 var state=g.s.duplicate(true)
 await tap(C+"language")
 check(g.language.chinese and g.language.display("Town Map")=="小镇地图" and g.s==state,"Chinese menu")
 if visual:await _picture("zh",true)
 await tap(C+"language")
 check(not g.language.chinese and g.language.display("Town Map")=="Town Map","English restored")
 g.back()

func _pier():
 var snapshot=[]
 for item in f.stage.floated:snapshot.append(item[0])
 host.visit(3)
 for i in 120:ocean.tick(g,f,.05)
 _no_traffic("watch sailboats stop")
 f.command(g,"people")
 f.command(g,"visit:2")
 ocean.tick(g,f,.05)
 var town=f.town
 var event=town.Book.choose(g.s,2,f.stage.hours,false,-1,null)
 town.offers[2]=event
 check(town.near(f,2) and f.primary(g)=="meet:2","Finn keeps his prompt")
 _no_traffic("artist")
 f.command(g,"meet:2")
 check(f.mode=="meet" and town.line.id=="morning-sails" and "three sailboats" in town.line.answer,"original question and answer")
 check("three sailboats" in town.Data.dialogue(event,true).answer,"family wording")
 f.command(g,"pick:"+str(town.options.find(0)))
 check(f.mode=="heard" and town.fresh and town.Book.found(g.s,event),"original lesson credited")
 check(not town.Book.complete(g,event) and g.sim.valid(g.s),"duplicate blocked")
 g.back()
 check(f.stage.floated.size()==snapshot.size(),"original mooring count")
 for pair in f.stage.floated:check(pair[0] in snapshot and pair[0].is_visible_in_tree(),"existing sailboat unchanged")

func _no_traffic(label):
 for ship in ocean.ships.values():check(not ship.is_visible_in_tree(),label+" no ambient ships")
 check(not ocean.wildlife.is_visible_in_tree(),label+" no sea animals")

func _rebuild(level):
 var old=ocean.root
 var stage=f.stage
 var animal=ocean.wildlife
 var boat=ocean.ships.fishing
 await tap(C+"menu")
 await tap(C+"settings")
 await frame()
 var cmd=C+"level:"+str(level)
 for pair in g.hitboxes:
  if pair[1]!=cmd:continue
  var touch_event=InputEventScreenTouch.new()
  touch_event.index=7
  touch_event.position=pair[0].get_center()
  for down in [true,false]:
   touch_event.pressed=down
   host._input(touch_event)
  break
 await process_frame
 g.back()
 check(not is_instance_valid(old) and not is_instance_valid(stage) and not is_instance_valid(animal) and not is_instance_valid(boat),"released before quality rebuild")
 check(f.stage.quality==level,"quality "+str(level))
 _container()

func _night():
 host.light(2)
 host.visit(2)
 for i in 45:ocean.tick(g,f,.05)
 check(f.stage.hours==2 and f.stage.rain and ocean.ships.cargo.is_visible_in_tree(),"night cruise")
 if visual:await _picture("night",true)

func _exit_and_return():
 var old=ocean.root
 var previous=f.stage
 ocean.release()
 ocean.release()
 f.close(g)
 await process_frame
 check(not is_instance_valid(old) and not is_instance_valid(previous),"street closed")
 f.open(g)
 host._bind()
 host.light(0)
 host.visit(1)
 for i in 52:
  host._process(.05)
  if visual and (i+1)%6==0:
   await process_frame
   RenderingServer.force_draw(false)
 if visual:
  await _draw_frames()
  check(ocean.wildlife.surf.drops.visible_instance_count>0 and f.stage.viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)>0,"active spout on rebuilt viewport")
 _container()
 check(ocean.wildlife.blowing,"whale after re-entry")
 var final_group=ocean.root
 var old_game=g
 var old_host=host
 host.finish()
 host.queue_free()
 g=null
 f=null
 ocean=null
 host=null
 for i in 4:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 check(not is_instance_valid(final_group) and not is_instance_valid(old_game) and not is_instance_valid(old_host),"final release")

func _draw_frames():
 for i in 3:
  g.ui.queue_redraw()
  await process_frame
  RenderingServer.force_draw(false)

func _cost(label):
 # Same camera and simulation time on both draws. No post-process, weather
 # or other feature is toggled between these two samples.
 var counts=[]
 for enabled in [false,true]:
  ocean.root.visible=enabled
  await _draw_frames()
  var stats=[]
  for v in [f.stage.viewport,f.stage.reflection]:
   if v==null:
    stats.append_array([0,0])
   else:
    for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
     stats.append(v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,metric))
  counts.append(stats)
 check(counts[0][0]>0 and counts[1][1]>counts[0][1],label+" rendered primitives")
 print("Ocean cost ",label," [main calls, primitives, mirror calls, primitives] ",counts[0]," -> ",counts[1])

func _picture(name,ui=false):
 await _draw_frames()
 var view=root if ui else f.stage.viewport
 var image=view.get_texture().get_image()
 if image==null or image.is_empty():
  check(false,name+" missing pixels")
  return
 check(image.get_size()==view.size,name+" viewport size")
 check(image.save_jpg(prefix+name+".jpg",.95)==OK,name+" screenshot")
 pictures+=1

# Detail photographs use the real street viewport, water reflection and light.
# Only the camera changes. Normal walking views above always keep the original
# street lens, actor and controls. Resume with a fresh street camera calculation.
func _detail(name,point,offset,width):
 var s=f.stage
 var cam=s.cam
 var aspect=float(s.viewport.size.x)/s.viewport.size.y
 cam.position=point+offset
 cam.look_at(point)
 cam.fov=rad_to_deg(2.*atan(width/(2.*aspect*offset.length())))
 if s.reflection:
  s.mirror.position=cam.position*Vector3(1,-1,1)-Vector3.UP*1.68
  s.mirror.rotation=Vector3(-cam.rotation.x,cam.rotation.y,-cam.rotation.z)
  s.mirror.fov=cam.fov
 if s.lens_filter:s.lens_filter.set_shader_parameter("focus_m",offset.length())
 await _picture(name)
 if name=="breath":_effect_pixels(name,ocean.wildlife.get_node("Spindrift"))
 if name in ["ferry","cargo"]:_effect_pixels(name,ocean.ships[name].wake)
 s.update(0.,f.point,f.heading,false,true)

# Toggle only one transparent draw, with no simulation or engine time step.
# The two "off" renders must agree at each sampled pixel. Require the "on"
# render to brighten both references, not just differ from the previous frame.
func _effect_pixels(label,effect):
 var s=f.stage
 var priority=effect.material_override.render_priority
 check(priority==127 and priority>s.lens_filter.render_priority,label+" above the street lens")
 var samples=[]
 for enabled in [false,true,false]:
  effect.visible=enabled
  RenderingServer.force_draw(false,0.)
  samples.append(s.viewport.get_texture().get_image())
 effect.visible=true
 RenderingServer.force_draw(false,0.)
 var hits=0
 var stable=0
 var end_y=s.viewport.size.y
 # Exclude the hull and waterline when testing airborne mist. Test wake
 # detail in the lower half of the ship view, where the stern trails lie.
 var start_y=0 if label=="breath" else end_y/2
 if label=="breath":end_y=roundi(end_y*.54)
 for y in range(start_y,end_y,4):
  for x in range(0,s.viewport.size.x,4):
   var first=samples[0].get_pixel(x,y).r8
   var last=samples[2].get_pixel(x,y).r8
   if absi(first-last)>3:continue
   stable+=1
   if samples[1].get_pixel(x,y).r8>maxi(first,last)+12:hits+=1
 print("Ocean effect ",label," brightened=",hits," stable=",stable," stride=4 priority=",priority)
 check(stable>1000 and hits>=maxi(24,stable/2000),label+" visible in rendered pixels")

func _animal_close(name):
 var d=host.view.dir
 var side=d.orthogonal()
 if side.dot(host.view.eye-host.view.animal)<0:side=-side
 var point=Vector3(host.view.animal.x,.32,host.view.animal.y)
 var lateral=Vector3(side.x,0.,side.y)
 var forward=Vector3(d.x,0.,d.y)
 match name:
  "pod":
   await _detail(name,point,lateral*12.+Vector3.UP*2.76,14.)
  "breath":
   point.y=1.15
   await _detail(name,point,lateral*12.+Vector3.UP*3.62,17.5)
  "flukes":
   point+=forward*2.35
   await _detail(name,point,lateral*12.-forward*6.+Vector3.UP*5.,14.)

func _ship_close(ship,key):
 var forward=-ship.basis.z
 var across=ship.basis.x
 var scale=ocean.routes.SIZE[key].x
 var aspect=float(f.stage.viewport.size.x)/f.stage.viewport.size.y
 if key=="fishing":
  # Starboard, where the skipper and deck tackle are visible. Include the
  # signal mast even on the widest landscape crop.
  var point=ship.position+Vector3.UP*2.56
  var offset=across*14.+Vector3.UP*7.8+forward*5.
  await _detail(key,point,offset,maxf(15.,9.3*aspect))
 else:
  if key=="ferry":across=-across
  var point=ship.position+Vector3.UP*scale*.082-forward*scale*.29
  var offset=scale*(across*1.24+Vector3.UP*.82-forward*.49)
  var width=2.23 if key=="ferry" else 2.06
  await _detail(key,point,offset,scale*width*clampf(aspect/2.2,.91,1.))

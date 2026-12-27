extends "res://tools/bay34/balloon/play.gd"

const Flight=preload("res://scripts/features/bay34/balloon/rules/flight.gd")
const SHOTS=["park","board","inflating","tether","burner","overlook","wrong","lighthouse","miss","approach","postcard",
 "dusk-low-zh","wheel-low-zh","postcard-low-zh","crosswind"]
var output=""
var shots=[]
var peak=0
var street={}

func run():
 visual="--visual" in OS.get_cmdline_user_args()
 if not await open_game(true):return
 if visual:
  var size=DisplayServer.window_get_size()
  output="res://docs/screenshots/bay34/balloon/%dx%d/"%[size.x,size.y]
  check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))==OK,"screenshot directory")
 _physics()
 await _old_actions()
 check(await _sessions(),"all trips and returns")
 if visual:
  check(shots==SHOTS,"complete visual walk")
  print("Screens ",output," shots=",shots.size()," peak sampled draws=",peak)
 check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"valid old save after JSON round trip")
 await finish("Balloon test")

func _physics():
 var winds=[]
 for index in 3:
  var b=Flight.new()
  b.reset(index)
  check(b.targets.size()==3 and b.targets[0]!=b.targets[1] and b.targets[2] not in b.targets.slice(0,2),"three different landmarks")
  check(b.layers not in winds,"different wind field")
  winds.append(b.layers)
  var first=[]
  for rate in [20,30,60,120]:
   b.reset(index)
   for i in rate*3:b.step(1./rate,true,false,"tether")
   var v=b.speed
   var y=b.altitude
   for i in int(rate/10):b.step(1./rate,false,true,"free")
   check(v>0 and b.altitude>y and b.speed>0,"thermal inertia at "+str(rate))
   for i in range(int(rate/10),rate*6):b.step(1./rate,true,false,"free")
   var motion=[b.pos,b.altitude,b.speed,b.forecast]
   if first.is_empty():first=motion
   check(first==motion,"repeatable fixed-step wind "+str(index)+" at "+str(rate))
   check(b.layer==2 and b.pos!=Flight.START,"drift in third layer")

func _old_actions():
 var p=center(Host.PARK)
 touch(1,p,true)
 touch(1,p,false,true)
 check(not h.menu and not a and g.tap_id<0,"canceled island action")
 tap(Host.PARK)
 await frame()
 await observe("park")
 _click(Host.CLOSE)
 await frame()
 check(not h.menu and h.available() and g.is_processing_input(),"close park menu")
 var camp=g.venues.camp.Book
 check(camp.plan(g.sim,1,17)=="" and not h.available() and f.action(g)=="camp","existing camp wins action")
 press(KEY_ENTER)
 await frame()
 check(g.page==g.venues.camp.PAGE and g.venues.camp.mode=="camp" and not a,"real tent at 17")
 press(KEY_ESCAPE)
 await frame()
 check(camp.pending(g.s).get("site")==17 and f.mode=="walk" and not h.available(),"camp exit keeps plan")
 check(camp.cancel(g.sim)=="" and camp.plan(g.sim,1,18)=="" and camp.advance(g.sim,0)=="","separate existing lighthouse trip")
 # The old picnic is at Park (15). Leave its accepted invitation and gift
 # in the isolated copy throughout all flights, including the blocked save.
 var picnic=g.venues.picnic.Book
 var day=g.s.day
 var daily=picnic.Daily.state(g.sim)
 daily.response=day
 daily.letter=picnic.LETTER
 daily.choice=1
 g.s.extensions.picnic={"who":picnic.Events.PEOPLE[0],"day":day,"sent":day,"gift":1,"state":"booked","memories":{}}
 var island=f.point
 f.point=f.guide.goal(f.stage.district,f.guide.PARK)
 check(f.action(g)=="picnic" and not h.available(),"no interference at original park")
 f.point=island
 await frame()
 check(g.sim.valid(g.s) and h.available(),"valid prior plans and island re-entry")

func _pose():
 var stage=f.stage
 return [f.point,f.heading,g.pos,g.room,g.page,f.mode,stage.orbit,stage.elevation,stage.zoom,
  stage.cam.global_transform,stage.cam.fov,stage.family.family[0].body.global_transform]

func _render():
 var result=[]
 for view in [f.stage.viewport,f.stage.reflection]:
  if is_instance_valid(view):result.append(view.render_target_update_mode)
 return result

func _views():
 return g.find_children("*","SubViewport",true,false).size()

func _enter(quality):
 if f.quality!=quality:
  f.quality=quality
  f.rebuild(g)
  g.ui.queue_redraw()
  await frame()
  await frame()
 check(f.stage.quality==quality and is_instance_valid(f.stage.reflection)==(quality!=0),"street built for selected quality")
 street={"nodes":get_node_count(),"views":_views(),"render":_render(),"pose":_pose(),"state":g.s.duplicate(true),
  "air":f.outdoors.air.snapshot(),"processing":g.is_processing(),"reduced":f.reduced_motion}
 if not await board():return false
 check(a.reduced==f.reduced_motion and f.reduced_motion==street.reduced,"inherit street motion preference on mount")
 print("Mounted q=",quality," nodes=",street.nodes," -> ",get_node_count()," views=",street.views," -> ",_views())
 check(_views()==street.views+1 and is_instance_valid(a.viewport),"one balloon viewport")
 check(_render().all(func(mode):return mode==SubViewport.UPDATE_DISABLED),"street and reflections paused")
 check(not g.is_processing_input() and not g.is_processing(),"street controls disabled")
 check(a.field.size==root.get_visible_rect().size,"viewport covers current aspect ratio")
 for id in ["start","dawn","dusk","route","exit"]:center(id)
 return true

func _exit(how):
 var old=a
 var view=a.viewport
 check(_pose()==street.pose and f.outdoors.air.snapshot()==street.air,"street and ambient traffic frozen")
 if how=="back":
  g.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
  h.focus_event(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
  await frame()
 elif how=="key":press(KEY_ESCAPE)
 else:tap("exit")
 check(not a,"exit via "+how)
 if a:h.leave()
 old.release()
 await frame()
 await frame()
 print("Return via ",how," nodes=",get_node_count()," views=",_views())
 check(not is_instance_valid(view) and _views()==street.views and get_node_count()==street.nodes,"no leftover camera, viewport or node")
 check(h.available() and _pose()==street.pose and _render()==street.render,"original island, camera and menu")
 check(f.reduced_motion==street.reduced,"session motion changes never overwrite street preference")
 check(g.s==street.state,"entire life including clock, cash, picnic, lesson and camp unchanged")
 check(g.tap_id<0 and g.joystick_id<0 and g.held.is_empty() and g.is_processing_input() and g.is_processing()==street.processing,"no stray touches")
 key(KEY_W,true)
 check(g.held.has("up"),"street movement available")
 key(KEY_W,false)

func _sessions():
 for route in 3:
  if not await _enter([2,0,1][route]):return false
  if route==1:
   g.sim.source="blocked"
   g.sim.saved=false
  if route==2 and g.language.chinese:tap("language")
  if not await fly(route):return false
  if visual:
   check(a.photos.size()==3 and a.photos.all(func(p):return p is ImageTexture and p.get_size()==Vector2(400,300)),"three real postcard textures")
  if route==1:
   check(not g.sim.saved and g.sim.source=="blocked","no write or half settlement when blocked")
   tap("again")
   await frame()
   check(a.phase=="board" and a.found.is_empty() and a.photos.is_empty(),"new journey clears prints")
  await _exit(["touch","back","key"][route])
 var previous=f.reduced_motion
 f.reduced_motion=true
 f.outdoors.set_reduced_motion(true)
 for attempt in 2:
  if not await _enter(1):return false
  tap("motion")
  check(not a.reduced and f.reduced_motion,"local toggle leaves original motion setting on")
  var point=center("start")
  var view=a.viewport
  tap("start")
  # Duplicate releases from the previous screen cannot trigger a new
  # control, nor can repeated confirmation release a grounded basket.
  for i in 4:
   touch(2,point,false)
   press(KEY_SPACE)
  await frame()
  check(a.phase=="tether" and a.viewport==view and _views()==street.views+1,"no double launch or early release")
  check(not a.burn and not a.vent and g.tap_id<0 and g.held.is_empty(),"no stale press leaks to street or valves")
  if attempt==1:
   key(KEY_W,true)
   await wait_until(func():return a.flight.altitude>5.,8)
   key(KEY_W,false)
   tap("next")
   await frame()
   check(a.phase=="free","can leave in midair")
  await _exit("touch")
 f.reduced_motion=previous
 f.outdoors.set_reduced_motion(previous)
 return true

func _mouse(p,down):
 var event=InputEventMouseButton.new()
 event.device=0
 event.button_index=MOUSE_BUTTON_LEFT
 event.position=p
 event.pressed=down
 root.push_input(event,true)

func _click(id):
 var p=center(id)
 _mouse(p,true)
 _mouse(p,false)

func controls():
 _click("close")
 check(a.close,"desktop close-up")
 await frame()
 var p=a.field.get_center()
 var burner=center("burn")
 var y=a.yaw
 var height=a.flight.altitude
 var dx=Vector2(56,0)
 touch(3,p,true)
 touch(5,burner,true)
 drag(3,p+dx,dx)
 for i in 6:h.advance(DT)
 check(a.burn and a.yaw!=y and a.flight.altitude>height,"pan and fire simultaneously")
 await observe("burner")
 touch(3,p+dx,false,true)
 y=a.yaw
 drag(3,p, -dx)
 check(a.yaw==y and a.burn,"canceled observer cannot turn, burner still held")
 touch(5,burner,false,true)
 check(not a.burn and not a.vent,"burner canceled")
 _click("close")
 check(not a.close,"desktop wide view")
 _mouse(p,true)
 var pan=InputEventMouseMotion.new()
 pan.device=0
 pan.position=p-dx
 pan.relative=-dx
 root.push_input(pan,true)
 _mouse(p-dx,false)
 check(a.yaw!=y,"left mouse drag turns camera")
 await frame()
 a.input(h,"down",burner)
 check(a.burn,"single-pointer adapter")
 a.input(h,"cancel",burner)
 check(not a.burn,"single-pointer cancel")
 key(KEY_W,true)
 check(a.burn and g.held.is_empty(),"keyboard reaches balloon only")
 g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 h.focus_event(Node.NOTIFICATION_APPLICATION_PAUSED)
 h.focus_event(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 h.focus_event(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 var before=[a.flight.altitude,a.flight.pos,a.camera.transform]
 key(KEY_S,true)
 for i in 90:h.advance(DT)
 check(a.paused and not a.burn and not a.vent and before==[a.flight.altitude,a.flight.pos,a.camera.transform],"background freeze and input release")
 check(a.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"no rendering while hidden")
 g.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 h.focus_event(Node.NOTIFICATION_APPLICATION_RESUMED)
 key(KEY_W,false)
 key(KEY_S,false)
 check(not a.paused and a.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"resume only after both interruptions")
 var start=a.flight.pos
 key(KEY_RIGHT,true)
 h.advance(DT)
 key(KEY_RIGHT,false)
 check(a.flight.pos==start,"no direct horizontal movement")
 await frame()

func observe(label):
 if not visual:return
 await frame()
 await frame()
 var image=root.get_texture().get_image()
 check(image!=null and image.get_size()==DisplayServer.window_get_size() and image.save_jpg(output+label+".jpg",.94)==OK,"capture "+label)
 shots.append(label)
 if not a:return
 var view=a.viewport
 var draws=view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
 var shadow=view.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
 var primitives=view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
 peak=maxi(peak,draws+shadow)
 print("Render ",label," q=",f.quality," size=",view.size," visible=",draws," shadow=",shadow," primitives=",primitives)
 check(draws>0 and primitives>0,"3D geometry "+label)

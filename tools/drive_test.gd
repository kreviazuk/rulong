extends SceneTree
const Drive=preload("res://scripts/features/drive.gd")
const Street=Drive.Street
var g
var drive
var visual=false
var checks=0
var errors=0
var arrivals=[]
var before={}
var scene_state=[]
func _init():run.call_deferred()

func check(pass_,description):
 checks+=1
 if not pass_:
  errors+=1
  if errors<=12:printerr("FAIL private car: ",description)

func state():
 return [g.room,g.pos,g.hero.node.transform,g.world.visible,g.inside.visible,g.orbit,g.cam.transform]

func arrive(game,place,segments):
 check(game==g and drive.finish.is_null() and drive.street==null,"single-use callback")
 check(root.get_camera_3d()==g.cam and state()==scene_state,"restored before callback")
 check(g.s==before,"owner settles the trip")
 arrivals.append([place,segments])
 g.display("site" if g.room>=0 else "phone")

func launch(origin,destination,model="auto0"):
 scene_state=state()
 before=g.s.duplicate(true)
 drive.start(g,origin,destination,model,arrive)
 check(g.page==Drive.PAGE and drive.parked_at()==origin and drive.segments==0,"start")
 check(root.get_camera_3d()==drive.street.camera and drive.street.passenger==null,"private camera, no passenger")

func key(code,down=true):
 var event=InputEventKey.new()
 event.keycode=code
 event.pressed=down
 g._input(event)

func touch(point,down):
 var e=InputEventScreenTouch.new()
 e.index=2
 e.position=point
 e.pressed=down
 g._input(e)

func frame(name=""):
 if not visual:return
 g.ui.queue_redraw()
 await RenderingServer.frame_post_draw
 for box in g.hitboxes:
  check(Rect2(Vector2.ZERO,g.view).encloses(box[0]),"visible "+box[1])
  check(g.get_hit(box[0].get_center())==box[1],"reachable "+box[1])
 if name!="":root.get_texture().get_image().save_png("res://output/drive_"+name+".png")

func button(op):
 var id=Drive.CMD+op
 if visual:
  await frame()
  for box in g.hitboxes:
   if box[1]==id:return box[0].get_center()
  check(false,"missing button "+id)
  return Vector2.ZERO
 g.hitboxes.clear()
 g.hit(Rect2(40,40,60,60),id)
 return Vector2(70,70)

func tap(op):
 var point=await button(op)
 touch(point,true)
 touch(point,false)

func mesh_node(car):
 if car is MeshInstance3D:return car
 return car.find_children("*","MeshInstance3D",true,false)[0]

func models():
 var parent=Node3D.new()
 g.add_child(parent)
 var original=g.model("auto1",parent)
 var amber=Street.private_car(g,parent,"auto0",Vector3(2,1,3),.85,.61)
 var green=Street.private_car(g,parent,"auto1")
 var taxi=g.model("auto0",parent)
 var body=mesh_node(amber).mesh
 check(amber.position==Vector3(2,1,3) and is_equal_approx(amber.scale.x,.85) and is_equal_approx(amber.rotation.y,.61),"showroom transform")
 check(body.get_aabb().end.y<mesh_node(taxi).mesh.get_aabb().end.y,"no roof light")
 check(body!=mesh_node(green).mesh and mesh_node(green).mesh==mesh_node(original).mesh,"source mesh intact")
 var warm=false
 for c in body.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
  if c.r>.72 and c.g>.22 and c.g<.66 and c.b<.15:warm=true
 check(warm,"amber panels")
 parent.free()

func manual():
 launch(0,14)
 check(drive.cell==Vector2i(5,1),"town coordinates")
 await frame("start")
 await tap("listen")
 key(KEY_UP)
 key(KEY_UP,false)
 check(not drive.moving(),"buildings block driving")
 await tap("east")
 drive.tick(g,.15)
 check(drive.moving() and drive.street.cab.position!=Street.point(drive.cell),"tap starts 3D movement")
 g.activate(Drive.CMD+"park")
 check(arrivals.is_empty(),"cannot park in transit")
 drive.tick(g,2.)
 check(drive.segments==1 and not drive.moving() and drive.parked_at()==-1,"one tap one segment")
 g.activate(Drive.CMD+"park")
 check(arrivals.is_empty(),"cannot park on a junction")
 key(KEY_W)
 key(KEY_W,false)
 key(KEY_LEFT)
 key(KEY_LEFT,false)
 drive.tick(g,2.)
 check(drive.moving() and drive.heading==2,"queue a turn")
 drive.tick(g,2.)
 check(drive.parked_at()==9,"can stop at another shop")
 await frame("park")
 await tap("park")
 g.activate(Drive.CMD+"park")
 check(arrivals==[[9,3]],"park once, manual detour")
 await process_frame
 launch(0,14,"auto2")
 var p=await button("east")
 touch(p,true)
 drive.tick(g,1.)
 drive.tick(g,.11)
 check(drive.moving() and drive.segments==1 and drive.street.speed>9.,"hold to cruise")
 touch(p,false)
 drive.tick(g,2.)
 check(not drive.moving() and drive.segments==2,"touch release brakes")
 await tap("navigate")
 for j in 5:drive.tick(g,.05)
 await frame("navigation")
 check(drive.navigating,"automatic guidance")
 await tap("brake")
 drive.tick(g,2.)
 check(not drive.navigating and not drive.moving() and drive.segments==3,"navigation pause")
 key(KEY_LEFT)
 drive.tick(g,.12)
 key(KEY_ESCAPE)
 check(arrivals.back()==[-1,3],"cancel excludes unfinished segment")
 check(not drive.capture_input(g,InputEventKey.new()),"inactive input bypass")
 await process_frame
 launch(0,14,"auto3")
 key(KEY_RIGHT)
 drive.tick(g,1.)
 check(drive.moving() and drive.segments==1,"key held")
 key(KEY_RIGHT,false)
 drive.tick(g,1.)
 check(not drive.moving() and drive.segments==2,"key released")
 key(KEY_N)
 check(drive.navigating,"resume navigation")
 key(KEY_A)
 key(KEY_A,false)
 check(not drive.navigating,"manual override")
 g.back()
 check(arrivals.back()==[-1,2],"back button")
 await process_frame

func guided():
 g.enter(7)
 for destination in g.Life.KEY.size():
  var start=(destination+7)%g.Life.KEY.size()
  launch(start,destination,"auto"+str(destination%4))
  var count=drive.route.size()-1
  g.activate(Drive.CMD+"navigate")
  for i in 550:
   if not drive.moving():break
   drive.tick(g,1./30.)
  check(drive.parked_at()==destination and not drive.navigating,"destination "+str(destination))
  check(drive.street.cab.position.is_equal_approx(Street.point(drive.goal)),"exact street position")
  if destination==14:await frame("arrived")
  key(KEY_P)
  check(arrivals.back()==[destination,count],"segments "+str(destination))
  await process_frame
 launch(7,7)
 key(KEY_ENTER)
 check(arrivals.back()==[7,0],"zero length trip")
 check(g.room==7 and g.inside.visible and root.get_camera_3d()==g.cam,"indoor start restored")

func free_drive():
 launch(0,0,"auto1")
 check(drive.leisure and drive._guide()[0]=="Choose a direction.","free drive instructions")
 await frame("freedom")
 var p=await button("west")
 touch(p,true)
 drive.tick(g,.94)
 touch(p,false)
 drive.tick(g,1.)
 check(drive.parked_at()==1,"drive freely")
 await tap("navigate")
 check(drive.navigating,"return to start")
 drive.tick(g,1.)
 drive.tick(g,1.)
 check(drive.parked_at()==0 and not drive.navigating,"home")
 await tap("park")
 check(arrivals.back()==[0,4],"round trip")
 await process_frame

func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 visual="--visual" in OS.get_cmdline_user_args()
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.venues.update_clock(g)
 if not g.venues.screens.has("drive"):
  printerr("FAIL private car: missing drive screen")
  quit(1)
  return
 drive=g.venues.screens.drive.run.get_object()
 check(drive in g.venues.inputs and drive in g.venues.tickers,"live input and frame hooks")
 var direction=InputEventKey.new()
 direction.keycode=KEY_UP
 direction.pressed=true
 check(not drive.capture_input(g,direction),"inactive module leaves controls alone")
 g.margin=60.
 models()
 await manual()
 await free_drive()
 await guided()
 print("Drive tests: ",checks," checks, failures=",errors)
 quit(1 if errors else 0)

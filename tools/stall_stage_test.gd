extends SceneTree
const Stage=preload("res://scripts/features/stall_stage.gd")
var stage=Stage.new()
var checks=0
var errors=0
var visual=false
var g
func _init():run.call_deferred()
func check(ok,label):
 checks+=1
 if not ok:
  errors+=1
  printerr("FAIL ",label)
func demo(game):stage.draw(game,52,75,440,334)
func exit_demo(_game):pass
func press(_game,_op):pass
func picture(title):
 if not visual:return
 g.ui.queue_redraw()
 await process_frame
 RenderingServer.force_draw(false)
 var img=stage.viewport.get_texture().get_image()
 check(img.get_size()==Vector2i(Stage.WIDTH,Stage.HEIGHT),"image bounds")
 if not DirAccess.dir_exists_absolute("res://output"):DirAccess.make_dir_absolute("res://output")
 check(img.save_png("res://output/stallstage_"+title+".png")==OK,"capture "+title)
func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 visual="--visual" in OS.get_cmdline_user_args()
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 await process_frame
 var prior=g.s.duplicate(true)
 var eye=root.get_camera_3d()
 var count=g.get_child_count()
 g.venues.add_screen("stallstage-demo",demo,exit_demo,press)
 g.display("screen/stallstage-demo")
 stage.compose(g,1)
 var view=stage.viewport
 check(view.own_world_3d and view.get_camera_3d()!=eye,"independent camera")
 for t in 3:
  var color=["coral","mint","lemon"][t]
  stage.compose(g,t+1,-1,false,color)
  check(stage.tier==t+1 and stage.palette==color,"level "+str(t+1))
  check(stage.customer==null and stage.alex.id==0 and stage.ruby.id==16,"two owners")
  var frame=stage.frame
  await picture(str(t+1))
  var person=[1,11,17][t]
  stage.compose(g,t+1,person,false,color)
  check(stage.visitor==person and stage.customer.id==person,"new client")
  stage.tick(g,.233)
  await picture(str(t+1)+"_customer")
  stage.compose(g,t+1,person,true,color)
  check(stage.viewport==view and stage.frame==frame,"reuse stage")
  check(stage.cheers and stage.glints[0].visible,"celebrate")
  stage.tick(g,.486)
  await picture(str(t+1)+"_sale")
  await process_frame
 for i in range(1,21):
  if i==16:continue
  stage.compose(g,3,i,i%2==1,"coral")
  var actor=stage.customer
  check(actor.id==i and stage.viewport==view,"visitor "+str(i))
  stage.compose(g,3,i,i%2==0,"coral")
  check(actor.node==stage.customer.node and stage.ribbons[0].visible==(i%2==0),"repeat "+str(i))
  for j in 4:stage.tick(g,.078)
  if i in [5,10,19]:await picture("guest"+str(i))
  await process_frame
  check(g.get_child_count()==count+1 and root.get_camera_3d()==eye,"one viewport")
 stage.compose(g,6,16,false,"unknown")
 check(stage.tier==3 and stage.visitor==-1 and stage.palette=="coral","fallback")
 await picture("coral")
 stage.release()
 stage.release()
 stage.tick(g,.1)
 await process_frame
 check(stage.viewport==null and not is_instance_valid(view),"release")
 stage.compose(g,2,9,false,"lemon")
 await picture("reopen")
 check(stage.customer.id==9 and stage.tier==2,"reopen")
 stage.release()
 await process_frame
 check(root.get_camera_3d()==eye and g.get_child_count()==count,"tree restored")
 check(g.s==prior,"save unchanged")
 print("Stall stage: ",checks," checks, failures=",errors)
 quit(mini(errors,1))

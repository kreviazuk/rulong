extends SceneTree
const Stage=preload("res://scripts/features/story_stage.gd")
var checks=0
var errors=0
var stage=Stage.new()
var g
var visual=false
func _init():run.call_deferred()
func check(ok,label):
 checks+=1
 if not ok:
  errors+=1
  printerr("FAIL ",label)
func show(game):stage.draw(game,60,53,340,330)
func dismiss(_g):pass
func consume(_g,_op):pass
func picture(title):
 if not visual:return
 await RenderingServer.frame_post_draw
 await RenderingServer.frame_post_draw
 var image=stage.viewport.get_texture().get_image()
 check(image.get_size()==Vector2i(Stage.WIDTH,Stage.HEIGHT),"viewport dimensions")
 check(image.save_png("res://output/stage_"+title+".png")==OK,"preview "+title)
func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 visual="--visual" in OS.get_cmdline_user_args()
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process_input(false)
 g.set_process(false)
 await process_frame
 var snapshot=g.s.duplicate(true)
 var previous=root.get_camera_3d()
 var count=g.get_child_count()
 g.venues.add_screen("stage-demo",show,dismiss,consume)
 g.display("screen/stage-demo")
 stage.compose(g,"cafe",1)
 var view=stage.viewport
 check(view.own_world_3d,"independent viewport")
 await picture("cafe")
 stage.tick(g,1.48)
 await picture("chat")
 stage.compose(g,"school",16,"prop_teddy",true)
 stage.tick(g,.39)
 await picture("ruby")
 stage.compose(g,"florist",11,"prop_flowers",true)
 stage.tick(g,.83)
 await picture("flowers")
 stage.compose(g,"market",3,"food_milk",true)
 stage.tick(g,.33)
 await picture("milk")
 for i in 20:
  var key=g.Life.KEY[i%15]
  var item=["","prop_cake","food_fish","prop_pencil","prop_umbrella","food_eggs"][i%6]
  stage.compose(g,key,i+1,item,i%3==2)
  check(stage.viewport==view and stage.resident==i+1 and stage.stage_place==key,"reuse "+key)
  check(stage.item_id==item and stage.table.visible==(item!=""),"prop "+item)
  for j in 9:stage.tick(g,.085)
  if visual and i<15:await picture(key+"_local")
  await process_frame
  check(root.get_camera_3d()==previous,"preserve player camera")
  check(g.get_child_count()==count+1,"one viewport")
 stage.compose(g,"bad",-1,"../missing")
 check(stage.resident==1 and stage.stage_place=="cafe" and stage.item_id=="","fallback")
 stage.release()
 stage.release()
 stage.tick(g,.05)
 await process_frame
 check(not is_instance_valid(view) and stage.viewport==null,"release")
 stage.compose(g,"station",15,"prop_camera",true)
 check(stage.viewport!=null and stage.gift!=null,"reopen")
 stage.release()
 await process_frame
 check(g.get_child_count()==count and root.get_camera_3d()==previous,"tree restored")
 check(g.s==snapshot,"game untouched")
 print("Story stage: ",checks," checks, failures=",errors)
 quit(mini(1,errors))

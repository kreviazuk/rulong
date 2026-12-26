extends SceneTree

const Table=preload("res://scripts/features/story_table.gd")
const ROUTE={
 "find":"bakery",
 "clue":["This one has pink frosting and a cherry on top.","Pink frosting and cherry"],
 "items":["prop_cake","food_bread","food_yogurt"]}
var g
var module
var replies=[]
var checks=0
var errors=0
var visual=false
var previous

func _init():run.call_deferred()
func check(ok,message):
 checks+=1
 if not ok:
  errors+=1
  printerr("FAIL ",message)
func finished(game,ok):
 check(game==g and module.viewport==null and module.models.is_empty(),"cleanup before reporting")
 check(previous.is_current(),"town camera preserved")
 replies.append(ok)
 g.display("phone")

func shoot(name):
 if not visual:return
 await create_timer(.68).timeout
 await RenderingServer.frame_post_draw
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://output"))
 var error=root.get_texture().get_image().save_png("res://output/table_"+name+".png")
 check(error==OK,"save "+name)
func hit(op):
 await process_frame
 await process_frame
 var cmd=Table.CMD+op
 for box in g.hitboxes:
  if box[1]==cmd:
   var center=box[0].get_center()
   check(g.get_hit(center)==cmd and Rect2(Vector2.ZERO,g.view).encloses(box[0]),"tap target "+cmd)
   for down in [true,false]:
    var e=InputEventScreenTouch.new()
    e.index=0
    e.position=center
    e.pressed=down
    g._input(e)
   return
 check(false,"missing "+cmd)
 g.activate(cmd)

func spin_one(index):
 var start=module._bounds(index).get_center()
 var angle=module.angles[index]
 var down=InputEventScreenTouch.new()
 down.index=1
 down.position=start
 down.pressed=true
 g._input(down)
 var drag=InputEventScreenDrag.new()
 drag.index=1
 drag.position=start+Vector2(62,3)
 drag.relative=drag.position-start
 g._input(drag)
 down.position=drag.position
 down.pressed=false
 g._input(down)
 check(module.result==-1 and module.angles[index]!=angle and module.holder<0,"drag spins without selecting")

func run():
 var flags=OS.get_cmdline_user_args()
 if "--smoke" not in flags:
  quit(2)
  return
 visual="--visual" in flags and DisplayServer.get_name()!="headless"
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process_input(false)
 g.s.pace=false
 g.display("phone")
 await process_frame
 var v=g.venues
 if not v.screens.has("story_table"):v.install(Table.new())
 module=v.screens.story_table.run.get_object()
 previous=g.get_viewport().get_camera_3d()
 var original=g.s.duplicate(true)
 var copy=ROUTE.duplicate(true)
 module.start(g,copy,finished)
 check(g.page==Table.PAGE and module.options.size()==3,"start")
 check(module.viewport.own_world_3d and module.viewport.find_world_3d()!=g.get_world_3d(),"private scene")
 for i in 3:
  check(ROUTE.items[i] in module.options and module.models[i].get_child_count()==1,"model "+str(i))
 check(copy==ROUTE,"immutable input")
 await shoot("bakery")
 await hit("listen")
 await hit("en")
 check(module.mode=="en","English only")
 await hit("audio")
 check(module.mode=="audio","audio only")
 await shoot("audio")
 await hit("cn")
 check(module.mode=="cn","hints enabled")
 var winner=module.options.find("prop_cake")
 var other=(winner+1)%3
 spin_one(other)
 await hit("spin")
 check(module.spinning>0.,"turntable animates")
 g.activate(Table.CMD+"done")
 check(replies.is_empty(),"no early completion")
 await hit("pick"+str(other))
 check(module.result==other and not module.solved and replies.is_empty(),"miss, retry")
 await hit("word")
 await shoot("retry")
 await hit("pick"+str(winner))
 g.activate(Table.CMD+"pick"+str(other))
 check(module.result==winner and module.solved and replies.is_empty(),"hold success until confirmed")
 await hit("word")
 await shoot("found")
 await hit("done")
 check(replies==[true] and g.page=="phone","confirmed")
 g.activate(Table.CMD+"done")
 check(replies==[true],"idempotent")
 module.start(g,ROUTE,finished)
 g.back()
 check(replies==[true,false],"cancelled")
 var keys=Table.PROPS.keys()
 for name in Table.GOODS:keys.append("food_"+name)
 for index in range(0,keys.size(),3):
  var items=keys.slice(index,index+3)
  while items.size()<3:items.append(keys[items.size()])
  var route={"find":"library","items":items,"clue":["What can you see?","Look around"]}
  module.start(g,route,finished)
  for name in items:
   check(module.label(name).size()==2 and name in module.options,"supported model "+name)
  await process_frame
  g.back()
 if FileAccess.file_exists("res://data/stories.json"):
  var stories=JSON.parse_string(FileAccess.get_file_as_string("res://data/stories.json"))
  for story in stories.values():
   for row in story.routes.values():
    check(module._valid(row),"route "+row.find)
    if visual and row.find=="museum":
     module.start(g,row,finished)
     await shoot("museum")
     g.back()
 check(g.s==original,"counter leaves save untouched")
 print("Story table tests: ",checks," checks, failures=",errors)
 quit(1 if errors else 0)

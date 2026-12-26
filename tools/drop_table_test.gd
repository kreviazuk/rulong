extends SceneTree
const Table=preload("res://scripts/features/drop_table.gd")
const EXAMPLE={"place":"school","who":7,"spot":"between","drop":["Put the bag between the flowers and the books.","Between flowers and books"]}
var g
var stage
var cam
var calls=[]
var hints=0
var checks=0
var errors=0
var visual=false
func _init():run.call_deferred()
func check(ok,msg):
 checks+=1
 if ok:return
 errors+=1
 printerr("FAIL ",msg)
func result(game,ok,clean):
 check(game==g and stage.viewport==null and stage.bag==null and stage.guest==null,"scene released")
 check(g.get_viewport().get_camera_3d()==cam,"camera unchanged")
 calls.append([ok,clean])
 g.display("phone")
func helped(game):
 check(game==g,"hint")
 hints+=1
func frame():
 g._process(.05)
 g.ui.queue_redraw()
 await process_frame
 RenderingServer.force_draw(false)
func shot(name):
 if not visual:return
 for i in 10:g._process(.05)
 await frame()
 await frame()
 check(root.get_texture().get_image().save_png("res://output/drop_"+name+".png")==OK,"image")
func touch(pos,down,cancel=false):
 var e=InputEventScreenTouch.new()
 e.index=1
 e.position=pos
 e.pressed=down
 e.canceled=cancel
 g._input(e)
func tap(op):
 await frame()
 var cmd=Table.CMD+op
 for box in g.hitboxes:
  if box[1]!=cmd:continue
  var p=box[0].get_center()
  check(g.get_hit(p)==cmd and Rect2(Vector2.ZERO,g.view).encloses(box[0]),"hit "+op)
  touch(p,true)
  touch(p,false)
  return
 check(false,"missing "+op)
func drag(a,b,cancel=false):
 touch(a,true)
 var e=InputEventScreenDrag.new()
 e.index=1
 e.position=b
 e.relative=b-a
 g._input(e)
 check(stage.dragging,"drag")
 touch(b,false,cancel)
 check(stage.pointer==-1 and not stage.dragging,"drop")
func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args:
  quit(2)
  return
 visual="--visual" in args and DisplayServer.get_name()!="headless"
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process_input(false)
 g.set_process(false)
 g.s.pace=false
 g.display("phone")
 await frame()
 if not g.venues.screens.has("drop_table"):g.venues.install(Table.new())
 stage=g.venues.screens.drop_table.run.get_object()
 stage.assisted.connect(helped)
 cam=g.get_viewport().get_camera_3d()
 var state=g.s.duplicate(true)
 var row=EXAMPLE.duplicate(true)
 stage.start(g,row,result)
 check(g.page==Table.PAGE and stage.clean and stage.selected=="","initial")
 check(stage.viewport.own_world_3d and stage.viewport.find_world_3d()!=g.get_world_3d(),"isolated")
 check(stage.spots.size()==5 and stage.spots.front.y>stage.spots.between.y and stage.spots.behind.y<stage.spots.between.y,"depth")
 for key in Table.SPOTS:
  check(stage.field.encloses(stage._bounds(key)),"inside field "+key)
  for other in Table.SPOTS:
   if other!=key:check(not stage._bounds(key).intersects(stage._bounds(other)),"distinct "+key+"/"+other)
 await shot("school")
 await tap("submit")
 check(stage.clean and hints==0 and calls.is_empty(),"empty submission")
 await tap("listen")
 await tap("audio")
 check(stage.mode=="audio" and stage.clean,"listen only")
 await tap("en")
 check(stage.mode=="en","English")
 await tap("cn")
 drag(stage.bag_origin,stage.spots.left,true)
 check(stage.selected=="","cancelled drag")
 drag(stage.bag_origin,Vector2.ZERO)
 check(stage.selected=="","drop outside")
 drag(stage.bag_origin,stage.spots.front)
 check(stage.selected=="front","drag to front")
 await shot("front")
 drag(stage.spots.front,stage.spots.behind)
 check(stage.selected=="behind","move again")
 await shot("behind")
 await tap("undo")
 check(stage.selected=="" and stage.clean,"undo")
 await tap("put:right")
 await tap("put:between")
 await shot("between")
 await tap("submit")
 g.activate(Table.CMD+"submit")
 check(calls==[[true,true]] and hints==0,"unassisted once")
 for key in Table.SPOTS:
  row.spot=key
  row.drop=["Put it "+Table.SPOTS[key][0]+".",Table.SPOTS[key][1]]
  row.place="library"
  row.who=10
  stage.start(g,row,result)
  g.activate(Table.CMD+"put:invalid")
  check(stage.selected=="" and stage.clean,"unknown action")
  var wrong="right" if key=="left" else "left"
  await tap("put:"+wrong)
  await tap("submit")
  check(g.page==Table.PAGE and not stage.clean and stage.error==wrong,"retry "+key)
  await tap("repeat")
  await tap("hint")
  check(stage.tip and hints==calls.size(),"only one assist")
  if key=="behind":await shot("hint")
  await tap("put:"+key)
  await tap("submit")
  check(calls.back()==[true,false],"assisted result "+key)
 stage.start(g,EXAMPLE,result)
 await tap("hint")
 check(not stage.clean and hints==6,"hint before selecting")
 g.back()
 check(calls.back()==[false,false] and calls.size()==7,"cancel")
 stage.start(g,EXAMPLE,result)
 g.display("phone")
 await frame()
 check(stage.viewport==null and calls.size()==7,"interrupted")
 check(g.s==state and row.place=="library" and EXAMPLE.place=="school","no progress mutation")
 print("Drop table tests: ",checks," checks, failures=",errors)
 quit(1 if errors else 0)

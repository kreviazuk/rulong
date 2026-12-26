extends SceneTree

const Pack=preload("res://scripts/features/stall_packing.gd")
const REQUEST={"who":1,"line":["I'd like two apples and a banana, please.","2x Apple · 1x Banana"],"basket":{"apple":2,"banana":1}}
const SUPPLIES={"apple":2,"banana":4,"bread":2,"milk":5,"juice":2,"cake":1}
var g
var packing
var previous
var replies=[]
var checks=0
var errors=0
var visual=false
var original_order=REQUEST.duplicate(true)
var original_stock=SUPPLIES.duplicate(true)

func _init():run.call_deferred()
func check(ok,message):
 checks+=1
 if ok:return
 errors+=1
 printerr("FAIL ",message," / ",g.page)
func finished(game,ok,clean):
 check(game==g and packing.viewport==null and packing.products.is_empty(),"released before callback")
 check(previous.is_current(),"game camera unchanged")
 replies.append([ok,clean])
 g.display("phone")

func paint():
 await process_frame
 RenderingServer.force_draw(false)
func shot(name):
 if not visual:return
 await create_timer(.43).timeout
 await paint()
 RenderingServer.force_draw(false)
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://output"))
 check(root.get_texture().get_image().save_png("res://output/stallpack_"+name+".png")==OK,"save "+name)
func touch(pos,down):
 var e=InputEventScreenTouch.new()
 e.index=0
 e.pressed=down
 e.position=pos
 g._input(e)
func tap(op):
 await paint()
 var cmd=Pack.CMD+op
 for box in g.hitboxes:
  if box[1]!=cmd:continue
  var p=box[0].get_center()
  check(g.get_hit(p)==cmd and Rect2(Vector2.ZERO,g.view).encloses(box[0]),"tap "+op)
  touch(p,true)
  touch(p,false)
  return
 check(false,"missing "+op)
 g.activate(cmd)
func drag(from,to):
 await paint()
 touch(from,true)
 var e=InputEventScreenDrag.new()
 e.index=0
 e.position=to
 e.relative=to-from
 g._input(e)
 check(is_instance_valid(packing.drag_node),"3D drag")
 touch(to,false)
 check(packing.pointer==-1 and packing.drag_node==null,"drag released")

func start():
 packing.start(g,original_order,original_stock,finished)
 check(g.page==Pack.PAGE and packing.bag.is_empty() and packing.clean,"fresh order")
func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args:
  quit(2)
  return
 visual="--visual" in args and DisplayServer.get_name()!="headless"
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process_input(false)
 g.s.pace=false
 g.display("phone")
 await paint()
 var v=g.venues
 if not v.screens.has("stall_pack"):v.install(Pack.new())
 packing=v.screens.stall_pack.run.get_object()
 previous=g.get_viewport().get_camera_3d()
 var saved=g.s.duplicate(true)
 start()
 check(packing.viewport.own_world_3d and packing.viewport.find_world_3d()!=g.get_world_3d(),"private scene")
 check(packing.products.size()==6,"all six food models")
 await shot("counter")
 await tap("listen")
 await tap("en")
 check(packing.mode=="en","English")
 await tap("audio")
 check(packing.mode=="audio" and packing.clean,"listen only")
 await shot("listen")
 await tap("cn")
 await tap("add:cake")
 await tap("add:cake")
 check(packing.bag==["cake"] and packing.remaining("cake")==0,"stock limit")
 await tap("remove:0")
 check(packing.remaining("cake")==1,"tap to put back")
 await tap("add:bread")
 await tap("undo")
 check(packing.bag.is_empty() and packing.clean,"undo does not spoil perfect order")
 var apple=packing._product_rect("apple").get_center()
 var basket=packing.basket.get_center()
 await drag(apple,packing._product_rect("milk").get_center())
 check(packing.bag.is_empty(),"drop outside")
 await drag(apple,basket)
 check(packing.bag==["apple"],"drop inside")
 await drag(packing._slot_rect(0).get_center(),apple)
 check(packing.bag.is_empty(),"drag back")
 for id in ["apple","banana","apple"]:await tap("add:"+id)
 await shot("packed")
 check(packing.bag.size()==3 and packing.clean,"packed")
 await tap("submit")
 g.activate(Pack.CMD+"submit")
 check(replies==[[true,true]] and g.page=="phone","exactly one perfect callback")
 start()
 await tap("add:banana")
 await tap("hint")
 check(not packing.clean and packing.cue=="add:apple","help marks assisted")
 await tap("repeat")
 await tap("add:apple")
 await tap("add:apple")
 await tap("submit")
 check(replies.back()==[true,false],"assisted callback")
 start()
 for id in ["juice","banana","apple","apple","milk"]:await tap("add:"+id)
 check(packing.bag==["juice","banana","apple","apple"] and packing.clean,"full basket")
 await tap("submit")
 check(g.page==Pack.PAGE and not packing.clean and packing.cue=="remove:0","retry, excess first")
 await shot("retry")
 await tap("remove:0")
 await tap("submit")
 check(replies.size()==3 and replies.back()==[true,false],"retry accepted")
 start()
 await tap("submit")
 check(g.page==Pack.PAGE and not packing.clean,"empty is not a sale")
 g.back()
 check(replies.back()==[false,false],"cancel")
 var big={"who":16,"line":["Can I get a loaf of bread, some milk, a bottle of juice and a cupcake?","1x Bread · 1x Milk · 1x Orange juice · 1x Cupcake"],"basket":{"bread":1,"milk":1,"juice":1,"cake":1}}
 packing.start(g,big,big.basket,finished)
 g.activate(Pack.CMD+"add:apple")
 check(packing.bag.is_empty(),"unknown stock is zero")
 for id in ["juice","bread","cake","milk"]:await tap("add:"+id)
 await shot("family")
 await tap("submit")
 check(replies.back()==[true,true] and replies.size()==5,"four item order")
 check(g.s==saved and original_stock==SUPPLIES and original_order==REQUEST,"all source data unchanged")
 print("Stall packing tests: ",checks," checks, failures=",errors)
 quit(1 if errors else 0)

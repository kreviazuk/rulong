extends SceneTree
const Room=preload("res://scripts/features/ruby_room.gd")
var g
var room
var visual=false
var cam
var checks=0
var failures=0
var reports=[]
var clues=0
const SAMPLES={
 "bedroom":{"room":"bedroom","item":"socks","ask":["Daddy, I can't find my socks!","Find socks"],"hint":["Look under the bed for two little red toes.","Under the bed"]},
 "classroom":{"room":"classroom","item":"pencil","ask":["I want to draw you, Daddy. Where's my pencil?","Find pencil"],"hint":["Check the top of the table.","On the table"]},
 "lounge":{"room":"lounge","item":"book","ask":["Can you help me find my book?","Find book"],"hint":["Try the sofa.","On the sofa"]}}
func _init():run.call_deferred()
func check(ok,note):
 checks+=1
 if ok:return
 printerr("FAIL ",note)
 failures+=1
func result(host,ok,clean):
 reports.append([ok,clean])
 check(host==g and room.viewport==null and room.stage==null and room.objects.is_empty(),"release before callback")
 check(root.get_camera_3d()==cam,"main camera")
 g.display("phone")
func assist(host):
 check(host==g and room.clean==false,"hint flagged")
 clues+=1
func frame():
 g._process(.05)
 g.ui.queue_redraw()
 await process_frame
 RenderingServer.force_draw(false)
func photo(name):
 if not visual:return
 for k in 8:g._process(.05)
 await frame()
 await frame()
 check(root.get_texture().get_image().save_png("res://output/rubyroom_"+name+".png")==OK,"capture")
func tap(op):
 await frame()
 var cmd=Room.CMD+op
 for box in g.hitboxes:
  if box[1]!=cmd:continue
  check(g.get_hit(box[0].get_center())==cmd and Rect2(Vector2.ZERO,g.view).encloses(box[0]),"target "+cmd)
  for down in [true,false]:
   var e=InputEventScreenTouch.new()
   e.index=1
   e.pressed=down
   e.position=box[0].get_center()
   g._input(e)
  return
 check(false,"missing "+cmd)
func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 visual="--visual" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 g.display("phone")
 await frame()
 if not g.venues.screens.has("ruby_room"):g.venues.install(Room.new())
 room=g.venues.screens.ruby_room.run.get_object()
 room.assisted.connect(assist)
 cam=root.get_camera_3d()
 var before=g.s.duplicate(true)
 for env in SAMPLES:
  var initial=SAMPLES[env].duplicate(true)
  room.start(g,initial,result)
  check(room.selected=="" and room.clean and g.page==Room.PAGE and room.mode=="cn","initial")
  check(room.viewport.own_world_3d and room.viewport.find_world_3d()!=g.get_world_3d(),"separate scene")
  check(room.objects.size()==7 and room.bounds.size()==7,"seven objects")
  await photo(env)
  await tap("submit")
  check(room.clean and room.error=="empty","empty")
  await tap("audio")
  check(room.mode=="audio" and room.clean,"audio")
  await tap("listen")
  await tap("en")
  check(room.mode=="en","English only")
  await tap("cn")
  g.activate(Room.CMD+"pick:missing")
  check(room.selected=="","bad key")
  for item in Room.ITEMS[env]:
   check(room.prop(item)==room.objects[item].node.mesh,"shared mesh "+item)
   check(room.field.encloses(room.bounds[item]) and room.bounds[item].size.x>52 and room.bounds[item].size.y>52,"size "+item)
   for other in room.objects:
    if item!=other:check(not room.bounds[item].has_point(room.bounds[other].get_center()),"distinct "+item+" "+other)
   await tap("pick:"+item)
   check(room.selected==item and room.clean,"free selection "+item)
  await tap("undo")
  check(room.selected=="","undo")
  await tap("pick:"+initial.item)
  if env=="bedroom":await photo("picked")
  await tap("repeat")
  await tap("submit")
  g.activate(Room.CMD+"submit")
  check(reports.back()==[true,true],"clean callback")
  room.start(g,initial,result,"en")
  check(room.mode=="en","initial language")
  var saved=clues
  await tap("pick:"+Room.ITEMS[env][1])
  await tap("submit")
  check(clues==saved+1 and room.error=="wrong" and not room.clean,"incorrect")
  if env=="bedroom":await photo("mistake")
  await tap("cn")
  await tap("hint")
  await tap("repeat")
  await tap("pick:"+initial.item)
  await tap("submit")
  check(clues==saved+1 and reports.back()==[true,false],"single hint")
  check(initial==SAMPLES[env],"immutable")
 room.start(g,SAMPLES.bedroom,result,"audio")
 check(room.mode=="audio","audio start")
 await tap("hint")
 g.back()
 check(clues==4 and reports.size()==7 and reports.back()==[false,false],"cancel")
 room.start(g,SAMPLES.bedroom,result)
 g.display("phone")
 await frame()
 check(room.viewport==null and reports.size()==7,"interrupted")
 check(g.s==before,"unmodified state")
 print("Ruby room tests: ",checks," checks, failures=",failures)
 quit(int(failures>0))


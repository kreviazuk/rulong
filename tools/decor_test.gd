extends SceneTree
const Decor=preload("res://scripts/features/decor.gd")
const Plan=preload("res://scripts/features/decor_layout.gd")
var g
var feature
var n=0
var errors=0
var exits=0
var visual=false

func _init():run.call_deferred()
func check(ok,note):
 n+=1
 if not ok:
  errors+=1
  printerr("FAIL ",note)
func resume(game):
 exits+=1
 game.display("phone")
func command(op):g.activate("screen/decor/"+op)
func tap(op):
 if not visual:
  command(op)
  return
 await RenderingServer.frame_post_draw
 var id=Decor.CMD+op
 for row in g.hitboxes:
  if row[1]!=id:continue
  var p=row[0].get_center()
  check(Rect2(Vector2.ZERO,g.view).encloses(row[0]) and g.get_hit(p)==id,"tap "+op)
  g.handle_press(0,p,true)
  g.handle_press(0,p,false)
  return
 check(false,"absent "+op)
func snap(title):
 if not visual:return
 for i in 3:await RenderingServer.frame_post_draw
 if "--preview" in OS.get_cmdline_user_args():
  var image=root.get_texture().get_image().save_jpg_to_buffer(.88)
  print("IMAGE",title," ",Marshalls.raw_to_base64(image))
func touch(p,down):
 var e=InputEventScreenTouch.new()
 e.position=p
 e.index=0
 e.pressed=down
 g._input(e)
func key(code):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=code
 g._input(e)
func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 visual="--visual" in OS.get_cmdline_user_args()
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process_input(false)
 await process_frame
 if g.venues.screen_for(Decor.PAGE).is_empty():g.venues.install(Decor.new())
 feature=g.venues.screen_for(Decor.PAGE).run.get_object()
 var cam=root.get_camera_3d()
 feature.start(g,resume)
 check(g.page!=Decor.PAGE,"requires housing")
 g.s.rent=3
 feature.start(g,resume)
 check(g.page==Decor.PAGE,"open")
 check(feature.state.owned.size()==6 and feature.state.placed.size()==6,"six starter pieces")
 await snap("home")
 await tap("prev")
 var items=Plan.catalog_page(Plan.page_count()-1)
 if items.size()<Plan.PAGE_SIZE:
  key(KEY_6)
  check(feature.pick=="","empty last-page slot")
 for id in items:
  await tap("select:"+id)
  check(feature.pick==id,"last-page preview "+id)
  await tap("cancel")
 await tap("more")
 check(feature.catalog==0 and feature.studio.atlas.size.y==Plan.page_count()*Plan.ICON_PX,"atlas and wraparound")
 var old=feature.state.placed.duplicate(true)
 key(KEY_1)
 key(KEY_LEFT)
 key(KEY_Q)
 check(feature.cursor==[1,6,1],"keyboard moves and rotates")
 key(KEY_ESCAPE)
 check(feature.pick=="" and feature.state.placed==old,"escape cancels edit")
 command("select:plant")
 feature.set_pos(0,1)
 command("place")
 check(feature.pick=="plant" and feature.state.placed==old,"solid furniture blocks placement")
 command("cancel")
 command("camera")
 check(feature.studio.side==-1,"switch viewing angle")
 var pt=feature.screen_point(Vector3(2.5,.53,6.5))
 touch(pt,true)
 check(feature.pick=="plant","select 3D plant")
 var drag=InputEventScreenDrag.new()
 drag.index=0
 drag.position=feature.screen_point(Vector3(5.5,.53,6.5))
 g._input(drag)
 touch(drag.position,false)
 check(feature.cursor==[5,6,0],"drag across floor")
 await tap("cancel")
 check(feature.state.placed==old,"cancel preserves state")
 command("camera")
 await tap("lesson")
 var xp=g.s.xp
 for i in Plan.LESSONS.size():
  var previous=feature.lesson
  await tap("hint")
  if i==0:await snap("move")
  await tap("place")
  check(previous in feature.state.completed,"lesson "+previous)
 check(g.s.xp==xp+5*Plan.LESSONS.size() and feature.lesson=="","all lessons")
 await tap("lesson")
 await tap("hint")
 await tap("place")
 check(g.s.xp==xp+5*Plan.LESSONS.size(),"no repeated XP")
 if feature.lesson!="":await tap("lesson")
 await tap("plans")
 await tap("theme:ocean")
 await tap("save:A")
 await snap("ocean")
 var saved=feature.state.placed.duplicate(true)
 await tap("shop")
 await tap("more")
 await tap("select:lamp")
 var money=g.s.cash
 await tap("rotate")
 await tap("place")
 check(g.s.cash==money-18 and "lamp" in feature.state.owned,"charge on first placement")
 await tap("select:lamp")
 await tap("store")
 check(not feature.state.placed.has("lamp"),"store")
 g.s.cash=0
 await tap("select:lamp")
 await tap("place")
 check(g.s.cash==0 and "lamp" in feature.state.placed,"reposition free")
 await tap("select:table")
 await tap("place")
 check("table" not in feature.state.owned,"insufficient funds")
 await tap("cancel")
 await tap("plans")
 await tap("theme:plum")
 await tap("load:A")
 check(feature.state.theme=="plum","restore confirmation")
 await tap("load:A")
 check(feature.state.theme=="ocean" and feature.state.placed==saved and "lamp" in feature.state.owned,"restore keeps ownership")
 await tap("exit")
 check(g.page=="phone" and root.get_camera_3d()==cam and exits==1,"return")
 await process_frame
 g.s.extensions=JSON.parse_string(JSON.stringify(g.s.extensions))
 g.s.rent=0
 feature.start(g,resume)
 check(g.page=="phone","expired lease")
 g.s.rent=10
 feature.start(g,resume)
 check(feature.state.placed==saved and feature.state.completed.size()==Plan.LESSONS.size(),"renewed lease")
 g.s.cash=1500
 for id in Plan.FURNITURE:
  command("select:"+id)
  command("place")
  check(id in feature.state.placed,"room for "+id)
 await snap("full")
 g.back()
 check(g.page=="phone" and exits==2,"back")
 await process_frame
 g.s.extensions["decor"]={"placed":{"lamp":[1,3,0],"bed":[1,3,0],"sofa":[0,null,2]},"plans":{"A":{"placed":"bad"}},"owned":["lamp","carpet"],"theme":"old","completed":["left","left"]}
 var clean=Plan.state(g.sim)
 check(clean.placed=={"lamp":[1,3,0]} and clean.theme=="honey" and clean.completed==["left"] and clean.plans=={},"sanitize unknown, corrupt or overlapping furniture")
 check(Plan.matches({"sofa":[6,0,1],"rug":[2,1,0]},"front"),"front follows rotation")
 check(not Plan.matches({"sofa":[6,0,3],"rug":[2,1,0]},"front"),"behind is not in front")
 g.s.extensions.erase("decor")
 g.activate("phone")
 g.activate("app/rent")
 g.activate("screen/services/decorate")
 check(g.page==Decor.PAGE,"phone to actual housing module")
 g.activate("screen/decor/exit")
 check(g.page=="screen/services" and root.get_camera_3d()==cam,"back to housing module")
 await process_frame
 print("Decor: ",n," checks, failures=",errors)
 quit(mini(1,errors))

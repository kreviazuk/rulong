extends SceneTree

const Showroom=preload("res://scripts/features/showroom.gd")
var g
var showroom
var checks=0
var errors=0
var closed=0
var records=[]

func observe(_g,venue,event,details):
 if event.begins_with("car_"):records.append([venue,event,details])

func _init():run.call_deferred()
func check(ok,message):
 checks+=1
 if not ok:
  errors+=1
  printerr("FAIL ",message," / ",g.page)
func finish(game):
 closed+=1
 game.display("site")
func tap(op):
 await process_frame
 await process_frame
 var cmd=Showroom.CMD+op
 for b in g.hitboxes:
  if b[1]!=cmd:continue
  check(g.get_hit(b[0].get_center())==cmd and Rect2(Vector2.ZERO,g.view).encloses(b[0]),"hitbox "+cmd)
  g.activate(cmd)
  return
 check(false,"missing "+cmd)
 g.activate(cmd)
func snap(id):
 if "--showroom-shots" not in OS.get_cmdline_user_args():return
 await create_timer(.22).timeout
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("/tmp/showroom-"+id+".png")
func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process_input(false)
 g.s.pace=false
 var v=g.venues
 v.occurred.connect(observe)
 if not v.screens.has("showroom"):v.install(Showroom.new())
 showroom=v.screens.showroom.run.get_object()
 showroom.start(g,finish)
 check(g.page!=Showroom.PAGE,"only at garage")
 g.enter(7)
 var previous=g.get_viewport().get_camera_3d()
 showroom.start(g,finish)
 var start=g.s.cash
 var favor=g.sim.greet(8)
 var time=g.s.time
 check(g.page==Showroom.PAGE and showroom.camera.is_current(),"camera")
 await snap("mint")
 await tap("choose:auto1")
 await tap("listen")
 check(showroom.price(g,"auto1")==320 and showroom.car!=null,"starter")
 var p=InputEventScreenTouch.new()
 p.position=Vector2(260,220)
 p.pressed=true
 g._input(p)
 var d=InputEventScreenDrag.new()
 d.relative=Vector2(-70,0)
 g._input(d)
 p.pressed=false
 g._input(p)
 check(showroom.display_angle< -1. and showroom.drag==-1,"rotate by drag")
 await tap("rotate:1")
 await tap("buy")
 await tap("cancel")
 g.activate(Showroom.CMD+"confirm")
 check(g.s.cash==start,"cancel and stale confirm")
 await tap("bargain")
 await snap("bargain")
 await tap("preview:0")
 await tap("pick:"+str((showroom.answer+1)%3))
 check(showroom.round_id==0 and g.s.cash==start and g.sim.greet(8)==favor,"retry")
 await tap("pick:"+str(showroom.answer))
 check(showroom.round_id==1,"negotiate")
 await tap("pick:"+str(showroom.answer))
 g.activate(Showroom.CMD+"pick:"+str(showroom.answer))
 g.activate(Showroom.CMD+"bargain")
 check(showroom.stage=="browse" and showroom.price(g,"auto1")==270 and g.sim.greet(8)==favor+2,"single deal")
 check(showroom._line(g)[0].contains("$270") and showroom.deal_accepted,"salesperson confirms the agreed price")
 g.back()
 check(closed==1 and g.page=="site" and previous.is_current(),"restore camera")
 g.s.extensions=JSON.parse_string(JSON.stringify(g.s.extensions))
 showroom.start(g,finish)
 var state=g.sim.extension_state("motors")
 check(showroom.price(g,"auto1")==270,"deal after reload")
 await tap("buy")
 g.s.cash=269
 await tap("confirm")
 check(state.owned.is_empty() and g.s.cash==269,"balance on confirmation")
 g.s.cash=270
 await tap("buy")
 await snap("checkout")
 await tap("confirm")
 g.activate(Showroom.CMD+"confirm")
 check(g.s.cash==0 and state.owned==["auto1"] and state.active=="auto1" and state.parked==7,"pay exactly once")
 check(g.sim.greet(8)==favor+5 and g.s.time==time and "I bought the Mint Coast for $270." in g.s.today,"friend and diary")
 await tap("cancel")
 await tap("choose:auto0")
 await snap("gold")
 await tap("buy")
 check(showroom.stage=="browse" and g.s.cash==0,"insufficient cash")
 g.s.cash=2500
 for key in ["auto0","auto2","auto3"]:
  await tap("choose:"+key)
  check(showroom.model==key and showroom.car!=null,"preview "+key)
  await tap("buy")
  g.activate(Showroom.CMD+"choose:auto1")
  check(showroom.model==key,"cannot change offer at checkout")
  await tap("confirm")
  await tap("cancel")
 check(g.s.cash==520 and state.owned.size()==4,"collect all")
 state.parked=2
 await tap("choose:auto1")
 await tap("pickup")
 await tap("cancel")
 check(state.active=="auto3" and state.parked==2,"cancel pickup")
 await tap("pickup")
 await tap("switch")
 check(state.active=="auto1" and state.parked==7 and g.s.cash==520,"free switch from other venue")
 g.activate(Showroom.CMD+"buy")
 g.activate(Showroom.CMD+"confirm")
 check(g.s.cash==520,"cannot rebuy")
 check(records.size()==6,"one notification per transaction")
 check(records[0]==["garage","car_negotiated",{"model":"auto1","price":270,"saving":50}],"deal notice")
 check(records[1]==["garage","car_purchased",{"model":"auto1","price":270}],"purchase notice")
 check(records.back()==["garage","car_selected",{"model":"auto1"}],"pickup notice")
 await tap("done")
 check(closed==2 and previous.is_current() and showroom.scene==null and g.page=="site","close callback")
 await process_frame
 print("Showroom tests: ",checks," checks, failures=",errors)
 quit(1 if errors else 0)

extends SceneTree
# -s tools/bay34/foodtruck/play.gd -- --smoke --coast [--auto] [--zh] [--low] [--voice]
# Manual and automated visits both enter through the real menus.
const Host=preload("res://tools/bay34/foodtruck/host.gd")
const C="screen/festival/"
const SHOTS="res://docs/screenshots/bay34/foodtruck/"
var args=OS.get_cmdline_user_args()
var g
var f
var market
var h
var a
var checks=0
var failures=0
var photos=0
var visual=false
var expanded=false
var returning=false
var output=""
var original
var pose
var baseline
var old_night
var old_clock
var start_cash
var faults=Errors.new()

class Errors extends Logger:
 var count=0
 func _log_error(fn:String,_file:String,_line:int,_code:String,_reason:String,_notify:bool,kind:int,_trace:Array[ScriptBacktrace])->void:
  if kind in [ERROR_TYPE_SCRIPT,ERROR_TYPE_SHADER] or (kind==ERROR_TYPE_ERROR and fn!="get_system_ca_certificates"):
   count+=1

func _init():run.call_deferred()

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL foodtruck ",label)
 return ok

func counts():
 return [get_node_count(),g.find_children("*","SubViewport",true,false).size()]

func street_pose():
 return [f.point,f.heading,f.stage.orbit,f.stage.elevation,f.stage.zoom,g.room,g.pos]

func state():
 return JSON.parse_string(JSON.stringify(g.s))

func frame():
 # Ignore window competition during scripted visits. The focus test sends
 # explicit lifecycle notifications with the same forwarding as manual play.
 if not returning and not h.manual and not h.active and market.id=="night" and market.paused:market.paused=false
 g.ui.queue_redraw()
 await process_frame
 RenderingServer.force_draw(false)

func advance(seconds):
 for i in ceili(seconds*20.):h._process(.05)

func snap(label):
 if not visual:return
 for i in 2:await frame()
 var img=root.get_texture().get_image()
 if not check(img!=null and img.get_size()==DisplayServer.window_get_size(),"native size "+label):return
 if check(img.save_jpg(output+label+".jpg",.95)==OK,"screenshot "+label):photos+=1
 var view=a.stage.viewport
 var draws=view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
 var tris=view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
 var total=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
 print("TRUCK ",label," q=",a.quality," size=",view.size," draws=",draws," primitives=",tris," total=",total," nodes/views=",counts())
 if a.overlay=="":check(draws>0 and tris>0,"rendered world "+label)
 else:check(view.render_target_update_mode==SubViewport.UPDATE_DISABLED,"modal keeps the last rendered frame")

func touch(p,kind,index=4):
 var e
 if kind=="move":e=InputEventScreenDrag.new()
 else:
  e=InputEventScreenTouch.new()
  e.pressed=kind=="down"
  e.canceled=kind=="cancel"
 e.index=index
 e.position=p
 g._input(e)

func tap(p,mouse=false):
 if mouse:
  for down in [true,false]:
   var e=InputEventMouseButton.new()
   e.device=0
   e.position=p
   e.button_index=MOUSE_BUTTON_LEFT
   e.pressed=down
   g._input(e)
 else:
  touch(p,"down")
  touch(p,"up")

func navigate(id):
 await frame()
 for entry in g.hitboxes:
  if entry[1]!=id:continue
  var p=entry[0].get_center()
  if not check(g.get_hit(p)==id and Rect2(Vector2.ZERO,g.view).has_point(p),"reachable "+id):return false
  tap(p)
  return true
 return check(false,"missing route "+id+" on "+g.page)

func target(id):
 if not check(a.hot.has(id),"missing "+id+" in "+a.phase+" "+str(a.hot.keys())):return null
 var box=a.hot[id]
 if not check(box.has_area() and a.field.grow(.5).encloses(box),"control fits "+id):return null
 return box.get_center()-a.field.position

func press(id,mouse=false):
 await frame()
 var p=target(id)
 if p==null:return false
 tap(p,mouse)
 return true

func drag(id,goal):
 await frame()
 var p=target(id)
 var q=target(goal)
 if p==null or q==null:return false
 touch(p,"down")
 touch(p.lerp(q,.45),"move")
 touch(q,"move")
 touch(q,"up")
 return true

func boot():
 var scratch=FileAccess.create_temp(FileAccess.WRITE,"bay34-truck","tmp")
 if not check(scratch!=null,"reserve isolated save"):return false
 var slot=scratch.get_path_absolute()+".json"
 for suffix in ["",".bak",".writing"]:
  if not check(not FileAccess.file_exists(slot+suffix),"fresh file "+suffix):return false
 g=load("res://main.tscn").instantiate()
 g.set_meta("workshop_preview",true)
 g.sim=g.Life.new(true,slot,true)
 if not check(g.sim.choose_start("solo") and g.sim.saved,"new solo life"):return false
 var s=g.sim.s
 s.pace=false
 s.meals=7
 s.bad=["0-0"]
 s.extensions.festival={"night":{"best":320,"rounds":2,"data":{"prizes":9}}}
 g.Life.StallLedger.new().create(g.sim)
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 h=Host.new()
 h.install(g,false,scratch)
 f=g.venues.coast
 market=g.venues.festival
 if "--zh" in args:g.toggle_language()
 if "--low" in args:f.quality=0
 if expanded:f.quality=2
 g._process(.04)
 await frame()
 if not check(g.testing and g.slots==null and g.language.path=="" and g.sim.valid(state()),"isolated valid life and language"):return false
 pose=street_pose()
 for id in [f.CMD+"menu",f.CMD+"festival",C+"play:night"]:
  if not await navigate(id):return false
 await frame()
 if not check(h.eligible() and market.stage.game.medals==9 and market.stage.game.points==0,"previous Night Market prizes"):return false
 g.sim.save()
 if not check(g.sim.saved and g.sim.source=="primary","persist fixture"):return false
 original=state()
 baseline=counts()
 old_night=market.stage.game
 old_clock=market.stage.time
 print("TRUCK Night Market nodes/views=",baseline," logical=",g.view)
 return await enter()

func enter():
 if not await navigate(C+Host.ACTION):return false
 a=h.active
 await frame()
 if not check(a!=null and a.phase=="setup" and market.paused and market.finger==-1,"enter and pause original market"):return false
 if not check(a.quality==f.quality and is_instance_valid(a.stage.viewport) and a.stage.viewport.own_world_3d,"isolated 3D viewport"):return false
 start_cash=g.s.cash
 return check(counts()[1]==baseline[1]+1 and f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"only truck active")

func leave(key="back"):
 var view=weakref(a.stage.viewport)
 if not await press(key):return false
 if not check(h.active==null and not market.paused,"return to market"):return false
 await frame()
 await frame()
 var after=counts()
 print("TRUCK release nodes/views=",after)
 check(view.get_ref()==null and after==baseline,"release scene and viewport")
 check(h.eligible() and market.stage.game==old_night and market.stage.time==old_clock and old_night.points==0 and old_night.medals==9,"same market, timer and prizes")
 check(g.tap_id==-1 and market.finger==-1 and street_pose()==pose,"released pointers and unchanged street camera")
 var expected=original.duplicate(true)
 for amount in h.deposits.values():expected.cash+=amount
 return check(state()==expected and g.sim.valid(state()),"only confirmed net changes life")

func bag(slot):
 var order=a.shop.orders[slot]
 for item in ["onion","cheese"]:
  if order[item]!=order["add_"+item] and not await press(item+":"+str(slot)):return false
 if not await press("pack:%d:%d"%[slot,int(order.bag)]):return false
 return check(order.step=="packed","matching toppings and packaging "+str(slot))

func hand_over(slot):
 var order=a.shop.orders[slot]
 var id="serve:%d:%d"%[slot,order.tender-order.price]
 if not await drag(id,"guest:"+str(slot)):return false
 var tray=a.stage.crowd.crowd[order.id-1].tray
 var expected=a.stage.room.meal(order.dish,order.qty,order.onion,order.cheese,"served",order.bag)
 check(tray.visible and tray.mesh==expected,"matching handoff mesh "+str(order.id))
 return check(a.shop.orders[slot].is_empty(),"served "+str(order.id))

func rush():
 if not await press("rush",true) or not await press("prepare"):return false
 if not check(a.phase=="prep" and a.rush,"rush menu"):return false
 # One unit of each item forces a real shortage on the double order.
 for i in 2:
  if not await press("less"):return false
 advance(1.2)
 await snap("prep")
 if not await press("open"):return false
 advance(.6)
 var shop=a.shop
 if not check(a.phase=="open" and shop.orders.all(func(o):return not o.is_empty()),"two live orders"):return false
 var left=shop.orders[0]
 var right=shop.orders[1]
 if not check(left.onion and not right.cheese and right.qty==2,"initial spoken requests"):return false
 if not await press("cook:1"):return false
 check(a.error=="stock" and right.step=="empty" and shop.stock[right.dish]==1,"short plate blocked without debit")
 if not await press("restock:1"):return false
 if not await drag("cook:0","grill:0") or not await drag("cook:1","grill:1"):return false
 advance(2.25)
 if not check(left.step=="front" and right.step=="front" and left.heat>2. and right.heat>2.,"parallel cooking"):return false
 if not await press("flip:1"):return false
 advance(1.4)
 check(left.changed and not left.onion and not right.changed,"first correction removes onions")
 await snap("rush")
 advance(1.85)
 check(right.changed and right.cheese and right.step=="ready","second correction adds cheese")
 if not await press("read:0"):return false
 var elapsed=left.wait
 advance(.8)
 check(a.overlay=="read:0" and left.wait==elapsed,"replay pauses both burners")
 await snap("request")
 var frozen=shop.orders.duplicate(true)
 if not await press("listen"):return false
 advance(.6)
 check(h.last_line=="One burger to go, please. Onions, but no cheese. Actually, no onions!" and a.voice_status=="silent","silent English replay includes correction")
 check(a.overlay=="read:0" and shop.orders==frozen,"replay freezes both tickets and grills")
 if not await press("back") or not await bag(1):return false
 advance(2.15)
 if not check(left.step=="burnt" and right.step=="packed","burn and safe wrapped order"):return false
 await snap("burnt")
 if not await press("discard:0"):return false
 if not check(left.step=="empty" and shop.stock[left.dish]==0,"discard uses no new portion"):return false
 if not await press("restock:0") or not await press("cook:0"):return false
 advance(2.2)
 if not await press("flip:0"):return false
 advance(2.2)
 if not await bag(0) or not await press("stop"):return false
 if not check(a.phase=="closing" and not shop.done(),"close intake with two tickets"):return false
 if not await press("serve:1:0"):return false
 check(a.error=="change" and right.step=="packed" and shop.served==0,"wrong change refused")
 if not await hand_over(1):return false
 advance(.85)
 await snap("pickup")
 if not await hand_over(0):return false
 advance(3.)
 if not check(shop.done() and shop.served==2 and shop.refunded==0 and a.phase=="review","both completed and no replacements"):return false
 await snap("review")
 return await settle()

func reconcile():
 var shop=a.shop
 var cost=0
 var sales=0
 var charged={}
 for row in shop.ledger:
  match row.kind:
   "prep","restock":
    check(row.amount==-shop.COST[row.dish]*row.qty,"line cost "+str(row))
    cost-=row.amount
   "cash":
    check(not charged.has(row.id) and row.amount>0,"single tender "+str(row))
    charged[row.id]=row.amount
    sales+=row.amount
   "change","refund","timeout":
    if not check(charged.has(row.id),"receipt before return "+str(row)):return false
    check(row.amount<=0 and (row.kind=="change" or row.amount==-charged[row.id]),"returned amount "+str(row))
    charged.erase(row.id)
    sales+=row.amount
   _:return check(false,"unknown line "+str(row))
 print("TRUCK ledger=",JSON.stringify(shop.ledger)," income=",sales," cost=",cost," net=",sales-cost)
 return check(charged.is_empty() and shop.audit() and sales==shop.income and cost==shop.cost and sales-cost==shop.net,"independent net")

func settle():
 if not reconcile() or not check(start_cash==g.s.cash,"no early payment"):return false
 var prior=h.calls
 await frame()
 var p=target("settle")
 if p==null:return false
 tap(p)
 tap(p)
 await frame()
 advance(.15)
 await frame()
 tap(p)
 if not check(a.phase=="paid" and h.calls==prior+1 and g.s.cash==start_cash+a.shop.net,"double tap pays once"):return false
 advance(.4)
 await frame()
 check(a.hot.has("again"),"new shift available after double-tap guard")
 var disk=g.Life.new(true,h.slot,true)
 return check(disk.source=="primary" and JSON.parse_string(JSON.stringify(disk.s))==state(),"reload confirmed payment")

func suite():
 if not await rush() or not await leave() or not await enter():return false
 return await leave()

func finish():
 returning=true
 for op in ["pause","lobby","back"]:
  if not await navigate(C+op):return false
 await frame()
 return check(g.page==f.PAGE and f.mode=="walk" and street_pose()==pose and f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"original street controls, lens and position restored")

func run():
 if "--smoke" not in args or "--coast" not in args:
  printerr("Food Truck requires -- --smoke --coast")
  quit(2)
  return
 OS.add_logger(faults)
 seed(3425)
 visual=expanded and "--visual" in args
 if visual:
  var size=DisplayServer.window_get_size()
  output=SHOTS+"%dx%d/"%[size.x,size.y]
  if DisplayServer.get_name()=="headless" or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))!=OK:
   quit(2)
   return
 if check(await boot(),"isolated launch"):
  if not expanded and "--auto" not in args and failures==0 and faults.count==0:
   h.manual=true
   h.set_process(true)
   g.set_process_input(true)
   OS.remove_logger(faults)
   print("Food Truck ready. Back returns to Night Market. Use Food Truck to re-enter.")
   return
  if check(await suite(),"complete visit"):check(await finish(),"return through original menu")
 if is_instance_valid(g):
  if h and h.active:h.close_foodtruck()
  if market and market.sim:market.release(g)
  if f:f.close(g)
  g.queue_free()
 for i in 3:await process_frame
 check(faults.count==0,"no engine, script or shader errors")
 OS.remove_logger(faults)
 print("Food Truck ","test" if expanded else "auto",": ",checks," checks, captures=",photos,", failures=",failures)
 quit(mini(1,failures))

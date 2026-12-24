extends SceneTree
const L=preload("res://scripts/features/stall_ledger.gd")
const C="screen/stall/"
const P="screen/stall_pack/"
var g
var f
var l
var checks=0
var taps=0
var errors=0
var visual=false
var events=[]
func _init():run.call_deferred()
func check(ok,note):
 checks+=1
 if ok:return
 errors+=1
 printerr("FAIL ",note,"  ",g.page,"  ",f.mode)
 if errors>=9:quit(1)
func update_ui():
 g._process(.05)
 g.ui.queue_redraw()
 await process_frame
 await process_frame
 RenderingServer.force_draw(false)
func tap(id):
 if not visual:
  g.activate(id)
  return
 await update_ui()
 g.time+=.30
 for box in g.hitboxes:
  if box[1]!=id:continue
  var p=box[0].get_center()
  check(g.get_hit(p)==id and Rect2(Vector2.ZERO,g.view).encloses(box[0]),"touch "+id)
  for down in [true,false]:
   var e=InputEventScreenTouch.new()
   e.index=1
   e.position=p
   e.pressed=down
   g._input(e)
  taps+=1
  return
 check(false,"missing "+id)
func rapid_repeat(expected):
 if not visual:return
 var pos=g.pressed_at
 await update_ui()
 check(g.get_hit(pos)==C+expected,"repeat target "+expected)
 for down in [true,false]:
  var e=InputEventScreenTouch.new()
  e.index=1
  e.position=pos
  e.pressed=down
  g._input(e)
 taps+=1
func snap(key):
 if not visual:return
 for i in 4:await update_ui()
 check(root.get_texture().get_image().save_png("res://output/v06_"+key+".png")==OK,"screenshot "+key)
func walk():
 for i in 1150:
  if g.room==14:break
  g._process(.066)
 check(g.room==14 and g.page==f.PAGE and f.mode=="hub","arrive at station")
 await process_frame

func reload_data():
 var path="user://qa-shop-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(path+suffix):
   quit(2)
   return
 var before=g.s.extensions.stall
 g.sim.path=path
 g.sim.local=true
 g.sim.save()
 g.sim.local=false
 var read_back=g.Life.new(true,path)
 read_back.local=false
 check(not read_back.fallback and read_back.valid(read_back.s),"save valid")
 check(read_back.s.extensions.get("stall")==JSON.parse_string(JSON.stringify(before)),"stall round trip")
 g.sim=read_back
 g.s=read_back.s
 DirAccess.open("user://").remove(path)
func record(_game,place,name,details):
 if name.begins_with("stall_"):events.append([name,place,details])
func current():return l.read(g.sim)

func first_visit():
 await snap("town")
 await tap("phone")
 await snap("phone")
 await tap("app/stall")
 await snap("invite")
 await tap("back")
 check(g.page=="phone" and not g.s.extensions.has("stall"),"browsing has no cost")
 await tap("back")
 await tap("quick:stall")
 await tap(C+"go")
 await walk()
 await tap(C+"go")
 check(current().free.size()==6 and g.s.cash==500,"free starter stock")
 await snap("hub")
 await tap(C+"go")
 await tap("back")
 check(f.mode=="hub" and f.packing.viewport==null and current().pending.phase=="pack","cancel packing")
 reload_data()
 await tap(C+"go")
func serve(i,miss=false,practice=false):
 if f.mode!="pack":
  check(false,"packing reached")
  return
 var row=f.order()
 var id=f.order_id
 var before=current().stock.duplicate()
 var cash=g.s.cash
 var xp=g.s.xp
 var time=g.s.time
 var energy=g.s.energy
 var n=current().sold
 if i==0:
  check(id=="mia_break","first order")
  await snap("pack")
  await tap(P+"add:milk")
  await tap(P+"undo")
 if miss:
  await tap(P+"submit")
  check(not f.packing.clean and not f.ticket(g).clean,"wrong basket remembered")
  await tap("back")
  reload_data()
  await tap(C+"go")
  check(f.mode=="pack" and not f.ticket(g).clean,"resume after incorrect submission")
 for key in row.basket:
  for j in int(row.basket[key]):await tap(P+"add:"+key)
 if i==2 or i==10:
  if visual:
   for frame in 8:g._process(.05)
  await snap("basket" if i==2 else "advanced")
 await tap(P+"submit")
 check(f.mode=="reply" and f.packing.viewport==null,"packing finished")
 if i==0:
  await snap("reply")
  await tap("back")
  reload_data()
  await tap(C+"go")
  check(f.mode=="reply","resume reply")
  await tap(C+"audio")
  await tap(C+"cn")
 if f.hidden:
  await tap(C+"show")
  await rapid_repeat("pick2")
  check(f.selected==-1,"double tap after reveal")
 if miss:
  await tap(C+"pick"+str(f.choices.find(2)))
  check(f.selected==2 and not f.ticket(g).clean,"incorrect reply")
 await tap(C+"pick"+str(f.choices.find(1)))
 check(f.selected==1,"correct reply")
 await tap(C+"pay")
 if i==0:
  await rapid_repeat("settle")
  check(f.error=="" and f.ticket(g).clean,"double tap after payment")
 if i==0:
  await tap("back")
  reload_data()
  await tap(C+"go")
  check(f.mode=="cash","resume at cash register")
  await snap("cash")
 if miss:
  await tap(C+"settle")
  check(g.s.cash==cash and f.mode=="cash","rejected payment")
  await tap(C+"help")
 if i==0:
  await tap(C+"add1")
  await tap(C+"undo")
 var amount=f.due()
 var delta=f.paid()-amount
 for value in [10,5,1]:
  for j in int(delta/value):await tap(C+"add"+str(value))
  delta=delta%value
 check(g.s.cash==cash and g.s.xp==xp and g.s.time==time,"no advance payment")
 await tap(C+"settle")
 g.activate(C+"settle")
 check(f.mode=="done","receipt")
 if practice:
  check(g.s.cash==cash and g.s.xp==xp and g.s.energy==energy and g.s.time==time and n==current().sold,"practice cost")
  check(current().stock==before,"practice stock")
  return
 check(current().sold==n+1 and g.s.xp==xp+5 and g.s.time==time+L.MINUTES and g.s.energy==energy-L.ENERGY,"settle once")
 check(g.s.cash==cash+amount+(0 if miss else 2),"cash and tip")
 for item in L.GOODS:check(current().stock[item]==before[item]-row.basket.get(item,0),"stock "+item)
 if i==0:await snap("receipt")
 if i==3:await snap("second")
 if i==10:await snap("third")

func upgrade():
 var old=l.level(g.sim)
 var price=L.LEVELS[old][2]
 var cash=g.s.cash
 await tap(C+"style")
 await tap(C+"color:mint" if old==1 else C+"color:lemon")
 await tap(C+"preview")
 if old==1:await snap("preview")
 check(g.s.cash==cash and old==l.level(g.sim),"free preview")
 await tap(C+"cancel")
 check(f.theme==("mint" if old==1 else "lemon") and f.preview_level==old,"keep unsaved colour")
 await tap(C+"preview")
 await tap(C+"upgrade")
 g.activate(C+"upgrade")
 check(g.s.cash==cash-price and old+1==l.level(g.sim),"one upgrade charge")
 if old==1:
  await tap(C+"style")
  await tap(C+"color:mint")
  await snap("style")
  await tap(C+"save")
 else:await snap("kiosk")

func restock(first):
 var cost=l.total(l.shortage(g.sim,true),true)
 if cost==0:return
 var money=g.s.cash
 await tap(C+"supply")
 if first:
  await tap(C+"plus:apple")
  await tap(C+"minus:apple")
  await tap(C+"single")
 await tap(C+"fill")
 if first:await snap("supply")
 await tap(C+"quote")
 if first:
  await snap("quote")
  await tap(C+"cancel")
  check(g.s.cash==money,"quote cancelled")
  await tap(C+"quote")
 await tap(C+"confirm")
 g.activate(C+"confirm")
 check(g.s.cash==money-cost and f.forecast.is_empty(),"fulfilled entire day")

func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 visual="--visual" in OS.get_cmdline_user_args()
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 # This route exercises the full HUD shortcuts.
 g.s.compact=false
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 g._process(.016)
 f=g.venues.apps.stall.run.get_object()
 l=f.ledger
 g.venues.occurred.connect(record)
 await first_visit()
 for i in 3:
  g.s.recall=i==2
  if i>0:await tap(C+"next")
  await serve(i,i==1)
 g.s.recall=false
 check(current().stars==5 and l.left(g.sim)==0 and g.s.cash==534,"first three orders")
 await tap(C+"report")
 await snap("report")
 await tap("back")
 await tap(C+"review")
 await snap("review")
 check(f.review_ids==["ben_toast"],"missed order")
 await tap(C+"play:ben_toast")
 await serve(-1,false,true)
 await tap(C+"home")
 check(f.review_ids.is_empty(),"successful review")
 await tap("back")
 await tap(C+"supply")
 await tap(C+"single")
 check(f.tomorrow and f.cart==l.shortage(g.sim,false,true),"forecast tomorrow's first basket")
 await tap(C+"fill")
 check(f.cart=={"apple":2},"use remaining banana and milk tomorrow")
 await tap("back")
 await upgrade()
 reload_data()
 check(current().theme=="mint" and l.left(g.sim)==1,"new order unlocked today")
 await restock(true)
 await tap(C+"go")
 await serve(3)
 await tap(C+"home")
 var count=l.orders.size() if "--all" in OS.get_cmdline_user_args() else 11
 for i in range(4,count):
  if l.left(g.sim)==0:
   await tap("back")
   check(g.sim.sleep_at(3),"new day")
   g.activate("ext/station/stall")
   await restock(false)
  if current().stars>=18 and l.level(g.sim)==2:await upgrade()
  await restock(false)
  await tap(C+"go")
  if i==10:check(l.level(g.sim)==3 and f.order().tier==3,"first kiosk customer")
  await serve(i)
  await tap(C+"home")
 check(current().sold==count and current().record.size()==count and g.s.cart.is_empty() and g.s.food.is_empty(),"distinct orders and independent supply")
 await tap(C+"report")
 await tap(C+"older")
 check(f.day_index==1,"prior ledger")
 await tap("back")
 await tap("back")
 check(g.page=="site" and f.stage.viewport==null and root.get_camera_3d()==g.cam,"camera restored")
 g.enter(2)
 g.activate("ext/market/stall")
 check(f.mode=="supply","wholesale counter")
 g.back()
 g.back()
 check(g.page=="site" and g.room==2,"market return")
 reload_data()
 check(events.filter(func(e):return e[0]=="stall_sale").size()==count,"one event per sale")
 check(events.filter(func(e):return e[0]=="stall_reviewed").size()==1,"one rehearsal")
 check(events.filter(func(e):return e[0]=="stall_upgraded").size()==2,"two expansions")
 print("Stall tests: ",checks," checks, ",taps," taps, failures=",errors)
 quit(mini(1,errors))

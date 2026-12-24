extends SceneTree
const D="screen/delivery/"
const P="screen/stall_pack/"
const T="screen/drop_table/"
const S="screen/stall/"
const M="screen/messages/"
var g
var shop
var f
var b
var errors=0
var checks=0
var taps=0
var visual=false
var events=[]
var slot=""
var count=3
var low_tap=false
func _init():run.call_deferred()
func check(ok,note):
 checks+=1
 if ok:return
 printerr("FAIL ",note," ",g.room," / ",g.page," / ",f.mode," ",f.id)
 errors+=1
 if errors>=6:quit(1)
func record(_game,place,name,data):
 if name.begins_with("delivery_"):events.append([name,place,data.duplicate(true)])
func draw_frame():
 g._process(.05)
 g.ui.queue_redraw()
 await process_frame
 await process_frame
 RenderingServer.force_draw(false)
func tap(cmd):
 if not visual:
  g.activate(cmd)
  return
 await draw_frame()
 g.time+=.32
 for box in g.hitboxes:
  if box[1]!=cmd:continue
  var p=box[0].get_center()
  if low_tap and cmd==D+"go":p=box[0].end-Vector2(30,9)
  check(g.get_hit(p)==cmd and Rect2(Vector2.ZERO,g.view).encloses(box[0]),"touch "+cmd)
  for press in [true,false]:
   var e=InputEventScreenTouch.new()
   e.index=1
   e.position=p
   e.pressed=press
   g._input(e)
  taps+=1
  return
 check(false,"button missing "+cmd)
func check_repeat():
 if not visual:return
 var last=g.pressed_at
 await draw_frame()
 check(g.get_hit(last)==P+"submit","packing overlaps previous button on phone")
 for down in [true,false]:
  var e=InputEventScreenTouch.new()
  e.index=1
  e.position=last
  e.pressed=down
  g._input(e)
 taps+=1
 check(f.packing.clean and b.pending(g.sim).clean,"prevent accidental empty basket")
func snap(key):
 if not visual:return
 for step in 9:g._process(.05)
 for step in 4:await draw_frame()
 check(root.get_texture().get_image().save_png("res://output/v07_"+key+".png")==OK,"capture "+key)
func walk(dest):
 for n in 1800:
  if g.room==dest:break
  g._process(.066)
 check(g.room==dest,"reach "+str(dest))
 await process_frame
func reload_data():
 var before=JSON.parse_string(JSON.stringify(g.s.extensions))
 g.sim.local=false
 var after=g.Life.new(true,slot)
 check(not after.fallback and after.valid(after.s),"valid save")
 check(after.s.extensions.get("deliveries")==before.deliveries,"delivery autosaved")
 check(after.s.extensions.stall==before.stall,"inventory autosaved")
 g.sim=after
 g.s=after.s
func start():
 check(not b.unlocked(g.sim) and b.next(g.sim)=="" and not g.s.extensions.has("deliveries"),"no orders before opening")
 await tap("quick:stall")
 await tap(S+"go")
 await walk(14)
 await tap(S+"go")
 check(b.unlocked(g.sim) and f.unread(g)==1 and not g.s.extensions.has("deliveries"),"passive banner")
 await snap("shop")
 await tap(S+"delivery")
 check(f.id=="school_snack" and f.mode=="board" and f.unread(g)==0,"school first")
 await snap("board")
 await tap(D+"audio")
 await tap(D+"cn")
 await tap("back")
 check(g.page==shop.PAGE and shop.mode=="hub" and f.stage.viewport==null,"return to counter")
 await tap("back")
 check(g.page=="site","station")
 g.back()
 await tap("quick:messages")
 await snap("messages")
 await tap(M+"orders")
 check(f.id=="school_snack" and f.origin==f.INBOX,"from messages")
 await tap("back")
 check(g.page==f.INBOX,"back to messages")
 await tap(M+"orders")
 check(g.s.cash==500 and not b.active(g.sim),"free preview")
func pack(i):
 var key=f.id
 var cash=g.s.cash
 var plan=f.plan.duplicate(true)
 var stock=JSON.parse_string(JSON.stringify(shop.ledger.read(g.sim).stock))
 if i==0:await tap(D+"audio")
 low_tap=i==0
 await tap(D+"go")
 low_tap=false
 if g.room!=14:
  await walk(14)
  check(f.mode=="board" and f.id==key,"return to shop")
  await tap(D+"go")
 check(f.mode=="pack" and g.page==f.packing.PAGE,"shop workbench")
 if i==0:
  check(f.packing.mode=="audio","keep audio on packing")
  await check_repeat()
  await tap("back")
  check(b.active(g.sim) and b.pending(g.sim).phase=="pack","paused packing")
  reload_data()
  await tap(D+"go")
  check(f.packing.mode=="audio","audio on reload")
  await snap("pack")
 if i==1:
  await tap(P+"hint")
  reload_data()
  check(not b.pending(g.sim).clean,"packing help saved")
 for k in f.row().basket:
  for n in int(f.row().basket[k]):await tap(P+"add:"+k)
 check(g.s.cash==cash and JSON.parse_string(JSON.stringify(shop.ledger.read(g.sim).stock))==stock,"no charge on preview")
 await tap(P+"submit")
 g.activate(P+"submit")
 check(f.mode=="board" and b.pending(g.sim).phase=="travel","sealed")
 for k in plan.take:stock[k]-=int(plan.take[k])
 check(g.s.cash==cash-plan.spent and stock==JSON.parse_string(JSON.stringify(shop.ledger.read(g.sim).stock)),"withdraw stock exactly once")
 if i==0:
  await snap("packed")
  await tap("back")
  reload_data()
  await tap("back")
  g.leave_room()
  g.display("")
  g._process(.05)
  check(is_instance_valid(f.carrier) and f.carrier.position.y<.35,"carried bag")
  await snap("street")
  g.s.bike=true
  g._process(.05)
  check(f.carrier.position.y>.9 and g.mount.visible,"in bike basket")
  await snap("bike")
  g.s.bike=false
  g._process(.05)
  await tap("quick:stall")
  check(g.page==f.PAGE and f.id==key,"street shortcut")
func drop(i):
 var dest=g.Life.KEY.find(f.row().place)
 await tap(D+"go")
 await walk(dest)
 check(f.mode=="drop" and g.page==f.table.PAGE,"placement started")
 if i==1:
  await tap(T+"put:front")
  await tap(T+"submit")
  check(not f.table.clean and f.mode=="drop","try again")
  await snap("wrong")
 if i==2:
  await tap(T+"hint")
  await tap("back")
  reload_data()
  check(not b.pending(g.sim).clean and f.mode=="board","drop help remembered")
  await tap(D+"go")
 if i==0:
  check(f.table.mode=="audio","audio on arrival")
  await tap(T+"cn")
  await snap("table")
 await tap(T+"put:"+f.row().spot)
 if i==0:await snap("between")
 await tap(T+"submit")
 g._process(.05)
 check(f.carrier==null,"bag handed over")
 check(f.table.viewport==null and f.mode=="reply" and b.pending(g.sim).phase=="reply","delivery placed")
 if i==0:
  await tap("back")
  reload_data()
  await tap(D+"go")
  check(f.mode=="reply","resume reply")
  await snap("reply")
func say(i,practice=false):
 var r=f.row()
 var key=f.id
 var before=g.s.cash
 var xp=g.s.xp
 var serial=b.read(g.sim).total
 if f.hidden:await tap(D+"show")
 if i==1 and not practice:
  await tap(D+"tile:1")
  await tap(D+"tile:0")
  for j in range(2,r.say.size()):await tap(D+"tile:"+str(j))
  await tap(D+"submit")
  check(f.wrong and f.chosen.is_empty(),"incorrect sentence")
  await tap(D+"hint")
  check(f.hint and not b.pending(g.sim).clean,"hint shown")
  await tap("back")
  reload_data()
  await tap(D+"go")
 if i==0:
  await tap(D+"audio")
  await tap(D+"cn")
  await tap(D+"tile:0")
  await tap(D+"undo")
 for j in r.say.size():await tap(D+"tile:"+str(j))
 if i==0:await snap("say")
 await tap(D+"submit")
 g.activate(D+"submit")
 check(f.mode=="done" and f.receipt.id==key,"receipt")
 if practice:
  check(serial==b.read(g.sim).total and xp==g.s.xp and before==g.s.cash,"free practice")
  return
 check(b.read(g.sim).total==serial+1 and g.s.xp==xp+10,"exactly one payout")
 check(g.s.cash-before==shop.ledger.total(r.basket)+6+(0 if i in [1,2] else 3),"cash with fees")
 check(not b.active(g.sim) and b.records(g.sim)[key].retry==(i in [1,2]),"review flag")
 if i==0:await snap("stamp")
func review():
 await tap(D+"album")
 await snap("album")
 await tap(D+"next")
 await tap(D+"prev")
 await tap(D+"filter")
 check(f.keys.size()==2,"only missed")
 var key=f.keys.front()
 var before=g.s.duplicate(true)
 await tap(D+"view:"+key)
 await snap("memory")
 for op in ["listen","drop","ask","mine","thanks"]:await tap(D+op)
 await tap(D+"again")
 for k in f.row().basket:
  for n in int(f.row().basket[k]):await tap(P+"add:"+k)
 await tap(P+"submit")
 await tap(T+"put:"+f.row().spot)
 await tap(T+"submit")
 check(f.hidden and f.practice,"recall in practice")
 await say(1,true)
 check(g.s.extensions.stall==before.extensions.stall and g.s.time==before.time and g.s.energy==before.energy and g.s.friends==before.friends,"sandbox")
 await tap(D+"next")
 await tap("back")
 check(f.mode=="album" and f.keys.size()==1 and b.records(g.sim)[key].reviews==1,"practice saved")
 await tap("back")
 check(f.mode=="board" and f.id=="","closed after three")
 await snap("rest")
 await tap("back")
 check(f.stage.viewport==null and g.page=="site" and root.get_camera_3d()==g.cam,"world restored")

func run():
 var opts=OS.get_cmdline_user_args()
 if "--smoke" not in opts:
  quit(2)
  return
 visual="--visual" in opts
 slot="user://qa-delivery-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):
   quit(2)
   return
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 # This route exercises the full HUD shortcuts.
 g.s.compact=false
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 g.sim.path=slot
 g.sim.local=true
 g._process(.033)
 g.venues.occurred.connect(record)
 shop=g.venues.apps.stall.run.get_object()
 f=shop.deliveries
 b=f.book
 if "--all" in opts:count=b.rows.size()
 await start()
 for i in count:
  if i!=0 and i%3==0:
   await tap(D+"next")
   check(f.id=="" and b.next(g.sim)=="","daily quota")
   await tap("back")
   check(g.sim.sleep_at(3),"tomorrow")
   g.back()
   await tap("quick:messages")
   await tap(M+"orders")
  elif i!=0:await tap(D+"next")
  check(f.mode=="board" and f.id==b.rows.keys()[i],"sequence "+str(i))
  await pack(i)
  await drop(i)
  await say(i)
  if visual and (i+1)%5==0:print("Delivered ",i+1," / ",count," at frame ",Engine.get_process_frames())
  if errors>0:break
 if errors==0:
  check(shop.ledger.read(g.sim).sold==0 and shop.ledger.shortage(g.sim,true).is_empty(),"counter starter gifts preserved")
  check(b.records(g.sim).size()==count,"all stamps")
  await review()
  reload_data()
  for type in ["accepted","packed","placed","completed","reviewed"]:
   var found=events.filter(func(e):return e[0]=="delivery_"+type)
   check(found.size()==(1 if type=="reviewed" else count),"event count "+type)
   for event in found:
    check(event[1]==("station" if type in ["accepted","packed"] else b.rows[event[2].id].place),"event venue")
 g.sim.local=false
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):DirAccess.open("user://").remove(slot+suffix)
 print("Delivery tests: ",checks," checks, ",taps," taps, failures=",errors)
 quit(mini(1,errors))

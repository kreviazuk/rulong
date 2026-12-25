extends SceneTree

const C="screen/learning/"
const H="screen/coast/"
const OUT="res://output/coast_020/game/"
const Extra=preload("res://scripts/features/trade_coach.gd")
const SUFFIXES=["",".bak",".writing"]
var g
var f
var t
var slot=""
var visual=false
var failed=0
var checks=0
var picked=""

func _init():run.call_deferred()

func check(ok,label):
 checks+=1
 if not ok:
  failed+=1
  printerr("FAIL ",label," at ",g.page," / ",f.mode," room ",g.room)
 return ok

func frame():
 g._process(.04)
 await process_frame
 RenderingServer.force_draw(false)

func snap(label):
 if not visual:return
 await frame()
 var im=root.get_texture().get_image()
 check(im!=null and im.save_png(OUT+label+".png")==OK,"save "+label)

func tap(cmd):
 await frame()
 for button in g.hitboxes:
  if button[1]!=cmd:continue
  var p=button[0].get_center()
  if not check(g.get_hit(p)==cmd and Rect2(Vector2.ZERO,g.view).encloses(button[0]),cmd+" reachable"):return false
  for down in [true,false]:
   var e=InputEventScreenTouch.new()
   e.index=1
   e.position=p
   e.pressed=down
   g._input(e)
  return true
 return check(false,cmd+" missing")

func assets(s):
 return [s.cash,s.bank,s.coffee,s.meals,s.bread,s.bike,s.flowers,s.energy,s.time]

func reply(text):
 if not check(is_instance_valid(f.input),"editor for "+text):return false
 f.input.text=text
 return await tap(C+"send")

func challenge_round():
 var start=assets(g.s)
 if not (await tap(C+"drill")):return false
 if not check(f.mode=="drill" and t.queue.size()==5,"five adaptive cards"):return false
 var quiz=t.queue.duplicate()
 picked=quiz[0]
 var seen=0
 for i in 5:
  if not check(t.cursor==i and t.row.id==quiz[i],"question index"):return false
  if i==0:
   await snap("wish")
   await tap(C+"listen")
   await tap(C+"decide:"+str(t.choices.find(t.row.other)))
   check(t.assisted and Extra.info(g.s,picked).weak,"mistake recorded")
   await tap(C+"hint")
   check(Extra.info(g.s,picked).lapses==1,"hint after a miss is one lapse")
   await snap("hint")
   await tap(C+"decide:"+str(t.choices.find(t.row.say)))
  else:
   if not t.spoken:await tap(C+"method")
   if i==1:
    f.voice.pending="listening"
    f.voice.since=Time.get_ticks_msec()
    g.activate(C+"method")
    check(f.voice.pending=="" and not is_instance_valid(f.input),"switching methods stops listening")
    await tap(C+"method")
    await reply("I don't want anything.")
    check(f.mode=="drill" and t.assisted,"non-equivalent reply")
   if i==2:
    f.input.text=t.row.variants[0]
    await snap("speaking")
   if not (await reply(t.row.variants[0])):return false
  if not check(f.mode=="encouraged" and t.due_day==g.s.day+(0 if i<2 else 1),"adaptive due day "+t.row.id):return false
  if i==2:
   await snap("success")
   await tap(C+"in_store")
   if not check(f.mode=="chat" and g.room==t.npc and f.input.text==t.row.say and f.chat.order.is_empty(),"try at shop is only a draft"):return false
   await snap("draft")
   f.input.text=f.input.text.to_lower().trim_suffix(".")
   await tap(C+"send")
   check(f.chat.example and t.suggested.is_empty(),"typography edits are still assisted and draft consumed")
   check(not f.chat.order.is_empty() and assets(g.s)==start,"try at shop requires confirmation")
   await tap(C+"cancel")
   await tap("back")
   if not check(f.mode=="encouraged" and t.cursor==i and g.room<0,"return to the same challenge"):return false
  seen+=1
  g.activate(C+"decide:0")
  check(assets(g.s)==start and f.count_all(g.s)==seen,"practice never purchases or rewards twice")
  await tap(C+"continue")
 if not check(f.mode=="round_done" and t.score==3 and t.due_count==2,"round summary"):return false
 await snap("summary")
 await tap(C+"drill")
 check(t.queue[0] in [picked,quiz[1]],"mistakes before new cards")
 g.back()
 return check(f.mode=="shops" and assets(g.s)==start,"back to shops")

func purchase(i,text,price):
 var before=assets(g.s)
 if not (await tap(C+"shop:"+str(i))):return false
 if not check(f.mode=="chat" and g.room==i and f.chat.npc==i,"in shop "+str(i)):return false
 if i==0:
  if not (await tap(C+"photos")) or not check(g.page=="screen/cafe_menu","illustrated café menu"):return false
  if not (await tap("back")):return false
 else:await tap(C+"menu")
 await tap(C+"example")
 check(not f.input.text.is_empty() and f.chat.order.is_empty(),"non-binding sample")
 if i==4:
  await reply("How much for three bread rolls?")
  check(f.chat.order.is_empty() and "$12" in f.chat.line[0],"price only")
  await snap("price")
  await reply("How much for two?")
  check(f.chat.order.is_empty() and "$10" in f.chat.line[0],"follow-up only reprices")
  await tap(C+"example")
  check(f.input.text=="I'll take them." and assets(g.s)==before,"contextual sample is a draft")
  await tap(C+"send")
  if not check(f.chat.order.get("cost")==10,"pronoun refers to most recent price"):return false
  await tap(C+"revise")
  g.activate(C+"buy")
  if not check(f.chat.order.is_empty() and assets(g.s)==before and is_instance_valid(f.input),"revise invalidates old confirmation"):return false
  text="Actually, make that three."
  f.input.text=text
  await snap("revise")
 if not (await reply(text)):return false
 if not check(assets(g.s)==before and f.chat.order.get("cost")==price and not is_instance_valid(f.input),"pending "+str(i)):return false
 if i in [0,4,7,10]:await snap("order_"+str(i))
 if i==0:
  g.activate(C+"forget")
  check(not f.chat.order.is_empty(),"no stale memory reset during an order")
  await tap(C+"revise")
  await reply("Make it hot.")
  if not check(f.chat.order.get("item")=="medium hot tea" and f.chat.order.get("sugar")=="less sugar" and f.chat.order.get("qty")==2,"keep other preferences"):return false
  await tap(C+"revise")
  await reply("Make that two large iced ones with less sugar.")
  if not check(f.chat.order.get("cost")==12 and f.chat.order.get("item")=="large iced tea","multi-field amendment"):return false
  await snap("amended")
  await tap(C+"cancel")
  g.activate(C+"buy")
  check(f.chat.order.is_empty() and f.chat.context.is_empty() and assets(g.s)==before,"cancel, stale tap")
  await reply("How much for a hot latte?")
  check(not f.chat.context.is_empty(),"price reference")
  var quote=f.chat.context.duplicate(true)
  if not (await tap(C+"photos")) or not (await tap("back")):return false
  check(f.chat.context==quote and assets(g.s)==before,"browsing pictures preserves the quote")
  if not (await reply("Could I see the menu, please?")):return false
  check(f.chat.context.is_empty() and f.chat.order.is_empty(),"asking for the menu ends reference")
  await reply("How much for an iced tea?")
  await reply("Never mind.")
  check(f.chat.context.is_empty() and f.chat.order.is_empty(),"spoken cancellation")
  await reply(text)
 if i==7:
  var wallet=g.s.cash
  g.s.cash=2
  await tap(C+"buy")
  check(g.s.cash==2 and not g.s.bike and not f.chat.order.is_empty(),"cash rechecked")
  g.s.cash=wallet
 if not (await tap(C+"buy")):return false
 g.activate(C+"buy")
 check(g.s.cash==before[0]-price and f.chat.order.is_empty() and f.chat.context.is_empty() and is_instance_valid(f.input),"once "+str(i))
 match i:
  0:check(g.s.coffee==before[2]+2,"two drinks")
  2:check(g.s.meals==before[3]+4,"two kits")
  4:check(g.s.bread==before[4]+3,"three rolls")
  7:
   check(g.s.bike,"bike acquired")
   var after=assets(g.s)
   await reply(text)
   await tap(C+"buy")
   check(assets(g.s)==after and not f.chat.order.is_empty(),"no duplicate bike")
   await tap(C+"cancel")
  10:check(g.s.flowers==before[6]+2,"bouquets")
  11:check(g.s.energy==mini(100,before[7]+45) and g.s.time==before[8]+34,"dinner")
 if i==10:await snap("flowers")
 var saved=g.Life.new(true,slot)
 check(not saved.fallback and saved.valid(saved.s) and assets(saved.s)==assets(g.s) and saved.s.extensions.hearth.meal==1 and saved.s.extensions.streetlife["ribbon-knot"]==1,"persistence "+str(i))
 await tap("back")
 return check(f.mode=="shops" and g.room<0 and g.venues.coast.active,"return to guide "+str(i))

func tour():
 for store in t.Phrases.ROWS:
  for card in t.Phrases.ROWS[store]:
   for said in [card.say]+card.variants:check(t.matches(store,card,said),"accept "+said)
   for said in [card.other,card.other2]:check(not t.matches(store,card,said),"reject "+said)
 var old_pos=g.pos
 if not check(g.venues.coast.active,"start at coast"):return false
 await snap("street")
 if not (await tap(H+"shops")):return false
 if not check(f.mode=="shops" and not g.s.extensions.has("errands_en"),"read old save without mutation"):return false
 await snap("shops")
 if not (await challenge_round()):return false
 await snap("return")
 for spec in [[0,"Two medium iced teas with less sugar, please.",10],[2,"Could we get two meal kits, please?",24],[4,"We'd like three bread rolls, please.",12],[7,"I'd like to buy a bike.",180],[10,"Can we get two bouquets of flowers?",16],[11,"I'll have the dinner special, please.",16]]:
  if not (await purchase(spec[0],spec[1],spec[2])):return false
 await snap("owned")
 await tap(C+"exit_trade")
 if not check(g.page=="screen/coast" and g.venues.coast.active and g.pos==old_pos,"coast same spot"):return false
 f.open(g)
 await tap(C+"shops")
 await tap(C+"exit_trade")
 check(f.mode=="hub","hub access")
 await tap(C+"chat")
 var before=assets(g.s)
 await reply("I'd like a large iced latte with less sugar.")
 g.activate(C+"buy")
 check(assets(g.s)==before and not f.chat.order.is_empty(),"must be present")
 await tap(C+"arrive")
 check(g.room==0 and assets(g.s)==before and not f.chat.order.is_empty(),"travel without payment")
 await tap(C+"cancel")
 g.back()
 check(g.page=="site","exit returns to store")
 g.leave_room()
 var after=g.Life.new(true,slot)
 check(after.valid(after.s) and not after.fallback and Extra.info(after.s,picked).due>0,"saved schedule")
 return true

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 slot="user://qa-trade-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for ext in SUFFIXES:
  if FileAccess.file_exists(slot+ext):
   quit(2)
   return
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.learning
 t=f.trade
 if not g.testing or g.sim.local or g.venues.coast==null:
  quit(2)
  return
 g.s.pace=false
 g.s.energy=40
 g.s.extensions.hearth={"meal":1}
 g.s.extensions.streetlife={"ribbon-knot":1}
 g.sim.path=slot
 g.sim.local=true
 g.sim.save()
 check(await tour(),"complete shop tour")
 g.sim.local=false
 if g.venues.coast.active:g.venues.coast.close(g)
 f.close_input()
 f.voice.cancel()
 f.stage.release()
 g.queue_free()
 for i in 2:await process_frame
 for ext in SUFFIXES:
  if FileAccess.file_exists(slot+ext):DirAccess.open("user://").remove(slot+ext)
 print("Trade tests: ",checks," checks, failures=",failed)
 quit(1 if failed else 0)

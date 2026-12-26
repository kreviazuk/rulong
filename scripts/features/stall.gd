extends RefCounted

const PAGE="screen/stall"
const CMD=PAGE+"/"
const Ledger=preload("res://scripts/features/stall_ledger.gd")
var ledger=Ledger.new()
var stage=preload("res://scripts/features/stall_stage.gd").new()
var packing=preload("res://scripts/features/stall_packing.gd").new()
var deliveries=preload("res://scripts/features/deliveries.gd").new(ledger,packing)
var ui=preload("res://scripts/features/stall_ui.gd").new()
var origin=""
var mode=""
var walking=false
var cart={}
var bill={}
var theme="coral"
var preview_level=1
var confirm_level=0
var order_id=""
var serial=0
var issued=0
var practice=false
var trial={}
var choices=[]
var selected=-1
var cn=true
var audio_only=false
var hidden=false
var change=[]
var error=""
var result={}
var day_index=0
var review_index=0
var only_errors=false
var review_ids=[]
var missing={}
var forecast={}
var tomorrow=false
var guard_until=0.
var guard_at=Vector2.ZERO

func register(v):
 v.install(deliveries)
 v.install(packing)
 packing.assisted.connect(mark_retry)
 v.add_app("stall","Bay Bites","stand",open,family)
 v.add_action("station","stall","Run Bay Bites with Ruby",open,family)
 v.add_action("market","stall","Order stock",market,eligible)
 v.add_screen("stall",draw,back,command)
 v.add_greeting("station","stall",greeting)
 v.occurred.connect(observe)
func family(g):return g.sim.has_child()
func eligible(g):return family(g) and ledger.is_open(g.sim)
func greeting(g):
 if not family(g):return []
 var state=ledger.read(g.sim)
 if state.get("sold",0)>0:
  if ledger.left(g.sim)==0:return ["You sold out today's orders!","All orders done. Take a break!"]
  return ["Ruby's saving you a spot by the pier.","Ruby saved you a spot by the pier."]
 return []
func observe(g,place,event,_data):
 if event!="entered" or not walking:return
 walking=false
 if place=="station":
  origin="site"
  hub(g)
func world_draw(g):
 if not family(g) or g.s.get("compact",true):return
 if g.auto_id>=0:return
 var sending=deliveries.book.active(g.sim)
 g.button(g.view.x-g.margin-195,193,195,46,deliveries.label(g) if sending else "Bay Bites","quick:stall",g.GOLD if sending else g.MINT,"parcel" if sending else "stand",17)
func tick(g,dt):
 if walking and g.auto_id!=Ledger.PLACE:walking=false
 if g.page==PAGE and stage.viewport!=null:stage.tick(g,dt)
func draw(g):ui.draw(g,self)
func open(g):
 origin=g.page
 if origin=="" and deliveries.book.active(g.sim):
  deliveries.open(g)
  return
 hub(g)
func market(g):
 origin="site"
 refresh(g)
 supplies(g)
func refresh(g):
 tomorrow=ledger.slots(g.sim)==0
 missing=ledger.shortage(g.sim,false,tomorrow)
 forecast=ledger.shortage(g.sim,true,tomorrow)
# A rapid second tap must not answer a new question or spend a hint.
func guard_transition(g):
 guard_at=g.pressed_at
 guard_until=g.time+.28
func capture_input(g,e):
 if g.page!=PAGE or g.time>=guard_until:return false
 if e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT):
  return e.pressed and e.position.distance_to(guard_at)<43
 return false
func set_page(g,next,guest=-1,happy=false):
 mode=next
 if next in ["reply","cash","done"]:guard_transition(g)
 else:guard_until=0.
 error=""
 if next in ["hub","style","upgrade","reply","cash","done"]:
  var level=preview_level if next in ["style","upgrade"] else ledger.level(g.sim)
  var color=theme if next in ["style","upgrade"] else ledger.read(g.sim).get("theme","coral")
  stage.compose(g,level,guest,happy,color)
 else:stage.release()
 g.display(PAGE)
func hub(g):
 practice=false
 refresh(g)
 set_page(g,"hub")
func back(g):
 match mode:
  "hub":
   stage.release()
   g.display(origin)
  "quote":
   bill={}
   set_page(g,"supply")
  "upgrade":
   preview_level=ledger.level(g.sim)
   set_page(g,"style")
  "reply","cash","done":
   if practice:reviews(g,false)
   else:hub(g)
  _:hub(g)

func commit(g,event,payload):
 g.venues.emit_event(g,event,payload,Ledger.PLACE)
 g.sim.save()

func primary(g):
 if g.room!=Ledger.PLACE:
  stage.release()
  walking=true
  g.navigate(Ledger.PLACE)
  return
 if not eligible(g):
  if ledger.create(g.sim):commit(g,"stall_opened",{})
  hub(g)
  return
 if ledger.blocked(g.sim)!="":
  report(g)
  return
 if not ledger.shortage(g.sim).is_empty():
  supplies(g)
  return
 if not ledger.begin(g.sim):return
 practice=false
 var p=ledger.pending(g.sim)
 order_id=p.id
 serial=int(ledger.read(g.sim).sold)
 g.sim.save()
 match p.phase:
  "pack":start_pack(g)
  "reply":reply(g)
  "cash":cash(g)

func order():return ledger.orders[order_id]
func ticket(g):return trial if practice else ledger.pending(g.sim)
func start_pack(g):
 stage.release()
 mode="pack"
 issued+=1
 var stock=ledger.read(g.sim).stock.duplicate()
 if practice:
  for id in Ledger.GOODS:stock[id]=4
 packing.start(g,order().duplicate(true),stock,packed.bind(issued))

func packed(g,ok,clean,tag):
 if mode!="pack" or issued!=tag:return
 var p=ticket(g)
 if not ok or p.get("id")!=order_id or p.get("phase")!="pack":
  if practice:reviews(g,false)
  else:hub(g)
  return
 p.clean=p.clean and clean
 p.phase="reply"
 if not practice:g.sim.save()
 reply(g)

func reply(g):
 choices=[1,2,3]
 choices.shuffle()
 selected=-1
 cn=g.s.cn
 audio_only=false
 hidden=g.s.recall
 set_page(g,"reply",int(order().who))
func mark_retry(g):
 if mode not in ["pack","reply","cash"]:return
 if ticket(g).get("clean",false):
  ticket(g).clean=false
  if not practice:g.sim.save()
func ask(g,op):
 var row=order()
 if op=="listen":g.speak(row.ask[0])
 elif op=="cn":
  cn=audio_only or not cn
  audio_only=false
 elif op=="audio":
  audio_only=not audio_only
  if audio_only:g.speak(row.ask[0])
 elif hidden:
  if op=="show":
   hidden=false
   guard_transition(g)
   g.display(PAGE)
 elif op in ["pick0","pick1","pick2"] and selected!=1:
  selected=choices[int(op.right(1))]
  if selected!=1:
   mark_retry(g)
   error="Listen again for the order."
  else:
   error=""
   g.speak(row.reply[1])
   guard_transition(g)
  g.display(PAGE)
 elif op=="mine" and selected==1:g.speak(row.reply[1])
 elif op=="pay" and selected==1:
  ticket(g).phase="cash"
  if not practice:g.sim.save()
  cash(g)

func cash(g):
 change=[]
 cn=g.s.cn
 set_page(g,"cash",int(order().who))
func due():return ledger.total(order().basket)
func paid():return ledger.tender(due())
func given():return int(change.reduce(func(a,b):return a+b,0))
func money(n):return "%d dollar%s"%[n,"" if n==1 else "s"]
func change_line():return "Here's "+money(paid()-due())+" in change."
func checkout(g,op):
 if op=="listen":g.speak("Here's "+money(paid())+".")
 elif op=="undo":
  if change.size()>0:change.pop_back()
  error=""
 elif op in ["add1","add5","add10"]:
  var n=int(op.trim_prefix("add"))
  if given()+n<=paid():
   change.append(n)
   error=""
  else:error="Change can't exceed payment."
 elif op=="help":
  mark_retry(g)
  error="Paid $%d minus $%d due leaves $%d change."%[paid(),due(),paid()-due()]
 elif op=="settle":
  if given()!=paid()-due():
   error="More change needed." if given()<paid()-due() else "Too much. Undo a bill."
   mark_retry(g)
   return
  if practice:
   result={"clean":trial.clean,"amount":due(),"tip":0}
   if trial.clean:ledger.read(g.sim).record[order_id].retry=false
   commit(g,"stall_reviewed",{"id":order_id,"clean":trial.clean})
  else:
   if g.room!=Ledger.PLACE:return
   result=ledger.settle(g.sim,order_id,serial,given())
   if result.is_empty():
    hub(g)
    return
   commit(g,"stall_sale",result.duplicate())
  set_page(g,"done",int(order().who),true)
  g.speak(change_line())

func supplies(g):
 cart={}
 bill={}
 refresh(g)
 g.load_products()
 set_page(g,"supply")
func supply(g,op):
 if op in ["fill","single"]:
  cart=(forecast if op=="fill" else missing).duplicate()
  error="Stock is sufficient." if cart.is_empty() else ""
 elif op=="clear":
  cart={}
  error=""
 elif op=="quote":
  bill=ledger.quote(g.sim,cart)
  if bill.is_empty():error="Set quantities first."
  elif bill.cost>g.s.cash:error="Low cash. Reduce quantities or visit the bank."
  else:set_page(g,"quote")
 elif op.begins_with("plus:") or op.begins_with("minus:"):
  var id=op.get_slice(":",1)
  if not Ledger.GOODS.has(id):return
  var n=cart.get(id,0)+(1 if op.begins_with("plus:") else -1)
  error=""
  if n<=0:cart.erase(id)
  elif n+ledger.read(g.sim).stock[id]<=Ledger.LIMIT:cart[id]=n
  else:error="Stock limit · %d each."%Ledger.LIMIT

func style(g):
 theme=ledger.read(g.sim).theme
 preview_level=ledger.level(g.sim)
 set_page(g,"style")
func design(g,op):
 if op.begins_with("color:") and op.get_slice(":",1) in Ledger.THEMES:
  theme=op.get_slice(":",1)
  set_page(g,"style")
 elif op=="save":
  ledger.read(g.sim).theme=theme
  g.sim.save()
  hub(g)
 elif op=="preview" and ledger.level(g.sim)<Ledger.LEVELS.size():
  confirm_level=ledger.level(g.sim)
  preview_level=confirm_level+1
  set_page(g,"upgrade")

func report(g):
 day_index=0
 set_page(g,"report")
func reports(g):
 var rows=ledger.read(g.sim).get("days",[]).duplicate()
 if rows.is_empty() or rows.front().day!=g.s.day:rows.push_front(ledger.blank(g.s.day))
 return rows
func reviews(g,reset=true):
 if reset:
  review_index=0
  only_errors=not ledger.review_list(g.sim,true).is_empty()
 review_ids=ledger.review_list(g.sim,only_errors)
 if review_index*4>=review_ids.size():review_index=0
 practice=false
 set_page(g,"review")

func command(g,op):
 match mode:
  "hub":
   if op=="go":primary(g)
   elif op=="listen":g.speak("Shall we open our snack stand by the sea?")
   elif eligible(g):
    match op:
     "supply":supplies(g)
     "delivery":deliveries.open(g)
     "style":style(g)
     "report":report(g)
     "review":reviews(g)
  "supply":supply(g,op)
  "quote":
   if op=="cancel":back(g)
   elif op=="confirm":
    if ledger.purchase(g.sim,bill):
     commit(g,"stall_stocked",bill.duplicate(true))
     bill={}
     hub(g)
    else:error="Stock or cash changed. Review again."
  "style":design(g,op)
  "upgrade":
   if op=="cancel":back(g)
   elif op=="upgrade":
    if ledger.upgrade(g.sim,confirm_level):
     ledger.read(g.sim).theme=theme
     commit(g,"stall_upgraded",{"level":ledger.level(g.sim)})
     hub(g)
    else:error="Earn more stars or cash."
  "reply":ask(g,op)
  "cash":checkout(g,op)
  "done":
   match op:
    "listen":g.speak(order().thanks[0])
    "mine":g.speak(change_line())
    "home":back(g)
    "report":
     if not practice:report(g)
    "next":
     if not practice:primary(g)
  "report":
   var rows=reports(g)
   if op=="older":day_index=mini(day_index+1,rows.size()-1)
   elif op=="newer":day_index=maxi(day_index-1,0)
   elif op=="listen":
    var r=rows[day_index]
    var orders=int(r.sold+r.get("delivered",0))
    g.speak("We filled %d order%s and made %s in profit."%[orders,"" if orders==1 else "s",money(r.sales+r.tips-r.cost)])
  "review":
   if op=="filter":
    only_errors=not only_errors
    review_index=0
    reviews(g,false)
   elif op in ["prev","more"]:
    review_index=posmod(review_index+(1 if op=="more" else -1),maxi(1,ceili(review_ids.size()/4.)))
   elif op.begins_with("play:") or op.begins_with("hear:"):
    var id=op.get_slice(":",1)
    if id not in review_ids:return
    if op.begins_with("hear:"):g.speak(ledger.orders[id].line[0])
    else:
     practice=true
     order_id=id
     trial={"id":id,"phase":"pack","clean":true}
     start_pack(g)

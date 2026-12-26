extends RefCounted
const Catalog=preload("res://scripts/features/market_catalog.gd")
const Hours=preload("res://scripts/features/coast_night.gd")
const Floor=preload("res://scripts/features/market_floor.gd")
const PAGE="screen/market"
const C=PAGE+"/"
var floor=Floor.new()
var stock=preload("res://scripts/features/market_stock.gd").new()
var ui=preload("res://scripts/features/market_ui.gd").new()
var cart={}
var day=0
var pushing=true
var zoom=13.4
var dest=-1
var focus=""
var mode=""
var section=0
var selected=""
var amount=1
var page=0
var offer={}
var receipt={}
var note=""
var previous=""
var saved_pos=Floor.ENTRY

func register(v):
 v.market=self
 v.add_screen("market",draw,back,command)
 v.occurred.connect(observe)

func observe(_g,site,event,_details):
 if site=="market" and event=="left":
  dest=-1
  focus=""
  offer={}
  mode=""
  stock.release()

func active():
 return is_instance_valid(stock.root) and stock.root.visible

func enter(g):
 if day!=g.s.day:
  day=int(g.s.day)
  cart={}
 dest=-1
 focus=""
 zoom=13.4
 stock.build(g,self)
 saved_pos=Floor.ENTRY
 resume(g)

func resume(g):
 if not is_instance_valid(stock.root):return
 g.scene_room.visible=false
 stock.root.visible=true
 g.pos=saved_pos
 g.clerk.node.position=Vector3(-7.8,.065,11.18)
 g.clerk.aim=PI
 g.clerk.node.rotation.y=PI
 g.orbit=.065
 g.yaw=g.orbit
 g.hero.node.position=g.at(g.pos)
 g.hero.node.rotation.y=PI
 stock.move(g,self,.01)

func suspend(g):
 if not active():return
 dest=-1
 saved_pos=g.pos
 stock.root.visible=false
 g.scene_room.visible=true
 g.clerk.node.position=Vector3(0,.065,-2.03)
 g.clerk.aim=0.
 g.clerk.node.rotation.y=0.
 g.pos=Vector2(.23,2.08)
 g.hero.node.position=g.at(g.pos)

func hud(g):ui.hud(g,self)
func draw(g):ui.draw(g,self)

func tick(g,dt):
 if g.page!=PAGE and is_instance_valid(stock.preview):stock.hide_product()
 if g.room!=2 or not active():return
 if not g.market_free():
  dest=-1
  return
 stock.move(g,self,dt)
 if dest<0 or not g.path.is_empty():return
 var goal=dest
 dest=-1
 if floor.nearest(g.pos)!=goal:return
 var dir=floor.anchors[goal]-g.pos
 g.hero.aim=atan2(dir.x,dir.y)
 interact(g,goal,focus)

func tap(g,p):
 var index=floor.picked(g.cam,p)
 if index<0:
  g.touch_scene(p)
  return
 guide(g,index)

func guide(g,index:int,id=""):
 if not active() or g.room!=2 or index not in range(14):return
 if id!="" and Catalog.item(id).get("aisle",-1)!=index:return
 stock.hide_product()
 offer={}
 mode=""
 g.display("site")
 var slot=Catalog.item(id).get("slot",-1)
 var point=floor.goal(index,g.pos,slot)
 if g.pos.distance_to(point)<.58 and floor.nearest(g.pos)==index:
  interact(g,index,id)
  return
 g.walk_to(point)
 dest=index
 focus=id
 if g.path.is_empty():
  dest=-1
  g.notice("Step into the aisle first")

func interact(g,index,id=""):
 if index==Floor.SERVICE:
  ask(g)
 elif index==Floor.TILL:
  show_cart(g)
 elif index in range(12):
  section=index
  page=0
  if id!="":detail(g,id,"shelf")
  else:show(g,"shelf")
 else:show(g,"map")

func ask(g):
 if not active() or g.room!=2:return
 g.display("site")
 g.venues.learning.chat_here(g,2)
 var chat=g.venues.learning.chat
 chat.suggestions=["Where can I find almond milk?","How much is it?",
  "Which is cheaper, almond milk or oat milk?","What's on sale today?",
  "What do I need to make breakfast crepes?","How much is in my cart?","Where's the checkout?"]
 g.speak(chat.line[0])

func action(g,op):
 match op:
  "market_map":show(g,"map")
  "market_cart":show_cart(g)
  "market_ask":ask(g)
  "market_more":
   if g.page!="site":g.display("site")
   g.activate("site_more")
  "market_push":
   pushing=not pushing
   stock.move(g,self,.01)
  "market_stop":g.stop_walk()
  "market_use":
   if dest>=0:g.stop_walk()
   elif g.pos.distance_to(Vector2(0,12.85))<1.16:g.activate("leave")
   else:interact(g,floor.nearest(g.pos))
  "market_job":
   g.display("site")
   g.activate("ext/market/jobs")

func show(g,next):
 stock.hide_product()
 if next!="pay":offer={}
 if next in ["map","shelf"]:page=0
 mode=next
 note=""
 g.display(PAGE)

func show_cart(g):
 page=0
 show(g,"cart")

func detail(g,id,source):
 previous=source
 selected=id
 amount=1
 show(g,"item")
 stock.show_product(g,id)

func back(g):
 match mode:
  "item":show(g,previous)
  "pay":show(g,"cart")
  "deals":show(g,"map")
  _:
   mode=""
   offer={}
   stock.hide_product()
   g.display("site")

func adjust(g,id,delta)->String:
 if not active() or g.room!=2 or Catalog.item(id).is_empty():return "Unavailable"
 var qty=int(cart.get(id,0))+delta
 if delta>0:
  if not Hours.is_open(2,g.s.time):return "Closed. Opens at 07:00."
  if qty>Catalog.available(g.s,id):return "Not enough stock"
  if Catalog.count(cart)+delta>Catalog.MAX_CART:return "Cart limit · 40 items"
 if qty<=0:cart.erase(id)
 else:cart[id]=qty
 offer={}
 stock.refresh(g,self)
 return ""

func _check(g)->String:
 if not active() or g.room!=2 or floor.nearest(g.pos)!=Floor.TILL:return "Go to checkout first"
 if not Hours.is_open(2,g.s.time):return "Closed. Opens at 07:00."
 if cart.is_empty() or Catalog.count(cart)>Catalog.MAX_CART:return "Review your cart"
 for id in cart:
  if not cart[id] is int or cart[id]<1 or cart[id]>Catalog.available(g.s,id):return "Stock changed. Choose again."
  if Catalog.owned(g.s,id)+cart[id]>999:return Catalog.item(id).zh+" · Storage full"
 return ""

func review(g):
 if cart.is_empty():return
 if floor.nearest(g.pos)!=Floor.TILL:
  guide(g,Floor.TILL)
  return
 note=_check(g)
 if note!="":return
 offer={"items":cart.duplicate(),"day":g.s.day,"sum":Catalog.total(g.s,cart)}
 show(g,"pay")
 g.speak("Your total is %d %s. Cash or card?"%[offer.sum,"dollar" if offer.sum==1 else "dollars"])

func _pay(g,card):
 if mode!="pay" or offer.is_empty():return
 note=_check(g)
 if note!="":return
 var cost=Catalog.total(g.s,cart)
 if offer.items!=cart or offer.day!=g.s.day or cost!=offer.sum or cost<=0:
  show(g,"cart")
  note="Price changed. Review again."
  return
 if (g.s.bank if card else g.s.cash)<cost:
  note="Low balance" if card else "Low cash"
  return
 var paid=cart
 cart={}
 offer={}
 if card:g.s.bank-=cost
 else:g.sim.pay(cost)
 var record=g.sim.extension_state(Catalog.KEY)
 if record.get("day",0)!=g.s.day:
  record.day=g.s.day
  record.sold={}
 var bag=record.get_or_add("bag",{})
 for id in paid:
  record.sold[id]=int(record.sold.get(id,0))+paid[id]
  bag[id]=int(bag.get(id,0))+paid[id]
  Catalog.refill(g.s,id)
 receipt={"sum":cost,"count":Catalog.count(paid),"card":card,"items":paid.duplicate()}
 g.sim.advance(6)
 g.sim.event("I went shopping at Fresh Market.")
 g.venues.emit_event(g,"market_purchase",{"items":paid.duplicate(),"paid":cost,"day":g.s.day},2)
 g.sim.save()
 stock.refresh(g,self)
 show(g,"receipt")
 g.speak("Here's your receipt. Have a lovely day!")

func offers(g):
 var result=[]
 for dep in Catalog.departments():
  for row in dep.items:
   if Catalog.price(g.s,row.id)<row.price:result.append(row.id)
 return result

func command(g,op):
 if g.page!=PAGE or g.room!=2 or not active():return
 var key=op.get_slice(":",0)
 var id=op.get_slice(":",1)
 var n=int(id) if id.is_valid_int() else -1
 if key=="back":back(g);return
 if key=="bag":
  g.venues.market_pantry.open(g)
  return
 if key=="recipes":
  g.venues.market_pantry.recipes(g)
  return
 if key=="map":show(g,"map");return
 if key=="cart":show_cart(g);return
 if key=="guide" and n in range(14):guide(g,n);return
 if key=="ask":ask(g);return
 if key=="deals":
  page=0
  show(g,"deals")
  return
 if key=="page" and n>=0:
  var size=cart.size() if mode=="cart" else offers(g).size()
  if n*(5 if mode=="cart" else 8)<size:page=n
  return
 match mode:
  "map":
   if key=="shelf" and n in range(12):
    section=n
    show(g,"shelf")
  "shelf","deals":
   if key=="item" and not Catalog.item(id).is_empty():detail(g,id,mode)
   if key=="add":
    note=adjust(g,id,1)
    if note=="":note=Catalog.item(id).zh+" added to cart"
  "item":
   match key:
    "rotate":stock.turn(.8 if n==1 else -.8)
    "listen":g.speak(ui.sample(Catalog.item(selected)))
    "less":amount=maxi(1,amount-1)
    "more":amount=mini(amount+1,maxi(1,Catalog.available(g.s,selected)-cart.get(selected,0)))
    "find":guide(g,Catalog.item(selected).aisle,selected)
    "add":
     note=adjust(g,selected,amount)
     if note=="":
      show(g,previous)
      note="Added  "+Catalog.item(selected).zh+" × %d"%amount
  "cart":
   if key in ["more","less"] and cart.has(id):
    note=adjust(g,id,1 if key=="more" else -1)
    page=mini(page,maxi(0,(cart.size()-1)/5))
   if key=="review":review(g)
  "pay":
   if key in ["cash","card"]:_pay(g,key=="card")
  "receipt":
   if key=="done":back(g)

extends RefCounted
# Phone services use the same inventory, prices, accounts and lease as the town.
const PAGE="screen/services"
const CMD=PAGE+"/"
const APPS={
 "bank":["Mobile Banking","banking","Bay Bank",8,"I'd like to make a deposit.","Deposit"],
 "rent":["My Home","keyring","Bayview Apartments",1,"Are utilities included in the rent?","Utilities · included · rent"],
 "shop":["Food Delivery","grocery","Fresh Market",2,"Could you deliver the groceries today?","Deliver · groceries · today"]}
const StoreHours=preload("res://scripts/features/coast_night.gd")
const FEE=2
var tab=""
var housing=preload("res://scripts/features/housing.gd").new()
func register(v):
 v.install(housing)
 v.add_action("home","residence","Buy an apartment  ·  Decorate",show.bind("rent"))
 v.add_screen("services",draw,close,command)
 for key in APPS:v.add_app(key,APPS[key][0],APPS[key][1],show.bind(key))
func show(g,key):
 tab=key
 if tab=="rent":
  housing.show(g)
  return
 if tab=="shop":g.load_products()
 g.display(PAGE)
func close(g):
 if tab=="rent":housing.close(g)
 else:g.display("phone")
func command(g,op):
 if tab=="rent":housing.command(g,op)
 elif op=="listen":g.speak(APPS[tab][4])
 elif op=="visit":g.navigate(APPS[tab][3])
 elif tab=="bank" and op in ["deposit","withdraw"]:g.activate(op)
 elif tab=="shop" and op=="order":order(g)
 elif tab=="shop" and op=="cook":g.travel_scene(1)
func cost(t):
 var amount=FEE
 for key in t.missing():amount+=t.GOODS[key][2]
 return amount
func order(g):
 var closed=StoreHours.closed(g,2)
 if closed!="":
  g.notice(closed)
  return
 var t=g.sim.tasks
 var items=t.missing()
 if items.is_empty():return
 for key in items:
  if key in g.s.cart:
   g.notice("Items in your cart. Check out or return them at the market.")
   return
 var amount=cost(t)
 if not g.sim.pay(amount):
  g.notice("Short on cash. Try a bank withdrawal.")
  return
 g.s.food.append_array(items)
 g.s.shop_started=true
 g.sim.advance(20)
 g.sim.event("I had groceries delivered for our next meal." if g.sim.has_child() else "I had groceries delivered.")
 g.sim.save()
 g.venues.emit_event(g,"checkout",{"amount":amount,"delivery":true,"items":items,"card":false},2)
 g.notice("Food delivered. Take Ruby to the kitchen." if g.sim.has_child() else "Food delivered. Try the shared kitchen.")
func draw(g):
 if tab=="rent":
  housing.draw(g)
  return
 var app=APPS[tab]
 g.panel(704,432,app[0]+"   ·   "+app[2],app[1])
 g.card(g.rect(22,71,660,84),g.NAVY,16,2)
 g.txt(app[4],44,96,20,g.WHITE,0,539)
 g.txt(app[5] if g.s.cn else app[2],44,131,16,g.MINT,0,534)
 g.button(610,88,51,49,"",CMD+"listen",g.PAPER,"sound")
 match tab:
  "bank":
   for i in 2:
    var x=22+i*336
    g.card(g.rect(x,172,324,102),g.PAPER,16,1)
    g.txt(["Cash","Savings"][i],x+162,195,17,g.TEAL,1)
    g.txt("$"+str([g.s.cash,g.s.bank][i]),x+162,239,30,g.INK,1)
    g.button(x,289,324,51,["Deposit $50","Withdraw $50"][i],CMD+["deposit","withdraw"][i],g.MINT if i==0 else g.GOLD)
  "shop":
   var t=g.sim.tasks
   var need=t.missing()
   var closed=StoreHours.closed(g,2)
   g.txt(t.menu()[1]+"    /    "+t.menu()[0],25,180,18,g.INK)
   g.txt("Cash $"+str(g.s.cash),672,180,17,g.TEAL,2)
   for i in t.menu()[2].size():
    var key=t.menu()[2][i]
    var x=22+i*223
    g.card(g.rect(x,202,213,71),g.PAPER,15,1)
    g.icon_product(key,x+35,237,59)
    g.txt(t.GOODS[key][0],x+74,221,16,g.INK,0,122)
    var status="Ready" if key not in need else ("In cart" if key in g.s.cart else "$"+str(t.GOODS[key][2]))
    g.txt(t.GOODS[key][1]+"   "+status,x+74,251,16,g.TEAL,0,129)
   if need.is_empty():g.button(22,290,660,52,"All set    ·    Shared kitchen",CMD+"cook",g.GOLD)
   elif closed!="":g.txt(closed+". Delivery is unavailable.",352,316,17,g.SLATE,1,648)
   elif t.missing(true).size()<need.size():g.txt("Some items are in your cart. Check out or put them back first.",352,316,17,g.SLATE,1)
   else:g.button(22,290,660,52,"Order missing ingredients  $"+str(cost(t))+"   ·   Includes $2 delivery fee   ·   20 min",CMD+"order",g.GOLD)
 g.button(22,359,324,52,"Back to phone","back",g.PAPER)
 g.button(358,359,324,52,"Go to "+g.Life.ZH[app[3]],CMD+"visit",g.TEAL,"map")

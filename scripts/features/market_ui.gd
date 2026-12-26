extends RefCounted

const Catalog=preload("res://scripts/features/market_catalog.gd")
const C="screen/market/"
const TINT=[Color("ffead8"),Color("daefd8"),Color("f8e6c5"),Color("dcedf1"),
 Color("e1ebfb"),Color("ffe2dd"),Color("d8edf4"),Color("fbe7cc"),
 Color("f4ebd6"),Color("f8dfd2"),Color("d6eee9"),Color("eae3f7")]

func _picture(g,id,x,y,side):
 g.ui.draw_texture_rect(Catalog.picture(id),g.rect(x,y,side,side),false)

func _cart(g,f):
 return "Cart  %d  ·  $%d"%[Catalog.count(f.cart),Catalog.total(g.s,f.cart)]

func _place(index):
 if index==12:return "Checkout"
 if index==13:return "Service desk"
 if index<0:return "12 aisles"
 return "%02d  %s"%[index+1,Catalog.departments()[index].zh]

func hud(g,f):
 var l=g.margin
 var r=g.view.x-l
 g.quiet.clock_button(g,"phone")
 g.button(l+128,16,78,46,"More","market_more")
 g.button(l+216,16,106,46,"Guide","market_map",g.MINT,"compass")
 g.button(l+332,16,118,46,"Ask Kai","market_ask",g.PAPER,"chat")
 g.button(l+460,16,116,46,"Cashier shift" if g.sim.careers.hired("cashier") else "Apply","market_job",g.PAPER,"briefcase",16)
 g.button(r-286,16,186,46,_cart(g,f),"market_cart",g.TEAL,"play_market",17)
 g.button(r-90,16,90,46,"Exit","leave")
 g.quiet.stick(g)
 g.button(l+125,g.view.y-75,108,46,"Hide cart" if f.pushing else "Push cart","market_push",g.PAPER,"play_market",16)
 var index=f.floor.nearest(g.pos)
 var label=_place(index)
 if index==13:label="Ask Kai"
 if g.pos.distance_to(Vector2(0,12.85))<1.16:label="Exit"
 if f.dest>=0:label="Stop  ·  To "+_place(f.dest)
 g.quiet.action_button(g,label,"market_use","compass")

func draw(g,f):
 match f.mode:
  "map":_map(g,f)
  "deals","shelf":_shelf(g,f)
  "item":_item(g,f)
  "cart":_basket(g,f)
  "pay","receipt":_counter(g,f)

func _map(g,f):
 g.panel(926,466,"Fresh Market   /   Guide","play_market")
 g.button(458,12,94,45,"Sale",C+"deals",g.CORAL)
 g.button(562,12,96,45,"Recipes",C+"recipes",g.PAPER,"book",16)
 g.button(668,12,185,45,_cart(g,f),C+"cart",g.TEAL,"play_market",16)
 var near=f.floor.nearest(g.pos)
 # Far wall above, main entrance below, matching the 3D hall.
 for i in 12:
  var section=Catalog.departments()[i]
  var x=22+223*(i%4)
  var y=70+104*(2-i/4)
  var box=g.rect(x,y,213,94)
  g.card(box,TINT[i],16,1,g.TEAL if i==near else null,2)
  _picture(g,section.items[0].id,x+5,y+14,69)
  _picture(g,section.items[3].id,x+36,y+38,48)
  g.txt(section.en,x+87,y+34,18,g.INK,0,119)
  g.txt("Aisle %02d"%(i+1),x+87,y+63,16,g.SLATE,0,119)
  g.hit(box,C+"shelf:"+str(i))
 g.button(22,391,174,52,"Service desk  ·  Kai",C+"guide:13",g.NAVY,"chat",17)
 g.button(208,391,140,52,"Bag",C+"bag",g.PAPER,"play_market")
 g.txt("Entrance  ·  Tap an aisle",473,417,16,g.SLATE,1,231)
 g.button(606,391,124,52,"Ask staff",C+"ask",g.MINT,"chat")
 g.button(742,391,162,52,"Checkout",C+"guide:12",g.GOLD,"cash")

func _pager(g,f,total,step,x,y):
 var last=maxi(0,(total-1)/step)
 for d in [-1,1]:
  var n=f.page+d
  var enabled=n>=0 and n<=last
  g.button(x+(140 if d>0 else 0),y,55,44,"←" if d<0 else "→",C+"page:"+str(n) if enabled else "",g.PAPER if enabled else g.PALE)
 g.txt("%d / %d"%[f.page+1,last+1],x+97,y+22,16,g.INK,1,78)

func _shelf(g,f):
 var sale=f.mode=="deals"
 var dept=Catalog.departments()[f.section]
 var ids=[]
 if sale:ids=f.offers(g)
 else:
  for row in dept.items:ids.append(row.id)
 g.panel(926,466,"Daily deals" if sale else _place(f.section),"play_market")
 g.button(443,12,101,45,"Guide",C+"map",g.PAPER,"compass",16)
 if not sale:g.button(554,12,104,45,"Take me",C+"guide:"+str(f.section),g.MINT,"compass",16)
 else:g.button(554,12,104,45,"Bag",C+"bag",g.MINT,"play_market",16)
 g.button(668,12,185,45,_cart(g,f),C+"cart",g.TEAL,"play_market",16)
 for j in range(mini(8,ids.size()-8*f.page)):
  var id=ids[8*f.page+j]
  var row=Catalog.item(id)
  var x=22+223*(j%4)
  var y=68+165*(j/4)
  var box=g.rect(x,y,213,155)
  var qty=int(f.cart.get(id,0))
  var left=Catalog.available(g.s,id)-qty
  var price=Catalog.price(g.s,id)
  g.card(box,g.PAPER,16,2)
  g.hit(box,C+"item:"+id)
  g.card(g.rect(x+7,y+7,87,91),TINT[row.aisle],13,0)
  _picture(g,id,x+7,y+9,87)
  g.txt(row.zh,x+103,y+35,18,g.INK,0,102)
  g.txt(row.unit,x+103,y+67,16,g.SLATE,0,103)
  g.txt("$%d"%price,x+13,y+125,24,g.CORAL if price<row.price else g.TEAL,0,47)
  if price<row.price:
   g.card(g.rect(x+6,y+5,40,22),g.CORAL,8,0)
   g.txt("Sale",x+26,y+16,13,g.WHITE,1,36)
  g.txt("Cart ×%d"%qty if qty>0 else "%d left"%left,x+64,y+125,15,g.SLATE,0,79)
  g.button(x+151,y+102,54,45,"+" if left>0 else "Sold out",C+"add:"+id if left>0 else "",g.MINT if left>0 else g.PALE,"",25 if left>0 else 14)
 if sale:_pager(g,f,ids.size(),8,22,405)
 else:
  g.button(22,405,110,44,"Daily deals",C+"deals",g.PALE,"",16)
  g.button(142,405,103,44,"Recipes",C+"recipes",g.PAPER,"book",16)
 g.txt(f.note if f.note!="" else "Tap for 3D view and questions",498,427,17,g.TEAL if f.note!="" else g.SLATE,1,474)
 g.button(757,405,147,44,"Ask Kai",C+"ask",g.NAVY,"chat",17)

func sample(row):
 return "How much is "+Catalog.spoken(row)+"?"

func _item(g,f):
 var row=Catalog.item(f.selected)
 var dep=Catalog.departments()[row.aisle]
 var price=Catalog.price(g.s,row.id)
 var qty=int(f.cart.get(row.id,0))
 var left=Catalog.available(g.s,row.id)-qty
 g.panel(926,466,"Aisle %02d   /   %s"%[row.aisle+1,dep.en],"play_market")
 g.button(666,12,186,45,_cart(g,f),C+"cart",g.TEAL,"play_market",16)
 g.card(g.rect(22,69,360,376),TINT[row.aisle],19,1)
 if is_instance_valid(f.stock.preview):
  g.ui.draw_texture_rect(f.stock.preview.get_texture(),g.rect(39,67,326,326),false)
 else:_picture(g,row.id,52,83,300)
 g.button(38,382,71,47,"←",C+"rotate:-1",g.PAPER,"",22)
 g.txt("3D  ·  Rotate",202,405,16,g.SLATE,1,174)
 g.button(295,382,71,47,"→",C+"rotate:1",g.PAPER,"",22)
 g.txt(row.en,408,99,31,g.INK,0,362)
 g.txt("In bag  × %d"%Catalog.owned(g.s,row.id),409,141,18,g.SLATE,0,318)
 g.txt("$%d"%price,891,102,35,g.TEAL,2,98)
 g.txt("Sale  ·  Was $%d"%row.price if price<row.price else row.unit,892,142,17,g.SLATE,2,147)
 g.button(403,176,499,58,sample(row),C+"listen",g.PAPER,"sound",19)
 var use="Use at home" if row.aisle>=10 else ("Energy +%d"%row.energy if row.energy>0 else "Ingredient")
 g.txt("%s    ·    %d left    ·    Cart %d"%[use,left,qty],409,264,17,g.SLATE,0,484)
 g.button(404,297,60,49,"−",C+"less",g.PAPER,"",24)
 g.txt(str(f.amount if left>0 else 0),504,321,21,g.INK,1,68)
 g.button(544,297,60,49,"+",C+"more",g.PAPER,"",24)
 g.button(648,297,253,49,"Guide me there",C+"find",g.MINT,"compass",17)
 if f.note!="":g.txt(f.note,654,368,16,g.CORAL,1,481)
 g.button(403,388,499,55,"Add to cart   ·   $%d"%(price*f.amount) if left>0 else "Empty shelf",C+"add" if left>0 else "",g.TEAL if left>0 else g.PALE,"play_market",20)

func _basket(g,f):
 g.panel(926,466,"Cart","play_market")
 g.button(534,12,144,45,"Store guide",C+"map",g.PAPER,"compass",16)
 g.button(688,12,164,45,"My bag",C+"bag",g.MINT,"play_market",16)
 if f.cart.is_empty():
  _picture(g,"apple",343,97,125)
  _picture(g,"croissant",431,108,125)
  g.txt("Empty cart",463,268,25,g.INK,1)
  g.button(251,327,201,54,"12 aisles",C+"map",g.TEAL,"compass")
  g.button(474,327,201,54,"Daily deals",C+"deals",g.GOLD)
  return
 var keys=f.cart.keys()
 for j in range(mini(5,keys.size()-f.page*5)):
  var id=keys[f.page*5+j]
  var row=Catalog.item(id)
  var y=68+63*j
  var price=Catalog.price(g.s,id)
  g.card(g.rect(22,y,882,57),g.PAPER,13,1)
  _picture(g,id,33,y+1,54)
  g.txt(row.zh,103,y+28,18,g.INK,0,151)
  g.txt("Aisle %02d"%(row.aisle+1),264,y+28,17,g.SLATE,0,218)
  g.txt("$%d"%price,513,y+28,18,g.SLATE,1,66)
  g.button(585,y+6,56,45,"−",C+"less:"+id,g.PALE,"",22)
  g.txt(f.cart[id],676,y+28,18,g.INK,1,60)
  g.button(711,y+6,56,45,"+",C+"more:"+id,g.MINT,"",22)
  g.txt("$%d"%(price*f.cart[id]),879,y+28,20,g.TEAL,2,100)
 if keys.size()>5:_pager(g,f,keys.size(),5,22,398)
 else:g.button(22,398,152,44,"Keep shopping",C+"map",g.PAPER,"compass")
 g.txt(f.note if f.note!="" else "%d / 40 items   ·   Total $%d"%[Catalog.count(f.cart),Catalog.total(g.s,f.cart)],431,419,20,g.CORAL if f.note!="" else g.INK,1,399)
 g.button(652,393,252,55,"Review & pay" if f.floor.nearest(g.pos)==12 else "Find checkout",C+"review",g.TEAL,"cash",19)

func _counter(g,f):
 var done=f.mode=="receipt"
 var ticket=f.receipt if done else f.offer
 var items=ticket.items
 var saved=-ticket.sum
 for id in items:saved+=Catalog.item(id).price*items[id]
 g.panel(926,466,"Receipt" if done else "Checkout","cash")
 g.card(g.rect(23,71,360,371),g.PAPER,20,1)
 g.txt("FRESH MARKET",203,116,25,g.TEAL,1,302)
 g.txt("%d types   ·   %d items"%[items.size(),Catalog.count(items)],203,162,17,g.SLATE,1,305)
 for i in mini(4,items.size()):
  var x=203-mini(4,items.size())*37+i*74
  _picture(g,items.keys()[i],x,193,73)
 g.txt("$%d"%ticket.sum,203,316,46,g.INK,1,314)
 g.txt("Saved $%d"%saved,203,394,18,g.TEAL,1,305)
 if done:
  g.txt("Here's your receipt.",418,124,27,g.INK,0,464)
  g.txt("Have a lovely day!",418,166,23,g.TEAL,0,464)
  g.txt(("Card" if ticket.card else "Cash")+"Paid. Items in bag.",418,221,18,g.SLATE,0,462)
  g.button(412,298,483,58,"View bag",C+"bag",g.TEAL,"play_market",19)
  g.button(412,375,483,58,"Keep browsing",C+"done",g.MINT,"compass",19)
 else:
  g.txt("Your total is $%d."%ticket.sum,418,121,27,g.INK,0,464)
  g.txt("Cash or card?",418,170,26,g.TEAL,0,464)
  g.txt(f.note if f.note!="" else "Choose how to pay",418,228,18,g.CORAL if f.note!="" else g.SLATE,0,464)
  g.button(412,298,483,58,"Cash    ·    $%d left"%g.s.cash,C+"cash",g.TEAL,"cash",19)
  g.button(412,375,483,58,"Card    ·    $%d left"%g.s.bank,C+"card",g.NAVY,"",19)

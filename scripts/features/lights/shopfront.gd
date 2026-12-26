extends "res://scripts/features/lights/shopfront_book.gd"

const Art=preload("res://scripts/features/lights/shopfront_art.gd")
const Desk=preload("res://scripts/features/lights/desk.gd")
const U=B.UI
const SHOPS=B.SHOPS
const JOBS=B.JOBS
const SPECIALIST=B.SPECIALIST
const MINT="b3e5d1"
const BLUE="cce6f0"
const BRICK="a8483e"
const BG="f5e7cb"
const TABS=["Shops","Display","Counter","Ledger","Sign"]
var hot=[]
var shop=0
var mode=0
var picked=0
var branch={}
var store={}
var visitor={}
var moving=false
var pointer=Vector2.ZERO
var receipt=""
var draft_mark=0
var draft_style=0

const Stage=preload("res://scripts/features/lights/shopfront_stage.gd")
var stage

func mount(_h,g):
 stage=Stage.new()
 stage.mount(g)

func release():
 if stage:stage.release()
 stage=null

func start(h):
 var owned=stores(h.s)
 if not owned.is_empty():select(h,int(owned.keys()[0]))

func select(h,id):
 shop=int(id)
 store=stores(h.s).get(str(shop),{})
 if store.is_empty():
  mode=-1
  return
 branch=h.data.get_or_add(str(shop),new_counter())
 mode=1
 picked=0
 receipt=""

func tick(_h,_dt):pass

func input(h,kind,p):
 if moving:
  pointer=p
  if kind=="move":return
  moving=false
  if kind=="up":
   for b in hot:
    if b[1]=="pay" and b[0].has_point(p):
     pay(h,b[2])
     break
  return
 if kind!="down":return
 for b in hot:
  if not b[0].has_point(p):continue
  var v=b[2]
  match b[1]:
   "shop":select(h,v)
   "tab":
    mode=v
    if mode==2:picked=-1
    elif mode==1:picked=maxi(0,picked)
    elif mode==4:
     draft_mark=int(branch.get("mark",0))
     draft_style=int(store.style)
   "mark":draft_mark=v
   "color":draft_style=v
   "sign":
    if draft_style!=store.style and not h.sim.pay(15):return h.toast("A new awning costs $15")
    store.style=draft_style
    branch.mark=draft_mark
    h.save()
    mode=1
    picked=maxi(0,picked)
   "open":
    var desk=Desk.new()
    desk.open(h.sim,"business",B)
    desk.game.shop=shop
    desk.game.launch(desk)
    if desk.message!="":h.toast(desk.message)
    else:select(h,shop)
   "choose":picked=v
   "order":
    var error=order(h.sim,shop,picked,v)
    if error!="":h.toast(error)
    elif stage:
     stage.incoming=picked
     stage.bought=h.time
     stage.added=v
   "price":
    if picked:branch.price[picked-1]=v
    else:store.price=v
    h.save()
   "slot":
    var old=slot_for(branch,picked)
    if old>=0:branch.shelf[old]=branch.shelf[v]
    branch.shelf[v]=picked
    h.save()
   "pick":
    if not stock(store,branch,v):return h.toast("Use Display to restock")
    picked=v
    moving=true
    pointer=p
    return
   "pay":pay(h,v)
   "pass":pay(h,-1)
  hot.clear()
  return

func pay(h,kind):
 if kind>=0 and picked<0:return h.toast("Choose an item first")
 var error=resolve(h.sim,shop,visitor,-1 if kind<0 else picked,kind==1)
 if error!="":return h.toast(error)
 if stage:stage.depart(h,picked,kind)
 receipt="Passed  ·  5 min" if kind<0 else "Sold to "+h.sim.PEOPLE[visitor.who]+"  ·  $%d"%branch.sales[0][3]
 picked=-1
 hot.clear()

func button(h,x,y,w,height,text,op,v,bg=U.MILK,size=18):
 h.btn(x,y,w,height,text,bg,U.PAPER if bg==U.TEAL else U.INK,size)
 hot.append([Rect2(x,y,w,height),op,v])

func draw(h):
 hot.clear()
 h.box(0,0,1000,450,BG)
 if mode<=0:
  if mode==0:
   h.text("Choose a storefront",185,34,26,U.INK,347)
   h.text("Each shop has four products and three display slots.",618,35,18,U.TEAL,495)
   h.text("$%d"%h.s.cash,925,34,21,U.INK,105)
   U.shops(h,self,stores(h.s))
   for i in 10:hot.append([U.slot(i),"shop",i])
  else:
   button(h,16,12,144,48,"All shops","tab",0)
   h.text("Open a "+B.SHOPS[shop][0],502,35,25,U.INK)
   h.text("Cash  $%d"%h.s.cash,875,35,20,U.TEAL)
   U.quote(h,self)
   hot.append([Rect2(390,337,205,68),"tab",0])
   hot.append([Rect2(610,337,333,68),"open",null])
  return
 for i in TABS.size():
  button(h,14+i*114,10,106,48,TABS[i],"tab",i,U.TEAL if mode==i else U.MILK)
 h.text(sign_name(branch.get("mark",0)),694,34,22,U.INK,206)
 h.box(808,10,178,48,U.INK,15)
 h.text("Cash  $%d"%h.s.cash,897,34,20,U.GOLD,159)
 visitor=customer(h.s,shop)
 match mode:
  1:display(h)
  2:counter(h)
  3:ledger(h)
  4:signboard(h)

func display(h):
 h.box(14,73,475,363,"286358",19)
 h.text("Stockroom",107,99,21,U.MILK)
 var next="Next   ·   "+goods(shop,visitor.item)[0] if not visitor.is_empty() else "Closed for today"
 h.text(next,343,99,17,U.GOLD,248)
 if stage:stage.stock_area(h,self)
 else:
  for i in 4:
   var x=27+i%2*229
   var y=124+i/2*154
   var slot=slot_for(branch,i)
   button(h,x,y,219,143,"","choose",i,"ffe2a0" if picked==i else U.MILK)
   Art.draw_item(h,shop,i,x+54,y+67)
   h.text(goods(shop,i)[0],x+150,y+31,19,U.INK,126)
   h.text("$%d each"%retail(store,branch,shop,i),x+150,y+63,17,U.TEAL,115)
   var qty=stock(store,branch,i)
   h.text("%d in stock"%qty,x+150,y+91,16,U.INK if qty else BRICK,115)
   h.text("Shelf %d"%(slot+1) if slot>=0 else "In storage",x+110,y+123,16,U.TEAL if slot>=0 else BRICK)
 h.box(503,73,483,363,U.MILK,19)
 var item=goods(shop,picked)
 var price=retail(store,branch,shop,picked)
 h.text(item[0],626,101,22,U.INK,217)
 h.text("Cost $%d   ·   Margin $%d"%[item[1],price-item[1]],856,101,17,U.TEAL if price>=item[1] else BRICK,226)
 for j in 2:
  var amount=[1,3][j]
  button(h,517+j*231,124,223,53,"Buy %d   ·   $%d"%[amount,item[1]*amount],"order",amount,MINT)
 h.text("Shelf price   ·   A stocked discount attracts a visitor",744,202,17,U.INK,447)
 for j in 5:
  var tag=item[2]+2*(j-2)
  button(h,517+j*92,224,85,49,"$%d"%tag,"price",j-2,U.GOLD if tag==price else BG)
 h.text("Choose a display slot to place or swap",745,302,17,U.TEAL)
 for j in 3:
  var p=int(branch.shelf[j])
  var x=517+j*154
  button(h,x,326,146,95,"","slot",j,U.GOLD if picked==p else BLUE)
  h.text("Shelf %d"%(j+1),x+73,349,16,U.TEAL)
  h.text(goods(shop,p)[0],x+73,391,18,U.INK,135)

func counter(h):
 if stage:stage.counter(h,self)
 else:Art.shelf(h,self)
 if visitor.is_empty():
  h.box(554,73,432,363,U.MILK,20)
  U.storefront(h,770,242,1.47,int(store.style),shop,true)
  h.text("Closed for today",770,283,25,U.INK)
  h.text("New visitors will arrive tomorrow.",770,324,18,U.TEAL)
  button(h,580,358,380,56,"Review sales","tab",3,U.GOLD)
  return
 var c=visitor
 h.box(554,73,432,363,U.MILK,20)
 h.dot(626,142,52,MINT)
 h.face(c.who,626,142,98)
 h.text(h.sim.PEOPLE[c.who],825,111,24,U.INK,261)
 h.text("Visitor %d of %d"%[c.index+1,c.limit],825,145,18,U.TEAL)
 h.text("Please gift-wrap it." if c.gift else "No wrapping, please.",825,176,17,BRICK)
 h.box(570,206,400,70,BG,14)
 h.text(goods(shop,c.item)[0]+"   ·   Budget $%d"%c.budget,770,226,21,U.INK,379)
 var price=retail(store,branch,shop,c.item)
 var amount=mini(price,c.budget)
 var text="Shelf $%d   ·   Accept $%d instead?"%[price,amount] if price>amount else "Tap or drag the item to a bag"
 if slot_for(branch,c.item)<0 or not stock(store,branch,c.item):text="Use Display to buy or place this item"
 elif picked>=0 and picked!=c.item:text="Please pick "+goods(shop,c.item)[0]
 h.text(text,770,257,17,U.TEAL,372)
 for i in 2:
  var x=569+i*205
  button(h,x,289,195,77,"","pay",i,U.GOLD if i==int(c.gift) else BLUE)
  h.text(("Wrap" if i else "Bag")+"   $%d"%(amount+3*int(i and c.gift)),x+98,311,21,U.INK)
  h.text("15 min" if i else "10 min",x+98,345,16,U.TEAL)
 button(h,569,379,400,44,"Pass   ·   5 min","pass",null,BG,16)
 if moving and (not stage or not stage.rect.has_point(pointer)):Art.draw_item(h,shop,picked,clampf(pointer.x,50,950),clampf(pointer.y,46,402))

func ledger(h):
 h.box(14,73,300,363,U.INK,19)
 h.text("All sales",164,107,23,U.GOLD)
 if stage:stage.shop(h,self,Rect2(32,131,263,94),int(store.style))
 else:U.storefront(h,164,218,1.,int(store.style),shop,true)
 h.text("%d sold"%store.sold,164,250,23,U.MILK)
 h.text("Net   $%d"%store.profit,164,293,24,U.GOLD,276)
 h.text("Includes Jobs & Shops",164,342,17,MINT)
 h.text("Excludes setup and decor",164,373,16,MINT)
 h.text("Next sale fees   $%d"%overhead(h.s,shop),164,406,16,U.PAPER)
 h.box(327,73,659,363,U.MILK,19)
 h.text("Last eight counter sales",508,102,21,U.TEAL,327)
 for j in 3:h.text(["Paid","Fees","Net"][j],762+j*84,102,17,U.INK)
 if branch.sales.is_empty():
  h.text("No counter sales yet",655,208,24,U.INK)
  button(h,456,267,401,58,"Meet your first visitor","tab",2,U.GOLD)
 for i in branch.sales.size():
  var r=branch.sales[i]
  var y=148+i*37
  h.line(341,y-20,967,y-20,"e6d7c9")
  h.text("Day %d"%r[0],381,y,16,U.TEAL,75)
  h.text(h.sim.PEOPLE[r[1]],484,y,17,U.INK,108)
  var item=goods(shop,int(r[2]))
  h.text(item[0]+("  ★" if r[5] else ""),636,y,17,U.INK,146)
  for j in 3:h.text("$%d"%[r[3],r[4],r[3]-item[1]-r[4]][j],762+j*84,y,17,U.TEAL if j==2 else U.INK,78)

func sign_name(mark):
 return (SIGNS[mark]+" " if mark else "")+SHOPS[shop][0]

func signboard(h):
 var changed=store.style!=draft_style
 if stage:stage.shop(h,self,Rect2(14,73,430,362),draft_style)
 else:
  h.box(14,73,430,362,"a3d9de",20)
  h.dot(373,140,38,"fff2bd")
  for dx in [0,280]:
   h.oval(81+dx,195,41,11,"e3f4ec")
   h.oval(65+dx,186,19,12,"e3f4ec")
  h.box(14,303,430,132,"91c387",18)
  h.box(14,324,430,111,"e7bd85",17)
  U.storefront(h,229,335,1.91,draft_style,shop,true)
 h.box(40,352,378,62,U.SEAS[draft_style],16)
 h.text(sign_name(draft_mark),229,382,27,U.MILK,355)
 h.box(457,73,529,362,U.MILK,20)
 h.text("Name your shop",722,102,24,U.INK)
 for j in SIGNS.size():
  button(h,471+j%3*169,131+(j/3)*62,161,52,SIGNS[j] if j else "Original","mark",j,U.GOLD if draft_mark==j else BG,17)
 h.text("Pick an awning   ·   Color changes cost $15",722,273,18,U.TEAL,488)
 for j in U.SEAS.size():
  var x=474+j*125
  h.btn(x,298,119,51,U.STYLES[j],U.SEAS[j],U.MILK,16)
  if draft_style==j:h.box(x+15,342,89,4,U.GOLD,2)
  hot.append([Rect2(x,298,119,51),"color",j])
 button(h,472,369,498,51,"Install sign   ·   $15" if changed else "Install sign   ·   Free","sign",null,U.GOLD)

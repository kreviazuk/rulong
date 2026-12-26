extends "res://scripts/features/lights/islet_book.gd"
const Art=preload("res://scripts/features/lights/islet_art.gd")
var tab=0
var lot=1
var mode=""
var guest=-1
var planned=0
var review=[]
var page=0

func start(_h):pass

func back(_h):
 if mode!="" or guest!=-1:
  mode=""
  guest=-1
  hot=[]
  return true
 return false

func act(h,op,value):
 if op=="buy":
  if buy(h):h.toast("Pearl Island is open. Meet your guests at Check-in.")
  return
 var d=h.data
 if d.is_empty():return
 match op:
  "tab":
   tab=value
   mode=""
   guest=-1
   page=0
  "cancel":back(h)
  "lot":
   if mode=="move":
    if swap(h,lot,value):
     mode=""
     lot=value
    return
   if tab==1 and guest>=0:
    h.until=0.
    if occupied(d,h.s.day,value)>=0:return h.toast("This room is occupied.")
    if not room(d.lots[value]):return h.toast("Pick a free hut or villa.")
    lot=value
    mode="offer"
   elif tab==0:
    lot=value
    mode=""
  "plan":
   if tab==0 and mode=="" and not d.lots[lot]:
    planned=value
    mode="build"
  "upgrade":
   if tab==0 and mode=="" and d.lots[lot]:
    planned=kind(d.lots[lot])
    mode="build"
  "move":mode="move"
  "remove":
   mode="build"
   planned=0
  "confirm":
   if mode=="build" and construct(h,lot,planned):mode=""
  "guest":
   if tab==1 and booked(d,h.s.day,value)<0:
    guest=value
    mode="choose"
  "rate":
   if tab==1 and d.rate!=value:
    d.rate=value
    h.save()
  "check":
   if mode=="offer" and guest>=0 and welcome(h,guest,lot):
    review=d.sales.back()
    guest=-1
    mode="review"
  "page":page=posmod(page+value,maxi(1,d.sales.size()))

func _text(h,t,y,size=18,color=INK):
 h.text(t,805,y,size,color,326)

func _call(h,y,label_,action,value=null,c=GOLD):
 button(h,643,y,324,53,label_,action,value,c,18)

func _intro(h):
 h.box(639,25,332,89,TEAL,18)
 _text(h,"PEARL ISLAND",56,27,MILK)
 _text(h,"Your own seaside resort",88,18,"d4efe1")
 _text(h,"12 plots   ·   8 ways to build",148,22)
 _text(h,"Start with a hut, a tea house",186)
 _text(h,"and a shady palm grove.",211)
 _text(h,"Open Check-in to welcome guests.",250,18,TEAL)
 _text(h,"Your home stays where it is.",277,17,TEAL)
 h.box(643,302,324,46,PAPER,12)
 _text(h,"Private Island owner   ·   Save $40" if style_bonus(h.s) else "Private Island owners save $40",325,16)
 _call(h,360,"Open resort   ·   $%d   ·   30 min"%fee(h.s),"buy")

func _build(h):
 var d=h.data
 var code=int(d.lots[lot])
 var type=kind(code)
 var rank=level(code)
 var busy=occupied(d,h.s.day,lot)
 if mode=="build":
  var upgrading=code!=0 and planned!=0
  var verb="Upgrade" if upgrading else ("Build" if planned else "Clear")
  _text(h,verb+"   ·   "+label(lot),119,23,TEAL)
  _text(h,NAMES[planned if planned else type],160,26)
  if planned:
   _text(h,SLOGANS[planned],198)
   _text(h,"Room   ·   +$6 per upgrade" if planned<=2 else "Wish bonus   ·   +$4 per level",233,17,TEAL)
   _text(h,"Level %d   ·   20 min"%(rank+1),273,18)
  else:
   _text(h,"Return this plot to sand?",201)
   _text(h,"No refund   ·   20 min",237,18,CORAL)
  var fee_=upgrade(code) if upgrading else COSTS[planned]
  _call(h,296,verb+("   ·   $%d"%fee_ if fee_ else " this plot"),"confirm")
  _call(h,362,"Cancel","cancel",null,MINT)
  return
 if mode=="move":
  _text(h,"Moving "+NAMES[type],128,24,TEAL)
  _text(h,"Choose a plot on the island.",190,19)
  _text(h,"Pick another building to swap.",225)
  _text(h,"10 min   ·   No charge",281,18,TEAL)
  _call(h,361,"Cancel move","cancel",null,MINT)
  return
 if not code:
  _text(h,label(lot)+"    ·    Choose a design",105,21,TEAL)
  for i in 8:
   var x=642+(i%2)*166
   var y=137+(i/2)*70
   button(h,x,y,159,60,"","plan",i+1,MINT if i>1 else GOLD)
   h.text(NAMES[i+1],x+80,y+20,18,INK,148)
   h.text("$%d"%COSTS[i+1],x+80,y+43,16,TEAL)
  return
 _text(h,label(lot)+"    ·    "+NAMES[type],116,24)
 _text(h,"Level %d of 3"%rank,153,18,TEAL)
 _text(h,SLOGANS[type],193)
 if busy>=0:
  _text(h,"Reserved for "+visitor(h.s.day,busy),255,19)
  _text(h,"Available again tomorrow.",294,18,TEAL)
  _call(h,360,"Today's receipts","tab",2,MINT)
  return
 _text(h,"One guest per night" if room(code) else "Next door to a room   ·   +$6 tip",222,16,TEAL)
 if rank<3:_call(h,249,"Upgrade   ·   $%d"%upgrade(code),"upgrade")
 else:_text(h,"Fully upgraded",278,19,TEAL)
 _call(h,314,"Move or swap","move",null,MINT)
 button(h,642,379,153,43,"Clear plot","remove",null,PAPER,16)
 button(h,807,379,160,43,"Check-in","tab",1,TEAL,16)

func _rates(h):
 for i in 3:button(h,642+i*111,88,104,46,RATES[i],"rate",i,TEAL if h.data.rate==i else PAPER,16)

func _desk(h):
 var d=h.data
 var day=h.s.day
 if mode=="review":
  var q=prices(review)
  _text(h,visitor(day,review[2])+"   ·   "+label(review[3]),118,24,TEAL)
  for i in 5:h.dot(737+34*i,166,10,GOLD if i<q.score else PAPER)
  _text(h,PRAISE[want(day,review[2])] if review[6] else "Thank you for the warm welcome!",214,18)
  _text(h,"Room $%d    +    Tip $%d"%[q.cost,q.tip],265)
  _text(h,"+$%d"%q.sum,307,29,TEAL)
  _call(h,362,"Back to the front desk","cancel",null,MINT)
  return
 _rates(h)
 if guest<0:
  for i in 3:
   var y=149+i*80
   var here=booked(d,day,i)
   if here<0:button(h,642,y,326,70,"","guest",i,[GOLD,MINT,"c5dfed"][i])
   else:h.box(642,y,326,70,PAPER,13)
   var name=visitor(day,i)
   h.dot(676,y+35,21,MILK)
   h.text(name.left(1),676,y+35,21,TEAL)
   h.text(name,752,y+22,18,INK,106)
   h.text("$%d max"%budget(day,i) if here<0 else label(here)+"   ·   In",886,y+22,16,TEAL,131)
   h.text(NAMES[want(day,i)],828,y+47,16,TEAL,244)
  _text(h,"Pick a guest, then a free hut or villa.",408,16,TEAL)
  return
 _text(h,visitor(day,guest)+"   ·   Up to $%d"%budget(day,guest),169,21)
 _text(h,WISHES[want(day,guest)],202,18,TEAL)
 if mode=="choose":
  _text(h,"Tap a hut or villa on the island.",262,19)
  _text(h,"Choose a room by their favorite",305,17)
  _text(h,"spot for a bigger tip.",329,17)
  _call(h,365,"Back to guests","cancel",null,MINT)
  return
 var q=prices(receipt(h.s,d,guest,lot))
 _text(h,label(lot)+"  "+NAMES[kind(d.lots[lot])]+"   ·   $%d   +   $%d tip"%[q.cost,q.tip],246,19)
 _text(h,"Weather adjustment   $%+d"%SKY_BONUS[q.sky],277,16,TEAL)
 if q.accept:_call(h,303,"Give key   ·   +$%d   ·   15 min"%q.sum,"check")
 else:_text(h,"Over budget. Try Saver or a hut.",329,18,"a23d32")
 _call(h,368,"Back to guests","cancel",null,MINT)

func _ledger(h):
 var d=h.data
 var all=totals(d)
 var today=totals(d,h.s.day)
 _text(h,"Today   ·   %d / 3 guests   ·   $%d"%[today[0],today[1]],106,20,TEAL)
 _text(h,"All stays   ·   %d guests   ·   $%d"%[all[0],all[1]],142)
 _text(h,"Built   $%d     Net   $%d"%[d.spent,all[1]-d.spent],174,18)
 _text(h,"Rating   %.1f / 5"%(float(all[2])/all[0]) if all[0] else "No reviews yet",206,18,TEAL)
 if d.sales.is_empty():
  _text(h,"Welcome your first guest",288,20,TEAL)
  _call(h,353,"Front desk","tab",1,MINT)
  return
 var sale=d.sales[d.sales.size()-1-page]
 var q=prices(sale)
 h.box(644,235,322,116,PAPER,14)
 _text(h,"Day %d   ·   %s   ·   %s"%[sale[0],visitor(sale[0],sale[2]),label(sale[3])],260,18)
 _text(h,Weather.SKY[q.sky]+"   ·   "+RATES[int(sale[5])],293,16,TEAL)
 _text(h,"$%d   +   $%d tip   ·   %d / 5"%[q.cost,q.tip,q.score],325,18)
 _text(h,"%d / %d"%[page+1,d.sales.size()],392,17)
 if page+1<d.sales.size():button(h,644,367,114,49,"Earlier","page",1,MINT)
 if page:button(h,853,367,113,49,"Later","page",-1,MINT)

func draw(h):
 hot=[]
 h.box(0,0,1000,450,"298fa7")
 Art.shore(h)
 var opening=h.data.is_empty()
 var d=initial(h.s.day) if opening else h.data
 for i in SITES:
  var p=Art.center(i)
  var selected=lot==i and ((tab==0 and not opening) or mode=="offer")
  var wish=guest>=0 and kind(d.lots[i])==want(h.s.day,guest)
  Art.tile(h,i,d.lots[i],selected,occupied(d,h.s.day,i),guest>=0,wish)
  if not opening and (tab==0 or guest>=0):hot.append([Rect2(p.x-59,p.y-47,118,92),"lot",i])
 h.box(16,9,590,48,TEAL,16)
 var sky=Weather.SKY.find(h.sim.weather())
 Weather.symbol(h,sky,45,33,16)
 h.text(h.sim.weather()+"   ·   $%+d"%SKY_BONUS[sky],161,33,17,MILK,192)
 h.text("Day %d    ·    $%d"%[h.s.day,h.s.cash],482,33,18,MILK,217)
 var tip="Starter layout" if opening else ("Tap a plot" if tab==0 else "Next day   ·   New guests")
 if mode=="move":tip="Choose a destination"
 if guest>=0:tip=label(lot)+"   /   Room offer" if mode=="offer" else "Choose a room"
 h.box(336,395,271,41,MILK,14)
 h.text(tip,471,416,17,INK,253)
 h.box(625,12,360,426,MILK,20)
 if opening:return _intro(h)
 for i in 3:button(h,639+i*113,25,107,48,["Build","Check-in","Ledger"][i],"tab",i,TEAL if i==tab else PAPER,17)
 match tab:
  0:_build(h)
  1:_desk(h)
  2:_ledger(h)

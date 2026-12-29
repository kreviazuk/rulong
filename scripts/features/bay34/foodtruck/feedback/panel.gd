extends RefCounted

const ZH = preload("res://assets/coast/bay34/foodtruck/feedback/menu.tres")
const INK = "153842"
const TEAL = "146760"
const CREAM = "fff5dc"
const PAPER = "fffaf0"
const GOLD = "ffcf64"
const MINT = "c5e9d7"
const ROSE = "a93831"
const BLUSH = "ffddbf"
const MUTED = "476766"
const SHADE = "102f39ed"
const DISH = ["Burger", "Hot dog", "Grilled corn"]
const PORTIONS = [["One burger","Two burgers"], ["One hot dog","Two hot dogs"], ["One ear of corn","Two ears of corn"]]
const TOPPINGS = ["No onions or cheese.", "Onions, but no cheese.", "Cheese, but no onions.", "Both onions and cheese."]
const LINES = {"prep":"Prep", "restock":"Restock", "cash":"Received", "change":"Change", "refund":"Refund", "timeout":"Time out"}
const VOICE = {
 "requested":"Playback requested.",
 "silent":"Silent preview. Read the captions.",
 "unavailable":"No English voice found."}
const ERRORS = {
 "budget":"Short on cash. Buy less stock.", "funds":"Not enough to restock.",
 "menu":"Pick at least one dish.", "stock":"Restock before cooking.", "full":"Stock limit reached.",
 "early":"Give it a moment.", "toppings":"Check onions and cheese.", "bag":"For here or to go?",
 "change":"Check the change.", "audit":"Cannot settle. Check the bill.", "save":"Could not save. Try settling again."}

var fingers = {}
var focus = ""
var zh = false
var paid_at = -1.0
var last_ticket = [{},{}]

func cancel():
 fingers.clear()
 focus = ""

func _hit(a, p):
 for id in a.hot:
  if a.hot[id].has_point(p):return id
 return ""

func _slot(id):
 var args = id.split(":")
 if args.size() < 2 or args[0] == "dish":return -1
 return int(args[1])

func input(h, a, kind, p, pointer):
 if kind == "cancel":
  fingers.erase(pointer)
  return
 if kind == "down":
  focus = ""
  fingers.erase(pointer)
  var id = _hit(a, p)
  if id == "":return
  var slot = _slot(id)
  var ticket = a.shop.orders[slot].get("id",0) if slot >= 0 else 0
  fingers[pointer] = {"id":id, "start":p, "pos":p, "slot":slot, "ticket":ticket}
  return
 if not fingers.has(pointer):return
 var f = fingers[pointer]
 f.pos = p
 if kind != "up":return
 fingers.erase(pointer)
 # A held item cannot be given to the next guest, even at the same grill.
 if f.slot >= 0 and a.shop.orders[f.slot].get("id",0) != f.ticket:return
 var target = _hit(a, p)
 var delta = p - f.start
 var side = ":" + str(f.slot)
 var cmd = f.id.get_slice(":",0)
 if cmd == "grill":
  if f.ticket == 0:return
  var step = a.shop.orders[f.slot].step
  if step == "front" and (target == f.id or delta.y < -25):a.command(h, "flip" + side)
  elif step == "empty" and target == f.id:a.command(h, "cook" + side)
 elif cmd in ["cook","onion","cheese"] and target == "grill" + side:a.command(h, f.id)
 elif cmd == "serve" and target == "guest" + side:a.command(h, f.id)
 elif cmd == "flip" and delta.y < -25:a.command(h, f.id)
 elif target == f.id and cmd != "guest":a.command(h, f.id)

func key(h, a, code):
 if code == KEY_L:
  a.command(h, "language")
  return
 var ids = []
 for id in a.hot:
  if id.get_slice(":",0) not in ["grill","guest"]:ids.append(id)
 if ids.is_empty():return
 if code in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_TAB]:
  var step = -1 if code in [KEY_LEFT,KEY_UP] else 1
  focus = ids[posmod(ids.find(focus)+step, ids.size())] if focus in ids else ids.front()
 elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and focus in ids:
  a.command(h, focus)

func _cn(text):
 return String(ZH.get_message(text))

func _t(text):
 return _cn(text) if zh else text

# All copy is already localized. Do not translate the spoken English twice.
func _text(h, line, x, y, px, color, width, align=0.5):
 var font = h.FONT
 var w = font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
 if w > width:
  px = maxi(10, floori(px*width/w))
  w = font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
 var at = Vector2(x-w*align, y+(font.get_ascent(px)-font.get_descent(px))*0.5)
 h.ui.draw_string(font, at.round(), line, HORIZONTAL_ALIGNMENT_LEFT, -1, px, h.ink(color))

func _btn(h, a, id, label, x, y, w, ht, bg=MINT, px=17):
 var r = mini(13, int(ht*0.36))
 if id != "":a.hot[id] = Rect2(x,y,w,ht)
 for f in fingers.values():
  if id != "" and f.id == id and a.hot[id].has_point(f.pos):
   y += 2
   break
 h.box(x,y+2,w,ht,"0218244a",r)
 h.box(x,y,w,ht,bg,r)
 _text(h,label,x+w*0.5,y+ht*0.5,px,PAPER if bg in [TEAL,SHADE,ROSE,INK,MUTED] else INK,w-10)

func _card(h,x,y,w,ht,color=CREAM):
 h.box(x,y+5,w,ht,"03182775",19)
 h.box(x,y,w,ht,color,19)

func _rule(h,x,y,w):
 for i in int(w/10):h.box(x+10*i,y,6,1.5,"b9af94")

func _icon(h,d,x,y):
 h.oval(x,y+12,21,4,"092a3833")
 match d:
  0:
   h.box(x-17,y+3,34,10,"da812d",5)
   h.box(x-19,y,38,7,"684133",3)
   for i in 5:h.dot(x-14+i*7,y,4,"73b34f")
   h.box(x-18,y-6,36,5,"cc4531",2)
   h.oval(x,y-8,17,8,"ef9e39")
   h.box(x-17,y-9,34,6,"ffbb55",3)
   for i in 4:h.oval(x-9+6*i,y-10-i%2*3,1.5,1,"fff5c7")
  1:
   h.box(x-18,y-10,36,22,"eb9840",9)
   h.box(x-21,y-6,42,12,"b53f26",6)
   for i in 8:h.line(x-14+i*3.5,y-2+4*(i%2),x-10.5+i*3.5,y+2-4*(i%2),"ffe475",2.5)
  2:
   h.line(x-15,y,x-21,y,"908651",4)
   h.oval(x-12,y+5,9,5,"65a044")
   h.oval(x-12,y-6,9,5,"7ab95a")
   h.box(x-14,y-10,32,20,"ec9926",9)
   for i in 6:
    for j in 3:h.box(x-12+i*5,y-7+j*5,4,4,"fff19a" if j==0 else "ffcf49",1)

func _menu(h,a):
 var x = a.field.position.x+20
 var y = (a.field.size.y-430)*0.5
 var prep = a.phase=="prep"
 var daily = _t(DISH[a.Shop.special(a.service_day())])
 var portions = a.Shop.forecast(a.service_day(),a.menu,a.rush)
 _card(h,x,y,318,430)
 h.box(x,y,318,68,INK,19)
 h.box(x,y+39,318,21,INK)
 for i in 14:
  h.box(x+12+i*21,y+56,21,15,"d4543e" if i%2==0 else "ffdb9a",6)
  h.box(x+12+i*21,y+56,21,7,"d4543e" if i%2==0 else "ffdb9a")
 _text(h,_t("Stock the truck" if prep else "Food Truck"),x+159,y+30,25,GOLD,288)
 if not prep:
  _btn(h,a,"practice",_t("Practice"),x+14,y+87,141,41,TEAL if not a.rush else MINT)
  _btn(h,a,"rush",_t("Dinner rush"),x+163,y+87,141,41,TEAL if a.rush else MINT)
  _text(h,_t("6 guests  ·  Hot grill" if a.rush else "4 guests  ·  Gentle heat"),x+159,y+149,16,MUTED,280)
  _rule(h,x+15,y+166,290)
  var feature = ("今日热卖  %s    ·    多选有双份单" if zh else "Today's pick  %s   ·   Mix for doubles")%daily
  _text(h,feature,x+159,y+186,16,INK,286)
  for i in 3:
   var dy = y+225+i*51
   var included = i in a.menu
   _btn(h,a,"dish:"+str(i),"",x+14,dy-22,290,44,PAPER if included else "e5dfcd")
   _icon(h,i,x+46,dy)
   _text(h,_t(DISH[i]),x+78,dy,17,INK,95,0)
   if included:_text(h,"×%d"%portions[i],x+190,dy,16,MUTED,32)
   _text(h,"$%d"%a.shop.PRICE[i],x+230,dy,18,TEAL,50)
   h.dot(x+277,dy,11,TEAL if included else "a49f8e")
   if included:
    h.line(x+271,dy,x+276,dy+4,PAPER,2.5)
    h.line(x+276,dy+4,x+283,dy-5,PAPER,2.5)
   else:h.dot(x+277,dy,9,PAPER)
 else:
  _text(h,_t("Portions per dish"),x+159,y+96,18,INK,270)
  _btn(h,a,"less","-",x+60,y+115,56,42,MINT,24)
  _btn(h,a,"more","+",x+202,y+115,56,42,MINT,24)
  _text(h,str(a.units),x+159,y+136,25,TEAL,70)
  for i in a.menu.size():
   var dish = a.menu[i]
   var dy = y+194+i*41
   _icon(h,dish,x+42,dy)
   _text(h,_t(DISH[dish]),x+74,dy,16,INK,105,0)
   _text(h,"%d × $%d"%[a.units,a.shop.COST[dish]],x+290,dy,18,MUTED,95,1)
  _rule(h,x+15,y+299,290)
  _text(h,_t("Prep cost"),x+25,y+320,18,INK,156,0)
  _text(h,"$%d"%a.prep_cost(),x+291,y+320,20,ROSE,81,1)
  var demand = []
  for dish in a.menu:demand.append(_t(DISH[dish])+" ×%d"%portions[dish])
  _text(h,("预计  " if zh else "Demand  ")+" · ".join(demand),x+159,y+347,15,MUTED,285)
 _btn(h,a,"open" if prep else "prepare",_t("Open the window" if prep else "Prep ingredients"),x+14,y+366,290,49,GOLD,20)

func _sentence(o, chinese=false):
 var dish = PORTIONS[o.dish][o.qty-1]
 var style = " to go, please." if o.bag else " for here, please."
 var extras = TOPPINGS[int(o.original_onion)+int(o.original_cheese)*2]
 var edit = ""
 if o.changed:
  if o.onion != o.original_onion:edit = "Actually, no onions!"
  elif o.cheese:edit = "Wait, add cheese!"
  else:edit = "Actually, no cheese!"
 if chinese:return [_cn(dish)+_cn(style),_cn(extras),_cn(edit) if edit!="" else ""]
 return [dish+style,extras,edit]

func spoken(order) -> String:
 return " ".join(_sentence(order)).strip_edges()

func _ticket(h,a,s,o,x,y,w):
 var id = ":"+str(s)
 var mid = x+w/2.0
 var line = _sentence(o)
 var urgent = o.limit-o.wait < 20
 _card(h,x,y,w,198)
 _icon(h,o.dish,x+34,y+24)
 _text(h,"#%02d  ·  $%d"%[o.id,o.price],x+61,y+24,17,INK,94,0)
 _text(h,"%ds"%ceili(o.limit-o.wait),x+w-14,y+24,16,ROSE if urgent else MUTED,48,1)
 h.box(x+12,y+46,w-24,5,"ddcfb7",2)
 h.box(x+12,y+46,(w-24)*(1.-o.wait/o.limit),5,ROSE if urgent else TEAL,2)
 _text(h,line[0],mid,y+71,16,INK,w-12)
 if o.changed:
  # Highlight only the new words. A short ingredient key below the quote
  # shows which part of the original order still applies.
  h.box(x+7,y+85,w-14,29,BLUSH,8)
  _text(h,line[2],mid,y+99,17,ROSE,w-20)
  var onion = ("+ " if o.onion else "- ")+_t("Onions")
  var cheese = ("+ " if o.cheese else "- ")+_t("Cheese")
  _text(h,onion,mid-w/4.,y+129,15,TEAL if o.onion else MUTED,w/2.-12)
  _text(h,cheese,mid+w/4.,y+129,15,TEAL if o.cheese else MUTED,w/2.-12)
 else:
  _text(h,line[1],mid,y+96,16,INK,w-12)
  _rule(h,x+11,y+124,w-22)
 _btn(h,a,"read"+id,_t("Read again"),x+9,y+147,w-100,40,TEAL,15)
 _btn(h,a,"refund"+id,_t("Refund"),x+w-85,y+147,76,40,BLUSH,15)

func _cook(h,a,s,o,x,y,w):
 var side = ":"+str(s)
 var step = o.step
 var mid = x+w/2.0
 var half = (w-28)/2.0
 var left = x+10
 var right = mid+4
 var primary = y+102
 var stock = a.shop.stock[o.dish]
 var enough = stock >= o.qty
 _card(h,x,y,w,157,SHADE)
 if step == "empty":
  _text(h,_t("Stock %d")%stock,x+47,y+29,16,CREAM if enough else GOLD,77)
  _btn(h,a,"restock"+side,_t("Restock  +1")+"  $%d"%a.shop.COST[o.dish],x+91,y+9,w-100,40,MINT if enough else GOLD,15)
  _text(h,_t("Tap or drag to the grill." if enough else "Restock before cooking."),mid,y+77,16,CREAM,w-16)
  _btn(h,a,"cook"+side,"",left,primary,w-20,44,GOLD if enough else MINT)
  _icon(h,o.dish,x+40,primary+22)
  _text(h,"%d × "%o.qty+_t(DISH[o.dish]),mid+22,primary+22,17,INK,w-80)
 elif step == "packed":
  _text(h,_t("Bill $%d   ·   Paid $%d")%[o.price,o.tender],mid,y+21,18,GOLD,w-15)
  _text(h,_t("Give change and serve"),mid,y+50,17,CREAM,w-12)
  _text(h,_t("Tap or drag change to the guest."),mid,y+77,15,MINT,w-12)
  var col = (w-16)/5.
  for i in 5:_btn(h,a,"serve"+side+":"+str(i),"$"+str(i),x+10+i*col,primary,col-4,44,GOLD,16)
 elif step == "burnt":
  _text(h,_t("Burnt"),mid,y+30,22,GOLD,w-15)
  _text(h,_t("Stock %d")%stock,mid,y+70,17,CREAM,w-15)
  _btn(h,a,"discard"+side,_t("Remake"),left,primary,w-20,44,GOLD,19)
 else:
  var flip = step=="front"
  var ready = o.heat>=o.turn
  var title = ("Flip now" if flip else "Pack now") if ready else ("Side one" if flip else "Side two")
  var seconds = (o.burn if ready else o.turn)-o.heat
  var pending = step=="ready" and not o.changed and o.change_at>o.wait
  if pending:
   title = "Confirming order"
   seconds = o.change_at-o.wait
  _text(h,_t(title)+"   %.1fs"%seconds,mid,y+19,16,GOLD if ready else CREAM,w-12)
  h.box(left,y+36,w-20,7,"75918c",3)
  h.box(left,y+36,(w-20)*o.heat/o.burn,7,"f57552" if seconds<1.5 and ready else GOLD,3)
  var mark = left+(w-20)*o.turn/o.burn
  h.line(mark,y+33,mark,y+46,PAPER,2)
  _btn(h,a,"onion"+side,("+ " if o.add_onion else "")+_t("Onions"),left,y+52,half,41,GOLD if o.add_onion else MUTED,15)
  _btn(h,a,"cheese"+side,("+ " if o.add_cheese else "")+_t("Cheese"),right,y+52,half,41,GOLD if o.add_cheese else MUTED,15)
  if flip:
   _btn(h,a,"flip"+side,_t("Tap or swipe up to flip."),left,primary,w-20,44,GOLD if ready else MINT,16)
  elif pending:
   _text(h,_t("Wait for the guest to finish."),mid,primary+22,15,GOLD,w-12)
  elif step=="ready":
   _btn(h,a,"pack"+side+":1",_t("To go"),left,primary,half,44,MINT,16)
   _btn(h,a,"pack"+side+":0",_t("For here"),right,primary,half,44,MINT,16)
  else:_text(h,_t("Check the toppings."),mid,primary+22,16,CREAM,w-12)

# Keep a short, silent receipt at the vacant window while a guest leaves.
func _departure(h,a,s,x,w):
 var note = last_ticket[s]
 if note.is_empty() or a.clock-note.time > 2.3:return
 for k in range(a.shop.ledger.size()-1,-1,-1):
  var row = a.shop.ledger[k]
  if row.id != note.id:continue
  var sold = row.kind=="change"
  var message = _t("Thank you!" if sold else LINES[row.kind])
  _card(h,x,64,w,56,MINT if sold else BLUSH)
  _text(h,"#%02d   "%row.id+message+"   $%d"%(note.price if sold else -row.amount),
   x+w/2.,92,16,TEAL if sold else ROSE,w-18)
  return

func _live(h,a):
 var edge = a.field.position.x+14
 var width = clampf(a.field.size.x*0.213,218.,248.)
 _btn(h,a,"stop" if a.shop.accepting else "",_t("Stop orders" if a.shop.accepting else "Last orders"),edge,10,132,41,GOLD if a.shop.accepting else SHADE,16)
 h.box(edge+140,10,113,41,SHADE,13)
 _text(h,_t("Served %d")%a.shop.served,edge+196,30,16,CREAM,102)
 for s in 2:
  var o = a.shop.orders[s]
  var x = edge if s==0 else a.field.end.x-14-width
  if o.is_empty():
   _departure(h,a,s,x,width)
   continue
  last_ticket[s] = {"id":o.id, "price":o.price, "time":a.clock}
  _ticket(h,a,s,o,x,64,width)
  _cook(h,a,s,o,x,a.field.size.y-170,width)
  for group in ["grill","guest"]:
   var center = a.stage.anchor(s,group=="guest")
   var size = Vector2(124,100)
   var area = Rect2(center-size/2.,size).intersection(a.field)
   var id = group+":"+str(s)
   a.hot[id] = area
   for f in fingers.values():
    if f.slot!=s or f.start.distance_to(f.pos)<8:continue
    var action = f.id.get_slice(":",0)
    if action not in ["cook","onion","cheese","serve"]:continue
    if (group=="guest") != (action=="serve"):continue
    h.ui.draw_arc(center,49.+3.*sin(a.clock*6.),0,TAU,48,h.ink(GOLD if area.has_point(f.pos) else PAPER),4,true)
    h.dot(f.pos.x,f.pos.y,24,CREAM)
    if action=="serve":_text(h,"$"+f.id.get_slice(":",2),f.pos.x,f.pos.y,16,INK,40)
    elif action=="cook":_icon(h,o.dish,f.pos.x,f.pos.y)
    else:_text(h,_t("Onions" if action=="onion" else "Cheese"),f.pos.x,f.pos.y,14,INK,42)

func _receipt(h,a):
 var x = a.field.position.x+18
 var y = (a.field.size.y-454)/2.
 var paid = a.phase=="paid"
 var shop = a.shop
 _card(h,x,y,368,454)
 var tip = a.market_tip()
 var heading = _t("Settled" if paid else "Closing bill")
 if tip>0:heading += ("   ·   夜市小费 +$%d" if zh else "   ·   Market tips +$%d")%tip
 _text(h,heading,x+184,y+29,21 if tip>0 else 24,TEAL,324)
 _text(h,_t("%d served   ·   %d refunded   ·   %d wasted")%[shop.served,shop.refunded,shop.wasted],x+184,y+60,15,MUTED,328)
 _rule(h,x+16,y+78,340)
 for j in a.ROWS:
  var k = j+a.page*a.ROWS
  if k>=shop.ledger.size():break
  var row = shop.ledger[k]
  var dy = y+98+j*28
  var who = "#%02d"%row.id if row.id else "-"
  _text(h,who,x+33,dy,15,MUTED,39)
  _text(h,_t(LINES[row.kind]),x+60,dy,15,INK,87,0)
  _text(h,"%d × "%row.qty+_t(DISH[row.dish]),x+156,dy,15,MUTED,118,0)
  _text(h,"%+d"%row.amount,x+349,dy,16,TEAL if row.amount>=0 else ROSE,64,1)
 _rule(h,x+16,y+256,340)
 _btn(h,a,"prev","<",x+66,y+268,60,40)
 _text(h,"%d / %d"%[a.page+1,a.pages()],x+184,y+288,17,INK,90)
 _btn(h,a,"next",">",x+242,y+268,60,40)
 h.box(x+12,y+319,344,65,INK,13)
 for k in 3:
  var cx = x+70+k*114
  _text(h,_t(["Sales","Costs","Net"][k]),cx,y+337,15,CREAM,102)
  _text(h,"$%d"%[shop.income+tip,shop.cost,shop.net+tip][k],cx,y+364,20,GOLD if k==2 else PAPER,102)
 # Never turn a second tap on the till into a new shift.
 var locked = paid and a.clock - paid_at < 0.4
 var action = "again" if paid else "settle"
 _btn(h,a,"" if locked else action,_t("Another shift" if paid else "Settle"),x+12,y+396,344,45,MUTED if locked else GOLD,19)

func _modal(h,a):
 a.hot.clear()
 h.ui.draw_rect(a.field,Color("041924a6"))
 var cy = a.field.size.y*0.5
 if a.overlay == "exit":
  _card(h,255,cy-96,490,192)
  _text(h,_t("Leave the truck?"),500,cy-55,23,INK,430)
  _text(h,_t("This shift will be discarded. Your cash stays the same."),500,cy-6,17,MUTED,451)
  _btn(h,a,"leave",_t("Leave"),275,cy+29,204,47,BLUSH)
  _btn(h,a,"back",_t("Stay"),493,cy+29,232,47,TEAL)
 else:
  var o = a.shop.orders[_slot(a.overlay)]
  var line = _sentence(o)
  var cn = _sentence(o,true)
  var status = VOICE.get(a.voice_status,"")
  _card(h,274,cy-178,452,356 if status=="" else 380)
  _text(h,"#%02d   "%o.id+_t("Customer's order"),500,cy-145,21,INK,404)
  _rule(h,296,cy-119,410)
  for i in 2:
   _text(h,line[i],500,cy-93+i*27,20,INK,410)
   _text(h,cn[i],500,cy-36+i*23,16,MUTED,410)
  if o.changed:
   h.box(291,cy+11,418,86,BLUSH,13)
   _text(h,_t("New request"),500,cy+28,15,ROSE,392)
   _text(h,line[2],500,cy+53,20,ROSE,392)
   _text(h,cn[2],500,cy+79,16,INK,392)
  else:
   _text(h,_t("Cook both sides, then choose the toppings and packaging."),500,cy+52,16,MUTED,405)
  _btn(h,a,"listen",_t("Listen"),291,cy+113,164,47,GOLD)
  _btn(h,a,"back",_t("Continue cooking"),465,cy+113,244,47,TEAL)
  if status!="":_text(h,_t(status),500,cy+180,15,MUTED,409)

func draw(h,a):
 zh = a.zh
 if a.phase != "paid":paid_at = -1.0
 elif paid_at < 0.0:paid_at = a.clock
 _btn(h,a,"language","English" if zh else _cn("Chinese"),a.field.end.x-200,10,90,41,SHADE)
 _btn(h,a,"back",_t("Back"),a.field.end.x-102,10,88,41,SHADE)
 match a.phase:
  "setup","prep":
   last_ticket[0].clear()
   last_ticket[1].clear()
   _menu(h,a)
   if a.market_rate()>0:
    var x = a.field.position.x+355
    var y = (a.field.size.y-430)*.5+30
    h.box(x,y,244,68,SHADE,16)
    _text(h,a.market_label(),x+122,y+21,18,GOLD,216)
    var note = ("每完成一单，小费 +$%d" if zh else "Tips per order served   +$%d")%a.market_rate()
    _text(h,note,x+122,y+46,15,PAPER,216)
  "review","paid":_receipt(h,a)
  _:_live(h,a)
 if a.error != "":
  var msg = _t(ERRORS.get(a.error,"Check this ticket."))
  h.box(345,10,310,42,ROSE,14)
  _text(h,msg,500,31,16,PAPER,297)
 if a.overlay!="":_modal(h,a)
 if focus in a.hot:h.ui.draw_rect(a.hot[focus].grow(3.),Color(GOLD),false,3.,true)

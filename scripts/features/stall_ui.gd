extends RefCounted
const L=preload("res://scripts/features/stall_ledger.gd")
const C="screen/stall/"
const TITLES={"hub":"Bay Bites","style":"Decor","upgrade":"Upgrade preview","supply":"Restock","quote":"Review order","reply":"Counter chat","cash":"Change","done":"Order complete","report":"Balance with Ruby","review":"Shop practice"}
const THEMES={"coral":Color("ffb19b"),"mint":Color("8cdebf"),"lemon":Color("ffd968")}

func draw(g,f):
 var data=f.ledger.read(g.sim)
 var title=TITLES[f.mode]
 if f.practice:title+="    ·    Review"
 g.panel(926,466,title,"stand")
 if f.mode=="hub" and not data.is_empty():
  var text=f.deliveries.label(g)
  g.button(230,12,229,46,text,C+"delivery",g.GOLD if f.deliveries.unread(g)>0 else g.PAPER,"parcel",17)
 if f.mode=="reply" and f.selected!=1:
  g.button(602,13,124,45,"Show text" if f.audio_only else "Audio only",C+"audio",g.PAPER,"",16)
  g.button(738,13,106,45,"Hints "+("on" if f.cn and not f.audio_only else "off"),C+"cn",g.MINT,"",16)
 else:
  g.txt("Cash  $%d"%g.s.cash,836,35,19,g.TEAL,2)
  if data.has("stars"):g.txt("★ %d    ·    Lv.%d"%[data.stars,data.level],660,35,18,g.INK,2)
 if f.mode in ["hub","style","upgrade","reply","cash","done"]:
  g.card(g.rect(18,70,446,377),g.PAPER,18,2)
  f.stage.draw(g,26,77,430,326)
  var caption="Seaside Station   ·   "+L.LEVELS[f.ledger.level(g.sim)-1][0]
  if f.mode in ["style","upgrade"]:caption=L.LEVELS[f.preview_level-1][0]+"    ·    "+L.THEMES[f.theme]
  if f.mode in ["reply","cash","done"]:
   caption="Guest   ·   "+g.Life.PEOPLE[int(f.order().who)]+("     /     Practice" if f.practice else "     /     Order %d"%(f.serial+1))
  g.txt(caption,241,425,18,g.INK,1,404)
 match f.mode:
  "hub":hub(g,f,data)
  "reply":reply(g,f)
  "cash":cash(g,f)
  "done":done(g,f)
  "supply":supply(g,f,data)
  "quote":quote(g,f)
  "style","upgrade":style(g,f,data)
  "report":report(g,f)
  "review":review(g,f)

func hub(g,f,s):
 var l=f.ledger
 var near=g.room==L.PLACE
 if s.is_empty():
  g.card(g.rect(480,70,427,128),g.NAVY,18,2)
  g.txt("RUBY",499,95,15,g.GOLD)
  g.txt("Shall we open our snack stand",499,127,20,g.WHITE,0,326)
  g.txt("by the sea?",499,155,20,g.WHITE)
  g.button(835,109,54,52,"",C+"listen",g.GOLD,"sound")
  g.txt("Start a seaside shop with Ruby",485,234,22,g.TEAL)
  for i in 3:
   var labels=["Six free items cover your first three orders.","Listen, pack, reply and give change.","30 min and 3 energy each. Earn stars to grow."]
   g.ui.draw_circle(g.origin+Vector2(501,278+36*i),6,g.TEAL)
   g.txt(labels[i],521,278+36*i,17,g.INK,0,380)
  g.button(480,387,427,60,"Open free   ·   Get stock" if near else "Open at Seaside Station",C+"go",g.GOLD,"stand" if near else "compass",19)
  return
 var d=l.today(g.sim)
 var qty=0
 for n in s.stock.values():qty+=int(n)
 g.card(g.rect(480,70,427,101),g.NAVY,16,2)
 for i in 3:
  var x=551+142*i
  g.txt(["Walk-ins","Profit today","Stock"][i],x,97,16,g.MINT,1)
  var n=["%d / %d"%[d.sold,l.capacity(g.sim)],"$%d"%(d.sales+d.tips-d.cost),"%d items"%qty][i]
  g.txt(n,x,137,25,g.WHITE,1,128)
 var ready=l.level(g.sim)<L.LEVELS.size() and s.stars>=L.LEVELS[l.level(g.sim)][1]
 var missed=l.review_list(g.sim,true).size()
 g.button(480,185,207,59,"Restock",C+"supply",g.PAPER,"grocery",17)
 g.button(698,185,209,59,"Upgrade!" if ready else "Decor & size",C+"style",g.GOLD if ready else g.MINT,"house",17)
 g.button(480,256,207,59,"Ledger",C+"report",g.PAPER,"cash",17)
 g.button(698,256,209,59,"Review  %d"%missed if missed>0 else "Shop practice",C+"review",g.PAPER,"book",17)
 var msg="30 min, 3 energy per order. Earn tips without hints."
 var label="Next guest"
 if not s.pending.is_empty():
  label="Resume with "+g.Life.PEOPLE[int(l.orders[s.pending.id].who)] if l.orders.has(s.pending.id) else "Next guest"
  msg="Order saved. Continue anytime."
 if not f.missing.is_empty():
  label="Restock to serve"
  msg="Low stock. Restock for your next order."
 if not near:
  label="To Seaside Station"
  msg="Order stock and check accounts remotely. Serve in person."
 elif l.blocked(g.sim)!="":
  msg=l.blocked(g.sim)
  label="Close & balance"
 g.txt(msg,693,350,17,g.TEAL,1,422)
 g.button(480,387,427,60,label,C+"go",g.GOLD,"stand" if near else "compass",19)

func style(g,f,s):
 var level=int(s.level)
 var maxed=level>=L.LEVELS.size()
 var preview=f.mode=="upgrade"
 var next=L.LEVELS[level-1 if maxed else level]
 if not preview:
  g.txt("Awning color    ·    Free",480,87,18,g.TEAL)
  for i in L.THEMES.size():
   var key=L.THEMES.keys()[i]
   g.button(480+i*144,117,137,53,("✓ " if f.theme==key else "")+L.THEMES[key],C+"color:"+key,THEMES[key],"",17)
 g.card(g.rect(480,72 if preview else 189,427,201 if preview else 173),g.NAVY,18,2)
 var y=109 if preview else 220
 g.txt(("Max level" if maxed else "Upgrade to "+next[0])+"    ·    %d orders daily"%next[3],499,y,19,g.GOLD,0,386)
 g.txt("Serve more guests and unlock harder orders." if not maxed else "All orders and decor unlocked.",499,y+37,16,g.WHITE,0,380)
 if not maxed:
  g.txt("Stars  %d / %d     ·     Upgrade $%d"%[s.stars,next[1],next[2]],499,y+78,17,g.MINT)
  g.bar(500,y+100,382,float(s.stars)/next[1],g.GOLD)
  g.txt("Keep your stars. Earn one per order, two for perfect ones.",499,y+129,15,g.WHITE,0,384)
 else:g.txt("Replay past orders in Shop practice.",499,y+92,16,g.MINT)
 if preview:
  var ready=s.stars>=next[1] and g.s.cash>=next[2]
  var line="Pay to upgrade. Keep your colors and stock."
  if not ready:line="Need %d more stars."%int(next[1]-s.stars) if s.stars<next[1] else "Need $%d more."%int(next[2]-g.s.cash)
  g.txt(line,693,316,17,g.TEAL if ready else g.CORAL,1,414)
  g.button(480,372,246,64,"Upgrade   $%d"%next[2] if ready else "Locked",C+"upgrade" if ready else "",g.GOLD if ready else g.PALE)
  g.button(739,372,168,64,"Back",C+"cancel")
 else:
  g.button(480,387,194 if not maxed else 427,60,"Save color",C+"save",g.MINT)
  if not maxed:g.button(736,387,171,60,"Preview",C+"preview",g.GOLD)

func product(g,id,x,y,size):
 if id=="cake":g.pic("cupcake",x,y,size*.86)
 else:g.icon_product(id,x,y,size)

func supply(g,f,s):
 for i in L.GOODS.size():
  var id=L.GOODS.keys()[i]
  var item=L.GOODS[id]
  var x=18+i%3*201
  var y=70+i/3*193
  var count=f.cart.get(id,0)
  g.card(g.rect(x,y,191,183),g.PAPER,15,2)
  g.txt(item[0],x+14,y+25,18,g.INK,0,161)
  product(g,id,x+46,y+81,80)
  g.txt("Stock  %d"%s.stock[id],x+89,y+58,15,g.SLATE)
  g.txt("Cost $%d"%item[2],x+89,y+82,15,g.INK)
  g.txt("Price $%d"%item[3],x+89,y+106,15,g.TEAL)
  g.button(x+9,y+127,54,46,"−",C+"minus:"+id,g.PALE,"",25)
  g.txt(str(count),x+95,y+149,20,g.INK,1)
  g.button(x+128,y+127,54,46,"+",C+"plus:"+id,g.MINT,"",24)
 var cost=f.ledger.total(f.cart,true)
 g.card(g.rect(623,70,284,108),g.NAVY,16,2)
 g.txt("Restock",641,97,17,g.MINT)
 g.txt("$%d"%cost,641,139,27,g.GOLD)
 g.txt("Limit 12 each",887,141,15,g.WHITE,2)
 g.button(623,192,284,48,"Tomorrow's first" if f.tomorrow else "Next order",C+"single",g.PAPER)
 g.button(623,249,284,48,"All tomorrow" if f.tomorrow else "All today",C+"fill",g.MINT)
 g.button(623,306,284,48,"Clear",C+"clear",g.PAPER)
 g.txt(f.error if f.error!="" else "Stock carries over.",765,375,15,g.CORAL if f.error!="" else g.SLATE,1,283)
 g.button(623,397,284,50,"Review order",C+"quote",g.GOLD)

func quote(g,f):
 var bill=f.bill
 g.card(g.rect(18,70,490,377),g.PAPER,17,2)
 g.txt("Item",41,97,17,g.SLATE)
 g.txt("Cost × Qty",346,97,17,g.SLATE,2)
 g.txt("Subtotal",481,97,17,g.SLATE,2)
 var i=0
 for key in bill.cart:
  var y=142+i*51
  var item=L.GOODS[key]
  product(g,key,54,y,44)
  g.txt(item[1],90,y,17,g.INK)
  g.txt("$%d    ×   %d"%[item[2],bill.cart[key]],346,y,18,g.INK,2)
  g.txt("$%d"%(item[2]*bill.cart[key]),481,y,18,g.TEAL,2)
  i+=1
 g.card(g.rect(524,70,383,194),g.NAVY,17,2)
 g.txt("Supplier    ·    Fresh Market",547,107,18,g.MINT)
 g.txt("Stock   $%d"%bill.cost,547,159,26,g.GOLD)
 g.txt("Cash left   $%d"%(g.s.cash-bill.cost),547,218,18,g.WHITE)
 g.txt(f.error if f.error!="" else "Ships to shop on payment. Home supplies stay put.",715,294,16,g.CORAL if f.error!="" else g.TEAL,1,378)
 g.button(524,321,383,54,"Pay   $%d"%bill.cost,C+"confirm",g.GOLD)
 g.button(524,392,383,54,"Edit",C+"cancel")

func sentence(g,line,x,y,w,size,color):
 if g.FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=w:
  g.raw_txt(line,x,y,size,color,0,w)
  return
 var pos=0
 for i in line.length():
  if line[i]==" " and abs(i-line.length()/2)<abs(pos-line.length()/2):pos=i
 if pos==0:g.raw_txt(line,x,y,size,color,0,w)
 else:
  g.raw_txt(line.left(pos),x,y-12,size,color,0,w)
  g.raw_txt(line.substr(pos+1),x,y+12,size,color,0,w)

func reply(g,f):
 var row=f.order()
 g.card(g.rect(480,70,427,116),g.NAVY,17,2)
 if f.audio_only:g.txt("Tap the speaker to replay.",500,126,18,g.WHITE)
 else:
  sentence(g,row.ask[0],497,110 if f.cn else 126,323,19,g.WHITE)
  if f.cn:g.txt(row.ask[1],497,159,16,g.MINT,0,321)
 g.button(832,100,55,53,"",C+"listen",g.GOLD,"sound")
 if f.selected==1:
  g.card(g.rect(480,201,427,156),g.PAPER,17,2)
  g.txt("ALEX",500,228,16,g.TEAL)
  sentence(g,row.reply[1],500,272,320,19,g.INK)
  if f.cn and not f.audio_only:g.txt(row.reply[0],500,327,16,g.SLATE,0,384)
  g.button(832,239,55,53,"",C+"mine",g.MINT,"sound")
  g.button(480,385,427,62,"Checkout   ·   $%d"%f.due(),C+"pay",g.GOLD,"cash",19)
  return
 var text=row.reply[0] if f.cn and not f.audio_only else "Answer the guest."
 g.txt(f.error if f.error!="" else text,486,211,17,g.CORAL if f.error!="" else g.TEAL,0,412)
 if f.hidden:
  g.txt("Speak first, then let your child choose.",693,292,19,g.INK,1)
  g.button(480,382,427,63,"Show choices",C+"show",g.GOLD)
  return
 for i in 3:
  var index=f.choices[i]
  var y=239+i*72
  g.button(480,y,427,63,"",C+"pick"+str(i),Color("ffd1bc") if f.selected==index else g.PAPER)
  sentence(g,row.reply[index],496,y+31,395,18,g.INK)

func cash(g,f):
 g.card(g.rect(480,70,427,118),g.NAVY,17,2)
 g.txt("Here's "+f.money(f.paid())+".",498,103,21,g.WHITE,0,319)
 g.button(842,81,48,45,"",C+"listen",g.GOLD,"sound")
 for i in 3:
  var key=f.order().basket.keys()
  if i>=key.size():break
  var x=500+i*132
  var n=f.order().basket[key[i]]
  g.txt("%s × %d   $%d"%[L.GOODS[key[i]][1],n,n*L.GOODS[key[i]][3]],x,154,16,g.MINT,0,125)
 if f.order().basket.size()==4:
  # Four distinct items use a compact second receipt line.
  var keys=f.order().basket.keys()
  g.card(g.rect(487,129,410,53),g.NAVY,7,0)
  for i in keys.size():
   var n=f.order().basket[keys[i]]
   g.txt("%s × %d   $%d"%[L.GOODS[keys[i]][1],n,n*L.GOODS[keys[i]][3]],501+i%2*196,143+i/2*25,15,g.MINT)
 g.card(g.rect(480,200,427,67),g.PAPER,14,2)
 for i in 3:
  var x=551+i*142
  g.txt(["Total","Paid","Taken"][i],x,216,14,g.SLATE,1)
  g.txt("$%d"%[f.due(),f.paid(),f.given()][i],x,245,23,g.TEAL if i==2 else g.INK,1)
 for i in 3:
  var value=[1,5,10][i]
  var x=480+i*145
  var bg=[Color("ccedd6"),Color("c1e8fa"),Color("fae0a3")][i]
  var ink=[Color("216947"),Color("20638d"),Color("89532a")][i]
  g.button(x,279,136,56,"",C+"add"+str(value),bg)
  g.card(g.rect(x+6,285,124,44),bg,9,0,ink)
  for side in [-1,1]:g.ui.draw_circle(g.origin+Vector2(x+68+side*47,307),4,ink)
  g.txt("$"+str(value),x+68,306,23,ink,1)
 g.txt(f.error if f.error!="" else "Select bills, then confirm.",693,358,16,g.CORAL if f.error!="" else g.TEAL,1,422)
 g.button(480,387,94,60,"Undo",C+"undo",g.PAPER)
 g.button(583,387,94,60,"Hint",C+"help",g.PAPER)
 g.button(687,387,220,60,"Give change",C+"settle",g.GOLD,"cash",19)

func done(g,f):
 var b=f.result
 var complete=f.ledger.blocked(g.sim)!=""
 g.card(g.rect(480,70,427,85),g.PAPER,15,2)
 g.txt("ALEX",499,92,14,g.TEAL)
 g.txt(f.change_line(),499,128,18,g.INK,0,320)
 g.button(837,87,52,50,"",C+"mine",g.MINT,"sound")
 g.card(g.rect(480,169,427,116),g.NAVY,17,2)
 sentence(g,f.order().thanks[0],498,214 if f.cn else 226,323,18,g.WHITE)
 if f.cn:g.txt(f.order().thanks[1],498,261,16,g.MINT,0,390)
 g.button(837,187,52,50,"",C+"listen",g.GOLD,"sound")
 if f.practice:
  g.txt("Solved solo! Removed from review." if b.clean else "Practice done. Try without hints.",693,323,18,g.TEAL,1,417)
  g.txt("Review costs no cash, stock or time.",693,356,16,g.SLATE,1)
  g.button(480,387,427,60,"Review list",C+"home",g.GOLD,"book")
  return
 g.txt("Sales +$%d     Tips +$%d     Stars +%d"%[b.amount,b.tip,1+int(b.clean)],693,320,19,g.TEAL,1,414)
 var msg="XP +5    ·    Ruby bond +1    ·    Guest bond +1"
 g.txt(msg if b.clean else "Added to Shop practice. Replay for free.",693,358,16,g.SLATE,1,418)
 g.button(480,387,164,60,"Shop",C+"home")
 g.button(656,387,251,60,"Close & balance" if complete else "Next order",C+("report" if complete else "next"),g.GOLD,"book" if complete else "stand",19)

func report(g,f):
 var all=f.reports(g)
 var r=all[f.day_index]
 g.card(g.rect(18,70,473,377),g.PAPER,18,2)
 g.txt("Day %d    ·    Ledger"%r.day,41,103,21,g.INK)
 g.button(411,81,56,48,"",C+"listen",g.MINT,"sound")
 var lines=[["Walk-ins / Deliveries","%d / %d"%[r.sold,r.get("delivered",0)]],["Solo","%d orders"%(r.clean+r.get("perfect_drops",0))],["Sales incl. fees","$%d"%r.sales],["Tips","$%d"%r.tips],["Cost of goods sold","$%d"%r.cost]]
 for i in lines.size():
  var y=159+i*40
  g.txt(lines[i][0],40,y,18,g.SLATE)
  g.txt(lines[i][1],464,y,19,g.INK,2)
 g.card(g.rect(33,351,443,78),g.NAVY,14,0)
 g.txt("Profit",52,390,20,g.MINT)
 g.txt("$%d"%(r.sales+r.tips-r.cost),456,390,28,g.GOLD,2)
 g.card(g.rect(506,70,401,293),g.PAPER,17,2)
 g.txt("Cash flow",527,103,20,g.INK)
 var cash=[["Restocking",r.bought],["Upgrades",r.upgrade],["Net cash",r.sales+r.tips-r.bought-r.upgrade]]
 for i in cash.size():
  g.txt(cash[i][0],528,149+i*39,17,g.SLATE)
  g.txt("$%d"%cash[i][1],884,149+i*39,19,g.TEAL,2)
 g.card(g.rect(522,258,369,90),g.MINT,14,0)
 g.txt("Free goods cost nothing. Stock costs count",537,285,16,g.INK)
 g.txt("against sales on the day you sell it.",537,318,16,g.INK)
 g.button(506,389,141,56,"Prev",C+"older" if f.day_index+1<all.size() else "",g.PAPER if f.day_index+1<all.size() else g.PALE)
 g.txt("%d / %d"%[f.day_index+1,all.size()],707,417,17,g.TEAL,1)
 g.button(766,389,141,56,"Next",C+"newer" if f.day_index>0 else "",g.PAPER if f.day_index>0 else g.PALE)

func review(g,f):
 var total=f.review_ids.size()
 g.txt("Free review won't use today's order slots.",22,93,17,g.SLATE)
 g.button(655,69,252,46,"Review only" if not f.only_errors else "All orders",C+"filter",g.MINT,"book",16)
 if total==0:
  g.txt("No orders to review." if f.only_errors else "Serve a guest to unlock practice.",463,268,21,g.TEAL,1)
  return
 for j in mini(4,total-f.review_index*4):
  var key=f.review_ids[f.review_index*4+j]
  var row=f.ledger.orders[key]
  var y=125+j*68
  var again=f.ledger.read(g.sim).record[key].retry
  g.card(g.rect(19,y,888,61),g.PAPER,14,2)
  g.txt(g.Life.PEOPLE[int(row.who)],36,y+19,17,g.INK,0,90)
  g.txt("Review" if again else "Mastered",36,y+43,14,g.CORAL if again else g.TEAL)
  sentence(g,row.line[0],134,y+30,558,17,g.INK)
  g.button(707,y+7,51,46,"",C+"hear:"+key,g.MINT,"sound")
  g.button(769,y+7,125,46,"Another order",C+"play:"+key,g.GOLD,"",17)
 var pages=ceili(total/4.)
 g.button(20,405,155,45,"Prev",C+"prev" if pages>1 else "",g.PAPER)
 g.txt("%d / %d"%( [f.review_index+1,pages] ),463,427,17,g.TEAL,1)
 g.button(752,405,155,45,"Next",C+"more" if pages>1 else "",g.PAPER)

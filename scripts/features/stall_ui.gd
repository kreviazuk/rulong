extends RefCounted
const L=preload("res://scripts/features/stall_ledger.gd")
const C="screen/stall/"
const TITLES={"hub":"海风小铺","style":"小铺装扮","upgrade":"扩建预览","supply":"小铺进货","quote":"核对进货单","reply":"柜台接话","cash":"收银找零","done":"订单完成","report":"和 Ruby 对账","review":"小铺英语"}
const THEMES={"coral":Color("ffb19b"),"mint":Color("8cdebf"),"lemon":Color("ffd968")}

func draw(g,f):
 var data=f.ledger.read(g.sim)
 var title=TITLES[f.mode]
 if f.practice:title+="    ·    复习"
 g.panel(926,466,title,"stand")
 if f.mode=="hub" and not data.is_empty():
  var text=f.deliveries.label(g)
  g.button(230,12,229,46,text,C+"delivery",g.GOLD if f.deliveries.unread(g)>0 else g.PAPER,"parcel",17)
 if f.mode=="reply" and f.selected!=1:
  g.button(602,13,124,45,"显示原文" if f.audio_only else "只听英语",C+"audio",g.PAPER,"",16)
  g.button(738,13,106,45,"中文 "+("开" if f.cn and not f.audio_only else "关"),C+"cn",g.MINT,"",16)
 else:
  g.txt("现金  $%d"%g.s.cash,836,35,19,g.TEAL,2)
  if data.has("stars"):g.txt("★ %d    ·    Lv.%d"%[data.stars,data.level],660,35,18,g.INK,2)
 if f.mode in ["hub","style","upgrade","reply","cash","done"]:
  g.card(g.rect(18,70,446,377),g.PAPER,18,2)
  f.stage.draw(g,26,77,430,326)
  var caption="海滨车站   ·   "+L.LEVELS[f.ledger.level(g.sim)-1][0]
  if f.mode in ["style","upgrade"]:caption=L.LEVELS[f.preview_level-1][0]+"    ·    "+L.THEMES[f.theme]
  if f.mode in ["reply","cash","done"]:
   caption="顾客   ·   "+g.Life.PEOPLE[int(f.order().who)]+("     /     练习单" if f.practice else "     /     第 %d 单"%(f.serial+1))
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
  g.txt("和 Ruby 开一家海边食品店",485,234,22,g.TEAL)
  for i in 3:
   var labels=["免费领取 6 件商品，够做前三单。","听英语装袋，接话，再给顾客找零。","每单 30 分钟、3 点体力，攒星星扩建。"]
   g.ui.draw_circle(g.origin+Vector2(501,278+36*i),6,g.TEAL)
   g.txt(labels[i],521,278+36*i,17,g.INK,0,380)
  g.button(480,387,427,60,"免费开张   ·   领取首批货" if near else "前往海滨车站开店",C+"go",g.GOLD,"stand" if near else "compass",19)
  return
 var d=l.today(g.sim)
 var qty=0
 for n in s.stock.values():qty+=int(n)
 g.card(g.rect(480,70,427,101),g.NAVY,16,2)
 for i in 3:
  var x=551+142*i
  g.txt(["到店订单","今日利润","库存"][i],x,97,16,g.MINT,1)
  var n=["%d / %d"%[d.sold,l.capacity(g.sim)],"$%d"%(d.sales+d.tips-d.cost),"%d 件"%qty][i]
  g.txt(n,x,137,25,g.WHITE,1,128)
 var ready=l.level(g.sim)<L.LEVELS.size() and s.stars>=L.LEVELS[l.level(g.sim)][1]
 var missed=l.review_list(g.sim,true).size()
 g.button(480,185,207,59,"批发进货",C+"supply",g.PAPER,"grocery",17)
 g.button(698,185,209,59,"可扩建！" if ready else "装扮与扩建",C+"style",g.GOLD if ready else g.MINT,"house",17)
 g.button(480,256,207,59,"营业账本",C+"report",g.PAPER,"cash",17)
 g.button(698,256,209,59,"待复习  %d"%missed if missed>0 else "小铺英语",C+"review",g.PAPER,"book",17)
 var msg="每单 30 分钟、3 点体力，独立做对有小费。"
 var label="接待下一位顾客"
 if not s.pending.is_empty():
  label="继续接待 "+g.Life.PEOPLE[int(l.orders[s.pending.id].who)] if l.orders.has(s.pending.id) else "接待下一位顾客"
  msg="上次的订单已经保存，可以接着做。"
 if not f.missing.is_empty():
  label="补货后接单"
  msg="下一单缺货，点进货可按需补齐。"
 if not near:
  label="前往海滨车站"
  msg="可以远程进货和对账，接单需要到店。"
 elif l.blocked(g.sim)!="":
  msg=l.blocked(g.sim)
  label="收摊对账"
 g.txt(msg,693,350,17,g.TEAL,1,422)
 g.button(480,387,427,60,label,C+"go",g.GOLD,"stand" if near else "compass",19)

func style(g,f,s):
 var level=int(s.level)
 var maxed=level>=L.LEVELS.size()
 var preview=f.mode=="upgrade"
 var next=L.LEVELS[level-1 if maxed else level]
 if not preview:
  g.txt("遮阳篷配色    ·    免费",480,87,18,g.TEAL)
  for i in L.THEMES.size():
   var key=L.THEMES.keys()[i]
   g.button(480+i*144,117,137,53,("✓ " if f.theme==key else "")+L.THEMES[key],C+"color:"+key,THEMES[key],"",17)
 g.card(g.rect(480,72 if preview else 189,427,201 if preview else 173),g.NAVY,18,2)
 var y=109 if preview else 220
 g.txt(("已达最高等级" if maxed else "扩建为"+next[0])+"    ·    每天 %d 单"%next[3],499,y,19,g.GOLD,0,386)
 g.txt("升级增加当天名额，解锁更复杂的订单。" if not maxed else "全部订单和装扮已开放。",499,y+37,16,g.WHITE,0,380)
 if not maxed:
  g.txt("星星  %d / %d     ·     扩建费  $%d"%[s.stars,next[1],next[2]],499,y+78,17,g.MINT)
  g.bar(500,y+100,382,float(s.stars)/next[1],g.GOLD)
  g.txt("星星不扣除。每单 1 颗，全对再加 1 颗。",499,y+129,15,g.WHITE,0,384)
 else:g.txt("接过的订单都能在「小铺英语」里重练。",499,y+92,16,g.MINT)
 if preview:
  var ready=s.stars>=next[1] and g.s.cash>=next[2]
  var line="确认后扣款，并保留当前配色和全部库存。"
  if not ready:line="还差 %d 颗星星。"%int(next[1]-s.stars) if s.stars<next[1] else "还差 $%d 现金。"%int(next[2]-g.s.cash)
  g.txt(line,693,316,17,g.TEAL if ready else g.CORAL,1,414)
  g.button(480,372,246,64,"确认扩建   $%d"%next[2] if ready else "条件不足",C+"upgrade" if ready else "",g.GOLD if ready else g.PALE)
  g.button(739,372,168,64,"返回",C+"cancel")
 else:
  g.button(480,387,194 if not maxed else 427,60,"保存配色",C+"save",g.MINT)
  if not maxed:g.button(736,387,171,60,"预览扩建",C+"preview",g.GOLD)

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
  g.txt(item[1],x+14,y+25,18,g.INK)
  g.txt(item[0],x+177,y+25,15,g.TEAL,2,100)
  product(g,id,x+46,y+81,80)
  g.txt("库存  %d"%s.stock[id],x+89,y+58,15,g.SLATE)
  g.txt("进价  $%d"%item[2],x+89,y+82,15,g.INK)
  g.txt("售价  $%d"%item[3],x+89,y+106,15,g.TEAL)
  g.button(x+9,y+127,54,46,"−",C+"minus:"+id,g.PALE,"",25)
  g.txt(str(count),x+95,y+149,20,g.INK,1)
  g.button(x+128,y+127,54,46,"+",C+"plus:"+id,g.MINT,"",24)
 var cost=f.ledger.total(f.cart,true)
 g.card(g.rect(623,70,284,108),g.NAVY,16,2)
 g.txt("本次进货",641,97,17,g.MINT)
 g.txt("$%d"%cost,641,139,27,g.GOLD)
 g.txt("每种上限 12 件",887,141,15,g.WHITE,2)
 g.button(623,192,284,48,"补齐明日首单" if f.tomorrow else "补齐下一单",C+"single",g.PAPER)
 g.button(623,249,284,48,"补齐明日订单" if f.tomorrow else "补齐今日订单",C+"fill",g.MINT)
 g.button(623,306,284,48,"清空清单",C+"clear",g.PAPER)
 g.txt(f.error if f.error!="" else "库存可保留到明天。",765,375,15,g.CORAL if f.error!="" else g.SLATE,1,283)
 g.button(623,397,284,50,"核对进货单",C+"quote",g.GOLD)

func quote(g,f):
 var bill=f.bill
 g.card(g.rect(18,70,490,377),g.PAPER,17,2)
 g.txt("商品",41,97,17,g.SLATE)
 g.txt("进价   ×   数量",346,97,17,g.SLATE,2)
 g.txt("小计",481,97,17,g.SLATE,2)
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
 g.txt("发货方    ·    生鲜超市",547,107,18,g.MINT)
 g.txt("货款   $%d"%bill.cost,547,159,26,g.GOLD)
 g.txt("付款后现金   $%d"%(g.s.cash-bill.cost),547,218,18,g.WHITE)
 g.txt(f.error if f.error!="" else "确认付款后送达小铺，家里的食材不变。",715,294,16,g.CORAL if f.error!="" else g.TEAL,1,378)
 g.button(524,321,383,54,"确认付款   $%d"%bill.cost,C+"confirm",g.GOLD)
 g.button(524,392,383,54,"返回修改",C+"cancel")

func sentence(g,line,x,y,w,size,color):
 if g.FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=w:
  g.txt(line,x,y,size,color,0,w)
  return
 var pos=0
 for i in line.length():
  if line[i]==" " and abs(i-line.length()/2)<abs(pos-line.length()/2):pos=i
 if pos==0:g.txt(line,x,y,size,color,0,w)
 else:
  g.txt(line.left(pos),x,y-12,size,color,0,w)
  g.txt(line.substr(pos+1),x,y+12,size,color,0,w)

func reply(g,f):
 var row=f.order()
 g.card(g.rect(480,70,427,116),g.NAVY,17,2)
 if f.audio_only:g.txt("点喇叭重听顾客的问题。",500,126,18,g.WHITE)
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
  g.button(480,385,427,62,"去收银   ·   $%d"%f.due(),C+"pay",g.GOLD,"cash",19)
  return
 var text=row.reply[0] if f.cn and not f.audio_only else "试着用英语回答顾客的问题。"
 g.txt(f.error if f.error!="" else text,486,211,17,g.CORAL if f.error!="" else g.TEAL,0,412)
 if f.hidden:
  g.txt("先自己说，再交给孩子来选。",693,292,19,g.INK,1)
  g.button(480,382,427,63,"显示英语选项",C+"show",g.GOLD)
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
  g.txt(["应收","实收","已找"][i],x,216,14,g.SLATE,1)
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
 g.txt(f.error if f.error!="" else "点选纸币找零，确认后交给顾客。",693,358,16,g.CORAL if f.error!="" else g.TEAL,1,422)
 g.button(480,387,94,60,"撤销",C+"undo",g.PAPER)
 g.button(583,387,94,60,"提示",C+"help",g.PAPER)
 g.button(687,387,220,60,"确认找零",C+"settle",g.GOLD,"cash",19)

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
  g.txt("独立完成，已从待复习里移除。" if b.clean else "练习完成，再试试不用提示。",693,323,18,g.TEAL,1,417)
  g.txt("复习不增减现金、库存和时间。",693,356,16,g.SLATE,1)
  g.button(480,387,427,60,"返回复习列表",C+"home",g.GOLD,"book")
  return
 g.txt("货款 +$%d     小费 +$%d     星星 +%d"%[b.amount,b.tip,1+int(b.clean)],693,320,19,g.TEAL,1,414)
 var msg="经验 +5    ·    Ruby 好感 +1    ·    顾客好感 +1"
 g.txt(msg if b.clean else "这单已加入「小铺英语」，可以免费重练。",693,358,16,g.SLATE,1,418)
 g.button(480,387,164,60,"回小铺",C+"home")
 g.button(656,387,251,60,"收摊对账" if complete else "下一单",C+("report" if complete else "next"),g.GOLD,"book" if complete else "stand",19)

func report(g,f):
 var all=f.reports(g)
 var r=all[f.day_index]
 g.card(g.rect(18,70,473,377),g.PAPER,18,2)
 g.txt("第 %d 天    ·    营业明细"%r.day,41,103,21,g.INK)
 g.button(411,81,56,48,"",C+"listen",g.MINT,"sound")
 var lines=[["到店  /  外送","%d 单  /  %d 单"%[r.sold,r.get("delivered",0)]],["独立完成","%d 单"%(r.clean+r.get("perfect_drops",0))],["销售额（含配送费）","$%d"%r.sales],["小费","$%d"%r.tips],["售出商品的进价","$%d"%r.cost]]
 for i in lines.size():
  var y=159+i*40
  g.txt(lines[i][0],40,y,18,g.SLATE)
  g.txt(lines[i][1],464,y,19,g.INK,2)
 g.card(g.rect(33,351,443,78),g.NAVY,14,0)
 g.txt("营业利润",52,390,20,g.MINT)
 g.txt("$%d"%(r.sales+r.tips-r.cost),456,390,28,g.GOLD,2)
 g.card(g.rect(506,70,401,293),g.PAPER,17,2)
 g.txt("小铺现金收支",527,103,20,g.INK)
 var cash=[["进货支出",r.bought],["扩建支出",r.upgrade],["现金净变化",r.sales+r.tips-r.bought-r.upgrade]]
 for i in cash.size():
  g.txt(cash[i][0],528,149+i*39,17,g.SLATE)
  g.txt("$%d"%cash[i][1],884,149+i*39,19,g.TEAL,2)
 g.card(g.rect(522,258,369,90),g.MINT,14,0)
 g.txt("赠品成本为零。剩余库存以后卖出时，",537,285,16,g.INK)
 g.txt("再从当天的销售额里减掉进价。",537,318,16,g.INK)
 g.button(506,389,141,56,"上一页",C+"older" if f.day_index+1<all.size() else "",g.PAPER if f.day_index+1<all.size() else g.PALE)
 g.txt("%d / %d"%[f.day_index+1,all.size()],707,417,17,g.TEAL,1)
 g.button(766,389,141,56,"下一页",C+"newer" if f.day_index>0 else "",g.PAPER if f.day_index>0 else g.PALE)

func review(g,f):
 var total=f.review_ids.size()
 g.txt("复习免进货，不会占用今天的营业名额。",22,93,17,g.SLATE)
 g.button(655,69,252,46,"只看待复习" if not f.only_errors else "切换到全部订单",C+"filter",g.MINT,"book",16)
 if total==0:
  g.txt("没有待复习的订单。" if f.only_errors else "接待第一位顾客后，就可以来这里复习。",463,268,21,g.TEAL,1)
  return
 for j in mini(4,total-f.review_index*4):
  var key=f.review_ids[f.review_index*4+j]
  var row=f.ledger.orders[key]
  var y=125+j*68
  var again=f.ledger.read(g.sim).record[key].retry
  g.card(g.rect(19,y,888,61),g.PAPER,14,2)
  g.txt(g.Life.PEOPLE[int(row.who)],36,y+19,17,g.INK,0,90)
  g.txt("待复习" if again else "已掌握",36,y+43,14,g.CORAL if again else g.TEAL)
  sentence(g,row.line[0],134,y+30,558,17,g.INK)
  g.button(707,y+7,51,46,"",C+"hear:"+key,g.MINT,"sound")
  g.button(769,y+7,125,46,"再来一单",C+"play:"+key,g.GOLD,"",17)
 var pages=ceili(total/4.)
 g.button(20,405,155,45,"上一页",C+"prev" if pages>1 else "",g.PAPER)
 g.txt("%d / %d"%( [f.review_index+1,pages] ),463,427,17,g.TEAL,1)
 g.button(752,405,155,45,"下一页",C+"more" if pages>1 else "",g.PAPER)

extends RefCounted

const Book=preload("res://scripts/features/cashier_coaching.gd")
const Lines=preload("res://scripts/features/cashier_lines.gd")
const Catalog=preload("res://scripts/features/market_catalog.gd")
const TOPICS=["商品扫码","收款与优惠","现金找零"]
const REPORT="screen/cashier_report/"
const UI=preload("res://scripts/features/service_ui.gd")
const WHO="Kai"
const RULES=["独立完成 3 笔交易，扫码、用券和找零都要一次做对。",
         "每笔结账后，Kai 会问一道英语情境题。三题都要第一次就选对。",
         "考核时可以求助 Kai，求助或答错就没有额外加分。"]

static func brief(g,f):UI.brief(g,f,"cashier",WHO,RULES)
static func confirm_help(g,f):UI.confirm_help(g,f,WHO)

static func _ticket(g,f):
 var a=f.coach
 var exam=a.kind=="exam"
 g.card(g.rect(20,70,283,374),g.NAVY,16,2)
 g.txt("KAI   /   英语考核" if exam else "FRESH   /   本单核对",42,104,18,g.MINT)
 g.ui.draw_dashed_line(g.origin+Vector2(40,132),g.origin+Vector2(282,132),g.SLATE,2,7)
 if exam:
  g.txt("首次答对   %d / 3"%a.exam,42,168,22,g.GOLD)
  for i in 3:
   var y=205+i*54
   g.card(g.rect(37,y,248,45),g.MINT if i==f.guest else Color("28545a"),11,0)
   g.txt("0%d     %s"%[i+1,TOPICS[i]],54,y+22,17,g.INK if i==f.guest else g.WHITE)
  g.txt("这是模拟提问",41,388,18,g.GOLD)
  g.txt("刚才的交易已经完成。",41,417,15,g.MINT)
  return
 g.txt(Book.LABELS[a.kind],41,164,22,g.GOLD)
 if a.product!="":
  g.card(g.rect(88,191,146,136),g.PAPER,14,0)
  g.ui.draw_texture_rect(Catalog.picture(a.product),g.rect(98,196,126,126),false)
  g.txt(f.products[a.product][0],161,356,20,g.WHITE,1,254)
  g.txt(f.products[a.product][1]+"   ·   $%d"%f.products[a.product][2],161,402,18,g.MINT,1,254)
 else:
  var rows=[["实收",f.tender],["应收",f.due()],["应找",f.tender-f.due()],["已取出",f.change()]]
  if a.kind=="coupon":rows=[["商品合计",f.subtotal(f.order)],["优惠券",f.coupon],["折后应收",f.due()]]
  for i in rows.size():
   var y=215+46*i
   g.txt(rows[i][0],41,y,17,g.WHITE)
   g.txt("$%d"%rows[i][1],280,y,20,g.GOLD if i==2 else g.WHITE,2)
  g.txt("请回收银台亲自更正",161,406,16,g.MINT,1)

static func question(g,f):
 var a=f.coach
 var exam=a.kind=="exam"
 UI.header(g,f,"Kai 的情境题" if exam else "顾客有疑问",("第 %d / 3 题" if exam else "第 %d 位顾客")%(f.guest+1))
 _ticket(g,f)
 var label="回去更正小票" if f.stage=="scan" else ("回去使用优惠券" if a.kind=="coupon" else "回去核对找零")
 if exam:label="接待下一位" if f.guest<2 else "完成本班"
 var tip="三题都要首次答对。选错可以重试。" if exam else "先用英语回应，再回收银台亲自更正。"
 UI.replies(g,f,WHO,label,tip)

static func result(r):
 if r.exam<0:return "普通收银班"
 if Book.passed(r):return "考核通过   ·   额外 +1 分"
 if r.help.has(true):return "本班求助过 Kai，考核未通过"
 if Book.first_issue(r)!="":return "收银有补救，考核未通过"
 return "情境题首次答对 %d / 3，考核未通过"%r.exam

static func advice(r):
 var problem=Book.first_issue(r)
 if problem!="":return Book.TIPS[problem]
 if r.exam>=0 and r.exam<3:return ["Listen for the details before choosing your answer.","下次先听清问题里的条件，再选回应。"]
 if r.help.has(true):return ["All three were correct! Try them on your own next time.","三笔都对了！下次试试独立完成。"]
 return ["Three perfect checkouts on your own! I can count on you at the register.","三笔都独立做对了！今天收银台交给你，我很放心。"]

static func slip(g,pay):
 var r=Book.read(g.s)
 UI.slip(g,pay,r,WHO,"收银班结算","一次收银无误",result(r),advice(r))

static func report(g):
 var r=Book.read(g.s)
 g.panel(806,450,"Kai 的收银记录","book")
 g.txt("Kai 好感 %d    ·    累计通过 %d 次考核"%[g.sim.greet(3),r.get("passes",0)],716,34,17,g.TEAL,2)
 g.card(g.rect(21,70,764,78),g.NAVY,16,1)
 g.txt(UI.target(g,"cashier"),42,109,19,g.GOLD,0,371)
 g.txt("普通班照常晋升，差 3 分以内可考核。",764,109,16,g.WHITE,2,327)
 if r.is_empty():
  g.pic("cash",403,222,78)
  g.txt("先来生鲜超市上一班吧！",403,305,24,g.TEAL,1)
  g.txt("我会记下每一笔你处理过的收银问题。",403,357,18,g.SLATE,1)
  return
 g.txt("第 %d 天    /    最近一班"%r.day,27,177,18,g.INK)
 g.txt(result(r),777,177,18,g.TEAL,2)
 for i in 3:
  var y=201+i*55
  g.card(g.rect(21,y,764,48),g.PAPER,12,1)
  g.txt("0%d"%(i+1),43,y+24,18,g.TEAL)
  var labels=r.issues[i].map(func(code):return Book.LABELS[code])
  g.txt("一次收银无误" if labels.is_empty() else "已更正    "+ "、".join(labels),102,y+24,17,g.INK,0,437)
  g.txt("Kai 协助" if r.help[i] else "独立处理",685,y+24,16,g.SLATE,2)
  if not labels.is_empty():g.button(714,y+2,50,44,"",REPORT+"listen:"+str(i),g.MINT,"sound")
 g.txt("Kai    "+advice(r)[1],27,390,18,g.TEAL,0,752)
 var detail="情境题首次答对 %d / 3。"%r.exam if r.exam>=0 else ""
 var guide="点喇叭回听每笔首个问题的英文回应。" if Book.first_issue(r)!="" else "问 Kai 试试   What should I practice?"
 g.txt(detail+guide,27,425,15,g.SLATE,0,754)

static func report_command(g,op):
 if op not in ["listen:0","listen:1","listen:2"]:return
 var r=Book.read(g.s)
 if r.is_empty():return
 var errors=r.issues[int(op.right(1))]
 if not errors.is_empty():g.speak(Lines.COMPLAINTS[errors[0]].answers[0][0])

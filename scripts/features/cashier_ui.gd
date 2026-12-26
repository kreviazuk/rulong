extends RefCounted

const Book=preload("res://scripts/features/cashier_coaching.gd")
const Lines=preload("res://scripts/features/cashier_lines.gd")
const Catalog=preload("res://scripts/features/market_catalog.gd")
const TOPICS=["Scanning","Payment and discounts","Change"]
const REPORT="screen/cashier_report/"
const UI=preload("res://scripts/features/service_ui.gd")
const WHO="Kai"
const RULES=["Handle three perfect sales alone, including scans, coupons and change.",
         "Kai asks a question after each sale. Get all three right on your first try.",
         "Asking Kai or missing an answer forfeits the bonus."]

static func brief(g,f):UI.brief(g,f,"cashier",WHO,RULES)
static func confirm_help(g,f):UI.confirm_help(g,f,WHO)

static func _ticket(g,f):
 var a=f.coach
 var exam=a.kind=="exam"
 g.card(g.rect(20,70,283,374),g.NAVY,16,2)
 g.txt("KAI   /   Test" if exam else "FRESH   /   Review",42,104,18,g.MINT)
 g.ui.draw_dashed_line(g.origin+Vector2(40,132),g.origin+Vector2(282,132),g.SLATE,2,7)
 if exam:
  g.txt("First try   %d / 3"%a.exam,42,168,22,g.GOLD)
  for i in 3:
   var y=205+i*54
   g.card(g.rect(37,y,248,45),g.MINT if i==f.guest else Color("28545a"),11,0)
   g.txt("0%d     %s"%[i+1,TOPICS[i]],54,y+22,17,g.INK if i==f.guest else g.WHITE)
  g.txt("Practice scenario",41,388,18,g.GOLD)
  g.txt("Sale complete.",41,417,15,g.MINT)
  return
 g.txt(Book.LABELS[a.kind],41,164,22,g.GOLD)
 if a.product!="":
  g.card(g.rect(88,191,146,136),g.PAPER,14,0)
  g.ui.draw_texture_rect(Catalog.picture(a.product),g.rect(98,196,126,126),false)
  g.txt(f.products[a.product][0],161,356,20,g.WHITE,1,254)
  g.txt(f.products[a.product][1]+"   ·   $%d"%f.products[a.product][2],161,402,18,g.MINT,1,254)
 else:
  var rows=[["Paid",f.tender],["Total",f.due()],["Change",f.tender-f.due()],["Taken",f.change()]]
  if a.kind=="coupon":rows=[["Subtotal",f.subtotal(f.order)],["Coupon",f.coupon],["Discounted total",f.due()]]
  for i in rows.size():
   var y=215+46*i
   g.txt(rows[i][0],41,y,17,g.WHITE)
   g.txt("$%d"%rows[i][1],280,y,20,g.GOLD if i==2 else g.WHITE,2)
  g.txt("Return to checkout to fix it",161,406,16,g.MINT,1)

static func question(g,f):
 var a=f.coach
 var exam=a.kind=="exam"
 UI.header(g,f,"Kai's question" if exam else "Customer issue",("Question %d / 3" if exam else "Guest %d")%(f.guest+1))
 _ticket(g,f)
 var label="Fix receipt" if f.stage=="scan" else ("Apply coupon" if a.kind=="coupon" else "Check change")
 if exam:label="Next guest" if f.guest<2 else "End shift"
 var tip="Ace all three on the first try. You can retry mistakes." if exam else "Reply, then return to checkout to fix it."
 UI.replies(g,f,WHO,label,tip)

static func result(r):
 if r.exam<0:return "Regular shift"
 if Book.passed(r):return "Passed   ·   Bonus +1"
 if r.help.has(true):return "Test missed · Used Kai's help"
 if Book.first_issue(r)!="":return "Test missed · Correction made"
 return "%d / 3 first try. Test missed."%r.exam

static func advice(r):
 var problem=Book.first_issue(r)
 if problem!="":return Book.TIPS[problem]
 if r.exam>=0 and r.exam<3:return ["Listen for the details before choosing your answer.","Listen for the conditions before replying."]
 if r.help.has(true):return ["All three were correct! Try them on your own next time.","All three right! Try solo next time."]
 return ["Three perfect checkouts on your own! I can count on you at the register.","All three right on your own! The register's in good hands."]

static func slip(g,pay):
 var r=Book.read(g.s)
 UI.slip(g,pay,r,WHO,"Shift results","Perfect sales",result(r),advice(r))

static func report(g):
 var r=Book.read(g.s)
 g.panel(806,450,"Kai's checkout log","book")
 g.txt("Kai bond %d    ·    %d tests passed"%[g.sim.greet(3),r.get("passes",0)],716,34,17,g.TEAL,2)
 g.card(g.rect(21,70,764,78),g.NAVY,16,1)
 g.txt(UI.target(g,"cashier"),42,109,19,g.GOLD,0,371)
 g.txt("Normal shifts count. Test within 3 points of promotion.",764,109,16,g.WHITE,2,327)
 if r.is_empty():
  g.pic("cash",403,222,78)
  g.txt("Start a supermarket shift!",403,305,24,g.TEAL,1)
  g.txt("I'll log every checkout issue you handle.",403,357,18,g.SLATE,1)
  return
 g.txt("Day %d    /    Last shift"%r.day,27,177,18,g.INK)
 g.txt(result(r),777,177,18,g.TEAL,2)
 for i in 3:
  var y=201+i*55
  g.card(g.rect(21,y,764,48),g.PAPER,12,1)
  g.txt("0%d"%(i+1),43,y+24,18,g.TEAL)
  var labels=r.issues[i].map(func(code):return Book.LABELS[code])
  g.txt("Perfect sales" if labels.is_empty() else "Fixed    "+ ", ".join(labels),102,y+24,17,g.INK,0,437)
  g.txt("With Kai" if r.help[i] else "Solo",685,y+24,16,g.SLATE,2)
  if not labels.is_empty():g.button(714,y+2,50,44,"",REPORT+"listen:"+str(i),g.MINT,"sound")
 g.txt("Kai    "+advice(r)[1],27,390,18,g.TEAL,0,752)
 var detail="First try %d / 3."%r.exam if r.exam>=0 else ""
 var guide="Tap a speaker to replay each first correction." if Book.first_issue(r)!="" else "Ask Kai   What should I practice?"
 g.txt(detail+guide,27,425,15,g.SLATE,0,754)

static func report_command(g,op):
 if op not in ["listen:0","listen:1","listen:2"]:return
 var r=Book.read(g.s)
 if r.is_empty():return
 var errors=r.issues[int(op.right(1))]
 if not errors.is_empty():g.speak(Lines.COMPLAINTS[errors[0]].answers[0][0])

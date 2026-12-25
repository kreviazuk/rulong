extends RefCounted

const Book=preload("res://scripts/features/hotel_coaching.gd")
const Lines=preload("res://scripts/features/hotel_lines.gd")
const UI=preload("res://scripts/features/service_ui.gd")
const WHO="Olivia"
const REPORT="screen/hotel_report/"
const RULES=["接待三位客人，依次办理入住、修改预订、处理投诉并换房。",
 "每次先选英语回应，再核对房单。三次回应和房单都要一次做对。",
 "可以重听、看翻译。求助 Olivia 或答错，就没有考核加分。"]
const ACTIONS=["办理入住","修改预订","安排换房"]

static func brief(g,f):UI.brief(g,f,"hotel",WHO,RULES)
static func confirm_help(g,f):UI.confirm_help(g,f,WHO)

static func question(g,f):
 var i=f.guest
 var a=f.coach
 var code=a.cases[i]
 UI.header(g,f,Book.TOPICS[i],("考核" if a.exam else "前台")+"   ·   %d / 3"%(i+1))
 g.card(g.rect(20,70,283,374),g.NAVY,16,2)
 g.txt("HARBOR INN",42,104,19,g.MINT)
 g.pic("keyring",264,103,35)
 g.ui.draw_dashed_line(g.origin+Vector2(40,132),g.origin+Vector2(282,132),g.SLATE,2,7)
 if i==0:
  g.txt("欢迎入住",41,168,23,g.GOLD)
  g.card(g.rect(41,199,241,120),g.PAPER,13,1)
  g.pic("house",162,249,68)
  g.txt("港湾旅舍    ·    前台",162,298,16,g.TEAL,1)
  g.txt("先听客人的问题",42,361,18,g.WHITE)
  g.txt("回应后再核对入住要求。",42,401,16,g.MINT)
 else:
  var old=a.original
  g.txt(("原预订" if i==1 else "原住房")+"    %d"%old.number,42,166,22,g.GOLD)
  g.card(g.rect(41,196,241,97),g.PAPER,13,1)
  f.draw_room(g,161,228,old)
  g.txt(f.room_name(old),161,269,17,g.TEAL,1)
  g.txt("%d 晚    ·    %d 张房卡"%[old.nights,old.keys],42,323,18,g.WHITE)
  g.txt("$%d / 晚    ·    %s"%[old.rate,"含早餐" if old.breakfast else "无早餐"],42,359,17,g.WHITE)
  g.txt("只改客人提出的那一项" if i==1 else "换房须保持房型和房价",42,407,17,g.MINT)
 UI.replies(g,f,WHO,ACTIONS[i],"听清客人的要求，选择合适的英语回应。")

static func result(r):
 if not r.exam:return "普通前台班"
 if Book.passed(r):return "考核通过   ·   额外 +1 分"
 if r.help.has(true):return "本班求助过 Olivia，考核未通过"
 return Book.FIXES[r.issues[Book.recommend(r)]]+"，考核未通过"

static func advice(r):
 if Book.independent(r):return ["Three happy guests! The front desk is in good hands.","三位客人都很满意！前台交给你，我放心。"]
 var i=Book.recommend(r)
 if r.issues[i]=="reply":
  return ["Try saying, "+Lines.CASES[r.cases[i]].answers[0][0],"再练一遍「"+Book.LABELS[r.cases[i]]+"」的英语回应吧。"]
 return Book.TIPS[i]

static func slip(g,pay):
 var r=Book.read(g.s)
 UI.slip(g,pay,r,WHO,"前台班结算","房单首次无误",result(r),advice(r))

static func report(g):
 var r=Book.read(g.s)
 g.panel(814,456,"Olivia 的交班记录","book")
 g.txt("好感 %d    ·    累计通过 %d 次考核"%[g.sim.greet(4),r.get("passes",0)],726,34,17,g.TEAL,2)
 g.card(g.rect(21,70,772,74),g.NAVY,15,1)
 g.txt(UI.target(g,"hotel"),40,107,19,g.GOLD,0,385)
 g.txt("普通班照常晋升，差 3 分以内可考核。",771,107,16,g.WHITE,2,327)
 if r.is_empty():
  g.pic("keyring",407,225,80)
  g.txt("先在港湾旅舍上一班吧！",407,309,24,g.TEAL,1)
  g.txt("我会记下你怎样接待客人、修改预订和处理投诉。",407,362,18,g.SLATE,1)
  return
 g.txt("第 %d 天    /    最近一班"%r.day,27,172,18,g.INK)
 g.txt(result(r),782,172,18,g.TEAL,2)
 for i in 3:
  var y=193+58*i
  g.card(g.rect(21,y,772,51),g.PAPER,12,1)
  g.txt("0%d   %s"%[i+1,Book.TOPICS[i]],40,y+25,17,g.TEAL)
  g.txt(Book.LABELS[r.cases[i]],202,y+25,17,g.INK)
  g.txt(Book.FIXES[r.issues[i]],356,y+25,17,g.INK,0,210)
  g.txt("Olivia 协助" if r.help[i] else "独立处理",687,y+25,16,g.SLATE,2)
  g.button(723,y+3,51,44,"",REPORT+"listen:"+str(i),g.MINT,"sound")
 g.txt("Olivia    "+advice(r)[1],27,391,18,g.TEAL,0,757)
 g.txt("点喇叭回听英语回应，也可以问 Olivia   What should I practice?",27,425,15,g.SLATE,0,757)

static func report_command(g,op):
 if op not in ["listen:0","listen:1","listen:2"]:return
 var r=Book.read(g.s)
 if not r.is_empty():g.speak(Lines.CASES[r.cases[int(op.right(1))]].answers[0][0])

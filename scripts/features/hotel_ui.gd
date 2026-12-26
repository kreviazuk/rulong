extends RefCounted

const Book=preload("res://scripts/features/hotel_coaching.gd")
const Lines=preload("res://scripts/features/hotel_lines.gd")
const UI=preload("res://scripts/features/service_ui.gd")
const WHO="Olivia"
const REPORT="screen/hotel_report/"
const RULES=["Serve three guests. Check in, rebook and handle a room complaint.",
 "Reply, then check the booking. Get all three replies and bookings right first try.",
 "Replay or use hints. A mistake or asking Olivia forfeits the bonus."]
const ACTIONS=["Check-in","Edit booking","Room move"]

static func brief(g,f):UI.brief(g,f,"hotel",WHO,RULES)
static func confirm_help(g,f):UI.confirm_help(g,f,WHO)

static func question(g,f):
 var i=f.guest
 var a=f.coach
 var code=a.cases[i]
 UI.header(g,f,Book.TOPICS[i],("Test" if a.exam else "Desk")+"   ·   %d / 3"%(i+1))
 g.card(g.rect(20,70,283,374),g.NAVY,16,2)
 g.txt("HARBOR INN",42,104,19,g.MINT)
 g.pic("keyring",264,103,35)
 g.ui.draw_dashed_line(g.origin+Vector2(40,132),g.origin+Vector2(282,132),g.SLATE,2,7)
 if i==0:
  g.txt("Welcome",41,168,23,g.GOLD)
  g.card(g.rect(41,199,241,120),g.PAPER,13,1)
  g.pic("house",162,249,68)
  g.txt("Harbor Inn    ·    Front desk",162,298,16,g.TEAL,1)
  g.txt("Listen first",42,361,18,g.WHITE)
  g.txt("Reply, then check the request.",42,401,16,g.MINT)
 else:
  var old=a.original
  g.txt(("Booking" if i==1 else "Old room")+"    %d"%old.number,42,166,22,g.GOLD)
  g.card(g.rect(41,196,241,97),g.PAPER,13,1)
  f.draw_room(g,161,228,old)
  g.txt(f.room_name(old),161,269,17,g.TEAL,1)
  g.txt("Nights %d    ·    Keys %d"%[old.nights,old.keys],42,323,18,g.WHITE)
  g.txt("$%d/night    ·    %s"%[old.rate,"Breakfast" if old.breakfast else "No breakfast"],42,359,17,g.WHITE)
  g.txt("Only change one detail" if i==1 else "Keep room type and rate",42,407,17,g.MINT)
 UI.replies(g,f,WHO,ACTIONS[i],"Listen to the request and choose a reply.")

static func result(r):
 if not r.exam:return "Regular desk shift"
 if Book.passed(r):return "Passed   ·   Bonus +1"
 if r.help.has(true):return "Test missed · Used Olivia's help"
 return Book.FIXES[r.issues[Book.recommend(r)]]+" · Test missed"

static func advice(r):
 if Book.independent(r):return ["Three happy guests! The front desk is in good hands.","Three happy guests! You're ready for the desk."]
 var i=Book.recommend(r)
 if r.issues[i]=="reply":
  return ["Try saying, "+Lines.CASES[r.cases[i]].answers[0][0],"Practice the reply for "+Book.LABELS[r.cases[i]]+" again."]
 return Book.TIPS[i]

static func slip(g,pay):
 var r=Book.read(g.s)
 UI.slip(g,pay,r,WHO,"Desk shift results","Perfect bookings",result(r),advice(r))

static func report(g):
 var r=Book.read(g.s)
 g.panel(814,456,"Olivia's shift log","book")
 g.txt("Bond %d    ·    %d tests passed"%[g.sim.greet(4),r.get("passes",0)],726,34,17,g.TEAL,2)
 g.card(g.rect(21,70,772,74),g.NAVY,15,1)
 g.txt(UI.target(g,"hotel"),40,107,19,g.GOLD,0,385)
 g.txt("Normal shifts count. Test within 3 points of promotion.",771,107,16,g.WHITE,2,327)
 if r.is_empty():
  g.pic("keyring",407,225,80)
  g.txt("Start a shift at Harbor Inn!",407,309,24,g.TEAL,1)
  g.txt("I'll log check-ins, booking changes and complaints.",407,362,18,g.SLATE,1)
  return
 g.txt("Day %d    /    Last shift"%r.day,27,172,18,g.INK)
 g.txt(result(r),782,172,18,g.TEAL,2)
 for i in 3:
  var y=193+58*i
  g.card(g.rect(21,y,772,51),g.PAPER,12,1)
  g.txt("0%d   %s"%[i+1,Book.TOPICS[i]],40,y+25,17,g.TEAL)
  g.txt(Book.LABELS[r.cases[i]],202,y+25,17,g.INK)
  g.txt(Book.FIXES[r.issues[i]],356,y+25,17,g.INK,0,210)
  g.txt("With Olivia" if r.help[i] else "Solo",687,y+25,16,g.SLATE,2)
  g.button(723,y+3,51,44,"",REPORT+"listen:"+str(i),g.MINT,"sound")
 g.txt("Olivia    "+advice(r)[1],27,391,18,g.TEAL,0,757)
 g.txt("Replay replies or ask Olivia   What should I practice?",27,425,15,g.SLATE,0,757)

static func report_command(g,op):
 if op not in ["listen:0","listen:1","listen:2"]:return
 var r=Book.read(g.s)
 if not r.is_empty():g.speak(Lines.CASES[r.cases[int(op.right(1))]].answers[0][0])

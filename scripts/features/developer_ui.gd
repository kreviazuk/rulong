extends RefCounted

const Book=preload("res://scripts/features/developer_coaching.gd")
const UI=preload("res://scripts/features/service_ui.gd")
const WHO="Rosa"
const REPORT="screen/developer_report/"
const STEPS=["brief","change","edit","review","report"]
const RULES=["Take a ticket, confirm the change, edit, test, review and explain the release.",
 "Pay and points use first tries on acceptance, tests and release notes.",
 "Pass all five steps on your first try without Rosa's help to earn the bonus."]

static func brief(g,f):UI.brief(g,f,"developer",WHO,RULES)

static func result(r):
 if not r.exam:return "Regular dev shift"
 if Book.passed(r):return "Passed   ·   Bonus +1"
 if r.help.has(true):return "Test missed · Used Rosa's help"
 return Book.TOPICS[Book.recommend(r)]+"Test missed · Retried"

static func advice(r):
 if Book.independent(r):return ["Nice work! Your tests and release notes match the new rule.","The new rule, tests and release notes all match!"]
 match Book.recommend(r):
  "brief":return ["Check what went wrong before promising a fix.","Understand the issue before replying."]
  "change":return ["Repeat the new cutoff and say whether it's included.","Say whether the new threshold is included."]
  "edit":return ["Test the cutoff and the values on either side.","Test at the cutoff and on both sides."]
  "review":return ["Explain what happens right at the cutoff.","Explain what happens exactly at the cutoff."]
 return ["Report the test results and the new rule.","Use the new rule and test results."]

static func slip(g,pay):
 var r=Book.read(g.s)
 UI.slip(g,pay,r,WHO,"Dev shift results","First-try passes",result(r),advice(r))

# At the exact cutoff, only the two inclusive comparisons run the action.
static func _condition(g,id,ticket,revised):
 var y=252 if revised else 183
 var value=ticket.unit+str(int(ticket.value))
 var tint=g.MINT if revised else g.CREAM
 g.card(g.rect(35,y+1,63,51),tint,10,0)
 g.txt("Updated" if revised else "Old rule",66,y+26,16,g.TEAL if revised else g.INK,1)
 g.txt(ticket.metric+"  "+ticket.op+"  "+value,114,y+12,20,g.WHITE,0,335)
 g.txt(Book.Lines.boundary(id,ticket.value),114,y+42,16,tint,0,335)
 g.button(462,y+3,49,46,"",REPORT+("revised" if revised else "original"),tint,"sound")

static func _steps(g,r):
 g.card(g.rect(540,133,318,187),g.PAPER,16,1)
 g.ui.draw_line(g.origin+Vector2(568,158),g.origin+Vector2(568,294),g.PALE,3,true)
 for i in STEPS.size():
  var step=STEPS[i]
  var retry=step in r.issues
  var helped=i in [1,2,3] and r.help[i-1]
  var y=158+34*i
  var detail="First try"
  if retry:detail="Retried"
  if helped:detail="Retried with help" if retry else "With Rosa"
  var tint=g.GOLD if retry or helped else g.MINT
  g.ui.draw_circle(g.origin+Vector2(568,y),12.,tint,true,-1.,true)
  g.txt(i+1,568,y,14,g.INK,1)
  g.txt(Book.TOPICS[step],592,y,17,g.INK,0,131)
  g.txt(detail,837,y,16,g.SLATE if retry or helped else g.TEAL,2,108)

static func report(g):
 var r=Book.read(g.s)
 var c=g.sim.careers
 g.panel(880,466,"Rosa's ticket log","terminal")
 g.txt("Bond %d    ·    %d delivered    ·    %d tests passed"%[g.sim.greet(10),r.get("shifts",0),r.get("passes",0)],797,34,17,g.TEAL,2,475)
 g.card(g.rect(21,67,837,54),g.MINT,14,1)
 g.txt("%s    /    %d pts"%[c.promoted("developer"),c.score("developer")],40,94,18,g.INK,0,270)
 g.txt(UI.target(g,"developer"),837,94,18,g.TEAL,2,491)
 if r.is_empty():
  g.pic("terminal",440,213,84)
  g.txt("Meet Rosa at the library for your first ticket!",440,296,23,g.TEAL,1)
  g.txt("Compare the rules, replay requests and practice explaining your change.",440,354,17,g.SLATE,1)
  g.txt("Regular shifts count. Test within 3 points of promotion.",440,403,16,g.SLATE,1)
  return
 var id=int(r.ticket)
 var original=Book.Lines.original(id)
 var revised=Book.Lines.revised(id)
 g.card(g.rect(21,133,506,187),g.NAVY,16,2)
 g.txt("#%d    %s"%[101+id,revised.zh],38,157,18,g.GOLD,0,222)
 g.txt("Day %d    ·    %s"%[r.day,result(r)],510,157,15,g.WHITE,2,245)
 _condition(g,id,original,false)
 _condition(g,id,revised,true)
 _steps(g,r)
 var pair=Book.practice(r)
 g.card(g.rect(21,332,837,114),g.PAPER,16,1)
 g.txt("Practice with Rosa    /    "+Book.TOPICS[Book.recommend(r)],40,355,16,g.TEAL,0,649)
 g.txt(pair[0],40,388,20,g.INK,0,664)
 g.txt(pair[1],40,421,16,g.SLATE,0,664)
 g.button(721,363,118,53,"Replay",REPORT+"listen",g.MINT,"sound",17)

static func report_command(g,op):
 var r=Book.read(g.s)
 if r.is_empty():return
 match op:
  "listen":g.speak(Book.practice(r)[0])
  "original":g.speak(Book.Lines.original(int(r.ticket)).en)
  "revised":g.speak(Book.Lines.revised(int(r.ticket)).en)

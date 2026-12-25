extends RefCounted

const Book=preload("res://scripts/features/developer_coaching.gd")
const UI=preload("res://scripts/features/service_ui.gd")
const WHO="Rosa"
const REPORT="screen/developer_report/"
const STEPS=["brief","change","edit","review","report"]
const RULES=["接一张工单，先确认需求变更，再修改条件、测试、评审并说明更新。",
 "工资和常规积分只看接单、运行测试和上线说明三项的首次表现。",
 "五步都要一次做对。确认变更、修改条件或评审时求助 Rosa，考核不加分。"]

static func brief(g,f):UI.brief(g,f,"developer",WHO,RULES)

static func result(r):
 if not r.exam:return "普通开发班"
 if Book.passed(r):return "考核通过   ·   额外 +1 分"
 if r.help.has(true):return "本班求助过 Rosa，考核未通过"
 return Book.TOPICS[Book.recommend(r)]+"有重试，考核未通过"

static func advice(r):
 if Book.independent(r):return ["Nice work! Your tests and release notes match the new rule.","新要求、测试结果和上线说明都对上了！"]
 match Book.recommend(r):
  "brief":return ["Check what went wrong before promising a fix.","接单时先弄清楚问题，再答复同事。"]
  "change":return ["Repeat the new cutoff and say whether it's included.","复述新门槛时，记得说明是否包含这个数。"]
  "edit":return ["Test the cutoff and the values on either side.","试试临界值和它两边的数值。"]
  "review":return ["Explain what happens right at the cutoff.","评审时，说明正好达到临界值会怎样。"]
 return ["Report the test results and the new rule.","说明测试结果和新规则，别用原来的数字。"]

static func slip(g,pay):
 var r=Book.read(g.s)
 UI.slip(g,pay,r,WHO,"开发班结算","常规项首次通过",result(r),advice(r))

# At the exact cutoff, only the two inclusive comparisons run the action.
static func _condition(g,id,ticket,revised):
 var y=252 if revised else 183
 var value=ticket.unit+str(int(ticket.value))
 var tint=g.MINT if revised else g.CREAM
 g.card(g.rect(35,y+1,63,51),tint,10,0)
 g.txt("变更后" if revised else "原条件",66,y+26,16,g.TEAL if revised else g.INK,1)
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
  var detail="一次通过"
  if retry:detail="已重试"
  if helped:detail="重试并求助" if retry else "Rosa 协助"
  var tint=g.GOLD if retry or helped else g.MINT
  g.ui.draw_circle(g.origin+Vector2(568,y),12.,tint,true,-1.,true)
  g.txt(i+1,568,y,14,g.INK,1)
  g.txt(Book.TOPICS[step],592,y,17,g.INK,0,131)
  g.txt(detail,837,y,16,g.SLATE if retry or helped else g.TEAL,2,108)

static func report(g):
 var r=Book.read(g.s)
 var c=g.sim.careers
 g.panel(880,466,"Rosa 的工单记录","terminal")
 g.txt("好感 %d    ·    已交付 %d 单    ·    通过 %d 次考核"%[g.sim.greet(10),r.get("shifts",0),r.get("passes",0)],797,34,17,g.TEAL,2,475)
 g.card(g.rect(21,67,837,54),g.MINT,14,1)
 g.txt("%s    /    %d 分"%[c.promoted("developer"),c.score("developer")],40,94,18,g.INK,0,270)
 g.txt(UI.target(g,"developer"),837,94,18,g.TEAL,2,491)
 if r.is_empty():
  g.pic("terminal",440,213,84)
  g.txt("到公共图书馆和 Rosa 接第一张工单吧！",440,296,23,g.TEAL,1)
  g.txt("下班后可以对照新旧条件，回听英语要求，练习说明这次修改。",440,354,17,g.SLATE,1)
  g.txt("普通班也能晋升，离下一级还差 3 分以内就能参加考核。",440,403,16,g.SLATE,1)
  return
 var id=int(r.ticket)
 var original=Book.Lines.original(id)
 var revised=Book.Lines.revised(id)
 g.card(g.rect(21,133,506,187),g.NAVY,16,2)
 g.txt("#%d    %s"%[101+id,revised.zh],38,157,18,g.GOLD,0,222)
 g.txt("第 %d 天    ·    %s"%[r.day,result(r)],510,157,15,g.WHITE,2,245)
 _condition(g,id,original,false)
 _condition(g,id,revised,true)
 _steps(g,r)
 var pair=Book.practice(r)
 g.card(g.rect(21,332,837,114),g.PAPER,16,1)
 g.txt("跟 Rosa 练一句    /    "+Book.TOPICS[Book.recommend(r)],40,355,16,g.TEAL,0,649)
 g.txt(pair[0],40,388,20,g.INK,0,664)
 g.txt(pair[1],40,421,16,g.SLATE,0,664)
 g.button(721,363,118,53,"再听",REPORT+"listen",g.MINT,"sound",17)

static func report_command(g,op):
 var r=Book.read(g.s)
 if r.is_empty():return
 match op:
  "listen":g.speak(Book.practice(r)[0])
  "original":g.speak(Book.Lines.original(int(r.ticket)).en)
  "revised":g.speak(Book.Lines.revised(int(r.ticket)).en)

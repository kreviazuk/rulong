extends RefCounted

const Book=preload("res://scripts/features/taxi_coaching.gd")
const Lines=preload("res://scripts/features/taxi_lines.gd")
const UI=preload("res://scripts/features/service_ui.gd")
const WHO="Ben"
const REPORT="screen/taxi_report/"
const RULES=["接三单，依次处理改道、加站和赶火车。工资和常规积分只看上车和下车题。",
 "每单的目的地、临时请求和下车回应都要一次答对。",
 "赶车不能超过规定的路段数。求助 Ben 或未达标，本班就没有考核加分。"]

static func brief(g,f):UI.brief(g,f,"taxi",WHO,RULES)

static func result(r):
 if not r.exam:return "普通出车班"
 if Book.passed(r):return "考核通过   ·   额外 +1 分"
 for trip in r.trips:
  if trip.help:return "本班求助过 Ben，考核未通过"
 var selected=r.trips[Book.recommend(r)]
 return Book.FIXES[selected.issues[0]]+"，考核未通过"

static func advice(r):
 var trip=r.trips[Book.recommend(r)]
 if "request" in trip.issues:
  return ["Repeat the destination before you set off.","出发前，先向乘客复述一遍目的地。"]
 if "update" in trip.issues:
  var pair=Lines.CASES[trip.kind][int(trip.variant)].answers[0]
  return ["Try saying, "+pair[0],"再练一遍「"+Book.LABELS[trip.kind]+"」的英语回应吧。"]
 if "late" in trip.issues:return Book.TIPS[trip.kind]
 if "reply" in trip.issues:
  return ["Listen for what the rider needs before they get out.","乘客下车前，先听清他们还需要什么。"]
 if trip.help:return Book.TIPS[trip.kind]
 return ["Nice work! You handled every trip on your own.","这一班每单都独立完成，一次就答对了！"]

static func slip(g,pay):
 var r=Book.read(g.s)
 UI.slip(g,pay,r,WHO,"出车班结算","接送首次答对",result(r),advice(r))

static func report(g):
 var r=Book.read(g.s)
 g.panel(814,456,"Ben 的出车记录","book")
 g.txt("好感 %d    ·    累计通过 %d 次考核"%[g.sim.greet(15),r.get("passes",0)],726,34,17,g.TEAL,2)
 g.card(g.rect(21,70,772,74),g.NAVY,15,1)
 g.txt(UI.target(g,"taxi"),40,107,19,g.GOLD,0,385)
 g.txt("普通班照常晋升，差 3 分以内可考核。",771,107,16,g.WHITE,2,327)
 if r.is_empty():
  g.pic("cab",407,225,80)
  g.txt("先去海滨车站接单吧！",407,309,24,g.TEAL,1)
  g.txt("我会记下每趟路线，还有你怎么回应乘客的临时请求。",407,362,18,g.SLATE,1)
  return
 g.txt("第 %d 天    /    最近一班    ·    %d 单"%[r.day,r.trips.size()],27,169,18,g.INK)
 g.txt(result(r),782,169,18,g.TEAL,2,444)
 var row_height=186/r.trips.size()
 for i in r.trips.size():
  var trip=r.trips[i]
  var y=188+i*row_height
  var center=y+mini(46,(row_height-6)/2)
  var route=g.Life.ZH[int(trip.pickup)]+" → "+g.Life.ZH[int(trip.stop)]
  var detail="%d 段"%trip.steps
  if trip.kind=="via":route+=" → "+g.Life.ZH[int(trip.original)]
  elif trip.kind=="change":detail+="   ·   原定去"+g.Life.ZH[int(trip.original)]
  else:detail="赶车路线   %d / %d 段"%[trip.steps,trip.limit]
  var fixes=[]
  for issue in trip.issues:fixes.append(Book.FIXES[issue])
  g.card(g.rect(21,y,772,row_height-6),g.PAPER,12,1)
  g.txt("0%d   %s"%[i+1,Book.LABELS[trip.kind]],39,center-12,17,g.TEAL,0,143)
  g.txt(detail,194,center-12,15,g.SLATE,0,316)
  g.txt("Ben 协助" if trip.help else "独立处理",698,center-12,15,g.SLATE,2)
  g.txt(route,39,center+12,16,g.INK,0,314)
  g.txt("一次答对" if fixes.is_empty() else "、".join(fixes),698,center+12,16,g.TEAL if fixes.is_empty() else g.INK,2,336)
  g.button(723,center-22,51,44,"",REPORT+"listen:"+str(i),g.MINT,"sound")
  if r.trips.size()==1:
   var pair=Lines.CASES[trip.kind][int(trip.variant)].answers[0]
   g.card(g.rect(35,y+89,744,76),g.MINT,11,0)
   g.txt(pair[0],49,y+111,19,g.INK,0,716)
   g.txt(pair[1],49,y+144,16,g.TEAL,0,716)
 g.txt("Ben    "+advice(r)[1],27,391,18,g.TEAL,0,757)
 g.txt("点喇叭回听临时请求的英语回应。",27,425,15,g.SLATE,0,757)

static func report_command(g,op):
 if op not in ["listen:0","listen:1","listen:2"]:return
 var r=Book.read(g.s)
 var i=int(op.right(1))
 if r.is_empty() or i>=r.trips.size():return
 var trip=r.trips[i]
 g.speak(Lines.CASES[trip.kind][int(trip.variant)].answers[0][0])

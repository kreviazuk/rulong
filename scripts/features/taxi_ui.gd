extends RefCounted

const Book=preload("res://scripts/features/taxi_coaching.gd")
const Lines=preload("res://scripts/features/taxi_lines.gd")
const UI=preload("res://scripts/features/service_ui.gd")
const WHO="Ben"
const REPORT="screen/taxi_report/"
const RULES=["Handle a reroute, extra stop and train rush. Pickup and drop-off answers set pay and points.",
 "Get every destination, request and farewell right on the first try.",
 "Stay within the train route limit. Asking Ben or missing a goal forfeits the bonus."]

static func brief(g,f):UI.brief(g,f,"taxi",WHO,RULES)

static func result(r):
 if not r.exam:return "Regular taxi shift"
 if Book.passed(r):return "Passed   ·   Bonus +1"
 for trip in r.trips:
  if trip.help:return "Test missed · Used Ben's help"
 var selected=r.trips[Book.recommend(r)]
 return Book.FIXES[selected.issues[0]]+" · Test missed"

static func advice(r):
 var trip=r.trips[Book.recommend(r)]
 if "request" in trip.issues:
  return ["Repeat the destination before you set off.","Repeat the destination before leaving."]
 if "update" in trip.issues:
  var pair=Lines.CASES[trip.kind][int(trip.variant)].answers[0]
  return ["Try saying, "+pair[0],"Practice the reply for "+Book.LABELS[trip.kind]+" again."]
 if "late" in trip.issues:return Book.TIPS[trip.kind]
 if "reply" in trip.issues:
  return ["Listen for what the rider needs before they get out.","Listen for last requests at drop-off."]
 if trip.help:return Book.TIPS[trip.kind]
 return ["Nice work! You handled every trip on your own.","Every ride perfect on your own!"]

static func slip(g,pay):
 var r=Book.read(g.s)
 UI.slip(g,pay,r,WHO,"Taxi shift results","First-try answers",result(r),advice(r))

static func report(g):
 var r=Book.read(g.s)
 g.panel(814,456,"Ben's ride log","book")
 g.txt("Bond %d    ·    %d tests passed"%[g.sim.greet(15),r.get("passes",0)],726,34,17,g.TEAL,2)
 g.card(g.rect(21,70,772,74),g.NAVY,15,1)
 g.txt(UI.target(g,"taxi"),40,107,19,g.GOLD,0,385)
 g.txt("Normal shifts count. Test within 3 points of promotion.",771,107,16,g.WHITE,2,327)
 if r.is_empty():
  g.pic("cab",407,225,80)
  g.txt("Take a fare at Seaside Station!",407,309,24,g.TEAL,1)
  g.txt("I'll log each route and your replies to changes.",407,362,18,g.SLATE,1)
  return
 g.txt("Day %d    /    Last shift    ·    %d rides"%[r.day,r.trips.size()],27,169,18,g.INK)
 g.txt(result(r),782,169,18,g.TEAL,2,444)
 var row_height=186/r.trips.size()
 for i in r.trips.size():
  var trip=r.trips[i]
  var y=188+i*row_height
  var center=y+mini(46,(row_height-6)/2)
  var route=g.Life.ZH[int(trip.pickup)]+" → "+g.Life.ZH[int(trip.stop)]
  var detail="%d blocks"%trip.steps
  if trip.kind=="via":route+=" → "+g.Life.ZH[int(trip.original)]
  elif trip.kind=="change":detail+="   ·   Was "+g.Life.ZH[int(trip.original)]
  else:detail="Train route   %d / %d blocks"%[trip.steps,trip.limit]
  var fixes=[]
  for issue in trip.issues:fixes.append(Book.FIXES[issue])
  g.card(g.rect(21,y,772,row_height-6),g.PAPER,12,1)
  g.txt("0%d   %s"%[i+1,Book.LABELS[trip.kind]],39,center-12,17,g.TEAL,0,143)
  g.txt(detail,194,center-12,15,g.SLATE,0,316)
  g.txt("With Ben" if trip.help else "Solo",698,center-12,15,g.SLATE,2)
  g.txt(route,39,center+12,16,g.INK,0,314)
  g.txt("First try" if fixes.is_empty() else ", ".join(fixes),698,center+12,16,g.TEAL if fixes.is_empty() else g.INK,2,336)
  g.button(723,center-22,51,44,"",REPORT+"listen:"+str(i),g.MINT,"sound")
  if r.trips.size()==1:
   var pair=Lines.CASES[trip.kind][int(trip.variant)].answers[0]
   g.card(g.rect(35,y+89,744,76),g.MINT,11,0)
   g.txt(pair[0],49,y+111,19,g.INK,0,716)
   g.txt(pair[1],49,y+144,16,g.TEAL,0,716)
 g.txt("Ben    "+advice(r)[1],27,391,18,g.TEAL,0,757)
 g.txt("Replay replies to route changes.",27,425,15,g.SLATE,0,757)

static func report_command(g,op):
 if op not in ["listen:0","listen:1","listen:2"]:return
 var r=Book.read(g.s)
 var i=int(op.right(1))
 if r.is_empty() or i>=r.trips.size():return
 var trip=r.trips[i]
 g.speak(Lines.CASES[trip.kind][int(trip.variant)].answers[0][0])

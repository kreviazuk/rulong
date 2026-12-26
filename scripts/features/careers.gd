extends RefCounted

# An activity owns its live shift, the board owns admission and a single-use receipt.
const SHIFTS={
 "cashier":preload("res://scripts/features/cashier.gd"),
 "hotel":preload("res://scripts/features/hotel.gd"),
 "taxi":preload("res://scripts/features/taxi.gd"),
 "developer":preload("res://scripts/features/developer.gd")
}
const PAGE="screen/jobs"
const CMD=PAGE+"/"
const ServiceUI=preload("res://scripts/features/service_ui.gd")
const COACHES={
 "developer":preload("res://scripts/features/developer_ui.gd"),
 "taxi":preload("res://scripts/features/taxi_ui.gd"),
 "cashier":preload("res://scripts/features/cashier_ui.gd"),
 "hotel":preload("res://scripts/features/hotel_ui.gd")
}
var jobs
var workers={}
var selected=""
var return_to=""
var walking_to=-1
var arrival_op=""
var contract=0
var running=""
var receipt={}
var offset=0
var report_origin=""

func _init(catalog):jobs=catalog
func register(v):
 for key in jobs:
  var job=jobs[key]
  v.add_action(job.place,"jobs","Career  ·  "+job.title,open_at.bind(key))
  if SHIFTS.has(key):
   workers[key]=SHIFTS[key].new()
   v.install(workers[key])
 v.add_screen("jobs",draw,close,command)
 v.add_app("jobs","Career center","briefcase",show)
 v.add_screen("payslip",draw_slip,show_again,slip_command)
 for key in COACHES:
  var ui=COACHES[key]
  v.add_screen(key+"_report",ui.report,close_report,ui.report_command)
 v.occurred.connect(observe)

func open_at(g,key):
 selected=key
 offset=jobs.keys().find(key)/5*5
 return_to="site"
 g.display(PAGE)
func show(g):
 if not jobs.has(selected):selected=g.sim.careers.current()
 return_to=g.page
 g.display(PAGE)
func show_again(g):
 g.display(PAGE)
func report(g):
 report_origin=g.page
 g.display("screen/"+selected+"_report")
func close_report(g):
 g.display(report_origin)
func close(g):
 g.display(return_to)
func observe(g,_place,event,_details):
 if event=="entered" and walking_to>=0:
  if g.room==walking_to:
   open_at(g,selected)
   if arrival_op in ["go_paths","go_special"] and selected=="barista":
    g.venues.cafe_paths.open(g)
    if arrival_op=="go_special":g.venues.cafe_paths.command(g,"special")
  walking_to=-1
  arrival_op=""
func tick(g,_dt):
 if walking_to>=0 and g.auto_id!=walking_to:
  walking_to=-1
  arrival_op=""
 if running!="" and g.page!="screen/shift."+running:running=""

func command(g,op):
 var c=g.sim.careers
 if op.begins_with("role:"):
  var key=op.trim_prefix("role:")
  if jobs.has(key):selected=key
  return
 var job=jobs[selected]
 var place=g.Life.KEY.find(job.place)
 match op:
  "listen":g.speak(job.en+". "+g.Life.EN[place]+".")
  "more":
   offset=(offset+5) if offset+5<jobs.size() else 0
   selected=jobs.keys()[offset]
  "practice":
   if c.hired(selected):g.begin_exchange("hire",place,0,PAGE,-1,false,selected)
  "journal":
   if selected=="barista" and c.hired(selected):g.venues.cafe_shift.journal(g)
   if COACHES.has(selected) and g.sim.is_solo() and c.hired(selected):report(g)
  "service":
   if selected=="barista" and g.sim.is_solo() and g.room==place:g.venues.cafe_shift.start(g)
  "paths":
   if selected=="barista":g.venues.cafe_paths.open(g)
  "go","assess","go_paths","go_special":
   if op in ["go_paths","go_special"] and (selected!="barista" or g.room==place or not g.Life.CafePaths.unlocked(g.sim)):return
   if op=="assess" and (not COACHES.has(selected) or g.room!=place or not c.can_assess(g.sim,selected)):return
   if g.room!=place:
    walking_to=place
    arrival_op=op
    g.navigate(place)
   elif not c.hired(selected):
    if g.sim.late():g.notice("Too late. Come back after sleeping.")
    else:g.begin_exchange("hire",place,0,PAGE,-1,false,selected)
   elif c.blocked()!="":g.notice(c.blocked())
   elif selected=="barista":g.begin_shift()
   elif workers.has(selected):
    contract+=1
    running=selected
    var done=finish.bind(selected,contract)
    if COACHES.has(selected):workers[selected].start(g,c.level(selected),done,op=="assess")
    else:workers[selected].start(g,c.level(selected),done)
func finish(g,correct,total,key,number):
 if number!=contract or running!=key or g.room!=g.Life.KEY.find(jobs[key].place):return
 running=""
 var hook=Callable()
 if COACHES.has(key) and workers[key].coach!=null:hook=workers[key].coach.settle
 receipt=g.settle_shift(key,correct,total,hook)
 if receipt.is_empty():
  g.display(PAGE)
  g.notice("Check your schedule and energy to finish this shift.")
  return
 if receipt.get("coaching",{}).get("fresh",0)>0:g.venues.estate.sync(g)
 g.display("screen/payslip")

func draw(g):
 var c=g.sim.careers
 var job=jobs[selected]
 var index=g.Life.KEY.find(job.place)
 var r=c.record(selected)
 var tier=c.level(selected)
 var ready=c.hired(selected)
 g.panel(844,466,"Career center","briefcase")
 g.txt(g.sim.day_label()+"    "+g.sim.time_label()+"     ·     Shifts today "+str(g.s.shift)+" / 2",757,34,17,g.TEAL,2,397)
 for j in mini(5,jobs.size()-offset):
  var k=jobs.keys()[offset+j]
  var y=72+j*72
  var active=k==selected
  g.button(20,y,264,63,"",CMD+"role:"+k,g.TEAL if active else g.PAPER)
  g.pic(jobs[k].icon,51,y+31,38)
  g.txt(jobs[k].title,81,y+20,18,g.WHITE if active else g.INK,0,127)
  g.txt(g.Life.EN[g.Life.KEY.find(jobs[k].place)],81,y+44,14,g.CREAM if active else g.SLATE,0,129)
  g.txt("Hired" if c.hired(k) else "Hiring",269,y+31,15,g.GOLD if active else g.TEAL,2)
 if jobs.size()>5:
  g.button(24,425,256,32,"More jobs",CMD+"more",g.MINT,"",14)
 else:g.txt("Keep separate ranks for each job",152,443,15,g.SLATE,1,261)
 g.card(g.rect(302,72,521,280),g.PAPER,18,2)
 g.txt(g.Life.ZH[index]+"   ·   "+g.Life.PEOPLE[index+1],324,103,23,g.INK,0,404)
 g.txt(g.Life.EN[index],325,135,17,g.TEAL)
 g.button(751,90,53,51,"",CMD+"listen",g.MINT,"sound")
 var barista=ready and selected=="barista" and g.sim.is_solo()
 var coached=ready and COACHES.has(selected) and g.sim.is_solo()
 if barista:
  if g.Life.CafePaths.unlocked(g.sim):
   g.button(319,146,144,45,"Career paths",CMD+"paths",g.GOLD,"cup",16)
   var active=g.Life.CafePaths.read(g.s).get("active","")
   g.txt(g.Life.CafePaths.TITLES.get(active,"Choose a path"),555,169,16,g.TEAL,1,154)
  else:g.txt("Baristas can choose design or management.",325,171,16,g.INK,0,313)
  if not g.Life.CafeCoaching.read(g.s).is_empty():
   g.button(646,146,159,45,"Mia's shift log",CMD+"journal",g.MINT,"book",15)
 elif coached:
  g.txt(ServiceUI.target(g,selected),325,171,16,g.INK,0,313)
  g.button(646,146,159,45,COACHES[selected].WHO+"'s log",CMD+"journal",g.MINT,"book",16)
 else:g.txt(job.task,325,171,17,g.INK,0,478)
 g.card(g.rect(319,198,486,53),g.NAVY,13,0)
 g.txt("$"+str(c.base(selected))+" base",337,224,21,g.GOLD)
 g.txt("3 hours   ·   18 energy   ·   Perfect +$9",786,224,17,g.CREAM,2,310)
 for j in c.LEVELS.size():
  var x=382+j*120
  var done=ready and j<=tier
  if j>0:g.card(g.rect(x-120,275,120,5),g.TEAL if done else g.PALE,2,0)
  g.ui.draw_circle(g.origin+Vector2(x,277),10,g.TEAL if done else g.PALE,true,-1,true)
  if done:g.ui.draw_circle(g.origin+Vector2(x,277),5,g.GOLD,true,-1,true)
  g.txt(job.ranks[j],x,304,16,g.TEAL if done else g.SLATE,1,115)
  g.txt(str(c.LEVELS[j])+" pts",x,330,14,g.SLATE,1,108)
 var action="Start work" if ready else "Job interview"
 if g.room!=index:action="Go to "+g.Life.ZH[index]
 if ready:
  g.button(303,391,172,55,"Retry interview",CMD+"practice",g.PAPER)
  if barista and g.room==index:
   g.button(485,391,140,55,"Make latte",CMD+"go",g.PAPER,"cup")
   g.button(635,391,187,55,"Serve guests",CMD+"service",g.GOLD,"briefcase")
  elif coached and g.room==index and c.can_assess(g.sim,selected):
   g.button(485,391,140,55,"Regular shift",CMD+"go",g.GOLD,"cash")
   g.button(635,391,187,55,"Promotion test",CMD+"assess",g.TEAL,"briefcase")
  else:g.button(485,391,337,55,action,CMD+"go",g.GOLD,"compass")
  var summary="%d shifts   ·   %d pts   ·   1 per shift, 2 if perfect"%[r.shifts,c.score(selected)]
  if coached:summary="Career pts %d   ·   Shifts %d   +   Perfect %d   +   Tests %d"%[c.score(selected),r.shifts,r.perfect,COACHES[selected].Book.read(g.s).get("passes",0)]
  g.txt(summary,560,371,15,g.TEAL,1,515)
 else:
  g.txt("Visit the workplace and pass the interview.",560,380,15,g.SLATE,1)
  g.button(303,399,519,50,action,CMD+"go",g.GOLD,"compass")

func draw_slip(g):
 if receipt.has("coaching"):
  COACHES[receipt.job].slip(g,receipt)
  return
 var c=g.sim.careers
 var key=receipt.job
 var j=jobs[key]
 var r=c.record(key)
 g.panel(654,407,j.title+"   ·   Clocked out",j.icon)
 g.card(g.rect(22,72,610,135),g.NAVY,17,2)
 g.txt("+$"+str(receipt.wage),56,119,40,g.GOLD)
 g.txt("Base $"+str(receipt.wage-receipt.bonus)+"  +  Bonus $"+str(receipt.bonus),56,173,18,g.WHITE)
 g.txt("First try "+str(receipt.correct)+" / "+str(receipt.total),593,115,23,g.CREAM,2)
 g.txt("Cash $"+str(g.s.cash)+"   ·   "+g.sim.time_label(),593,172,17,g.WHITE,2)
 var up="Promoted to "+c.promoted(key)+"! Next base $"+str(c.base(key)) if receipt.promoted else c.promoted(key)+"   ·   Total "+str(r.points)+" pts   ·   Shifts "+str(r.shifts)+" completed"
 g.txt(up,327,239,22,g.TEAL,1,584)
 g.txt(j.diary,307,289,18,g.INK,1,495)
 g.button(563,268,52,44,"","screen/payslip/listen",g.MINT,"sound")
 g.button(24,332,283,53,"Career center","back",g.PAPER)
 g.button(319,332,311,53,"Keep shopping","screen/payslip/site",g.GOLD,"house")
func slip_command(g,op):
 if op=="listen":
  if receipt.has("coaching"):
   var ui=COACHES[receipt.job]
   g.speak(ui.advice(ui.Book.read(g.s))[0])
  else:g.speak(jobs[receipt.job].diary)
 elif op=="report" and receipt.has("coaching"):report(g)
 elif op=="site":g.display("site")

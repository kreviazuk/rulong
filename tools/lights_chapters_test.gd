extends "res://tools/lights_family_test.gd"
const Ch=preload("res://scripts/features/lights/chapters.gd")

func enter():
 h.open(sim,"chapters",Ch)
 h.game.draw(h)
 check(sim.valid(sim.s),"save on entry")

func fresh():
 sim=Life.new(false)
 h.ui=NullCanvas.new()
 check(sim.choose_start("solo"),"single life")
 enter()

func press(op,value=null):
 for b in h.game.hot:
  if b[1]==op and b[2]==value:
   var p=b[0].get_center()
   check(Rect2(0,0,1000,450).encloses(b[0]),"on screen "+op)
   tap(p.x,p.y)
   check(Ch.valid(h.data,sim.s),"valid chapter "+op)
   check(sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"JSON "+op)
   return true
 return check(false,"missing "+str([op,value,h.game.mode,h.game.tab]))

func restart():
 var copy=JSON.parse_string(JSON.stringify(sim.s))
 check(sim.valid(copy),"cold read")
 sim.s=copy
 sim.careers.s=copy
 enter()

func run_practical():
 press("part",3)
 check(h.game._position(h)==0,"wrong choice")
 for j in 3:press("part",j)
 press("commit")
 check(h.game.mode=="result","photograph")

func classes(field):
 fresh()
 press("tab",3)
 press("tab",4)
 press("tab",0)
 press("major",field)
 press("room",field)
 var before=sim.s.cash
 sim.s.cash=0
 press("enroll")
 check(h.data.is_empty(),"fees checked")
 sim.s.cash=before
 press("enroll")
 check(sim.s.cash==before-Ch.tuition(field),"tuition once")
 var snapshot=JSON.stringify(sim.s)
 check(not h.game.enroll(h,field,field) and JSON.stringify(sim.s)==snapshot,"no reenroll")
 for i in 3:
  if i:
   day()
   enter()
  press("class")
  if not i:
   press("part",2)
   press("part",0)
   restart()
   press("class")
   check(h.game._position(h)==1,"project saved")
   press("part",1)
   press("part",2)
   var minutes=sim.s.time
   sim.s.time=1435
   press("commit")
   check(h.data.school.dates.is_empty(),"late class")
   sim.s.time=minutes
   press("commit")
   check(sim.s.time==minutes+(30 if field==1 else 45),"dorm effect")
  else:run_practical()
  press("done")
  check(h.data.school.dates.size()==i+1 and not h.game.course(h,3),"no repeated credit")
 press("degree")
 var cash=sim.s.cash
 press("graduate",field%2)
 check(sim.s.cash==cash+(0 if field%2 else 36) and not h.game.graduate(h,0),"one diploma")
 check(Ch.Daily.points(sim.s,Ch.SKILLS[field])>0 and Ch.startup(h.data,field)==60,"degree and skill")
 press("done")
 press("tab",1)
 press("field",field)
 press("brand",field)
 press("launch")
 check(h.data.firm.spent==60 and sim.s.cash==cash+(0 if field%2 else 36)-60,"founder discount")
 for i in 6:
  if i:
   day()
   enter()
   press("tab",1)
  press("order",i%2)
  press("part",3)
  press("part",0)
  restart()
  press("resume")
  check(h.data.firm.order[2]==1 and h.data.firm.order[3]==1,"order and error retained")
  press("part",1)
  press("part",2)
  var pay=sim.s.pay
  var wallet=sim.s.cash
  var profit=Ch.price(h.data.firm,i%2,1)-Ch.materials(i%2)
  press("commit")
  check(sim.s.pay==pay+profit and sim.s.cash==wallet+profit,"income matches receipt")
  check(h.data.firm.sales==i+1 and not h.game.craft(h,3) and not h.game.accept(h,0),"no repeat order")
  press("done")
  if i in [1,3]:
   press("upgrade")
   press("expand")
   check(h.data.firm.rank==2+i/2,"expanded studio")
   press("done")
 day()
 restart()
 press("tab",4)
 press("page",1)
 press("reunion")
 press("next")
 press("reply",1)
 check(h.data.meet==sim.s.day and not h.game.reunion(h,0,0),"reunion once")
 press("done")
 check(h.data.firm.gross>0 and h.data.firm.sales==6,"studio receipts")
 var copy=h.data.duplicate(true)
 copy.school.dates[1]=copy.school.dates[0]
 check(not Ch.valid(copy,sim.s),"no duplicate class")
 copy=h.data.duplicate(true)
 copy.firm.order=[1,4,0,0]
 check(not Ch.valid(copy,sim.s),"bad order")
 copy=h.data.duplicate(true)
 copy.notes[0][1]=10
 check(not Ch.valid(copy,sim.s),"damaged photo")

func later_life():
 fresh()
 check(sim.hire("hotel"),"hired")
 check(not sim.careers.finish(sim,"hotel",3,3).is_empty(),"worked shift")
 check(not h.game.retire(h,"hotel"),"too young")
 day()
 sim.s.day+=82
 enter()
 check(Ch.Daily.age(sim.s)>=60,"real age")
 press("tab",2)
 press("retire")
 press("close")
 check(sim.careers.hired("hotel") and h.data.is_empty(),"optional retirement")
 var points=sim.careers.score("hotel")
 press("retire")
 press("leave")
 check(not sim.careers.hired("hotel") and sim.careers.score("hotel")==points,"contract closed but rank kept")
 press("done")
 for i in 3:
  if i:
   day()
   enter()
   press("tab",2)
  var cash=sim.s.cash
  press("club",i)
  run_practical()
  press("done")
  check(sim.s.cash==cash+9 and not h.game.volunteer(h,i),"daily allowance")
 restart()
 press("tab",4)
 press("reunion")
 press("reply",0)
 check(sim.hire("hotel"),"return to work")
 check(sim.careers.score("hotel")==points,"rank after return")
 sim.s.day+=80
 check(Legacy.inherit_home(sim),"handover after retirement")
 enter()
 check(h.data.is_empty() and Ch.Daily.age(sim.s)==18,"no inherited retirement")
 press("tab",4)
 press("generation",-1)
 check(not h.game._journal(h).is_empty(),"old photos remain")
 press("page",1)
 press("generation",1)
 check(h.game._journal(h).is_empty(),"fresh album")

func family_visits():
 fresh()
 solo()
 if not couple():return
 check(N.finish(sim,20,"baby","Sky"),"expecting")
 day()
 day()
 check(N.finish(sim,20,"birth"),"baby")
 enter()
 check(not h.game.welcome(h,0),"wait for adulthood")
 sim.s.day+=44
 enter()
 press("tab",3)
 press("welcome")
 press("close")
 check(h.data.is_empty(),"defer invitation")
 press("welcome")
 press("agree")
 press("done")
 var born=sim.s.day
 var kin_before=JSON.stringify(JSON.parse_string(JSON.stringify(N.family(sim.s))))
 for j in 5:
  sim.s.day=born+[0,6,14,26,36][j]
  sim.s.time=480
  restart()
  press("tab",3)
  press("visit")
  check(h.game.activity==j,"age appropriate visit")
  run_practical()
  press("done")
  check(not h.game.visit(h,0,j) and h.data.kin.Sky[2]==j+1,"one visit per day")
 check(kin_before==JSON.stringify(N.family(sim.s)) and Kids.profiles(sim.s).size()==1,"household unchanged")
 var bad=h.data.duplicate(true)
 bad.kin["Other"]=bad.kin.Sky
 check(not Ch.valid(bad,sim.s),"unknown parent")
 sim.s.day+=120
 check(Legacy.inherit_home(sim) and sim.valid(sim.s),"grandchild does not block succession")
 check(not sim.s.extensions.lights.has("chapters"),"stories archived")

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 for j in 3:
  classes(j)
  if failures:break
 if not failures:later_life()
 if not failures:family_visits()
 print("Life Chapters: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)

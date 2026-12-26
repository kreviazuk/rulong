extends SceneTree

const Life=preload("res://scripts/life.gd")
const Desk=preload("res://scripts/features/lights/desk.gd")
const R=Life.Lights.Residents
const Planner=Life.Lights.Planner
const Years=Planner.Years
const Book=Planner.Book
const Clubs=preload("res://scripts/features/lights/clubs.gd")
const Legacy=preload("res://scripts/features/daily_legacy.gd")
const N=preload("res://scripts/features/neighborhood_book.gd")
const Clock=preload("res://scripts/features/neighborhood_clock.gd")
const Events=preload("res://scripts/features/daily_events.gd")
var sim
var s
var h=Desk.new()
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label)
 return ok

func reset_sim():
 sim=Life.new(false)
 sim.choose_start("solo")
 s=sim.s

func open(id):
 h.open(sim,id,Life.Lights.MODULES[id])

func tap(x,y):
 h.event("down",Vector2(x,y))
 h.event("up",Vector2(x,y))

func frames(count):
 for i in count:h.step(.05)

func persist():
 check(sim.valid(s),"live state")
 check(sim.valid(JSON.parse_string(JSON.stringify(s))),"JSON day %d"%s.day)

func residents():
 reset_sim()
 check(not sim.sleep_at(4),"cannot sleep in unowned villa")
 check(not s.extensions.has("lights"),"opt in only")
 open("residents")
 var d=h.data
 var g={"s":s,"Life":Life}
 for i in 19:
  var id=int(d.order[i])
  var other=R.peer(s,id)
  if i==18:check(other<0,"one person alone")
  else:check(R.peer(s,other)==id and id!=other,"reciprocal pair")
  s.time=790
  check(Clock.at(g,id)[0]==Life.KEY[(id-1)%15],"workplace")
  s.time=940
  if i!=18:check(Clock.at(g,id)[0]==Clock.at(g,other)[0],"meet")
 var id=int(d.order[0])
 var mate=R.peer(s,id)
 s.extensions.first_date={"active":{"step":"booked","who":id,"day":s.day}}
 s.time=960
 check(R.protected(s,id) and Clock.at(g,id)[1].contains("beach date"),"honor date")
 check(not Clock.at(g,mate)[1].contains(Life.PEOPLE[id]),"do not announce absent friend")
 s.extensions.erase("first_date")
 h.game.index=R.IDS.find(id)
 d.links[0].fight=1
 tap(507,398)
 check(d.links[0].fight==0 and sim.greet(id)==1,"mediate")
 tap(507,398)
 check(sim.greet(id)==1,"one mediation")
 var home=Life.Lights.MODULES.build.Plan.create(0)
 home.merge({"owned":true,"clean":1,"invite":1,"until":1170,"host":id},true)
 s.extensions.lights.build=home
 check(N.villa_visitor(s)==id and N.blocked(sim,id,"invite").contains("seaside"),"no double invitations")
 check(Clock.at(g,id)[0]=="home" and Clock.at(g,id)[1].contains("seaside"),"villa guest")
 s.time=1171
 check(N.villa_visitor(s)<0,"visit expires")
 sim.sleep_at(3)
 d.links[0].trust=65
 d.links[0].fight=0
 tap(844,398)
 check(R.attached(s,id)==mate and R.status(s,id)=="Dating","matchmaking")
 R.new_date(sim,id)
 check(R.attached(s,id)==-1,"resolve previous match")
 tap(870,32)
 var before=d.duplicate(true)
 sim.sleep_at(3)
 check(before==d,"pause town")
 tap(870,32)
 for i in 108:
  sim.sleep_at(3)
  var news=d.news.duplicate()
  R.checkin(sim)
  check(news==d.news and news.size()<=36,"daily update once")
  persist()
 check(d.people.any(func(a):return a.level>0) and d.people.any(func(a):return a.items>0),"earn and shop")
 check(d.links.any(func(a):return a.phase==3),"households form")
 check(d.people.any(func(a):return a.home==3),"move homes")
 check(s.extensions.life_path.partner=="single" and N.family(s).is_empty(),"player decides")

func planner():
 reset_sim()
 open("planner")
 var d=h.data
 var start=s.time
 tap(225,40)
 sim.passive(8.)
 check(s.time==start,"pause")
 for i in 3:
  tap(300+79*i,39)
  var before=s.time
  sim.passive(5.)
  check(is_equal_approx(s.time-before,.83*5.*[1,2,4][i]),"time scale")
 tap(611,40)
 check(d.decay==2,"slow hunger")
 s.time=540
 var n=Book.value(s,"hunger")
 sim.advance(36)
 check(n-Book.value(s,"hunger")==2,"half hunger")
 tap(611,40)
 var before=Book.read(s).needs.duplicate()
 sim.advance(180)
 check(before==Book.read(s).needs,"frozen needs")
 tap(72,35)
 for i in 30:
  var p=Vector2(72+i%6*163,100+i/6*57)
  tap(p.x,p.y)
  check(Planner.has(d,i) and Planner.wish(d)==i/3,"trait affects wish")
  check(Planner.cost(d,i/3)==Planner.TASKS[i/3][1]-(5 if i%3==0 else 0),"specialty duration")
  tap(p.x,p.y)
 for i in 4:tap(72+i*163,100)
 check(d.traits==[0,1,2],"three max")
 tap(73,33)
 for i in 7:tap(186,260)
 check(d.queue.size()==6,"queue limit")
 tap(692,170)
 tap(64,397)
 tap(65,269)
 check(d.queue==[0,1,1,1,1,1],"insert first and cancel")
 tap(792,402)
 frames(10)
 check(not h.game.running and d.queue.front()==0 and d.granted==0,"no free food")
 s.meals=1
 tap(792,402)
 tap(220,38)
 frames(20)
 check(d.queue.front()==0,"pause in action")
 tap(300,38)
 var t=s.time
 frames(37)
 check(s.meals==0 and s.time-t==20 and d.queue.size()==5 and d.granted==s.day,"fulfill wish once")
 check(Book.points(s,"cooking")>=2,"skill bonus")
 open("planner")
 frames(40)
 check(d.queue.size()==5 and s.time-t==20,"reopen does not run")
 tap(494,401)
 s.energy=0
 tap(420,329)
 tap(782,402)
 frames(40)
 check(d.queue==[8] and not h.game.running,"avoid exercise when tired")
 tap(299,394)
 check(d.queue.front()==1,"self care")
 sim.sleep_at(3)
 check(d.queue.is_empty() and d.last==-1,"tomorrow has no old queue")
 persist()
 reset_sim()
 Book.state(sim)
 s.day=5
 check(Book.age(s)==24,"normal aging")
 Years.switch_rate(sim)
 s.day=8
 check(Book.age(s)==24,"no age jump")
 s.day=9
 check(Book.age(s)==25 and Events.today(s)[0]==8,"birthday on slow speed")
 Years.switch_rate(sim)
 s.day=100
 check(Book.age(s)==25 and Events.today(s)[0]!=8,"aging off")
 Years.switch_rate(sim)
 s.day=102
 check(Book.age(s)==26,"resume")
 for i in 3:Years.switch_rate(sim)
 check(Years.choice(s)==0 and s.extensions.lights.years.size()==3,"same day compaction")
 persist()

func clubs():
 reset_sim()
 open("clubs")
 var d=h.data
 for i in 10:
  check(Clubs.Catalog.GAMES.has(Clubs.KEYS[i]),"permanent game")
  h.game.respond(h,i%2)
  var t=s.time
  h.game.respond(h,1-i%2)
  check(s.time==t and d.branch==i%2,"one story choice")
  h.game.guests=[1,4,7]
  h.game.theme=1
  h.game.host(h)
  h.game.host(h)
  check(s.time==t+60 and d.stars==3,"party once")
  persist()
  sim.sleep_at(3)
 var festival=sim.extension_state("festival")
 festival.mini={"rounds":1,"best":33,"data":{}}
 var cash=s.cash
 h.game.idx=3
 h.game.claim(h)
 check(s.cash==cash and h.game.idx==0,"return to right club")
 h.game.claim(h)
 h.game.claim(h)
 check(s.cash==cash+18 and d.wins.mini==1,"one record prize")
 sim.sleep_at(3)
 check(not Clubs.ready(h),"no stale prize")
 cash=s.cash
 festival.mini.rounds+=1
 h.game.claim(h)
 check(s.cash==cash+10,"participation prize")
 open("planner")
 h.data.traits=[3,4,5]
 h.data.queue=[7,0]
 s.day+=100
 Planner.rested(s)
 open("clubs")
 festival.mini.rounds+=1
 h.game.claim(h)
 h.game.respond(h,0)
 if not check(Legacy.inherit_home(sim),"inheritance"):return
 open("planner")
 check(h.data.traits.is_empty() and h.data.queue.is_empty(),"new heir chooses")
 open("clubs")
 festival=s.extensions.festival
 festival.mini.rounds+=1
 check(not Clubs.ready(h) and h.data.story==s.day,"household daily limit")
 persist()

func malformed():
 reset_sim()
 var old=Life.new(false)
 old.choose_start("family")
 check(old.valid(old.s),"family untouched")
 old.s.extensions.lights={}
 check(not old.valid(old.s),"solo only")
 for id in Life.Lights.MODULES:
  open(id)
  persist()
 for key in Life.Lights.MODULES:
  for wrong in [null,42,[],{"bad":true}]:
   var bad=s.duplicate(true)
   bad.extensions.lights[key]=wrong
   check(not sim.valid(bad),"reject corrupt "+key)
 for value in [[],null,3,{"unexpected":{}},{"years":[[1,3]]},{"years":[[2,1]]},{"years":[[1,0],[1,2]]}]:
  var bad=s.duplicate(true)
  bad.extensions.lights=value
  check(not sim.valid(bad),"bad lights record")
 var l=s.extensions.lights
 l.planner.traits=[2,2]
 check(not sim.valid(s),"duplicated trait")
 l.planner.traits=[]
 l.clubs.base=1
 check(not sim.valid(s),"invalid club count")
 l.clubs.base=0
 l.residents.order[1]=l.residents.order[0]
 check(not sim.valid(s),"duplicate street id")

func backup():
 var path="user://qa-lights-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 var files=[path,path+".bak",path+".writing"]
 for key in files:
  if not check(not FileAccess.file_exists(key),"fresh isolated save"):return
 sim=Life.new(true,path,true)
 sim.choose_start("solo")
 s=sim.s
 for id in Life.Lights.MODULES:open(id)
 open("planner")
 s.meals=1
 tap(66,255)
 tap(191,255)
 tap(836,409)
 frames(37)
 check(s.meals==0 and h.data.queue==[1],"first action saved")
 sim.save()
 var file=FileAccess.open(path,FileAccess.WRITE)
 if not check(file!=null,"test slot writable"):return
 var bad=s.duplicate(true)
 bad.extensions.lights.planner.queue=[999]
 file.store_string(JSON.stringify({"version":1,"state":bad}))
 file.close()
 sim=Life.new(true,path,true)
 s=sim.s
 if check(sim.source=="backup","malformed primary falls back"):
  open("planner")
  var t=s.time
  frames(40)
  check(h.data.queue.size()==1 and int(h.data.queue.front())==1 and not h.game.running and s.meals==0 and s.time==t,"no replay or automatic spend")
  tap(815,395)
  frames(40)
  var reload=Life.new(true,path,true)
  check(reload.source=="primary" and reload.s.time==t+40 and reload.s.extensions.lights.planner.queue.is_empty(),"resume once and repair primary")
 for key in files:
  if FileAccess.file_exists(key):DirAccess.open("user://").remove(key)

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 residents()
 planner()
 clubs()
 malformed()
 backup()
 print("Lights life: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

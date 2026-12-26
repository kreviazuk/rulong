extends SceneTree

const Life=preload("res://scripts/life.gd")
const Desk=preload("res://scripts/features/lights/desk.gd")
const Family=preload("res://scripts/features/lights/family.gd")
const Kids=preload("res://scripts/features/lights/kids.gd")
const Legacy=preload("res://scripts/features/daily_legacy.gd")
const Book=preload("res://scripts/features/friend_book.gd")
const N=Family.N
const D=Family.D
const Story=D.Stories
var sim
var h=Desk.new()
var failures=0
var tested=0

class NullCanvas:
 func draw_string(_font,_pos,_value,_align,_width,_px,_color):pass
 func draw_rect(_rect,_color):pass
 func draw_circle(_xy,_r,_color,_fill,_width,_smooth):pass
 func draw_colored_polygon(_path,_color):pass
 func draw_style_box(_style,_rect):pass
 func draw_line(_a,_b,_color,_size,_smooth):pass

func check(ok,msg):
 tested+=1
 if not ok:
  failures+=1
  print("FAILED ",msg,"  ",h.message)
 return ok

func tap(x,y):
 h.game.input(h,"down",Vector2(x,y))
 h.game.input(h,"up",Vector2(x,y))
 h.game.draw(h)

func confirm(x,y):
 tap(x,y)
 check(h.game.ask!="","confirmation")
 tap(620,298)

func day():
 check(sim.sleep_at(3),"sleep")

func persist():
 var copy=JSON.parse_string(JSON.stringify(sim.s))
 var d=copy.extensions.lights
 check(Family.valid(d.get("family",{}),copy),"family roundtrip")
 check(Kids.valid(d.get("kids",{}),copy),"kids roundtrip")
 check(sim.valid(copy),"main save roundtrip")

func lesson(i):
 tap(665,43)
 tap(700,190+i*73)
 if not check(h.game.lesson==i,"lesson"):return
 var pieces=h.game.pieces
 tap(690,220+70*pieces.find(2))
 check(h.game.step==0,"wrong answer")
 for n in 3:tap(690,220+70*pieces.find(n))
 check(h.game.lesson==-1,"finished")

func solo():
 h.open(sim,"family",Family)
 for i in [1,2]:
  tap(725,196+i*62)
  tap(720,370)
 tap(725,196)
 for i in 3:
  var p=h.game._scene_point()
  tap(p.x,p.y)
 check(h.data.get("photos")==1 and sim.greet(1)>0,"friends can go out")
 tap(725,260)
 check(h.game.outing<0,"outing daily cap")
 tap(665,43)
 tap(860,170)
 var time=sim.s.time
 tap(860,170)
 check(sim.s.time==time and h.data.chores[0]==sim.s.day,"housework daily cap")
 tap(790,43)
 var cash=sim.s.cash
 var bank=sim.s.bank
 tap(600,195)
 check(sim.s.cash==cash-20 and sim.s.bank==bank+20,"deposit")
 tap(860,195)
 check(sim.s.cash==cash and sim.s.bank==bank,"withdraw")
 h.open(sim,"kids",Kids)
 lesson(1)
 check(h.data.get("badges")==2 and N.Daily.points(sim.s,"sport")>0,"volunteer")
 tap(665,43)
 tap(700,190)
 check(h.game.lesson==-1,"no repeat")
 persist()

func couple():
 day()
 for kind in [1,2]:
  check(Book.plan(sim,20,kind,sim.s.day),"plan")
  check(not Book.finish(sim,20,kind,Book.PLACES[kind],true).is_empty(),"outing")
  day()
 check(Story.mark_read(sim,20) and not Story.respond(sim,20,1).is_empty(),"read story")
 day()
 day()
 check(Story.mark_read(sim,20) and not Story.collect(sim,20,Story.Lines.get_story(20).place).is_empty(),"keepsake")
 sim.reward(20,15)
 var street=Life.Lights.Residents
 street.setup(sim)
 var people=street.world(sim.s)
 var index=street.pos(people,20)
 var other=people.order[0]
 people.order[0]=20
 people.order[index]=other
 people.links[0].phase=2
 check(street.attached(sim.s,20)>0,"existing NPC couple")
 h.open(sim,"family",Family)
 tap(60,380)
 tap(912,42)
 tap(700,230)
 check(h.game.ask=="express" and h.game.detail.contains("relationship"),"explain change before accepting")
 tap(620,298)
 check(street.attached(sim.s,20)<0,"no overlapping partnership")
 check(D.book(sim,20,sim.s.day) and D.wait_until(sim,20) and D.finish(sim,20,0,true) and D.decide(sim,20,true),"first date")
 sim.s.cash+=400
 sim.rent()
 h.open(sim,"family",Family)
 tap(912,42)
 tap(700,230)
 tap(360,290)
 check(N.family(sim.s).is_empty(),"cancel")
 for phase in ["living","engaged","married"]:
  confirm(700,230)
  if not check(N.family(sim.s).get("step")==phase,"relationship "+phase):return false
  day()
  persist()
 var married=sim.s.duplicate(true)
 confirm(700,315)
 check(N.partner(sim.s)==-1 and not D.memory(sim.s,20).is_empty() and sim.valid(sim.s),"divorce preserves photograph")
 sim.s=married
 h.open(sim,"family",Family)
 tap(912,42)
 confirm(700,230)
 tap(542,42)
 tap(730,193)
 check(h.data.apart and h.game.outing==-1,"cool down")
 tap(912,42)
 confirm(700,230)
 tap(300,381)
 check(h.game.actor==1,"partner")
 tap(665,42)
 tap(860,170)
 check(h.data.tension==2,"substitution")
 tap(680,235)
 tap(860,235)
 check(h.data.tension==4,"redistribute")
 tap(720,373)
 check(h.data.tension==1,"make up")
 tap(790,42)
 tap(851,298)
 tap(851,298)
 check(h.data.wallet==30,"one shift")
 var bank=sim.s.bank
 tap(605,195)
 check(h.data.wallet==10 and sim.s.bank==bank+20,"partner deposit")
 confirm(740,376)
 day()
 tap(851,298)
 check(h.data.wallet==10 and sim.s.bank==bank+50,"shared income")
 persist()
 return true

func children():
 h.open(sim,"kids",Kids)
 tap(790,42)
 tap(700,196)
 confirm(700,267)
 if not check(N.family(sim.s).name=="Sky","plan first"):return
 day()
 day()
 confirm(700,305)
 if not check(N.child_age(sim.s)==0,"welcome first"):return
 lesson(0)
 check(N.finish(sim,20,"play") and h.data.first.bond==5,"old care and lesson")
 tap(790,42)
 confirm(700,351)
 check(Kids.blocked(sim.s)!="" and h.data.names.size()==2,"twins planned")
 persist()
 day()
 day()
 h.open(sim,"kids",Kids)
 tap(790,42)
 confirm(700,305)
 if not check(Kids.profiles(sim.s).size()==3,"twins welcomed"):return
 for i in 3:
  tap(80+145*i,375)
  check(h.game.selected==i,"switch child")
  lesson(i)
  check(Kids.profiles(sim.s)[i].marks[i]>0,"child practice")
 persist()
 var broken=h.data.duplicate(true)
 broken.more[0].name=broken.more[1].name
 check(not Kids.valid(broken,sim.s),"duplicate name")
 broken=h.data.duplicate(true)
 broken.more[0].marks[0]=-1
 check(not Kids.valid(broken,sim.s),"negative points")
 broken=sim.s.extensions.lights.family.duplicate(true)
 broken.wallet=-1
 check(not Family.valid(broken,sim.s),"negative balance")
 h.open(sim,"family",Family)
 tap(912,42)
 tap(712,316)
 check(h.game.ask=="" and N.partner(sim.s)==20,"cannot erase family")
 sim.s.day+=12
 h.open(sim,"kids",Kids)
 for i in 4:
  lesson(0)
  day()
 check(h.data.first.marks[0]>=5 and sim.s.done.any(func(line):return Kids.PRIZES[0] in line),"school achievement")
 sim.s.day+=18
 check(N.child_age(sim.s)==18 and Kids.blocked(sim.s)!="","wait for siblings")
 Kids.Years.switch_rate(sim)
 Kids.Years.switch_rate(sim)
 sim.s.day+=4
 check(Kids.blocked(sim.s)!="","frozen ages")
 Kids.Years.switch_rate(sim)
 sim.s.day+=2
 check(Kids.blocked(sim.s)=="","ready to hand over")
 var candidate=sim.s.duplicate(true)
 var history={}
 Kids.archive(candidate,history)
 check(history.lights.kids.more.size()==2 and not candidate.extensions.lights.has("family") and sim.s.bank==candidate.bank,"archive")
 persist()
 sim.s.day+=120
 sim.s.extensions.lights=JSON.parse_string(JSON.stringify(sim.s.extensions.lights))
 h.open(sim,"kids",Kids)
 tap(390,381)
 var pay=Kids.pay_for(h.data.more[1],22,2)
 var before=sim.s.bank
 lesson(2)
 check(sim.s.bank==before+pay,"grown child can contribute")
 var balance=sim.s.bank
 if not check(Legacy.inherit_home(sim),"handover"):return
 check(sim.s.bank==balance and N.Daily.name_of(sim.s)=="Sky" and N.family(sim.s).is_empty(),"heir")
 check(Kids.profiles(sim.s).is_empty() and D.phase(sim.s,20)=="locked" and not D.express(sim,20,true),"no parent romance")
 var old=N.Daily.read(sim.s).archive.front()
 check(Kids.archived_names(old).size()==3 and old.memories.has("first_date"),"history and photo")
 check(sim.valid(sim.s),"second generation")
 h.open(sim,"kids",Kids)
 tap(912,42)
 sim.s.day+=120
 if not check(Legacy.inherit_home(sim),"second handover"):return
 check(N.Daily.read(sim.s).archive.size()==2 and D.phase(sim.s,20)=="locked","grandparents")
 h.open(sim,"kids",Kids)
 tap(912,42)
 persist()

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 sim=Life.new(false)
 h.ui=NullCanvas.new()
 check(sim.choose_start("solo"),"solo")
 solo()
 if couple():children()
 print("Lights family checks=",tested," failures=",failures)
 quit(1 if failures else 0)

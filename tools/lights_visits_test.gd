extends SceneTree
# --headless --audio-driver Dummy -s tools/lights_visits_test.gd -- --smoke
const Life=preload("res://scripts/life.gd")
const Visits=preload("res://scripts/features/lights/visits.gd")
const Desk=preload("res://scripts/features/lights/desk.gd")
const Plans=preload("res://scripts/features/lights/build_plan.gd")
const Friends=preload("res://scripts/features/friend_book.gd")
const Legacy=preload("res://scripts/features/daily_legacy.gd")
const N=Visits.N
const D=Visits.D
var h=Desk.new()
var tested=0
var failed=0
var jump=[]
var visual=false
var screen
var board

class NullCanvas:
 func draw_string(_font,_pos,_value,_align,_width,_px,_color):pass
 func draw_rect(_rect,_color):pass
 func draw_circle(_xy,_r,_color,_fill,_width,_smooth):pass
 func draw_colored_polygon(_path,_color):pass
 func draw_style_box(_style,_rect):pass
 func draw_line(_a,_b,_c,_d,_e):pass
 func draw_texture_rect_region(_t,_r,_s):pass

func _init():run.call_deferred()

func check(ok,label):
 tested+=1
 if not ok:
  failed+=1
  printerr("FAIL ",label)
 return ok

func valid(sim,tag):
 var s=JSON.parse_string(JSON.stringify(sim.s))
 check(sim.valid(s) and Visits.valid(Visits.read(s),s),tag)

func fresh():
 var sim=Life.new(false)
 sim.choose_start("solo")
 return sim

func house(sim):
 var d=Plans.create(0)
 d.owned=true
 d.clean=sim.s.day
 sim.extension_state("lights").build=d

func click(x,y):
 h.time+=1.
 h.event("down",Vector2(x,y))
 h.event("up",Vector2(x,y))
 if not visual:h.game.draw(h)

func image(label):
 if not visual:return
 board.queue_redraw()
 await process_frame
 RenderingServer.force_draw(false)
 await process_frame
 RenderingServer.force_draw(false)
 var img=screen.get_texture().get_image()
 check(img!=null and img.get_size()==Vector2i(1500,675) and img.save_png("user://visits_"+label+".png")==OK,"render "+label)
 print("Captured ",ProjectSettings.globalize_path("user://visits_"+label+".png"))

func draw():
 board.draw_set_transform(Vector2.ZERO,0.,Vector2(1.5,1.5))
 h.game.draw(h)
 board.draw_set_transform(Vector2.ZERO)

func ui():
 var sim=fresh()
 house(sim)
 h.open(sim,"visits",Visits)
 h.action=func(kind,id):jump.append([kind,id])
 check(h.game.tab==0 and Visits.notice(sim.s)=="At the door","arrival")
 await image("door")
 click(692,256)
 check(h.game.tab==1 and h.data.mail.size()==1,"answer")
 h.event("down",Vector2(693,256))
 check(sim.s.time==510,"second tap guard")
 await image("friend")
 click(219,33)
 check(h.game.panel=="roster","roster")
 await image("roster")
 for i in Visits.IDS.size():
  click(109+i%5*194,114+i/5*91)
  check(h.game.who==Visits.IDS[i] and h.game.panel=="","selected")
  click(73,111)
 click(112,115)
 click(901,219)
 check(h.game.panel=="gift","gift picker")
 await image("gifts")
 var favorite=Visits.personality(sim.s,1)
 var money=sim.s.cash
 click(531+favorite%3*169,221+favorite/3*126)
 check(sim.s.cash==money-Visits.PRICES[favorite] and Visits.profile(sim.s,1).trust==9,"matching gift")
 click(516,377)
 click(637,377)
 check(jump==[["visit_walk",1],["visit_game",1]],"host shortcuts")
 click(782,375)
 check(h.game.panel=="fight","confirmation")
 click(600,367)
 check(not Visits.profile(sim.s,1).hurt,"cancel")
 click(782,375)
 click(822,367)
 check(Visits.profile(sim.s,1).hurt,"argument")
 click(901,375)
 check(not Visits.profile(sim.s,1).hurt,"apology")
 click(618,299)
 check(Visits.visitor(sim.s)==1,"guest present")
 await image("guest")
 click(218,396)
 check(h.game.tab==2 and h.game.only,"history filter")
 await image("journal")
 click(889,394)
 check(h.game.page==1,"next")
 click(141,404)
 click(378,106)
 check(h.game.who==1 and h.game.tab==1,"select from journal")
 click(613,305)
 check(Visits.visitor(sim.s)==-1,"goodbye")
 check(sim.sleep_at(4),"go to sleep")
 h.open(sim,"visits",Visits)
 await image("letter")
 var meals=sim.s.meals
 click(709,365)
 check(sim.s.meals==meals+1 and h.data.mail.is_empty(),"gift received")
 valid(sim,"ui round trip")
 click(85,36)
 click(610,394)
 check(h.data.mail.is_empty() and Visits.notice(sim.s)=="","decline")
 click(84,31)
 check(h.game.event.is_empty(),"quiet porch")
 click(723,368)
 check(h.game.panel=="roster","quiet day still offers a friend")

func stories():
 var covered=[]
 for choice in 2:
  var sim=fresh()
  house(sim)
  for day in 4:
   if day:
    sim.sleep_at(4)
    while Visits.notice(sim.s)=="Neighbor mail":
     var before=Visits.read(sim.s).mail.size()
     var reply=Visits.scene(sim.s)
     Visits.respond(sim,reply,0)
     check(Visits.read(sim.s).mail.size()==before-1,"reply delivered")
     Visits.respond(sim,reply,0)
     if not check(Visits.read(sim.s).mail.size()==before-1,"reply cannot duplicate"):break
   for minutes in [480,720,1080]:
    sim.s.time=minutes
    var scene=Visits.scene(sim.s)
    if not check(not scene.is_empty(),"slot"):continue
    var tag=[scene.scene,choice]
    if tag not in covered:covered.append(tag)
    check(scene==Visits.scene(JSON.parse_string(JSON.stringify(sim.s))),"reload keeps event")
    var action=Visits.SCENES[scene.scene][2+choice]
    var cash=sim.s.cash
    Visits.respond(sim,scene,choice)
    check(sim.s.time==minutes+action[1] and sim.s.cash==cash-action[2],"choice "+str(tag))
    var after=sim.s.duplicate(true)
    Visits.respond(sim,scene,choice)
    check(sim.s==after and Visits.notice(sim.s)=="","no repeat")
    valid(sim,"event "+str(tag))
 check(covered.size()==24,"all twelve stories and both alternatives")
 var s=fresh()
 s.s.cash=0
 var event=Visits.scene(s.s)
 Visits.respond(s,event,1)
 check(s.s.cash==0 and Visits.scene(s.s)==event,"no money")
 s.s.time=721
 Visits.respond(s,event,0)
 check(s.s.time==721 and Visits.notice(s.s)=="Afternoon call","stale event")
 s.s.time=1401
 check(Visits.notice(s.s)=="" and Visits.scene(s.s).is_empty(),"late night")

func contacts():
 var sim=fresh()
 var types=[]
 check(Visits.visitor(sim.s)==-1 and not sim.s.extensions.has("lights"),"untouched")
 check(Visits.check_action(sim,16,"love")!="","no child")
 for id in Visits.IDS:
  var t=Visits.personality(sim.s,id)
  if t not in types:types.append(t)
  check(Visits.check_action(sim,id,"love")!="","unrelated friendship")
  var stamp=sim.s.time
  Visits.interact(sim,id,"secret")
  check(sim.s.time==stamp,"not enough trust")
  Visits.interact(sim,id,"chat")
  var after=sim.s.time
  Visits.interact(sim,id,"chat")
  check(sim.s.time==after and after==stamp+10,"daily cap")
  Visits.interact(sim,id,"help")
  if t==0:Visits.interact(sim,id,"gift",t)
  Visits.interact(sim,id,"secret")
  check(Visits.used(sim.s,id,2),"unlocked secret")
  valid(sim,"contact")
  sim.sleep_at(3)
 check(types.size()==5,"personalities")
 var sim2=fresh()
 var who=1
 Visits.interact(sim2,who,"invite")
 check(Visits.visitor(sim2.s)==-1,"no host without home")
 sim2.rent()
 Visits.interact(sim2,who,"invite")
 check(Visits.visitor(sim2.s)==-1,"shy refusal")
 Visits.interact(sim2,who,"visit")
 Visits.interact(sim2,who,"gift",Visits.personality(sim2.s,who))
 Visits.interact(sim2,who,"invite")
 check(Visits.visitor(sim2.s)==who and N.visitor(sim2.s)==who,"apartment integration")
 check(Visits.home_reason(sim2,3)!="" and Visits.scene(sim2.s).id!=who,"no duplicate")
 sim2.advance(180)
 check(Visits.visitor(sim2.s)==-1 and Visits.home_reason(sim2,2)!="","limited guest")
 valid(sim2,"apartment")
 Visits.remember(sim2,who,"Bay Cup")
 var trust=Visits.profile(sim2.s,who).trust
 Visits.remember(sim2,who,"Bay Cup")
 check(Visits.profile(sim2.s,who).trust==trust and Visits.latest(sim2.s,who).label=="Bay Cup","memory hook")
 # A language update must not let the player earn trust twice on the same day.
 for pair in [["一起去老旅舍探险","Explore the old inn together"],["一起玩翻翻乐","Play matching pairs"],["和 Mia 聊聊今天","Talk about today with Mia"],
    ["和 Alex Smith 温暖拥抱","Warm hug with Alex Smith"],["和 AlexandertheGreat1234 藏起拖鞋","Hide slippers with AlexandertheGreat1234"]]:
  Visits.remember(sim2,who,pair[0])
  var prior=Visits.read(sim2.s).duplicate(true)
  Visits.remember(sim2,who,pair[1])
  check(Visits.read(sim2.s)==prior,"legacy memory stays unique "+pair[1])
 for i in 100:Visits.remember(sim2,who,str(i))
 check(Visits.read(sim2.s).log.size()==Visits.MAX_LOG,"bounded history")
 valid(sim2,"memory")

func romance():
 var sim=fresh()
 sim.s.cash+=900
 sim.reward(20,10)
 sim.sleep_at(3)
 for kind in [1,2]:
  check(Friends.plan(sim,20,kind,sim.s.day),"plan")
  check(not Friends.finish(sim,20,kind,Friends.PLACES[kind],true).is_empty(),"completed")
  sim.sleep_at(3)
 var story=D.Stories
 check(story.mark_read(sim,20) and not story.respond(sim,20,1).is_empty(),"story")
 for i in 2:sim.sleep_at(3)
 check(story.mark_read(sim,20) and not story.collect(sim,20,story.Lines.get_story(20).place).is_empty(),"keepsake")
 sim.reward(20,15)
 check(D.express(sim,20,true) and D.book(sim,20,sim.s.day),"date accepted")
 check(Visits.check_action(sim,20,"love")!="" and Visits.home_reason(sim,20)!="","date pending")
 check(D.wait_until(sim,20) and D.finish(sim,20,0,true) and D.decide(sim,20,true),"together")
 Visits.interact(sim,20,"love")
 var love=Visits.profile(sim.s,20).love
 check(love>=5 and Visits.check_action(sim,19,"love")!="","exclusive")
 Visits.interact(sim,20,"fight")
 check(Visits.profile(sim.s,20).love==love-5 and D.phase(sim.s,20)=="dating","status preserved")
 Visits.interact(sim,20,"sorry")
 valid(sim,"lover")
 sim.s.day+=120
 house(sim)
 Visits.interact(sim,20,"invite")
 check(Visits.visitor(sim.s)==20,"household guest")
 check(Legacy.inherit_home(sim),"handover")
 check(Visits.profile(sim.s,20).love==0 and Visits.visitor(sim.s)==-1,"reset")
 check(not Visits.read(sim.s).log.is_empty() and not N.Daily.read(sim.s).archive.back().memories.lights.visits.people.is_empty(),"history kept")
 valid(sim,"new generation")

func invalid():
 var sim=fresh()
 Visits.respond(sim,Visits.scene(sim.s),0)
 var d=Visits.read(sim.s)
 check(Visits.valid(d,sim.s),"valid event")
 for field in ["people","stamp","mail","log"]:
  var bad=d.duplicate(true)
  bad.erase(field)
  check(not Visits.valid(bad,sim.s),"missing "+field)
 for v in [-1,1.5,"bad",null,16,22]:
  var bad=d.duplicate(true)
  bad.log[0].id=v
  check(not Visits.valid(bad,sim.s),"bad entry")
  bad=d.duplicate(true)
  bad.mail[0].id=v
  check(not Visits.valid(bad,sim.s),"bad sender")
 var broken=d.duplicate(true)
 broken.people["1"].love=1
 check(not Visits.valid(broken,sim.s),"no invented love")
 broken=d.duplicate(true)
 broken.mail.append(d.mail[0])
 check(not Visits.valid(broken,sim.s),"duplicate mail")
 broken=d.duplicate(true)
 broken.mail[0].choice=2
 check(not Visits.valid(broken,sim.s),"declined mail")

func run():
 if not "--smoke" in OS.get_cmdline_user_args():
  quit(2)
  return
 visual="--visual" in OS.get_cmdline_user_args()
 if visual:
  screen=SubViewport.new()
  screen.size=Vector2i(1500,675)
  screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS
  root.add_child(screen)
  board=Node2D.new()
  screen.add_child(board)
  board.draw.connect(draw)
  h.ui=board
 else:h.ui=NullCanvas.new()
 await ui()
 if visual:
  h.ui=null
  screen.queue_free()
  await process_frame
 stories()
 contacts()
 romance()
 invalid()
 print("Lights visits: ",tested," checks, failures=",failed)
 quit(1 if failed else 0)

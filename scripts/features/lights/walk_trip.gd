extends RefCounted

const Book=preload("res://scripts/features/lights/walk_book.gd")
const Escort=preload("res://scripts/features/lights/escort.gd")
const Desk=preload("res://scripts/features/lights/desk.gd")
const A=preload("res://scripts/features/lights/walk_art.gd")
const Words=preload("res://scripts/features/lights/walk_stories.gd")
const CODE="together"
var escort=Escort.new()
var h=Desk.new()
var who=-1
var last_point=Vector2.INF
var site=-1
var kid=""
var age=-1
var pose=0
var lens=[]
var result=""
var decision=-1
var rendered=false

func active():return who>0

func pause():
 escort.clear()
 last_point=Vector2.INF
 who=-1
 site=-1
 age=-1
 kid=""
 lens=[]
 result=""
 decision=-1

func start(g,c):
 var r=Book.route(g.s)
 if not g.sim.is_solo() or r.is_empty() or not c.active or c.mode!="walk":return
 if Book.blocked(g.s,r.who,r.kid)!="":return
 if c.stage.swim.wet(c.point):
  c.guide.start(g,c,c.guide.BEACH,false,"coast:join")
  return
 pause()
 who=int(r.who)
 site=int(r.site)
 kid=r.kid
 age=Book.age(g.s,kid)
 c.neighbors.hello=""
 resume(g,c)

func resume(g,c):
 if not active() or c.mode!="walk":return
 c.guide.start(g,c,site,false,CODE)
 if c.guide.destination<0:
  pause()
  g.notice("Open Walk invites on the sidewalk to resume")

func near(c):
 return active() and c.point.distance_squared_to(c.guide.goal(c.stage.district,site))<=2.25

func tick(g,c,dt):
 if not active():return
 if Book.route(g.s).is_empty() or c.guide.destination>=0 and c.guide.story!=CODE:
  pause()
  return
 var lead=Book.leader(g.s)
 if last_point.is_finite() and dt>0 and Book.pace(g.sim,last_point.distance_to(c.point)):
  var thanks=["A good stretch!","Thanks for letting me lead!","Look, I found the way!"][lead]
  g.notice(names(g)[lead]+"  ·  "+thanks)
 last_point=c.point
 escort.update(g,c,dt,who,age,lead)

func arrive(g,c):
 if not near(c) or c.mode!="walk" or Book.route(g.s).is_empty():return
 var reason=Book.blocked(g.s,who,kid)
 if reason!="":
  pause()
  g.notice(reason)
  return
 c.guide.clear()
 c.show(g,"stroll")
 c.guide.frame_stop(c,site)
 lens=[c.stage.orbit,c.stage.elevation,c.stage.zoom]
 pose=0
 frame(g,c)

func frame(g,c):
 var stage=c.stage
 var angle=lens[0]
 if site==16 and c.landmarks.levels[1]>0:angle=1.61
 stage.orbit=angle+([0.,0.,.41][pose])
 stage.elevation=[.115,.09,.19][pose]
 stage.zoom=[5.05,3.55,6.7][pose]
 if site==20 and pose==2:stage.elevation=.32
 c._travel(g)
 stage.update(0.,c.point,c.heading,false,true)
 c.neighbors.update(g,c,0.)
 escort.pose(g,c,who,age,Book.leader(g.s))
 # The first redraw still contains the last frame of the approach.
 rendered=false

func picture(c):
 if DisplayServer.get_name()=="headless":return ""
 var cam=c.stage.viewport.get_texture().get_image()
 if cam==null or cam.is_empty():return ""
 cam.resize(420,roundi(420.*cam.get_height()/cam.get_width()),Image.INTERPOLATE_BILINEAR)
 var data=Marshalls.raw_to_base64(cam.save_jpg_to_buffer(.8))
 return data if data.length()<=Book.MAX_PHOTO else ""

func choose(g,c,pick):
 if decision!=-1 or not near(c) or c.mode!="stroll" or not rendered:return
 result=Book.finish(g.sim,site,pick,picture(c),Words.ROWS[site][0])
 if result=="":return
 decision=pick
 g.display(c.PAGE)

func close(g,c):
 if not lens.is_empty():
  c.stage.orbit=lens[0]
  c.stage.elevation=lens[1]
  c.stage.zoom=lens[2]
 pause()
 c.show(g,"walk")

func names(g):
 var list=[Book.N.Daily.name_of(g.s),g.Life.PEOPLE[who]]
 if kid!="":list.append(kid)
 return list

func take_turn(g,c,i):
 if not active() or c.mode!="walk" or not Book.take_lead(g.sim,i):return
 escort.update(g,c,0.,who,age,i)
 last_point=c.point
 g.notice(names(g)[i]+" is leading. Walk 12 m each for a bonus.")

func controls(g,c):
 if not active() or not Book.family_walk(g.s):return
 var people=names(g)
 var r=Book.route(g.s).get("relay",[0,0,0,0])
 var w=111
 var left=g.view.x-g.margin-people.size()*w
 for i in people.size():
  var x=left+i*w
  var current=i==r[0]
  var progress=int(r[i+1])
  var rect=g.rect(x,14,w-4,52)
  g.card(rect,g.GOLD if current else Color("163848eb"),15,2)
  var ink=Color("163848") if current else g.WHITE
  g.txt(people[i],x+53,29,17,ink,1,w-14)
  var text="Leading" if current else "Take lead"
  if progress>=Book.LEG:text="Leading  ·  Done" if current else "Done"
  g.txt(text,x+53,48,13,ink,1,w-13)
  g.ui.draw_rect(g.rect(x+9,59,89,3),Color("fffaed55"))
  g.ui.draw_rect(g.rect(x+9,59,89.*progress/Book.LEG,3),Color("21867b") if current else g.MINT)
  g.hit(rect,c.CMD+"lead:"+str(i))

func command(g,c,op):
 match op:
  "walk_angle":
   if decision<0:
    pose=(pose+1)%3
    frame(g,c)
  "walk_a","walk_b":choose(g,c,int(op=="walk_b"))
  "walk_close":close(g,c)

func button(g,c,x,y,w,height,label,op,bg):
 h.btn(x,y,w,height,label,bg,A.INK,18)
 g.hit(g.rect(x,y,w,height),c.CMD+op)

func draw(g,c):
 var o=((g.view-Vector2(1000,500))*.5).round()
 g.origin=o
 h.ui=g.ui
 var story=Words.ROWS[site]
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("173b4a"))
 g.ui.draw_set_transform(o)
 h.box(12,16,598,468,A.MILK,17)
 var live=c.stage.viewport.get_texture()
 if DisplayServer.get_name()!="headless":A.cover(h,live,Rect2(24,28,574,375))
 var company=g.Life.PEOPLE[who]+(" and "+kid if kid!="" else "")
 h.text(c.guide.NAMES[site]+"   /   A day with "+company,290,442,23,A.INK,468)
 A.stamp(h,553,427,site)
 h.box(626,16,363,468,"f6e9cf",19)
 h.box(650,36,315,55,"e5d5b6",14)
 h.text("Day %d     "%g.s.day+g.sim.time_label(),807,63,18,A.SEA,280)
 h.text(story[0],807,129,27,A.INK,319)
 if decision<0:
  A.lines(h,story[2],807,200,15,19)
  h.text("Pick a response for your photo",807,263,17,"96704c")
  var seen=int(Book.read(g.s).get("cards",{}).get(str(site),{}).get("seen",0))
  button(g,c,646,294,323,61,story[3]+("  ·  Selected" if seen==1 else ""),"walk_a",A.GOLD)
  button(g,c,646,369,323,61,story[4]+("  ·  Selected" if seen==2 else ""),"walk_b",A.MINT)
  button(g,c,37,41,153,50,["Close up","New angle","Front view"][pose],"walk_angle",A.MILK)
  h.text("25 min total",805,458,15,A.SEA)
  button(g,c,489,41,95,50,"Later","walk_close",A.MILK)
 else:
  A.lines(h,story[5+decision],807,194,15,19)
  h.line(660,249,952,249,"d7c6a6",2.)
  h.face(who,700,299,60)
  A.lines(h,Words.NOTES[who],844,299,12,17,A.SEA)
  h.text(result,808,367,17,"a45435",314)
  button(g,c,650,403,315,59,"Save postcard  ·  Back to street","walk_close",A.GOLD)
 g.ui.draw_set_transform(Vector2.ZERO)
 h.ui=null
 rendered=true

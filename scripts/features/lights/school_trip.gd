extends "res://scripts/features/lights/walk_trip.gd"

const School=preload("res://scripts/features/lights/school_book.gd")
const Pupil=preload("res://scripts/features/lights/school_escort.gd")
var school=false
var pupil=Pupil.new()
var carry=0.
var leader=0
var subject=0
var session

func active():
 return school or super.active()

func pause():
 if school:
  pupil.clear()
  if session!=null and session.dirty:session.save()
  session=null
  school=false
  carry=0.
 super.pause()

func to_school(g,c,id):
 if not g.sim.is_solo() or c.mode!="walk" or not c.active:return
 var r=School.today(g.s,id)
 if School.reason(g.sim,id)!="" or r.is_empty():return
 if c.stage.swim.wet(c.point):
  c.guide.start(g,c,c.guide.BEACH,false,"coast:school:"+str(id))
  return
 pause()
 session=g.sim
 school=true
 kid=id
 age=School.Kids.Years.age(g.s,School.child(g.s,kid).born)
 subject=School.lesson(g.s,School.child(g.s,kid))
 site=6
 leader=int(r[1])
 c.neighbors.hello=""
 resume(g,c)

func resume(g,c):
 if not school:return super.resume(g,c)
 if c.mode!="walk":return
 var r=School.today(g.s,kid)
 if r.is_empty():return pause()
 # Leaving from the school itself? Take a loop via the library so the
 # morning walk always involves actual movement.
 if near(c) and r[2]+r[3]<5:site=9
 c.guide.start(g,c,site,false,CODE)
 if c.guide.destination!=site:return pause()
 pupil.follow(c,0.,age,leader)
 last_point=c.point
 g.notice("Walk together. Lead 12 m each for a bonus." if site==6 else "Take the library path to Oak School.")

func tick(g,c,dt):
 if not school:return super.tick(g,c,dt)
 var r=School.today(g.s,kid)
 if r.is_empty() or c.guide.destination>=0 and c.guide.story!=CODE:return pause()
 if last_point.is_finite() and dt>0 and r[leader+2]<School.LEG:
  var distance=c.point.distance_to(last_point)
  if distance<2.:carry+=distance
  if carry>=1.:
   r[leader+2]=mini(School.LEG,int(r[leader+2])+int(carry))
   carry=fmod(carry,1.)
   g.sim.dirty=true
   if r[leader+2]==School.LEG:
    g.sim.save()
    g.notice("I know the way now!" if leader else "Can I lead the next part?")
 last_point=c.point
 pupil.follow(c,dt,age,leader)

func take_turn(g,c,i):
 if not school:return super.take_turn(g,c,i)
 var r=School.today(g.s,kid)
 if c.mode!="walk" or i not in [0,1] or r.is_empty() or leader==i:return
 carry=0.
 leader=i
 r[1]=i
 g.sim.save()
 pupil.follow(c,0.,age,leader)
 g.notice((School.English.display(kid) if leader else School.Kids.N.Daily.name_of(g.s))+" is leading.")

func controls(g,c):
 if not school:return super.controls(g,c)
 var r=School.today(g.s,kid)
 if r.is_empty():return
 for i in 2:
  var x=g.view.x-g.margin-264+i*132
  var box=g.rect(x,12,126,55)
  var ink=Color("193c4d") if i==leader else g.WHITE
  g.card(box,g.GOLD if i==leader else Color("163848ed"),15,2)
  g.txt(School.Kids.N.Daily.name_of(g.s) if not i else School.English.display(kid),x+63,28,17,ink,1,119)
  g.txt(("Lead" if i!=leader else "Leading")+"   %d/12 m"%r[2+i],x+63,48,14,ink,1,119)
  g.ui.draw_rect(g.rect(x+10,59,106,3),Color("ffffff55"))
  g.ui.draw_rect(g.rect(x+10,59,106.*r[2+i]/12.,3),Color("329580") if i==leader else g.MINT)
  g.hit(box,c.CMD+"lead:"+str(i))

func arrive(g,c):
 if not school:return super.arrive(g,c)
 if c.mode!="walk" or not near(c):return
 var r=School.today(g.s,kid)
 if r.is_empty() or School.reason(g.sim,kid)!="":
  g.notice("Try the walk another day.")
  pause()
  return
 if site==9 or r[2]+r[3]<5:
  site=6
  resume(g,c)
  return
 c.guide.clear()
 c.show(g,"stroll")
 c.guide.frame_stop(c,6)
 lens=[c.stage.orbit,c.stage.elevation,c.stage.zoom]
 pose=0
 frame(g,c)

func frame(g,c):
 if not school:return super.frame(g,c)
 var stage=c.stage
 stage.orbit=lens[0]+(.34 if pose else 0.)
 stage.elevation=.10 if not pose else .20
 stage.zoom=4.42 if not pose else 6.2
 c._travel(g)
 stage.update(0.,c.point,c.heading,false,true)
 c.neighbors.update(g,c,0.)
 pupil.follow(c,0.,age,leader,true)
 rendered=false

func choose(g,c,pick):
 if not school:return super.choose(g,c,pick)
 if decision!=-1 or not near(c) or c.mode!="stroll" or site!=6 or not rendered:return
 if not pupil.child or not pupil.child.body.visible:return
 result=School.finish(g.sim,kid,pick)
 if result!="":
  decision=pick
  g.display(c.PAGE)

func draw(g,c):
 if not school:return super.draw(g,c)
 var o=((g.view-Vector2(1000,500))*.5).round()
 g.origin=o
 h.ui=g.ui
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("173b4a"))
 g.ui.draw_set_transform(o)
 h.box(12,18,550,464,A.MILK,18)
 if DisplayServer.get_name()!="headless":A.cover(h,c.stage.viewport.get_texture(),Rect2(23,29,528,377))
 var name=School.English.display(kid)
 h.text(name+"   ·   Oak School   /   Day %d"%g.s.day,288,442,23,A.INK,506)
 h.box(576,18,411,464,"f6e9cf",18)
 var topic=School.TOPICS[subject]
 h.text(topic[0],780,73,29,A.SEA)
 h.text("Packed   ·   "+School.ITEMS[subject],780,121,19,A.INK,374)
 h.line(609,155,951,155,"e2cdac",2.)
 if decision<0:
  h.text("What will you say to "+name+"?",780,196,21,A.INK,375)
  button(g,c,598,238,365,73,topic[2],"walk_a",A.GOLD)
  button(g,c,598,330,365,73,topic[3],"walk_b",A.MINT)
  button(g,c,37,41,132,47,"New angle","walk_angle",A.MILK)
  button(g,c,433,41,103,47,"Later","walk_close",A.MILK)
  h.text("10 min   ·   See the reply tomorrow",780,448,16,A.SEA)
 else:
  h.text("See you after school!",780,216,25,A.INK,373)
  h.text(result,780,274,19,A.SEA,366)
  h.text("Check the school bag tomorrow.",780,318,18,A.INK,360)
  button(g,c,598,385,365,62,"Back to the street","walk_close",A.GOLD)
 g.ui.draw_set_transform(Vector2.ZERO)
 h.ui=null
 rendered=true

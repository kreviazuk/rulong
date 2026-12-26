extends RefCounted

const Events=preload("res://scripts/features/lights/street_events.gd")
const Art=preload("res://scripts/features/lights/walk_art.gd")
const Ink=preload("res://scripts/features/lights/visit_art.gd")
const PAPER=Ink.PAPER
const GREEN=Ink.TEAL
const DARK=Ink.SEA
const GOLD=Ink.GOLD
const MINT=Ink.MINT
var a
var b
var near_id
var place
var roles=[0,1,2]
var page=""
var result=""
var hot=[]
var last=-1

static func line(s,id,other):
 var d=Events.read(s)
 if Events.reunion(s,id,other):
  return "We've been saving you a spot!" if id<other else "Ready to open for the day?"
 if Events.same(d,id,other) and d.end>0 and d.day+1==s.day:
  return "That was a busy day!" if id<other else "We should do this again."
 if Events.same(d,id,other) and d.day==s.day:
  return "We can start setting up." if id<other else "See you tomorrow, same place!"
 var town=Events.T.read(s)
 if town.is_empty():return "Good morning!"
 var p=Events.T.person(town,id)
 if p.action==4:return "I'm sorry about yesterday." if id<other else "Can we start over?"
 if not Events.POP.has(int(p.at)):return "Beautiful day for a walk."
 return Events.POP[int(p.at)][1 if id<other else 2]

# Enter from a real street conversation. Back closes directly onto the street.
func meet(g,c,id,other):
 if Events.live(g.s,id)!=other or c.neighbors.paired(id)!=other:
  c.neighbors.solo_chat(g,c,id)
  return
 var lights=g.venues.lights
 if lights.opened or g.page!=c.PAGE or c.mode!="walk":return
 near_id=id
 a=mini(id,other)
 b=maxi(id,other)
 place=int(Events.T.person(Events.T.read(g.s),a).at)
 var d=Events.read(g.s)
 if Events.reunion(g.s,a,b):page="opening"
 elif Events.pending(d) or d.get("day",0)==g.s.day:page="busy"
 else:page="roles"
 lights.opened=true
 c.stage.set_rendering(false)
 lights.desk.action=lights.jump.bind(g)
 lights.desk.open(g.sim,Events.KEY,get_script())
 lights.desk.game=self
 g.display(lights.PAGE)

func start(_h):pass
func tick(_h,_dt):pass

func input(h,kind,p):
 if kind!="down":return
 for item in hot:
  if not item[0].has_point(p):continue
  hot.clear()
  var op=item[1]
  var v=item[2]
  match op:
   "swap":
    if page!="roles":return
    var row=int(v)/3
    var job=int(v)%3
    var i=roles.find(job)
    roles[i]=roles[row]
    roles[row]=job
    last=row
   "start":
    if page!="roles":return
    result=Events.setup(h.sim,a,b,roles)
    if result=="":return h.toast("This group has moved on")
    page="booked"
    h.save()
   "open":
    if page!="opening":return
    result=Events.finish(h.sim,a,b,v)
    if result=="":return h.toast("The pop-up has ended")
    page="done"
    h.save()
   "talk":h.action.call("talk_alone",near_id)
   "leave":h.action.call("leave_pair",near_id)
  return

func button(h,x,y,w,height,caption,op,value=null,bg=MINT,size=18):
 h.btn(x,y,w,height,caption,bg,PAPER if bg in [DARK,GREEN] else DARK,size)
 hot.append([Rect2(x,y,w,height),op,value])

func marquee(h,row):
 Ink.card(h,15,14,354,418)
 Art.vignette(h,22,21,340,h.time,place)
 # Striped awning and timber counter. Keep the expressions unobstructed.
 for i in 10:
  var shade="f18062" if i%2 else "ffefce"
  var x=22+i*34
  h.box(x,19,34,22,shade,3)
  h.oval(x+17,40,17,10,shade)
 for i in 2:
  var x=118+148*i
  var y=117+sin(h.time*2.3+i*2)*2
  h.dot(x,y,52,PAPER)
  h.dot(x,y,48,GOLD if i==last else MINT)
  h.face([a,b][i],x,y,90)
  h.box(x-61,158,122,30,GREEN,12)
  h.text(h.sim.PEOPLE[[a,b][i]],x,173,16,PAPER,114)
 h.text(row[0],192,219,23,DARK,322)
 h.text(h.sim.EN[place],192,251,17,GREEN,304)
 if page in ["roles","busy"]:
  for i in 2:
   h.box(30,277+i*47,324,41,["f6e9d2","dbf1e3"][i],12)
   h.text(row[i+1],192,297+i*47,17,DARK,300)
 else:
  h.box(32,277,320,89,"e2f3e4",14)
  if page=="done":Art.stamp(h,116,320,Events.R.SPOTS.find(place))
  else:Ink.potted(h,107,324)
  h.text(["A brave start","One happy match","A perfect team"][int(h.data.score)],240,307,18,DARK,190)
  h.text("You  ·  "+row[3][h.data.job],240,337,16,GREEN,197)
 var n=Events.C.strength(h.s,a,b)
 h.text("Their friendship   %d / 100"%n,192,391,16,DARK,300)
 h.box(56,408,272,8,"e1e6db",4)
 h.box(56,408,2.72*n,8,GREEN,4)

func board(h,row):
 var targets=Events.preferences(h.s,a,b)
 h.text("Who's doing what?",679,43,26,DARK)
 h.text("Pick a job to swap it with the current holder.",679,78,17,GREEN,543)
 for i in 3:
  var y=106+i*85
  var selected=i<2 and targets[i]==roles[i]
  h.box(397,y,573,77,PAPER,14)
  h.text([h.sim.PEOPLE[a],h.sim.PEOPLE[b],"You"][i],464,y+20,18,DARK,103)
  var hint=Events.HINTS[targets[i]] if i<2 else row[4][roles[i]].capitalize()+" practice"
  h.text(hint,646,y+20,16,GREEN,236)
  if selected:h.text("Great fit!",876,y+20,16,GREEN,142)
  for j in 3:
   var bg=GOLD if i==2 else (GREEN if selected else Ink.PEACH)
   button(h,404+188*j,y+35,181,38,row[3][j],"swap",i*3+j,bg if roles[i]==j else "e6efeb",16)
 button(h,397,373,210,54,"Talk to "+h.sim.PEOPLE[near_id],"talk")
 button(h,620,373,350,54,"Make plans  ·  20 min","start",null,GOLD,20)

func draw(h):
 hot.clear()
 h.box(0,0,1000,450,"f1e8d9")
 var row=Events.POP[place]
 marquee(h,row)
 if page=="roles":
  board(h,row)
  return
 Ink.card(h,390,14,594,418)
 var title=""
 var detail=""
 var hint=""
 var d=h.data
 match page:
  "opening":
   h.text("It's opening day!",687,66,29,DARK)
   h.text("What should we do with our pop-up?",687,111,19,GREEN,556)
   for i in 2:
    var y=151+i*94
    h.box(410,y,554,81,[MINT,GOLD][i],16)
    h.text(["Make it free","Split the earnings"][i],687,y+24,21,DARK,520)
    var gain="Each gets $%d"%(8+int(d.score)*5)
    if Events.T.read(h.s).trustee:gain+="  ·  Your share goes to the trustee"
    h.text(("Help both wishes and grow closer" if i==0 else gain)+"  ·  25 min",687,y+56,17,DARK,516)
    hot.append([Rect2(410,y,554,81),"open",i+1])
   button(h,528,355,318,54,"Talk to "+h.sim.PEOPLE[near_id],"talk")
   return
  "done":
   title=Events.OUTCOMES[int(d.end)]
   detail=row[5]
   hint="Stamp collected  ·  "+h.sim.EN[place]
  "booked":
   title="Meet here tomorrow"
   detail="We'll try for 10:00. If we're busy, check back at 17:00."
   hint="Find us in Life Stories  ·  Street Life"
  "busy":
   title="One project at a time"
   detail="You're working on "+Events.POP[int(d.at)][0]+"." if Events.pending(d) else "You already made plans today."
   hint="See Street Life for your next meeting."
 h.text(title,687,91,29,DARK,535)
 Art.lines(h,detail,687,174,25,20,DARK)
 h.text(result,687,245,20,GREEN,538)
 h.text(hint,687,295,18,DARK,541)
 button(h,420,350,262,57,"Talk to "+h.sim.PEOPLE[near_id],"talk")
 button(h,694,350,262,57,"Back to the street","leave",null,GOLD)

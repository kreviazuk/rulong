extends RefCounted
# Compose a short timing game over the live coast. No screenshots or
# camera access are needed. Only successful sightings enter the journal.
const Forecast=preload("res://scripts/features/lights/forecast.gd")
const Desk=preload("res://scripts/features/lights/desk.gd")
const A=Forecast.A
var h=Desk.new()
var kind=0
var elapsed=0.
var shots=[]
var result=""
var freeze=0.

func start(g,c):
 kind=Forecast.SKY.find(g.sim.weather())
 elapsed=0.
 shots=[]
 result=""
 freeze=0.
 c.guide.clear()
 c.show(g,"sky_watch")

func step(dt):
 if freeze>0.:freeze=maxf(0.,freeze-dt)
 elif result=="":elapsed+=minf(.08,dt)

func path(view):
 var phase=elapsed*(1.14+.24*shots.size()+.08*kind)
 var across=sin(phase-PI*.5)
 var v=sin(phase*2.)*34.
 if kind==1:v=sin(phase*4.)*43.
 if kind==2:return Vector2(v*.75,across*view.y*.32)
 if kind==4:return Vector2(sin(phase*3.5)*42.,across*view.y*.32)
 return Vector2(across*view.x*.34,v)

func radius():return 85.-shots.size()*10.
func inside(view):return path(view).length()<=radius()
func hits():return shots.count(true)

func command(g,c,op):
 if op=="watch_exit":return c.show(g,"walk")
 if op!="snap" or result!="" or freeze>0.:return
 shots.append(inside(g.view))
 freeze=.38
 elapsed=0.
 if shots.size()==3:
  result="No sightings yet. Try again!" if not hits() else Forecast.finish(g.sim,kind,hits())
  if result=="":result="The weather changed."

func target(p):
 h.dot(p.x,p.y,28,"15384992")
 h.dot(p.x,p.y,25,"fff9e9")
 if kind==1:
  h.poly([p+Vector2(-16,12),p+Vector2(-8,-9),p+Vector2(17,-14),p+Vector2(10,7)],"5a9f54")
  h.line(p.x-16,p.y+14,p.x+13,p.y-11,"276451",2.5)
 elif kind==2:
  h.dot(p.x,p.y+6,11,"4889bb")
  h.poly([p+Vector2(-10,2),p+Vector2(0,-17),p+Vector2(10,2)],"4889bb")
  h.dot(p.x-4,p.y+4,3,"b0dff4")
 else:Forecast.symbol(h,kind,p.x,p.y,19.)

func draw(g,c):
 h.ui=g.ui
 var cx=g.view.x*.5
 var cy=g.view.y*.485
 var mid=Vector2(cx,cy)
 var bottom=g.view.y-76
 h.box(cx-215,13,430,62,"14394bee",19)
 h.text("Sky Watch   ·   "+Forecast.SUBJECTS[kind],cx,33,22,A.PAPER)
 h.text("Take a shot when the subject is inside the ring.",cx,59,16,A.MINT)
 h.btn(g.margin+14,15,100,50,"Back",A.PAPER)
 g.hit(g.rect(g.margin+14,15,100,50),c.CMD+"watch_exit")
 if result=="":
  var r=radius()
  var color="ffe386" if inside(g.view) else "fff9e8"
  h.ui.draw_arc(mid,r,0,TAU,80,Color("14394ba9"),8.,true)
  h.ui.draw_arc(mid,r,0,TAU,80,Color(color),3.5,true)
  for n in 4:
   var v=Vector2.from_angle(n*PI*.5)
   h.ui.draw_line(mid+v*(r-9),mid+v*(r+8),Color(color),4.,true)
  if freeze>0.:
   h.box(cx-67,cy-22,134,44,"14394be6",14)
   h.text("Got it!" if shots.back() else "Missed",cx,cy,21,A.GOLD)
  else:target(mid+path(g.view))
  h.btn(cx-84,bottom,168,59,"Snap",A.GOLD,A.INK,22)
  g.hit(g.rect(cx-84,bottom,168,59),c.CMD+"snap")
 else:
  h.box(cx-259,cy-95,518,190,"113849ef",24)
  h.text("%d / 3 sightings"%hits(),cx,cy-60,23,A.PAPER)
  h.text(result,cx,cy-16,22,A.GOLD,460)
  h.btn(cx-124,cy+14,248,58,"Back to the bay",A.MINT)
  g.hit(g.rect(cx-124,cy+14,248,58),c.CMD+"watch_exit")
 h.box(cx-69,bottom-41,138,32,"163949cc",15)
 for i in 3:
  var col="789099" if i>=shots.size() else (A.GOLD if shots[i] else "e07e69")
  h.dot(cx+(i-1)*39,bottom-25,9,col)
 h.ui=null

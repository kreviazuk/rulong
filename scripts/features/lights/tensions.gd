extends "res://scripts/features/lights/tensions_book.gd"

const Art=preload("res://scripts/features/lights/family_art.gd")
const Words=preload("res://scripts/features/lights/walk_art.gd")
const INK="1b414a"
const TEAL="247468"
const PAPER="fff9eb"
const MINT="bfe7d6"
const BLUE="c5e4f0"
const GOLD="ffd077"
const PEACH="ffc9af"
const QUOTES=[
 ["I was here first. Why do I always have to wait?","I thought you were finished. I just sat down."],
 ["I need a little silence before my next task.","I put on a show to keep you company."],
 ["The dishes are piling up and my hands are full.","I did other jobs today. Did anyone notice?"],
 ["I miss our games. We hardly play anymore.","I kept waiting for the right moment to ask."],
 ["I was nearly late looking for my slippers.","It was a joke. I didn't mean to upset you."]]
const WISHES=[
 ["Can we put a game on the table and share?","I'll save a seat so we can play together."],
 ["A quiet break would help me reset.","I'll turn down the sound so you can rest."],
 ["Could someone else take a turn cleaning?","I'll help with dinner or do some laundry."],
 ["I'd love to play a game after dinner.","Let's get the cards out tonight."],
 ["Please give me a little space today.","I'll put them back and let you rest."]]
const PRACTICE=["Board games or Family dinner","Cook, bake, clean or do laundry","Read in bed or take a nap"]
const TOGETHER=["Deal the cards","Wash the dishes","Sit in silence"]
var hot=[]
var chosen=""
var history=false
var offset=0

func start(h):
 for k in members(h.sim):
  if k!="me":
   chosen=k
   break

func tick(_h,_dt):pass

func input(h,kind,p):
 if kind!="down":return
 for btn in hot:
  if not btn[0].has_point(p):continue
  var value=btn[2]
  match btn[1]:
   "history":
    history=not history
    offset=0
   "page":offset=value
   "who":chosen=value
   "open":
    if begin(h.sim,chosen,"me",value):h.save()
   _:act(h,btn[1],value)
  hot.clear()
  return

func button(h,x,y,w,height,label,op,value=0,color=MINT,size=18):
 h.btn(x,y,w,height,label,color,PAPER if color==TEAL else INK,size)
 hot.append([Rect2(x,y,w,height),op,value])

func picture(h,k,x,y,size):
 if k.begins_with("c"):
  var child=H.roster(h.sim,true).get(k,{})
  Art.actor(h,x,y+size*.46,int(child.get("portrait",1)),size/109.,.34)
 else:h.face(0 if k=="me" else int(k.substr(1)),x,y,size)

func family(h,list,d):
 if d.get("last",0)==h.s.day:
  var row=d.log[0]
  h.box(20,78,960,281,PAPER,20)
  var good=row[4]!=0
  for i in 2:
   var x=178+644*i
   h.dot(x,198,85,MINT if good else BLUE)
   picture(h,row[2+i],x,198,159)
   h.text(name(h.sim,row[2+i]),x,311,23,INK,204)
  Art.heart(h,500,140,2.4,"e57559" if good else TEAL)
  h.text(TITLES[row[1]],500,211,27,INK,411)
  h.text(JOURNAL[row[4]],500,258,24,TEAL,410)
  var summary=["Tension lingers. Try again tomorrow.","Both sides moved on with a little relief.","An apology brought you closer.","You followed through on your plan."][mini(3,row[4])]
  Words.lines(h,summary,500,310,23,19)
  h.text("Everyone can raise another concern tomorrow.",500,406,20,TEAL)
  return
 if list.size()<2 or not list.has(chosen):
  h.box(20,80,960,344,PAPER,20)
  picture(h,"me",500,169,136)
  h.text("A quiet day at home",500,265,27,INK)
  h.text("Talk things through with a live-in partner or a child aged three or older.",500,319,20,TEAL,887)
  h.text("Children who live away can join in when they visit at weekends.",500,369,18,INK,870)
  return
 var cols=list.size()-1
 var width=964/cols
 var i=0
 for k in list:
  if k=="me":continue
  var x=18+width*i
  button(h,x,73,width-8,123,"","who",k,MINT if k==chosen else PAPER)
  var cx=x+width*.5-4
  picture(h,k,cx,117,76)
  h.text(name(h.sim,k)+"  ·  "+H.A.NATURE[trait_of(h.s,k)],cx,174,19,INK,width-21)
  if k==chosen:Art.heart(h,x+26,99,1.1)
  i+=1
 h.text("What would you like to talk about with "+name(h.sim,chosen)+"?",500,240,23,INK,937)
 for n in 4:
  var x=18+(n%2)*486
  var y=275+(n/2)*78
  button(h,x,y,474,64,TITLES[n+1],"open",n+1,[BLUE,GOLD,MINT,PEACH][n],20)
 h.text("One conversation per day",500,437,15,TEAL)

func voice(h,q,i):
 var k=q.a if i==0 else q.b
 var x=18+486*i
 var heard=int(q.heard)&(1<<i)
 h.box(x,71,474,177,PAPER,17)
 h.box(x+127,84,332,90,MINT if heard else (PEACH if not i else BLUE),16)
 h.poly([Vector2(x+130,112),Vector2(x+113,132),Vector2(x+130,138)],MINT if heard else (PEACH if not i else BLUE))
 picture(h,k,x+66,126,91)
 var line=WISHES[q.topic][i] if heard else QUOTES[q.topic][i]
 Words.lines(h,line,x+293,128,16,19,INK)
 h.text(name(h.sim,k),x+65,192,18,INK,112)
 var feeling=sensitive(h.sim,k,q.topic)
 h.text(feeling if feeling!="" else H.A.NATURE[trait_of(h.s,k)],x+65,223,16,"ae503a" if feeling!="" else TEAL,110)
 if heard:h.text("Heard",x+294,209,19,TEAL)
 else:button(h,x+127,185,332,47,"Listen  ·  8 min","hear",i,GOLD)

func active(h,list,q):
 if not list.has(q.a) or not list.has(q.b):
  h.text("Someone is away. There will be no penalty.",500,207,23,INK)
  return
 for i in 2:voice(h,q,i)
 if q.plan>=0:
  h.text("Your plan  ·  "+PLANS[q.plan]+"   /   By the end of Day %d"%(q.agreed+1),500,284,22,TEAL,908)
  h.text("Home Life    ·    "+name(h.sim,q.by)+"    ·    "+PRACTICE[q.plan],500,326,20,INK,910)
  h.text("Or spend time together here",247,390,19,INK,404)
  button(h,468,357,495,64,TOGETHER[q.plan]+"  ·  %d min"%[30,35,30][q.plan],"join",0,GOLD,20)
  return
 var hot_color=TEAL if q.heat<=2 else "df7b54"
 h.text("Tension",80,281,18,INK)
 for i in 6:h.box(145+i*42,274,36,14,hot_color if i<q.heat else "dbd0bb",5)
 if q.heard==3 and q.heat<=2:
  h.text("Choose a plan  ·  10 min",655,281,21,TEAL,506)
  for i in 3:
   var x=18+i*325
   var best=NEED[q.topic]==i
   button(h,x,312,312,73,"","plan",i,GOLD if best else PAPER)
   h.text(PLANS[i],x+156,334,20,INK,281)
   h.text("Best fit" if best else "Compromise",x+156,365,16,TEAL)
  h.text("Keep your promise by tomorrow for a stronger bond.",500,421,18,INK)
 else:
  var hint="Take a break to cool off" if q.heard==3 else "Hear both sides to work out a plan"
  if q.drift:hint+="  ·  Last day"
  h.text(hint,696,281,19,INK,555)
  if q.pause:h.text("You took time to cool off",251,348,19,TEAL,428)
  else:button(h,18,316,474,61,"Take a break   ·   20 min","space",0,MINT,19)
  button(h,504,316,474,61,"Quick truce   ·   10 min","truce",0,PAPER,19)
  h.text("A quick truce gives a small boost. Sleep twice without a plan and tension grows.",500,415,17,INK,923)

func journal(h,d):
 var logbook=d.get("log",[])
 for i in 4:
  if i+offset>=logbook.size():break
  var row=logbook[i+offset]
  var y=73+i*75
  h.box(18,y,963,67,PAPER,12)
  h.text("Day %d"%row[0],79,y+34,18,TEAL,109)
  h.text(name(h.sim,row[2])+"  +  "+name(h.sim,row[3]),276,y+34,18,INK,261)
  h.text(TITLES[row[1]],558,y+34,19,INK,268)
  h.text(JOURNAL[row[4]],829,y+34,19,TEAL,264)
 if logbook.is_empty():h.text("Your conversations will appear here.",500,218,22,TEAL)
 if offset>=4:button(h,18,382,231,52,"Previous","page",offset-4,MINT)
 if offset+4<logbook.size():button(h,750,382,231,52,"Next","page",offset+4,GOLD)
 h.text("Last nine conversations",500,407,18,INK)

func draw(h):
 hot.clear()
 var d=read(h.s)
 var q=d.get("talk",{})
 var list=members(h.sim)
 h.box(0,0,1000,450,"f2e6ce")
 h.box(0,0,1000,61,INK)
 var title="Family check-in" if q.is_empty() else TITLES[q.topic]
 if q.get("item",0):title+="   ·   "+H.P.STUFF[q.item]
 if history:title="Conversation log"
 h.text(title,395,30,24,PAPER,747)
 button(h,793,6,185,47,"Back to family" if history else "Journal","history",0,GOLD)
 if history:journal(h,d)
 elif q.is_empty():family(h,list,d)
 else:active(h,list,q)

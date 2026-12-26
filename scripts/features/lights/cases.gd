extends "res://scripts/features/lights/outing_panel.gd"

# The player's deduction belongs to the family archive. Both endings are
# private favors. The journal never records an accusation as a fact.
const FILES=[
 {"name":"The dry lifeguard","place":"White Beach   /   Sunset",
 "question":"Why is the new lifeguard afraid of the water?",
 "points":[[154,172],[458,232],[285,305]],
 "props":["A red flag","The rescue float","An exercise book"],
 "facts":["18:10   /   A red flag went up. The waves were still small.",
 "18:20   /   The lifeguard returned a dry float to the stand.",
 "18:00   /   A note reads, 'Lesson one. Both feet in the water.'"],
 "who":[6,20],
 "words":["I teach swimming. He can swim, but that storm last year still haunts him.",
 "He spotted a current from the tower. He got us out before it reached the beach."],
 "order":[2,0,1],"solution":1,
 "options":["He has never learned to swim.","He is recovering from a frightening rescue.","He is trying to close the beach early."],
 "truth":"He saw the danger in time. Now he wants help feeling safe again.",
 "action":["Offer to sit with him by the sea","Ask about a quiet swimming lesson"],
 "mail":["We sat on the steps today. For once, I enjoyed the sound of the tide.",
 "Our instructor found a quiet pool. Thanks for keeping this between us."],
 "gift":"A little red flag"},
 {"name":"Two cups at three","place":"Maple Cafe   /   Before dawn",
 "question":"Why does the old man buy two cups every night?",
 "points":[[271,284],[473,128],[116,224]],
 "props":["A coffee receipt","A ferry log","A folded paper boat"],
 "facts":["03:00   /   Two coffees. One black, one with milk. Both to go.",
 "03:10   /   The pier was empty. The first ferry had left ten minutes earlier.",
 "02:50   /   A folded note reads, 'Dad, I have the early watch again.'"],
 "who":[1,15],
 "words":["He takes both cups to the pier. The second one always comes back empty.",
 "The ferry left at three. Only the lighthouse keeper was on duty after that."],
 "order":[2,0,1],"solution":2,
 "options":["He takes both cups on the first ferry.","He leaves a spare coffee for the pilot.","He shares a break with his child on watch."],
 "truth":"They have ten minutes together before the lighthouse rounds.",
 "action":["Pack a warm bun for the pair","Leave a light on at their table"],
 "mail":["We split the bun on the lighthouse steps. The gulls had the crumbs.",
 "We saw your lamp from the pier. It feels like the whole bay is awake with us."],
 "gift":"A folded paper boat"}]
const STAGES=["Scene","Witnesses","Timeline","Conclusion"]
var index=-1
var tab=0
var focus=-1
var witness=0
var note=""
var order=[]

static func valid(d,s):
 if not d is Dictionary or d.size()>FILES.size():return false
 for k in d:
  if k not in ["0","1"]:return false
  var r=d[k]
  if not r is Dictionary or r.size()!=6:return false
  if not Num.integer(r.get("bits"),0,31) or not Num.integer(r.get("ending"),0,2) or not Num.integer(r.get("day"),0,s.day):return false
  for key in ["sorted","solved","read"]:
   if not r.get(key) is bool:return false
  if (r.sorted and r.bits!=31) or (r.solved and not r.sorted) or (r.ending and not r.solved):return false
  if (r.ending==0)!=(r.day==0) or (r.read and (r.ending==0 or r.day>=s.day)):return false
 return true

var diorama=preload("res://scripts/features/lights/town_stage.gd").new()
func mount(_h,g):diorama.mount(g)
func release():diorama.release()

func start(_h):pass
func back(_h):
 if index<0:return false
 index=-1
 hot.clear()
 return true

func status(s,r):
 if r.get("ending",0):
  if r.day==s.day:return "Letter due tomorrow"
  return "Read the letter" if not r.read else "View keepsake"
 if r.get("sorted",false):return "Draw a conclusion"
 if r.get("bits",0):return "Continue investigating"
 return "Open file"

func act(h,op,v):
 if op=="case":
  index=v
  var file=h.data.get_or_add(str(index),{"bits":0,"sorted":false,"solved":false,"ending":0,"day":0,"read":false})
  tab=3 if file.sorted else (2 if file.bits==31 else (1 if int(file.bits)&7==7 else 0))
  order.clear()
  witness=0
  focus=-1
  note=""
  return
 if index<0:return
 var f=FILES[index]
 var r=h.data[str(index)]
 match op:
  "tab":
   if (v==2 and r.bits!=31) or (v==3 and not r.sorted):return h.toast("Find all five clues and check the timeline")
   tab=v
   note=""
  "clue","ask":
   if op=="clue":focus=v
   else:witness=v
   var bit=1<<v
   if not int(r.bits)&bit:
    if not ready(h,5):
     focus=-1
     return
    r.bits=int(r.bits)|bit
    h.sim.advance(5)
    h.save()
  "event":
   if v in order or r.sorted:return
   if v!=f.order[order.size()]:
    order.clear()
    note="Check the times and start again."
    return
   note=""
   order.append(v)
   if order.size()==3:
    r.sorted=true
    h.save()
  "answer":
   if not r.sorted or r.solved:return
   if v!=f.solution:
    note="That leaves a clue unexplained. Recheck the witnesses."
    return
   r.solved=true
   note=""
   h.save()
  "decide":
   if not r.solved or r.ending or not ready(h,15):return
   r.ending=v+1
   r.day=int(h.s.day)
   h.sim.advance(15)
   Daily.benefit(h.sim,{"social":11,"fun":12})
   h.sim.event(f.name+"  ·  "+f.action[v])
   h.save()
  "letter":
   if r.ending and not r.read and r.day<h.s.day:
    r.read=true
    h.sim.reward(f.who[0])
    h.sim.event("Case Files  ·  "+f.gift)
    h.save()

func draw(h):
 hot.clear()
 h.box(0,0,1000,450,"184657")
 if index<0:
  h.text("The bay detective desk",245,38,29,MILK,448)
  h.text("Inspect three objects, talk to two people and put the clues in order.",718,40,17,MINT,514)
  for i in 2:
   var x=16+490*i
   var f=FILES[i]
   h.box(x,76,477,360,PAPER,18)
   h.box(x+11,87,455,146,"f6b579" if i==0 else "493958",12)
   if i==0:
    h.dot(x+327,148,44,"fff0b8")
    h.box(x+11,170,455,63,"428f94")
    for j in 8:wave(h,x+27+j*50,181+(j%3)*14,35,h.time)
    buoy(h,x+193,169+sin(h.time*2)*3)
   else:
    for k in 23:h.dot(x+32+18*k,115+sin(k*5)*13,2,MILK)
    h.box(x+11,197,455,36,"874e41")
    for side in [-1,1]:cup(h,x+236+55*side,173,side,h.time)
   h.text(f.name,x+238,264,27,INK)
   h.text(f.question,x+238,299,18,TEAL,439)
   h.text(f.place,x+238,331,17,INK)
   button(h,x+52,360,373,54,status(h.s,h.data.get(str(i),{})),"case",i)
  return
 var r=h.data[str(index)]
 var f=FILES[index]
 for i in 4:
  button(h,14+i*183,9,175,46,STAGES[i],"tab",i,GOLD if tab==i else MINT)
 h.text(f.name,861,33,21,MILK,247)
 match tab:
  0:scene(h,f,r)
  1:
   h.box(15,72,969,362,PAPER,21)
   h.text(f.question,500,112,25,INK)
   for i in 2:
    var x=34+474*i
    h.box(x,155,456,245,MILK,16)
    h.face(f.who[i],x+82,216,100)
    h.text(h.sim.PEOPLE[f.who[i]],x+235,216,24,TEAL)
    if int(r.bits)&(8<<i):
     var parts=f.words[i].split(". ")
     for j in parts.size():h.text(parts[j]+("." if j<parts.size()-1 else ""),x+228,300+j*38,18,INK,427)
    else:button(h,x+37,297,382,61,"Ask about that night   ·   5 min","ask",i+3)
   if r.bits==31:h.text("All five clues found. Check the timeline.",500,419,17,TEAL)
  2:
   h.text("Which happened first? Tap all three in time order.",500,105,24,MILK)
   for i in 3:
    var ix=f.order.find(i) if r.sorted else order.find(i)
    button(h,64,151+79*i,872,64,("%d   /   "%(ix+1) if ix>=0 else "")+f.facts[i],"event",i,MINT if ix>=0 else PAPER,19)
   if r.sorted:button(h,277,388,446,49,"Draw a conclusion","tab",3)
   else:h.text(note,500,411,19,GOLD)
  3:
   h.box(14,72,972,363,MILK,19)
   h.text(f.question,500,118,26,INK)
   if not r.solved:
    for i in 3:button(h,112,163+i*72,776,58,f.options[i],"answer",i,PAPER,20)
    h.text(note,500,405,19,"a04431")
   else:
    h.text(f.truth,500,174,21,TEAL,892)
    if not r.ending:
     h.text("A quiet favor   /   15 min",500,241,18,INK)
     for i in 2:button(h,61+i*449,293,429,75,f.action[i],"decide",i,MINT if i else GOLD)
    else:
     h.text(f.action[int(r.ending)-1],500,224,19,INK)
     if r.read:
      h.text(f.mail[int(r.ending)-1],500,303,21,TEAL,904)
      h.text("Keepsake   /   "+f.gift,500,377,24,INK)
     elif h.s.day>r.day:button(h,280,290,440,73,"Read the letter","letter")
     else:h.text("Come back tomorrow for a letter.",500,326,23,INK)

func scene(h,f,r):
 if diorama.host:diorama.evidence(h,self)
 else:
  h.box(12,73,584,361,"ecad83" if index==0 else "924d45",18)
  if index==0:
   h.dot(393,151,43,"fff0bf")
   h.box(12,199,584,159,"4f9eaa")
   for j in 14:wave(h,22+(j*37)%480,209+(j%5)*20,61,h.time+j)
   h.box(12,272,584,160,"efcb92",12)
   h.line(132,118,132,313,"a86649",8)
   h.poly([Vector2(134,126),Vector2(227,148+sin(h.time)*5),Vector2(134,175)],"d84942")
   buoy(h,458,232)
   h.box(243,276,82,58,TEAL,6)
   h.box(253,281,67,47,MILK,4)
   for j in 4:h.box(266,288+8*j,43,2,"e8b786")
  else:
   h.box(35,89,541,164,"3e3757",12)
   h.dot(336,151,31,"fff3c5")
   for i in 14:
    h.dot(57+i*37,142+43*sin(i),2,MILK)
    h.box(37+38*i,215-16*cos(i),37,36+16*cos(i),"2c314a")
   h.box(12,244,584,166,"b66f4d")
   h.box(428,93,96,110,MILK,8)
   for i in 5:h.box(443,107+i*19,62,7,TEAL,2)
   h.poly([Vector2(67,214),Vector2(169,214),Vector2(142,241),Vector2(86,241)],PAPER)
   h.poly([Vector2(97,213),Vector2(133,213),Vector2(118,180)],MILK)
   h.box(235,249,75,94,MILK)
   for i in 7:h.box(242,260+i*11,52-i*3,4,INK)
   for side in [-1,1]:cup(h,453+side*56,296,side,h.time)
 for i in 3:
  var x=f.points[i][0]
  var y=f.points[i][1]
  h.dot(x+38,y-31,15,MINT if int(r.bits)&(1<<i) else GOLD)
  h.text(str(i+1),x+38,y-31,17,INK)
  hot.append([Rect2(x-59,y-57,118,114),"clue",i])
 h.box(606,73,381,361,PAPER,16)
 h.text("Field notes",797,108,23,INK)
 for i in 3:
  var label=f.props[i] if int(r.bits)&(1<<i) else "Inspect object %d"%(i+1)
  button(h,622,140+63*i,348,52,label,"clue",i,MINT if i==focus else MILK)
 if focus>=0:
  var line=f.facts[focus].split("   /   ")
  h.text(line[0],797,357,22,TEAL)
  h.text(line[1],797,394,18,INK,355)
 else:h.text("Each new clue takes 5 min.",797,365,18,TEAL)
 h.text("Tap the numbered objects to inspect them.",304,384,19,INK)

static func buoy(h,x,y):
 h.dot(x,y,44,"d34f42")
 h.dot(x,y,26,"3d858c")
 for i in 4:
  var a=Vector2.from_angle(i*PI/2.+.35)
  h.line(x+a.x*27,y+a.y*27,x+a.x*43,y+a.y*43,MILK,13)

static func cup(h,x,y,side,t):
 h.oval(x,y+27,43,11,"dd956e")
 h.dot(x+32*side,y,16,MILK)
 h.dot(x+32*side,y,9,"824438")
 h.box(x-32,y-18,64,46,MILK,13)
 h.oval(x,y-17,32,10,"efd2ab")
 h.oval(x,y-17,27,8,"6f3526" if side<0 else "b56f47")
 for i in 4:h.oval(x+7*sin(i+t),y-36-7*i,4,6,"ffffff55")

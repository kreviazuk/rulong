extends RefCounted

# Use the same climate as the calendar, conversations and outdoor activity.
const C=preload("res://scripts/features/climate.gd")
const Daily=preload("res://scripts/features/daily_book.gd")
const A=preload("res://scripts/features/lights/visit_art.gd")
const KEY="forecast"
const SKY=["Clear","Breezy","Light rain","Cloudy","Light snow"]
const COLORS=["ffb83c","3da796","3976a8","8096aa","6bbce0"]
const CHANGES=[0,720,810,900,960,975,1140]
const SUBJECTS=["Sun glint","Windblown leaf","Raindrop","Passing cloud","Snowflake"]
const STAMPS=[0,0,0,0,0]
var hot=[]
var offset=0
var wait_for=-1
var journal=false

static func read(s):return s.get("extensions",{}).get("lights",{}).get(KEY,{})

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=4 or not d.get("barrel") is bool or not Daily.Learning.integer(d.get("watered"),0,s.day):return false
 for k in ["days","best"]:
  if not d.get(k) is Array or d[k].size()!=5:return false
 for i in 5:
  if not Daily.Learning.integer(d.days[i],0,s.day) or not Daily.Learning.integer(d.best[i],0,3):return false
  if (d.days[i]==0)!=(d.best[i]==0):return false
 return true

static func ensure(sim):
 var d=sim.extension_state("lights").get_or_add(KEY,{})
 if d.is_empty():d.merge({"barrel":false,"watered":0,"days":STAMPS.duplicate(),"best":STAMPS.duplicate()})
 return d

static func changes(day):
 var slots=[]
 for minute in CHANGES:
  var i=SKY.find(C.at_time(day,minute))
  if slots.is_empty() or slots.back()[1]!=i:slots.append([minute,i])
 return slots

static func after(s):
 for slot in changes(s.day):
  if slot[0]>s.time:return int(slot[0])
 return -1

static func water(sim):
 return elapse(sim,int(sim.s.time),int(sim.s.time))

static func overnight(sim):water(sim)

static func elapse(sim,before,now):
 var s=sim.s
 var d=read(s)
 if not d.get("barrel",false) or d.watered==s.day:return false
 var garden=s.extensions.lights.get("hearth",{})
 if not garden.get("plant",0) or garden.water:return false
 # A long shift can cross the afternoon shower in one step.
 if C.forecast(s.day)!="Light rain":return false
 if not (before<720 or (before<1140 and now>=960)):return false
 garden.water=int(s.day)
 d.watered=int(s.day)
 sim.dirty=true
 sim.event("The rain barrel watered my garden.")
 return true

static func count(s):
 var n=0
 for score in read(s).get("best",STAMPS):
  if score>0:n+=1
 return n

static func blocked(sim):
 if not sim.is_solo() or sim.s.time+15>1439:return "Try again tomorrow."
 if not sim.Lights.Walk.route(sim.s).is_empty():return "Finish your walk first."
 return ""

static func finish(sim,kind,score):
 var s=sim.s
 if blocked(sim)!="" or not Daily.Learning.integer(kind,0,4) or SKY[kind]!=sim.weather():return ""
 if not Daily.Learning.integer(score,1,3):return ""
 var d=ensure(sim)
 var first=d.days[kind]!=s.day
 var before=count(s)
 d.best[kind]=maxi(int(d.best[kind]),score)
 d.days[kind]=int(s.day)
 var bonus=before<5 and count(s)==5
 var pay=(4+score*2 if first else 0)+(40 if bonus else 0)
 if first:
  s.cash+=pay
  Daily.benefit(sim,{"fun":12},"painting",score)
  sim.event("Sky Watch   ·   "+SUBJECTS[kind]+"   +$%d"%pay)
 sim.advance(15)
 sim.save()
 return ("Full collection!   " if bonus else "Weather journal   ·   ")+("+$%d"%pay if first else "Practice")

static func symbol(h,i,x,y,r):
 var c=COLORS[i]
 match i:
  0:
   for n in 8:
    var v=Vector2.from_angle(n*PI/4)
    h.line(x+v.x*r*.69,y+v.y*r*.69,x+v.x*r,y+v.y*r,"ee962f",r*.14)
   h.dot(x,y,r*.56,c)
   h.dot(x-r*.1,y-r*.14,r*.32,"ffd773")
  1:
   for j in 3:
    var yy=y+(j-1)*r*.49
    var end=x+(.32 if j!=1 else .68)*r
    h.line(x-r*(.94 if j==1 else .57),yy,end,yy,c,r*.16)
    h.dot(end,yy-r*.12,r*.2,c)
    h.dot(end-r*.03,yy-r*.15,r*.085,A.PAPER)
  2,3:
   var dy=y-(r*.26 if i==2 else 0.)
   h.dot(x-r*.45,dy,r*.42,c)
   h.dot(x+r*.43,dy,r*.44,c)
   h.dot(x,dy-r*.22,r*.57,c)
   h.box(x-r*.44,dy,r*.94,r*.43,c)
   if i==2:
    for n in 3:h.line(x+(n-1)*r*.49,y+r*.39,x+(n-1)*r*.49-r*.16,y+r*.84,c,r*.15)
  4:
   for n in 6:
    var v=Vector2.from_angle(n*PI/3)*r
    var p=Vector2(x,y)
    var b=p+v*.48
    h.line(x,y,x+v.x,y+v.y,c,r*.1)
    for signum in [-1,1]:
     var a=p+v*.74+v.orthogonal()*.25*signum
     h.line(b.x,b.y,a.x,a.y,c,r*.1)

func start(_h):pass
func tick(_h,_dt):pass

func button(h,x,y,w,height,label,op,n,color):
 h.btn(x,y,w,height,label,color,A.PAPER if color==A.SEA else A.INK,17)
 hot.append([Rect2(x,y,w,height),op,n])

func input(h,event,p):
 if event!="down":return
 for b in hot:
  if not b[0].has_point(p):continue
  hot.clear()
  var pending=wait_for
  wait_for=-1
  match b[1]:
   "day":
    offset=b[2]
    journal=false
   "journal":journal=not journal
   "barrel":
    var d=ensure(h.sim)
    d.barrel=not d.barrel
    if d.barrel:water(h.sim)
    h.save()
   "wait":
    var next=after(h.s)
    if blocked(h.sim)!="":return h.toast(blocked(h.sim))
    if next<0:return h.toast("The sky will stay like this tonight.")
    if pending==next:
     h.sim.advance(next-int(h.s.time))
     h.save()
    else:wait_for=next
   "watch":
    if blocked(h.sim)!="":return h.toast(blocked(h.sim))
    h.action.call("sky_watch",0)
  return

func draw(h):
 hot.clear()
 h.box(0,0,1000,450,"eee8d8")
 for i in 7:
  var day=int(h.s.day)+i
  var x=13+140*i
  var on=i==offset and not journal
  A.card(h,x,10,132,112,A.SEA if on else A.PAPER)
  var ink=A.PAPER if on else A.INK
  h.text(("Today" if not i else h.sim.DAYS[(day-1)%7])+"   %d"%day,x+66,30,17,ink,121)
  var icon=SKY.find(C.forecast(day))
  h.dot(x+66,65,23,"f2faf6")
  symbol(h,icon,x+66,65,19.)
  h.text(SKY[icon],x+66,103,17,ink,122)
  hot.append([Rect2(x,10,132,112),"day",i])
 var today=int(h.s.day)+offset
 var k=SKY.find(h.sim.weather())
 A.card(h,13,136,620,299)
 A.card(h,646,136,339,299,A.SEA)
 if not journal:
  var slots=changes(today)
  h.text(C.SEASONS[C.season(today)]+"   ·   Day %d"%today,178,169,21,A.INK)
  h.text("Local forecast",483,169,18,A.TEAL)
  for i in slots.size():
   var y=189+i*42
   var m=slots[i][0]
   var active=not offset and m<=h.s.time and (i+1==slots.size() or slots[i+1][0]>h.s.time)
   h.box(31,y,585,38,A.MINT if active else "eff1e5",12)
   h.text("%02d:%02d"%[m/60,m%60],108,y+19,19,A.INK)
   symbol(h,slots[i][1],194,y+20,13.)
   h.text(SKY[slots[i][1]],313,y+19,18,A.INK)
   h.text("Now" if active else SUBJECTS[slots[i][1]],508,y+19,16,A.TEAL,186)
  var rain=h.data.get("barrel",false)
  button(h,31,373,227,47,"Rain barrel   ·   "+("On" if rain else "Off"),"barrel",null,A.GOLD if rain else A.MINT)
  h.text("Rain waters your crop when this is on.",436,397,16,A.INK,329)
 else:
  h.text("Sky Watch   ·   "+str(count(h.s))+" / 5",314,171,22,A.INK)
  for i in 5:
   var x=81+i*121
   var best=int(h.data.get("best",STAMPS)[i])
   h.dot(x,242,41,"d6edeb" if best else "ece7d8")
   symbol(h,i,x,242,28.)
   h.text(SUBJECTS[i],x,309,17,A.INK,112)
   for n in 3:h.dot(x-19+n*19,342,6,A.GOLD if n<best else "d4cebc")
  h.text("Find all five kinds of weather for a one-time $40 bonus.",324,395,18,A.TEAL,587)
 h.text("Now   ·   "+h.sim.time_label()+"   ·   "+SKY[k],816,168,21,A.PAPER,313)
 h.text(SUBJECTS[k]+"   ·   15 min",816,204,18,A.MINT,304)
 var played=h.data.get("days",STAMPS)[k]==h.s.day
 button(h,663,226,304,55,"Practice" if played else "Sky Watch   ·   Earn up to $10","watch",null,A.GOLD)
 var next=after(h.s)
 var when="No more changes today" if next<0 else ("Confirm wait   ·   " if wait_for>=0 else "Wait until ")+"%02d:%02d"%[next/60,next%60]
 button(h,663,296,304,52,when,"wait",null,A.PEACH if wait_for>=0 else A.MINT)
 button(h,663,362,304,52,"Forecast" if journal else "Weather journal   ·   %d / 5"%count(h.s),"journal",null,A.PAPER)

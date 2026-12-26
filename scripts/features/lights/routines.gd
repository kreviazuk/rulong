extends RefCounted

# The town and the live house share one clock. A routine can be fulfilled
# once in each period, whichever side of the front door the player is on.
const B=preload("res://scripts/features/lights/hearth_book.gd")
const A=B.A
const Num=B.Num
const KEY="routines"
const LIMIT=24
const TITLES=["Free choice","Study","Create","Exercise","Family time","Gardening","Chores","Rest","Play"]
const OPS=[[],["14","28","16","8"],["13","edit","12","song","fish"],["train","20","10","dance"],
 ["cards","tale","party"],["pick","water","sow","17","18"],["tidy","26","repair"],["rest","1","29","21","2"],["25","11","cartoon","9","15"]]
const MIN_AGE=[0,3,3,3,3,3,6,0,0]
const BY_TRAIT=[4,2,3,4,5,1,6,7,8,1]
const HINT=["Needs, wishes and personality decide.","Write, use a PC or read a book.","Draw a portrait or play music.",
 "Train, swim or dance to stay active.","Play a game or share a story.","Care for plants or tend the garden.",
 "Tidy, do laundry or fix an appliance.","Take a nap or read in bed.","Play games or watch a show."]
const PAPER="fff9ed"
const INK="193d49"
const SEA="266c66"
const MINT="bde8d4"
const GOLD="ffce75"
const Objects=preload("res://scripts/features/lights/build_art.gd")
const ICONS=[2,16,13,10,7,17,26,1,11]
const SAND="eee6d6"
const SKY="cee7ee"
const ART=preload("res://scripts/features/lights/family_art.gd")

var who="me"
var weekend=false
var slot=0
var journal=false
var preview=false
var page=0
var hot=[]

static func read(s):return s.get("extensions",{}).get("lights",{}).get(KEY,{})

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=2 or not d.get("people") is Dictionary or not d.get("log") is Array or d.log.size()>LIMIT:return false
 for k in d.people:
  var row=d.people[k]
  if not B._person(k) or not row is Dictionary or row.size()!=3:return false
  if not Num.integer(row.get("stamp"),0,int(s.day)*6) or not Num.integer(row.get("wins"),0,row.stamp):return false
  if not B._ints(row.get("agenda"),12,TITLES.size()-1):return false
 var recent=int(s.day)
 for line in d.log:
  if not line is Array or line.size()!=6 or not B._person(line[0]):return false
  if not Num.integer(line[1],1,recent) or not Num.integer(line[2],0,1439):return false
  if not Num.integer(line[3],0,TITLES.size()-1) or not line[4] is bool:return false
  if not line[5] is String or line[5].is_empty() or line[5].length()>76:return false
  recent=int(line[1])
 return true

static func weekend_today(s):return (int(s.day)-1)%7>=5
static func stamp(s,index):return (int(s.day)-1)*6+index+1
static func period(sim):return sim.Lights.Town.period(sim.s.time)
static func row_for(s,k):return read(s).get("people",{}).get(k,{})

static func due(s,k,index):
 var r=row_for(s,k)
 if r.is_empty() or r.stamp>=stamp(s,index):return 0
 return int(r.agenda[index+(6 if weekend_today(s) else 0)])

static func save_note(sim,k,index,activity,away,match_id):
 var s=sim.s
 var d=read(s)
 var r=row_for(s,k)
 if r.is_empty() or r.stamp>=stamp(s,index):return
 r.stamp=stamp(s,index)
 if match_id>0:r.wins+=1
 var minute=sim.Lights.Town.HOURS[index] if away else int(s.time)
 d.log.push_front([k,int(s.day),minute,match_id,away,activity.left(76)])
 if d.log.size()>LIMIT:d.log.pop_back()
 sim.dirty=true

# Priorities stay below urgent needs, caregiving, repairs and household duties.
static func preference(h,k):
 var id=due(h.s,k,period(h.sim))
 return [64,OPS[id],"Routine  ·  "+TITLES[id],""] if id>0 else []

static func finished(h,k,op):
 var index=period(h.sim)
 var id=due(h.s,k,index)
 if id==0 or op not in OPS[id]:return
 B.benefit(h.sim,k,h.data.actors[k],{"fun":6},0)
 save_note(h.sim,k,index,A.info(op)[1],false,id)

# Only the household dispatcher calls this, after checking age, queued
# reservations, work, school and urgent needs. Never draw pay, stock or cash.
static func away(sim,key,member,actor,id):
 if id==0 or member.age<MIN_AGE[id]:return []
 var d=sim.s.extensions.lights
 var activity=""
 var effects={}
 var cost=3
 var goal=-1
 match id:
  1:
   activity="read a picture book" if member.age<6 else ("reviewed class notes" if member.age<22 else "sketched a prototype")
   effects.fun=8
   if member.age>=12:goal=5
  2:
   activity="drew the harbor" if actor.trait!=1 else "painted a watercolor"
   goal=1
   effects.fun=12
  3:
   activity="practiced dance steps" if member.age<12 else "took a brisk walk"
   cost=7
   goal=2
   effects.fun=16
  4:
   activity="made a card for the family"
   goal=3
   effects.social=16
  5:
   if d.hearth.plant and not d.hearth.water:
    d.hearth.water=sim.s.day
    activity="watered the seedlings"
   else:activity="tended the flower beds"
   goal=4
   effects.fun=10
  6:
   if d.build.clean!=sim.s.day:
    d.build.clean=sim.s.day
    activity="cleaned the house"
    if key.begins_with("p"):sim.Lights.Bonds.chore(sim,key,1)
   else:
    activity="folded the laundry"
    if key.begins_with("p"):sim.Lights.Bonds.chore(sim,key,0)
   effects.hygiene=12
  7:
   activity="took a quiet break"
   cost=-24
  8:
   activity="played with building blocks" if member.age<12 else "played a puzzle game"
   effects.fun=24
 effects.fun=effects.get("fun",0)+6
 return [activity,effects,cost,goal]

func start(h):
 who=h.s.extensions.lights.get("hearth",{}).get("selected","me")
 if not B.roster(h.sim).has(who):who="me"
 weekend=weekend_today(h.s)
 slot=period(h.sim)

func tick(_h,_dt):pass

func actor(h):
 return h.s.extensions.lights.get("hearth",{}).get("actors",{}).get(who,{})

func ensure(h):
 if h.data.is_empty():h.data.merge({"people":{},"log":[]})
 if not h.data.people.has(who):
  var agenda=[]
  agenda.resize(12)
  agenda.fill(0)
  h.data.people[who]={"agenda":agenda,"stamp":0,"wins":0}
 return h.data.people[who]

func ideas(h,m):
 var r=actor(h)
 var favorite=BY_TRAIT[int(r.get("trait",m.id%10))]
 if m.age<3:return [8,7,8,7,8,7]
 if m.age<6:return [8,2,7,5,4,7]
 if m.age<22 and not weekend:return [1,1,1,8,favorite,4]
 if weekend:return [7,5,4,favorite,3,8]
 return [3,1,7,favorite,6,4]

func input(h,kind,p):
 if kind!="down":return
 for b in hot:
  if not b[0].has_point(p):continue
  var v=b[2]
  match b[1]:
   "member":
    who=v
    preview=false
   "day":
    weekend=v
    preview=false
   "slot":slot=v
   "journal":
    journal=not journal
    preview=false
    page=0
   "page":page=v
   "suggest":preview=not preview
   "apply":
    var row=ensure(h)
    var values=ideas(h,B.roster(h.sim)[who])
    for i in 6:row.agenda[i+(6 if weekend else 0)]=values[i]
    preview=false
    h.save()
   "focus":
    var age=B.roster(h.sim)[who].age
    if age<MIN_AGE[v]:return h.toast("Available at age %d"%MIN_AGE[v])
    var row=ensure(h)
    row.agenda[slot+(6 if weekend else 0)]=v
    h.save()
   "auto":
    var r=actor(h)
    if r.is_empty():return h.toast("Open Home Life to meet the household")
    r.free=not r.free
    h.save()
   "follow":
    if not h.s.extensions.lights.get("build",{}).get("owned",false):return h.toast("Buy a home first to follow a family member")
    if h.action.is_valid():h.action.call("routine_follow",who)
  return

func button(h,x,y,w,height,label,op,value,color,size=17):
 h.btn(x,y,w,height,label,color,PAPER if color in [INK,SEA] else INK,size)
 hot.append([Rect2(x,y,w,height),op,value])

func face(h,m,x,y,size):
 if m.id!=16:h.face(m.id,x,y,size)
 else:ART.actor(h,x,y+size*.45,m.portrait,size/110.,.4)

func draw(h):
 hot.clear()
 h.box(0,0,1000,450,SAND)
 if journal:return draw_log(h)
 var family=B.roster(h.sim)
 var m=family[who]
 var r=actor(h)
 var row=row_for(h.s,who)
 var current=period(h.sim)
 var today=weekend_today(h.s)==weekend
 var done=row.get("stamp",0)==stamp(h.s,current) and today
 var w=mini(199,815/family.size())
 var n=0
 for k in family:
  var x=13+n*w
  var selected=who==k
  button(h,x,9,w-6,60,"","member",k,SEA if selected else PAPER)
  face(h,family[k],x+28,39,46)
  var c=PAPER if selected else INK
  var mate=h.s.extensions.lights.get("hearth",{}).get("actors",{}).get(k,{})
  h.text(family[k].name,x+w*.5+22,29,18,c,w-69)
  var action="Auto" if mate.get("free",false) else "Manual"
  if not mate.get("queue",[]).is_empty():action=A.info(mate.queue[0][1])[1]
  if B.Together.busy(h.s.extensions.lights.get("hearth",{}),k):action="Together"
  h.text(action,x+w*.5+22,51,14,GOLD if selected else SEA,w-69)
  n+=1
 button(h,831,9,155,60,"Journal","journal",null,INK)
 button(h,13,81,175,44,"Weekdays","day",false,SKY if weekend else SEA)
 button(h,196,81,175,44,"Weekend","day",true,SEA if weekend else SKY)
 var defaults=ideas(h,m)
 var selected=0
 for i in 6:
  var y=132+52*i
  var v=defaults[i] if preview else (int(row.agenda[i+(6 if weekend else 0)]) if not row.is_empty() else 0)
  if i==slot:selected=v
  var now=i==current and today
  var tint=GOLD if i==slot else (MINT if now else PAPER)
  button(h,13,y,358,44,"","slot",i,tint)
  h.text("%02d:00"%(h.sim.Lights.Town.HOURS[i]/60),64,y+22,17,INK)
  h.text(TITLES[v],195,y+22,18,INK,146)
  if now:h.text("Done" if done else "Now",321,y+22,15,SEA)
 h.box(384,81,602,359,PAPER,16)
 var nature=A.NATURE[int(r.trait)] if not r.is_empty() else "Age %d"%m.age
 h.text(m.name+"   ·   "+nature,560,108,21,INK,321)
 h.text("%d routines done"%row.get("wins",0),857,108,17,SEA,221)
 for i in TITLES.size():
  var x=397+i%3*194
  var y=136+i/3*55
  var color=MINT if i!=selected else SEA
  if m.age<MIN_AGE[i]:color=SAND
  if preview:h.box(x,y,187,48,color,10)
  else:button(h,x,y,187,48,"","focus",i,color)
  Objects.thing(h,ICONS[i],x+34,y+24)
  h.text(TITLES[i],x+121,y+24,17,PAPER if color==SEA else INK,116)
 var status="Urgent needs and family promises come first."
 if not h.s.extensions.lights.get("build",{}).get("owned",false):status="Plans start after moving into a home."
 elif r.is_empty():status="Open Home Life to start this plan."
 elif not r.free:status="Manual control. Switch Auto on to follow this plan."
 elif not r.queue.is_empty():status="Queued tasks come first. Plans wait until free."
 elif m.age<3:status="Little ones rest when adults are out."
 elif who=="me":status="Your own routine runs only in Home Life."
 elif not weekend and who.begins_with("c") and m.age>=6 and m.age<22:status="Weekday classes come first at 10:00 and 13:00."
 elif who.begins_with("p"):status="At work or low on energy? Plans can wait."
 if preview:status="Apply to replace all six slots on this schedule."
 h.text(HINT[selected],685,319,18,INK,560)
 h.text(status,685,351,16,SEA,560)
 if preview:
  button(h,401,377,236,51,"Cancel","suggest",null,SAND)
  button(h,646,377,322,51,"Apply suggestions","apply",null,GOLD)
 else:
  button(h,400,377,183,51,"Suggest","suggest",null,SKY)
  button(h,590,377,184,51,"Auto  "+("On" if r.get("free",false) else "Off"),"auto",null,MINT if r.get("free",false) else SAND)
  button(h,781,377,188,51,"Follow","follow",null,GOLD)

func draw_log(h):
 var logbook=h.data.get("log",[])
 h.text("Household journal",191,37,24,INK,335)
 h.text("The last 24 decisions at home and while you were out",576,37,16,SEA,454)
 button(h,831,9,155,56,"Routines","journal",null,INK)
 var family=B.roster(h.sim,true)
 for n in 4:
  var i=4*page+n
  if i>=logbook.size():break
  var l=logbook[i]
  var member=family.get(l[0],{})
  var name=member.get("name",l[0].substr(1))
  if member.is_empty() and l[0].begins_with("p"):name=h.sim.PEOPLE[int(l[0].substr(1))]
  var y=77+n*75
  h.box(15,y,970,67,PAPER,14)
  if not member.is_empty():face(h,member,57,y+34,47)
  h.text(name,151,y+34,20,INK,129)
  h.text("Day %d   %02d:%02d"%[l[1],int(l[2])/60,int(l[2])%60],312,y+20,17,SEA,177)
  h.text("While out" if l[4] else "Home Life",312,y+47,16,INK)
  h.text(l[5],613,y+34,19,INK,381)
  var on_plan=l[3]>0
  h.box(827,y+12,146,43,MINT if on_plan else SAND,12)
  h.text(TITLES[l[3]] if on_plan else "Daily life",900,y+34,17,INK,139)
 if logbook.is_empty():h.text("Pick a focus and let the household get on with the day.",500,222,22,INK)
 var pages=maxi(1,(logbook.size()+3)/4)
 if page>0:button(h,210,383,169,55,"Previous","page",page-1,SKY)
 h.text("%d / %d"%[page+1,pages],500,411,19,INK)
 if page+1<pages:button(h,618,383,169,55,"Next","page",page+1,SKY)

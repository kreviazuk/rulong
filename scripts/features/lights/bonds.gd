extends "res://scripts/features/lights/bonds_book.gd"

const Art=preload("res://scripts/features/lights/family_art.gd")
const Ink=preload("res://scripts/features/lights/visit_art.gd")
const TABS=["Feelings","Promise","Keepsakes","Council"]
const QUESTIONS=[
 ["I don't want either of us doing all the work.","Who should take the first turn today?"],
 ["What if the next bill is bigger than we expect?","Could we put a little aside today?"],
 ["Should we set a routine or follow their lead?","I want us to make time together."]]
const TAGS=["Thanks","Hurt","Together","Promise","Love","Home"]
var tab=0
var who=1
var panel=false
var ask=""
var heading=""
var detail=""
var index=0
var topic=0

func start(h):
 var d=state(h.sim)
 if not d.on:
  d.on=true
  d.day=int(h.s.day)
  h.save()
 who=int(D.active(h.s).get("who",1))
 if d.crush>0:who=int(d.crush)
 if offer(h.sim)>0:who=offer(h.sim)
 if d.pact.get("due")==h.s.day:
  who=int(d.pact.id)
  tab=1
 topic=issue(h.s)

func tick(_h,_dt):pass

func _select(h,i):
 index=0
 tab=i
 if i==3:
  if N.partner(h.s)>0:who=N.partner(h.s)
  topic=issue(h.s)
 if i==1 and not h.data.pact.is_empty():who=int(h.data.pact.id)

func _confirm(op,title,msg):
 ask=op
 heading=title
 detail=msg

func _resolve(h,op):
 var sim=h.sim
 var s=h.s
 match op:
  "flirt":h.toast(write_letter(sim,who))
  "cancel":h.toast(keep(sim,who,true))
  "ask":
   if D.express(sim,who,true):
    h.toast("Choose a day below." if D.phase(s,who)=="accepted" else "Let's take it slow. Try another day.")
  "friends":
   if D.express(sim,who,false):h.toast("We'll stay friends.")
  "yes","no":
   if D.decide(sim,who,op=="yes"):
    h.toast("You are a couple!" if op=="yes" else "Your photo stays in First Date.")
  "apart":
   if N.finish(sim,who,"apart"):h.toast("Living apart. You can now break up.")
  "divorce":
   if not Family.end_relationship(sim,who):return
   h.toast("Your memories are safe.")
  "ignore":h.toast(discuss(sim,who,topic,2))

func _hint(h):
 var s=h.s
 var p=D.phase(s,who)
 var r=person(s,who)
 if not D._unrelated(s,who):return "A family bond. You can make promises and share memories."
 if r.envy:return "That letter hurt. Can we talk about boundaries?"
 if V.profile(s,who).hurt:return "I need an apology. Come see me in Visits."
 if r.grudge>=4:return "There's still hurt between us. Let's clear the air."
 if offer(h.sim)==who:return "I have feelings for you. Would you give us a chance?"
 if milestone(s,who)>0:return "Another week together! Let's make today special."
 if p=="dating":return "We can talk about our future in Life Together."
 if p=="accepted":return "Choose when to meet at White Beach."
 if p=="booked":
  if D.active(s).day<s.day or (D.active(s).day==s.day and s.time>D.LAST):return "We missed each other. Let's book another date."
  return "Day %d  ·  16:00 to 18:30  ·  Meet me at White Beach."%D.active(s).day
 if p=="decide":return "I'd like to be more than friends. How about you?"
 if p=="friends":return "Let's take the rest of today to think."
 if not D.active(s).is_empty():return "You're seeing "+h.sim.PEOPLE[D.active(s).who]+"."
 if V.Residents.attached(s,who)>0:return "Seeing "+h.sim.PEOPLE[V.Residents.attached(s,who)]+"."
 if p=="locked":return "Go out twice, then collect a keepsake in Friends' Stories."
 if h.sim.greet(who)<D.MIN_BOND:return "Reach bond 15 before sharing your feelings."
 if not ready(h.sim,who):return "Build trust, keep a promise or write a love note."
 return "Could we start over?" if r.ex else LINES[V.personality(s,who)]

func _buttons(h):
 var s=h.s
 var phase=D.phase(s,who)
 var r=person(s,who)
 var partner=N.partner(s)
 var list=[]
 if V.profile(s,who).hurt:list.append(["visit","Visit to apologize"])
 elif r.envy or r.grudge:list.append(["repair","Clear the air   ·   20 min"])
 elif milestone(s,who):list.append(["celebrate",TOGETHER[V.personality(s,who)]+"   ·   40 min"])
 elif D._unrelated(s,who) and V.Residents.attached(s,who)<0:
  if partner>0 and partner!=who:list.append(["flirt","Flirt   ·   10 min"])
  elif D.active(s).get("who",who)==who:list.append(["letter","Write a love note   ·   10 min"])
 if phase in ["accepted","booked"]:
  var day=int(s.day)+int(s.time>D.LAST)
  if D.active(s).day==day:day+=1
  if day<=s.day+1:list.append(["book","Book White Beach   ·   Day %d"%day,day])
  list.append(["no","Cancel date"])
 elif phase=="decide":list.append_array([["yes","Become a couple"],["no","Stay friends"]])
 elif phase=="dating":
  var f=N.family(s)
  if f.get("step") in ["living","engaged"]:list.append(["apart","Move apart"])
  elif f.get("step")=="married":
   if f.due:list.append(["council","Family council"])
   else:list.append(["divorce","Divorce"])
  else:list.append(["no","Break up"])
 elif offer(h.sim)==who:list.append_array([["ask","I feel the same"],["friends","Stay friends"]])
 elif phase=="ready" and V.Residents.attached(s,who)<0:list.append(["ask","Try again" if r.ex else "Share feelings"])
 if h.data.crush==who and list.size()<3:list.append(["forget","Let go of my crush"])
 elif D.active(s).is_empty() and D._unrelated(s,who) and list.size()<3:
  list.append(["crush","Keep a secret crush"])
 if list.size()<3:list.append(["visit","Spend time together"] if list.is_empty() or list[0][0]!="visit" else ["promise","Plan tomorrow"])
 return list

func _feelings(h,a):
 var name=h.sim.PEOPLE[who]
 match a[0]:
  "visit":
   if h.action.is_valid():h.action.call("visits",who)
  "letter":h.toast(write_letter(h.sim,who))
  "celebrate":h.toast(celebrate(h.sim,who))
  "repair":h.toast(repair(h.sim,who))
  "crush":
   h.data.crush=who
   h.save()
   h.toast("Your secret is safe. "+name+" won't know.")
  "forget":
   h.data.crush=-1
   h.save()
  "promise":_select(h,1)
  "council":_select(h,3)
  "book":
   if D.book(h.sim,who,a[2]):h.toast("Find your plans in First Date.")
  "ask":
   if unresolved(h.s,who):return h.toast("Clear the air first.")
   _confirm("ask","Tell "+name+" how you feel?","A yes opens First Date. You can both take it slow.")
  "no":
   var dating=N.partner(h.s)==who
   _confirm("no","Break up with "+name+"?" if dating else "Stay friends?","You keep your photos. Take today to think.")
  "yes":_confirm("yes","Become a couple?","Take the next steps in Life Together.")
  "friends":_confirm("friends","Stay friends?","You can change your mind another day.")
  "apart":_confirm("apart","Move apart?","You stay a couple. Your partner takes their own pay.")
  "divorce":_confirm("divorce","End your marriage?","You keep photos and savings. Your partner takes their pay.")
  "flirt":_confirm("flirt","Send "+name+" a love note?",h.sim.PEOPLE[N.partner(h.s)]+" could feel jealous. This won't start a new relationship.")

func _roster(h,p):
 for i in V.IDS.size():
  if Rect2(20+i%5*194,20+i/5*104,183,91).has_point(p):
   who=V.IDS[i]
   _select(h,0)
   break
 panel=false

func input(h,kind,p):
 if kind!="down":return
 if ask!="":
  var op=ask
  ask=""
  if Art.yes(p):_resolve(h,op)
  return
 if panel:return _roster(h,p)
 var i=Art.tab(TABS,p)
 if i>=0:return _select(h,i)
 if Rect2(21,354,446,66).has_point(p):
  panel=true
  return
 match tab:
  0:
   var options=_buttons(h)
   for n in options.size():
    if Rect2(506,217+n*65,438,55).has_point(p):return _feelings(h,options[n])
  1:
   if Rect2(508,275,436,59).has_point(p):
    if h.data.pact.is_empty():h.toast(plan(h.sim,who))
    else:
     h.toast(keep(h.sim,who))
     if h.data.pact.is_empty():_select(h,2)
   elif not h.data.pact.is_empty() and Rect2(508,351,436,53).has_point(p):
    _confirm("cancel","Cancel the promise?","Calling now costs 1 trust. Forgetting costs 6.")
  2:
   var size=person(h.s,who).log.size()
   if size==0:return
   if Rect2(509,346,84,55).has_point(p):index=posmod(index+1,size)
   if Rect2(861,346,82,55).has_point(p):index=posmod(index-1,size)
   if Rect2(602,346,249,55).has_point(p):h.toast(recall(h.sim,who,index))
  3:
   if N.family(h.s).get("who")!=who or not council(h.s).is_empty():return
   for j in 3:
    if Rect2(505+j*149,100,141,46).has_point(p):
     if j==2 and child(h.s).is_empty():return h.toast("No children at home today.")
     topic=j
     return
    if Rect2(506,229+j*62,438,52).has_point(p):
     if j==2:return _confirm("ignore","Brush it off?","More tension at home can put dates on hold.")
     return h.toast(discuss(h.sim,who,topic,j))

func _faces(h):
 h.box(0,0,1000,450,"173e4a")
 var invite=offer(h.sim)
 for i in V.IDS.size():
  var id=V.IDS[i]
  var x=20+i%5*194
  var y=20+i/5*104
  var r=person(h.s,id)
  Ink.card(h,x,y,183,91,Ink.GOLD if id==who else Ink.PAPER)
  h.face(id,x+42,y+45,73)
  h.text(h.sim.PEOPLE[id],x+125,y+29,18,Ink.SEA,98)
  var tag="Bond %d"%h.sim.greet(id)
  if r.ex:tag="Ex"
  if h.data.crush==id:tag="Crush"
  if id==N.partner(h.s):tag=D.relationship(h.s)
  if not D._unrelated(h.s,id):tag="Family"
  if unresolved(h.s,id):tag="Upset"
  if invite==id:tag="Love note"
  h.text(tag,x+125,y+61,15,Ink.RUST,98)
 h.text("Close",887,376,22,Ink.PAPER)

func _room(h):
 Art.room(h)
 var r=person(h.s,who)
 var name=h.sim.PEOPLE[who]
 var label=V.Residents.TRAITS[V.personality(h.s,who)]
 var mood="Bond %d"%h.sim.greet(who)
 var ok=not unresolved(h.s,who)
 if h.data.crush==who:label="My crush"
 if r.ex:label="Ex"
 if who==N.partner(h.s):label=D.relationship(h.s)
 if not D._unrelated(h.s,who):label="Family"
 if not ok:label="Jealous" if r.envy else "Hurt"
 var young=tab==3 and topic==2 and not child(h.s).is_empty()
 var wave=.2+.25*sin(h.time*3)
 Art.actor(h,149,282,0,1.25,wave,ok)
 Art.actor(h,331,282,who,1.25,wave,ok)
 if young:Art.actor(h,237,288,16,.81,wave)
 elif tab==1:Ink.gift(h,240,235,V.personality(h.s,who))
 elif tab==2 or offer(h.sim)==who:Ink.letter(h,240,221+4*sin(h.time*2.))
 elif ok and (h.data.crush==who or N.partner(h.s)==who):Art.heart(h,237,179+5*sin(h.time*2.),1.46)
 h.box(52,35,381,45,Ink.SEA,15)
 h.text(name+"   ·   "+label+"   ·   "+mood,242,57,20,Ink.PAPER,354)
 h.box(29,294,430,30,Art.BLUE,14)
 h.text("Trust %d     Thanks %d     Hurt %d     Envy %d"%[V.profile(h.s,who).trust,r.grace,r.grudge,r.envy],244,309,16,Art.SHELL,404)
 h.btn(21,354,446,66,"Choose someone",Ink.SEA,Ink.PAPER,20)
 if offer(h.sim)>0 or h.data.pact.get("due")==h.s.day:Ink.letter(h,75,388)

func _draw_heart(h):
 var a=affection(h.sim,who)
 var needed=target(h.s,who)
 var partner=N.partner(h.s)==who
 var label="Love %d   ·   Tension %d / 6"%[V.profile(h.s,who).love,family_state(h.s).tension] if partner else "Spark %d   ·   Mutual at %d"%[a,needed]
 if not D._unrelated(h.s,who):label="Family"
 h.text(label,726,120,21,Ink.SEA)
 h.box(526,145,399,10,"eed9bf",5)
 h.box(526,145,399*a/100.,10,"dc7159",5)
 h.text(_hint(h),726,184,18,Ink.RUST,437)
 var options=_buttons(h)
 for n in options.size():
  var info=options[n]
  var c=Ink.GOLD if n==0 else Ink.MINT
  if info[0] in ["no","apart","divorce","flirt"]:c=Ink.PEACH
  h.btn(506,217+n*65,438,55,info[1],c)

func _draw_pact(h):
 var p=h.data.pact
 var goal=int(p.get("goal",V.personality(h.s,who)))
 var day=int(p.get("due",h.s.day+1))
 Ink.gift(h,565,166,goal)
 h.text(DATES[goal],765,147,23,Ink.SEA,337)
 h.text("Day %d   ·   30 min   ·   "%day+V.Daily.TITLES[V.Daily.SKILLS.find(SKILLS[goal])],765,184,17,Ink.RUST,328)
 h.text("Keep your word for +5 trust. A missed promise costs 6.",726,233,17,Ink.SEA,428)
 h.btn(508,275,436,59,"Promise for tomorrow   ·   5 min" if p.is_empty() else "Keep my promise   ·   Day %d"%day,Ink.GOLD)
 if p.is_empty():h.text("One promise at a time. Meet before midnight.",726,377,17,Ink.SEA,429)
 else:h.btn(508,351,436,53,"Call to cancel   ·   5 min",Art.PAPER)

func _memory(h):
 var items=person(h.s,who).log
 if items.is_empty():
  Ink.letter(h,726,186)
  h.text("What will you remember together?",726,248,22,Ink.SEA,432)
  h.text("Visit a friend or make a promise.",726,294,18,Ink.RUST)
  return
 index=mini(index,items.size()-1)
 var m=items[index]
 h.text("Day %d   ·   %s"%[m.day,TAGS[KINDS.find(m.kind)]],726,122,22,Ink.SEA)
 Ink.card(h,510,150,430,136,"f5d3c3" if m.weight<0 else "f8e8c5")
 var lines=[""]
 for word in m.text.split(" "):
  if lines[-1].length()+word.length()>34:lines.append("")
  lines[-1]=(lines[-1]+" "+word).strip_edges()
 for i in lines.size():h.text(lines[i],725,218+(i-(lines.size()-1)*.5)*24,18,Ink.INK,400)
 h.text("%d of %d   ·   %s"%[index+1,items.size(),"Make amends" if m.weight<0 else "Recall a past day for trust"],725,315,16,Ink.RUST,415)
 h.btn(509,346,84,55,"←",Ink.MINT)
 h.btn(602,346,249,55,"Talk it out   ·   20 min" if m.weight<0 else "Recall   ·   10 min")
 h.btn(861,346,82,55,"→",Ink.MINT)

func _draw_home(h):
 var s=h.s
 if N.family(s).get("who")!=who:
  Art.heart(h,726,164,2.)
  h.text("Make a home together",726,225,24,Ink.SEA)
  h.text("After a first date, move in via Life Together.",726,268,17,Ink.RUST,425)
  h.text("Discuss chores, bills and raising children.",726,307,17,Ink.SEA,425)
  return
 var a=council(s)
 if not a.is_empty():
  var job=int(a.job)
  h.text("Today at home",726,146,25,Ink.SEA)
  h.text(AIMS[job] if job>=0 else "Left unresolved",726,202,22,Ink.RUST)
  var goal=INSTRUCTIONS[job] if job>=0 else "We'll talk again tomorrow."
  if job==2:goal="Keep at least $%d in the bank."%a.target
  h.text(goal,726,245,18,Ink.SEA,435)
  var done=complete(s,a)
  h.btn(514,290,423,59,"Done! Check back tomorrow." if done else "Plans reviewed overnight",Ink.MINT if done else Art.PAPER)
  h.text("Tension %d / 6"%family_state(s).tension,726,383,18,Ink.RUST)
  return
 for j in 3:h.btn(505+j*149,100,141,46,TYPES[j],Ink.MINT if j==topic else Art.PAPER,Art.BLUE,17)
 var intro=QUESTIONS[topic][0]
 if topic==0 and family_state(s).tension>=3:intro="Last time we argued. Can we take turns today?"
 if topic==1:
  if debt(s)>0:intro="We still owe $%d. How should we save?"%debt(s)
  elif s.bank+s.cash<100:intro="Only $%d left. Can we cover the bills?"%int(s.bank+s.cash)
 if topic==2:
  var k=child(s)
  var age=Kids.Years.age(s,k.born)
  intro=k.name+[" needs a little extra care."," wants to play instead of practicing."," has been feeling left out at school."," wants more say in what to study."][0 if age<3 else (1 if age<6 else (2 if age<12 else 3))]
 h.text(intro,726,173,18,Ink.SEA,430)
 h.text(QUESTIONS[topic][1]+"   ·   15 min",726,202,16,Ink.RUST,430)
 for j in 3:
  var label="Brush it off" if j==2 else ["I'll do laundry","I'll tidy the lounge","Put $20 aside","Share my partner's pay","Listen at home","Try a class"][topic*2+j]
  h.btn(506,229+j*62,438,52,label,[Ink.GOLD,Ink.MINT,Art.PAPER][j])

func draw(h):
 if panel:return _faces(h)
 _room(h)
 Art.sidebar(h)
 Art.tabs(h,TABS,tab)
 match tab:
  0:_draw_heart(h)
  1:_draw_pact(h)
  2:_memory(h)
  3:_draw_home(h)
 if ask!="":Art.confirm(h,heading,detail)

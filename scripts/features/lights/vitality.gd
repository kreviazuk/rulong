extends RefCounted

const Work=preload("res://scripts/features/lights/vitality_work.gd")
const Body=Work.Body
const Num=Body.Num
const UI=preload("res://scripts/features/lights/vitality_ui.gd")
const KEY=Body.KEY
const ACTIVITIES=["Coast run","Lift weights","Beach picnic","Garden soup","Power nap","Clinic call"]
const TIME=[35,40,25,20,45,15]
const COST=[0,0,9,5,0,15]
var on_duty=preload("res://scripts/features/lights/workday.gd").new()
var tab=0
var key="barista"
var offset=0
var confirm=false
var motion=-1
var until=0.

static func illness(s):return Body.illness(s)
static func body(s):return Body.body(s)
static func home(sim,k,op,change):Body.home(sim,k,op,change)
static func job(s):return Work.job(s)
static func read(s):return Body.read(s)

static func notice(s):
 var urgent=false
 for o in read(s).get("offices",{}).values():
  if o.warning:return "Job at risk"
  if o.due==s.day:urgent=true
 if urgent:return "Pitch due"
 if illness(s):return "Sick"
 return "High stress" if body(s).get("stress",0)>=70 else ""

static func create(day):
 return {"day":int(day),"body":Body.initial(),"offices":{},"notes":[]}

static func state(sim):
 var d=sim.extension_state("lights").get_or_add(KEY,{})
 if d.is_empty():
  sim.Daily.state(sim)
  d.merge(create(sim.s.day))
  Body.log_entry(sim,"I started keeping a journal about my health and work.")
 return d

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=4 or not Num.integer(d.get("day"),1,s.day):return false
 if not Body.valid(d.get("body"),s.day) or not Work.valid(d.get("offices"),s):return false
 if not d.get("notes") is Array or d.notes.size()>24:return false
 for n in d.notes:
  if not n is String or n.length()>128:return false
 return true

static func inherit_home(candidate,history):
 var previous=read(candidate)
 if previous.is_empty():return
 history.get_or_add("lights",{})[KEY]=previous
 var next=create(candidate.day)
 # Employment history is a household asset in the original career system.
 # Keep ranks and contracts, never copy a warning, project or illness.
 for k in previous.offices:
  var former=previous.offices[k]
  var o=Work.fresh()
  for field in ["status","exit","rank","wins","lost","last","meeting"]:o[field]=former[field]
  next.offices[k]=o
 candidate.extensions.lights[KEY]=next

static func overnight(sim):
 var d=read(sim.s)
 if d.is_empty() or d.day>=sim.s.day:return
 d.day=sim.s.day
 Work.overnight(sim)
 Body.overnight(sim)
 sim.dirty=true

# Event hooks run inside the caller's transaction. Never save a half-resolved
# story or award a second cash bonus for the same event.
static func trigger(sim,kind):
 if not sim.is_solo() or kind not in ["sick","stress","bonus","warning","layoff","rest"]:return false
 var s=sim.s
 var k=job(s)
 if kind in ["warning","layoff"] and k=="":return false
 state(sim)
 match kind:
  "sick":return Body.sick(sim,1)
  "stress":Body.stress(s,24)
  "rest":Body.rest(sim)
  "bonus":
   Body.stress(s,-10)
   if k!="":
    var o=Work.state(sim,k)
    Body.bump(o,"boss",8)
    Body.bump(o,"team",10)
  "warning":return Work.warn(sim,k)
  "layoff":return Work.leave(sim,k,true)
 sim.dirty=true
 return true

func mount(_h,g):
 on_duty.scene.mount(g)

func release():
 on_duty.scene.release()

func start(h):
 state(h.sim)
 key=h.sim.careers.current()
 var alert=notice(h.s)
 for k in h.data.offices:
  var o=h.data.offices[k]
  if (alert=="Job at risk" and o.warning) or (alert=="Pitch due" and o.due==h.s.day):
   key=k
   tab=1 if o.warning else 2
   break
 Work.state(h.sim,key)
 h.save()

func back(_h):
 if confirm:
  confirm=false
  return true
 return on_duty.back()

func tick(h,dt):
 if tab==4:on_duty.tick(dt)
 if h.time>=until:motion=-1

func draw(h):
 if on_duty.mode=="lobby" and on_duty.scene.view:on_duty.scene.clear()
 UI.draw(h,self)

func exercise_cost(h,i):
 if i>=2:return 0
 var b=h.data.body
 return [11,14][i]+(3 if h.sim.Daily.age(h.s)>=60 else 0)-int(b.muscle)/20

func activity(h,i):
 var b=h.data.body
 var s=h.s
 var cost=exercise_cost(h,i)
 if s.time+TIME[i]>1439:return "Almost midnight. Try tomorrow."
 if i in [0,1]:
  if b.sick:return "Recover before training. Rest or visit the clinic."
  if b.sessions>=3:return "Three sessions done. Take a rest day."
  if s.energy<cost:return "Rest to get your energy back."
 if i in [2,3] and b.meals>=8:return "Save that meal for tomorrow."
 if i==4 and b.rests>=2:return "Two naps today. Sleep tonight to recover."
 if i==5 and not b.sick:return "No symptoms today. Save the call for later."
 if not h.sim.pay(COST[i]):return "Not enough cash. Try a free nap."
 h.sim.advance(TIME[i],cost)
 var message=""
 match i:
  0,1:
   h.sim.Daily.benefit(h.sim,{"fun":12,"hygiene":-14,"hunger":-6},"sport")
   Body.bump(b,"muscle",6 if i==1 else 0)
   Body.bump(b,"build",-5 if i==0 else 2)
   Body.meet(h.sim,i+1)
   message="I ran by the shore." if i==0 else "I finished a strength session."
  2,3:
   h.sim.Daily.benefit(h.sim,{"hunger":60 if i==2 else 35,"fun":9},"cooking" if i==3 else "")
   Body.bump(b,"build",6 if i==2 else -2)
   Body.bump(b,"stress",-8)
   s.energy=mini(100,int(s.energy)+12)
   message="A picnic in the sun!" if i==2 else "I made fresh garden soup."
  4:
   s.energy=mini(100,int(s.energy)+30)
   Body.rest(h.sim)
   message="A nap cleared my head."
  5:
   Body.recover(h.sim,3)
   Body.stress(s,-15)
   message="The clinic helped me feel better."
 Body.log_entry(h.sim,message)
 motion=i
 until=h.time+4.
 return message

func referral(h):
 var o=Work.state(h.sim,key)
 if Work.hired(h.s,key):return "You already work here"
 if o.exit==h.s.day:return "Try a referral tomorrow or reapply at the workplace."
 if o.team<60:return "Have lunch with your teammate. You need 60 trust."
 if h.s.time+35>1439:return "Apply tomorrow. It is nearly midnight."
 if not h.sim.careers.hire(h.sim,key,false):return "This position has been filled."
 return "Hired through a referral! Visit the workplace to start."

func respond(h,op):
 var o=Work.state(h.sim,key)
 match op:
  "routine":
   var b=h.data.body
   if b.met:return "Today's goal is complete. Change it tomorrow."
   b.routine=(int(b.routine)+1)%4
   b.streak=0
   return Body.ROUTINES[b.routine]+("  ·  Earn 15 XP every third day" if b.routine else "")
  "apply":return referral(h)
  "leave":
   confirm=false
   if Work.leave(h.sim,key,false):return "You resigned. Your career history is safe."
  "pair","solo":
   if o.last==h.s.day:return "One project per team each day"
   if Work.begin(h.sim,key,1 if op=="pair" else 2):return "Work two shifts, then come back to present."
   return "Allow 20 minutes and 4 energy."
  "share","claim":
   var text=Work.pitch(h.sim,key,op=="share")
   if text!="":return text
   return "Finish two shifts. Allow 20 minutes and 3 energy."
 return ""

func input(h,kind,p):
 if tab==4 and on_duty.mode!="lobby":
  on_duty.input(h,kind,p)
  return
 if kind!="down":return
 var result=""
 if confirm:
  if UI.YES.has_point(p):result=respond(h,"leave")
  elif UI.NO.has_point(p):confirm=false
  else:return
 else:
  for i in 5:
   if UI.tab_at(i).has_point(p):
    tab=i
    offset=0
    return
  if tab==0:
   if UI.ROUTINE.has_point(p):result=respond(h,"routine")
   for i in 6:
    if UI.act_at(i).has_point(p):result=activity(h,i)
  elif tab in [1,2]:
   for i in Work.KEYS.size():
    if UI.job_at(i).has_point(p):
     key=Work.KEYS[i]
     Work.state(h.sim,key)
     return
   var hired=Work.hired(h.s,key)
   if tab==1:
    for i in 3:
     if UI.meet_at(i).has_point(p):result=Work.meet(h.sim,key,i)
    if UI.LEFT.has_point(p):
     if hired:confirm=true
     else:result=respond(h,"apply")
    if UI.RIGHT.has_point(p):tab=2
   elif not hired:
    if UI.RIGHT.has_point(p):tab=1
   else:
    var o=Work.read(h.s,key)
    if o.due and o.shifts==1 and not o.choice:
     if UI.LEFT.has_point(p):result=Work.choose(h.sim,key,true)
     if UI.RIGHT.has_point(p):result=Work.choose(h.sim,key,false)
    elif o.due and o.shifts<2:
     if UI.RIGHT.has_point(p):tab=1
    elif UI.LEFT.has_point(p):result=respond(h,"share" if o.due else "pair")
    elif UI.RIGHT.has_point(p):result=respond(h,"claim" if o.due else "solo")
  elif tab==4:
   for i in Work.KEYS.size():
    if UI.job_at(i).has_point(p):
     key=Work.KEYS[i]
     Work.state(h.sim,key)
     return
   on_duty.lobby_input(h,self,p)
  elif tab==3:
   if UI.LEFT.has_point(p):offset=maxi(0,offset-6)
   if UI.RIGHT.has_point(p) and offset+6<h.data.notes.size():offset+=6
 if result!="":
  h.toast(result)
  h.save()

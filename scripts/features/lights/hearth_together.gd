extends RefCounted

# One invitation per household. The pair share a clock and one reward.
# Persist people and time, never a path through the old furniture layout.
const Num=preload("res://scripts/features/daily_book.gd").Learning
# Name, invitation, response lines, keepsake, minutes, social, fun, mood.
const ACTIVITIES={
 "peace":["Clear the air","Can we start over?","I wish we'd talked sooner.","I'm listening. Take your time.","We talked things through.",22,30,9,9],
 "care":["Quiet company","Do you have time for a chat?","I missed having you around.","I'm here. Tell me about your day.","We made time for each other.",20,36,14,1],
 "comfort":["A little support","Want to talk about it?","You don't have to pretend you're fine.","I needed to hear that. Thank you.","We listened to each other.",20,28,18,9],
 "mirror":["Mirror game","Can you copy my silly moves?","Watch my hands. Ready?","Your turn to copy me!","We played mirror games.",24,20,32,6],
 "story":["Make up a story","Shall we make up a story?","A little fox found a boat in a tree...","It sailed out to sea on the breeze!","We imagined a fox sailing at night.",25,24,24,8],
 "dream":["Make a wish","Want to share a secret wish?","I'd love to live on a boat one day.","I'll bring the map. You pick the island.","We dreamed of sailing away.",20,26,18,1]
}

static func current(d):
 return d.get("together",{}).get("pair",{})

static func valid(d):
 var t=d.together
 if not t is Dictionary or t.size()!=2 or not Num.integer(t.get("next"),0,1440) or not t.get("pair") is Dictionary:return false
 var p=t.pair
 if p.is_empty():return true
 if p.size()!=5 or not ACTIVITIES.has(p.get("kind")) or not Num.integer(p.get("until"),1,1439):return false
 if not Num.integer(p.get("progress"),-1,ACTIVITIES[p.kind][5]-1):return false
 if not p.get("by") is String or not p.get("to") is String or p.by==p.to:return false
 for key in [p.by,p.to]:
  if not d.actors.has(key) or not d.actors[key].queue.is_empty():return false
 return true

static func busy(d,k):
 var p=current(d)
 return not p.is_empty() and (k==p.by or k==p.to)

static func kind(w,h,k,t):
 var a=h.data.actors[k]
 var b=h.data.actors[t]
 var first=w.B.mood(h.s,a,k)
 var second=w.B.mood(h.s,b,t)
 if first==3 or second==3:return "peace"
 if second in [2,5,11]:return "comfort"
 if first in [2,5,11] or w.B.needs(h.s,a,k)[4]<42:return "care"
 if h.s.time>=1080 and (w.members[k].age<13 or w.members[t].age<13):return "story"
 if a.trait in [2,8] or b.trait in [2,8] or w.B.needs(h.s,a,k)[5]<48 or w.B.needs(h.s,b,t)[5]<48:return "mirror"
 if a.trait in [1,5] or w.members[k].age<13 or w.members[t].age<13:return "story"
 return "dream"

static func approach(w,h,k,t):
 var goal=int(h.data.actors[t].cell)
 var route=w.path(h,k,goal)
 if route.is_empty():return []
 # When sharing a tile or arriving at the stairs, step aside on the same
 # floor instead of talking through the ceiling.
 if route.size()>=2 and int(route[-2])/54==goal/54:
  route.pop_back()
  return route
 var cells=w.plan.cells
 for j in [goal-1,goal+1,goal-9,goal+9]:
  if j<0 or j/54!=goal/54 or cells[j][1]!=0:continue
  if w.P.closed(cells[goal],cells[j],goal%54,j%54):continue
  var edge=j if j>goal else goal
  if h.data.locks.get(str(edge),k)!=k:continue
  route.append(j)
  return route
 return []

static func eligible(w,h,k):
 var r=h.data.actors[k]
 if w.members[k].age<3 or not r.queue.is_empty():return false
 return w.B.needs(h.s,r,k).slice(0,4).min()>=25

# Let pressing needs, queued plans and baby care take priority.
static func propose(w,h,k):
 if k=="me" or not h.data.actors[k].free or w.members.size()<2 or not eligible(w,h,k):return false
 var d=h.data
 if h.s.time>1390 or d.get("together",{}).get("next",0)>h.s.time or not current(d).is_empty():return false
 var options=[]
 var taken=[]
 for id in w.members:
  var r=d.actors[id]
  if w.members[id].age<3 and r.needs[0]<50:return false
  for job in r.queue:
   if job[2]!="":taken.append(job[2])
 if k in taken:return false
 for t in w.members:
  if t==k or t in taken or not eligible(w,h,t):continue
  var other=d.actors[t]
  var rank=130-w.B.needs(h.s,other,t)[4]+(36 if t=="me" else 0)
  if w.B.mood(h.s,other,t) in [2,3,5,11]:rank+=64
  options.append([rank,t])
 options.sort_custom(func(a,b):return a[0]>b[0])
 for item in options:
  var t=item[1]
  var route=approach(w,h,k,t)
  if route.is_empty():continue
  w.visual[k].route=route
  d.together={"next":mini(1440,int(h.s.time)+255),"pair":{"by":k,"to":t,
   "kind":kind(w,h,k,t),"progress":-1,"until":mini(1439,int(h.s.time)+135)}}
  h.save()
  return true
 return false

static func release(w,h):
 var p=current(h.data)
 if p.is_empty():return
 for k in [p.by,p.to]:
  if w.visual.has(k):w.reset(h,k)
 h.data.together.pair={}

static func restore(w,h):
 var p=current(h.data)
 if p.is_empty():return
 if not w.plan.owned or not w.members.has(p.by) or not w.members.has(p.to) or p.until<=h.s.time:
  release(w,h)
  return
 travel(w,h,0.)

static func travel(w,h,dt):
 var p=current(h.data)
 if p.is_empty():return
 var a=w.visual[p.by]
 var b=w.visual[p.to]
 if a.route.is_empty():a.route=approach(w,h,p.by,p.to)
 if a.route.is_empty():
  release(w,h)
  h.save()
  return
 if a.route.size()>1:
  w.walk(h,p.by,dt)
  return
 if p.progress<0 and p.to!="me" and h.data.actors[p.to].free:
  p.progress=0
  p.until=mini(1439,int(h.s.time)+80)
 a.pose="play" if p.kind=="mirror" and p.progress>=0 else "talk"
 b.pose=a.pose
 a.target=int(h.data.actors[p.to].cell)%54
 b.target=int(h.data.actors[p.by].cell)%54

static func ready(w,p):
 return not p.is_empty() and w.visual[p.by].route.size()==1 and w.visual[p.by].pose in ["talk","play"]

static func speaker(p):
 return p.by if p.progress<ACTIVITIES[p.kind][5]*.5 else p.to

static func reply(w,h,yes):
 var p=current(h.data)
 if p.is_empty():return
 if not yes:
  var line="Let's try again later." if p.progress<0 else "We took a break."
  release(w,h)
  h.toast(line)
 elif ready(w,p) and p.progress<0:
  if h.s.time+ACTIVITIES[p.kind][5]>1439:
   release(w,h)
   h.toast("It's late. Try again tomorrow.")
  else:
   p.progress=0
   p.until=mini(1439,int(h.s.time)+80)
   travel(w,h,0.)
 else:return
 h.save()

static func minute(w,h):
 var d=h.data
 var p=current(d)
 if p.is_empty():return
 var act=ACTIVITIES[p.kind]
 if ready(w,p) and p.progress>=0:p.progress+=1
 if p.progress<act[5]:
  if h.s.time>=p.until:
   release(w,h)
   h.save()
  return
 var both=[p.by,p.to]
 var text=w.members[p.by].name+" & "+w.members[p.to].name+"  ·  "+act[0]
 release(w,h)
 for key in both:
  var r=d.actors[key]
  w.B.benefit(h.sim,key,r,{"social":act[6],"fun":act[7]},0)
  w.B.feel(h.s,r,act[8])
  w.B.gain(h,key,w.members[key],3)
  if key.begins_with("p") and "me" in both:
   var bonds=h.sim.Lights.Bonds
   bonds.remember(h.sim,w.members[key].id,"family",act[4],2)
   if p.kind=="peace":bonds.change_tension(h.sim,-1)
 w.B.note(h,text)
 h.save()

extends "res://scripts/features/lights/outing_panel.gd"

# The paper never creates a second set of residents or couples.
const V=preload("res://scripts/features/lights/visit_book.gd")
const R=V.Residents
const Love=R.Romance
const Pets=preload("res://scripts/features/lights/pets_book.gd")
const Friends=preload("res://scripts/features/friend_book.gd")
const Walk=preload("res://scripts/features/lights/walk_book.gd")
const KEY="gazette"
const SITES=[15,16,14,17,0]
const WHERE=["Maple Park","White Beach","Bay Station","Flower Island Park","The cafe"]
const HEADLINES=["A pet slips the leash","Buskers on the sand","A falling out","A seaside wedding","Lights out on the bay"]
const PROJECTS=["Open ballot","Paw Shelter","Bandstand","Lantern Garden"]
const BENEFITS=["","Two extra bond points per rescue","An extra $6 per performance","Outages end an hour earlier"]
const MINUTES=[20,25,25,40,15]
const POWERS=[11,23,38,89,186,308,200,464,416]
const CAP=18
const COATS=["silver","ginger","charcoal"]
const TOYS=["ball","star","fish"]
const FLOWERS=["Daisy","Tulip","Iris"]
const BEATS=["Left","Clap","Right"]
const IDLE=-1

static func read(s):
 return s.get("extensions",{}).get("lights",{}).get(KEY,{})

static func initial(day):
 return {"started":int(day),"street":0,"fixed":0,"live":{},"grid":{},"weddings":{},
  "rsvp":{},"last":0,"canvass":0,"vote":{},"log":[]}

static func project(s)->int:
 return int(read(s).get("vote",{}).get("winner",0))

static func blackout(s)->bool:
 if s.time<1140 or s.time>=1320:return false
 var d=read(s)
 return not d.is_empty() and (int(s.day)-int(d.started))%7==0 and d.fixed!=s.day and (project(s)!=3 or s.time<1260)

static func busy(s,id):
 if R.protected(s,id) or id==V.visitor(s) or V._out(s,id):return true
 var lights=s.extensions.get("lights",{})
 var booth=lights.get("commons",{})
 if booth.get("end",-1)==0 and booth.team.has(id):return true
 var pop=lights.get("sidewalk",{})
 if pop.get("end",-1)==0 and id in [pop.a,pop.b]:return true
 if lights.get("cinema",{}).get("active",{}).get("guest")==id:return true
 var call=lights.get("calls",{})
 if call.get("day")==s.day and call.get("who")==id and s.time<call.get("until",0):return true
 var picnic=s.extensions.get("picnic",{})
 if picnic.get("day")==s.day and picnic.get("who")==id and picnic.get("state")=="booked":return true
 var plans=Friends.pending(s)
 return plans.get("who")==id and plans.day==s.day

static func couple(s,a,b):
 if not R.active(s) or R.peer(s,a)!=b or busy(s,a) or busy(s,b):return {}
 var w=R.world(s)
 return w.links[R.pos(w,a)/2]

static func pair(s,wedding):
 if not R.active(s):return []
 var d=read(s)
 var w=R.world(s)
 if wedding and d.get("last")==s.day:return []
 if not wedding and w.help==s.day:return []
 var friends=[]
 for i in 9:
  var k=(int(s.day)+i)%9
  var a=int(w.order[2*k])
  var b=int(w.order[2*k+1])
  var l=w.links[k]
  if wedding:
   if l.phase<2 or l.fight or d.get("weddings",{}).has(Love.key(a,b)):continue
  elif not l.fight:continue
  if busy(s,a) or busy(s,b):continue
  if wedding or l.phase:return [a,b]
  friends=[a,b]
 return friends

static func booked(s):
 var m=read(s).get("rsvp",{})
 if m.get("day")!=s.day:return false
 var link=couple(s,int(m.a),int(m.b))
 return link.get("phase",0)>=2 and not link.fight and link.since==m.since

static func animal(s,a):
 for row in Pets.read(s).get("album",[]):
  if row[4]==a:return [Pets.NAMES[int(row[3])],int(row[1]),int(row[2])]
 var p=R.number(s,int(s.day)*179+a)
 return [["Scout","Plum","Pebble","Toffee"][p%4],1+p%2,p%3]

static func host_for(s,kind):
 if kind==0:
  for row in Pets.read(s).get("album",[]):
   if not busy(s,int(row[4])):return int(row[4])
 var start=R.number(s,234+int(s.day)*31)%19
 for i in 19:
  var id=R.IDS[(start+i)%19]
  if not busy(s,id):return id
 return -1

# Even before the first issue, players can find a stray in the park.
# NPC schedules that have explicitly been paused stay paused.
static func story(s):
 var d=read(s)
 if blackout(s):return [4,0,0]
 if s.time<480 or s.time>=1140 or not Walk.route(s).is_empty():return []
 if not R.world(s).is_empty() and not R.active(s):return []
 if booked(s):return [3,int(d.rsvp.a),int(d.rsvp.b)]
 if d.get("street")==s.day:return []
 var p=d.get("live",{})
 if p.get("day")==s.day:
  var a=int(p.a)
  if p.kind==2:
   if couple(s,a,int(p.b)).get("fight",0) and R.world(s).help!=s.day:return [2,a,int(p.b)]
  elif not busy(s,a):return [int(p.kind),a,0]
 var day=int(s.day)-int(d.get("started",s.day))
 if day%3==2:
  var people=pair(s,false)
  if people:return [2]+people
 var kind=day%2
 var id=host_for(s,kind)
 return [kind,id,0] if id>0 else []

static func nearby(s)->int:
 if not V.D.LifePath.is_solo(s):return -1
 var event=story(s)
 return SITES[event[0]] if event else -1

static func leader(s):
 return R.number(s,8723)%3+1

# Eighteen ballots are in. One undecided voter can switch sides after
# hearing a concrete plan. The player's own ballot breaks ties.
static func count(s,choice,move):
 var totals=[0,0,0,0]
 var first=leader(s)
 for i in 3:totals[1+(first-1+i)%3]=7-i
 if move:
  totals[first]-=1
  totals[move]+=1
 if choice:totals[choice]+=1
 return totals

static func winner(totals,choice):
 var n=totals.max()
 return choice if choice and totals[choice]==n else totals.find(n)

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 var sample=initial(s.day)
 if d.size()!=sample.size() or not d.has_all(sample.keys()):return false
 if not Num.integer(d.started,1,s.day):return false
 for k in ["street","fixed","last"]:
  if not Num.integer(d[k],0,s.day) or (d[k] and d[k]<d.started):return false
 if d.fixed and int(d.fixed-d.started)%7!=0:return false
 for k in ["live","grid","weddings","rsvp","vote"]:
  if not d[k] is Dictionary:return false
 if not Num.integer(d.canvass,0,3):return false
 var v=d.vote
 if v:
  if v.size()!=4 or not Num.integer(v.get("day"),d.started,s.day) or not Num.integer(v.get("choice"),1,3) or not Num.integer(v.get("winner"),1,3):return false
  if not v.get("counts") is Array or v.counts.size()!=4:return false
  var total=0
  for i in 4:
   if not Num.integer(v.counts[i],4 if i else 0,9 if i else 0):return false
   total+=int(v.counts[i])
  if total!=19 or winner(v.counts,int(v.choice))!=v.winner:return false
 var p=d.live
 if p:
  if p.size()!=5 or not Num.integer(p.get("day"),maxi(d.started,int(d.street)+1),s.day) or not Num.integer(p.get("kind"),0,2):return false
  if not V.D._adult(p.get("a")) or not Num.integer(p.get("step"),0,[1,3,2][p.kind]):return false
  if p.kind==2:
   if not V.D._adult(p.get("b")) or p.a==p.b:return false
  elif p.get("b")!=0:return false
 var grid=d.grid
 if grid:
  if grid.size()!=2 or not Num.integer(grid.get("day"),maxi(d.started,int(d.fixed)+1),s.day):return false
  if int(grid.day-d.started)%7!=0 or not Num.integer(grid.get("mask"),0,510):return false
 var m=d.rsvp
 if m:
  if m.size()!=5 or not Num.integer(m.get("day"),maxi(d.started,int(d.last)+1),s.day) or not Num.integer(m.get("since"),1,m.day):return false
  if not V.D._adult(m.get("a")) or not V.D._adult(m.get("b")) or m.a==m.b or not Num.integer(m.get("step"),0,3):return false
  if d.weddings.has(Love.key(int(m.a),int(m.b))):return false
 if d.weddings.size()>171:return false
 var recent=0
 for key in d.weddings:
  if not key is String or key.length()>4 or not key.is_valid_int():return false
  var a=int(key)/100
  var b=int(key)%100
  if not V.D._adult(a) or not V.D._adult(b) or a>=b or key!=Love.key(a,b):return false
  var entry=d.weddings[key]
  if not entry is Array or entry.size()!=2 or not Num.integer(entry[0],d.started,s.day) or not Num.integer(entry[1],0,3):return false
  recent=maxi(recent,int(entry[0]))
 if d.last!=recent or not d.log is Array or d.log.size()>CAP:return false
 var day=int(s.day)
 for line in d.log:
  if not line is Array or line.size()!=2 or not Num.integer(line[0],d.started,day):return false
  if not line[1] is String or line[1].is_empty() or line[1].length()>108:return false
  day=int(line[0])
 return true

static func begin(h):
 if h.data.is_empty():h.data.merge(initial(h.s.day))
 h.sim.Lights.Town.open(h.sim)
 h.save()

static func publish(h,line):
 h.data.log.push_front([int(h.s.day),line.left(108)])
 if h.data.log.size()>CAP:h.data.log.pop_back()
 if R.active(h.s):R.bulletin(h.sim,line.left(75))
 h.sim.event(line)
 h.save()
 h.toast(line)

static func reward(sim,id,points,line):
 V._change(sim,id,points,points)
 V._record(sim,id,"Bay Gazette",line)
 sim.Lights.Bonds.record(sim,id,"shared",line,points)

static func accept(h,invitation,go):
 if invitation.is_empty() or invitation!=pair(h.s,true) or booked(h.s) or not h.sim.is_solo():return false
 var a=int(invitation[0])
 var b=int(invitation[1])
 var link=couple(h.s,a,b)
 if link.is_empty() or link.phase<2 or link.fight:return false
 if go:
  if h.s.time<480 or h.s.time>=1140 or Walk.route(h.s):return false
  h.data.rsvp={"day":int(h.s.day),"a":a,"b":b,"since":int(link.since),"step":0}
  h.save()
 else:
  h.data.rsvp={}
  h.data.last=int(h.s.day)
  h.data.weddings[Love.key(a,b)]=[int(h.s.day),0]
  h.sim.event("I sent my best wishes to "+Love.names(h.sim,a,b)+".")
  h.save()
 return true

static func announce(h,a,b,kind,pick):
 var sim=h.sim
 var s=h.s
 var line=""
 if kind==3:
  if pick not in [0,1,2] or not booked(s) or h.data.rsvp.step<3:return false
  h.data.weddings[Love.key(a,b)]=[int(s.day),pick+1]
  h.data.rsvp={}
  h.data.last=int(s.day)
  line=Love.names(sim,a,b)+" celebrated with "+["a toast","a dance","a portrait"][pick]+"."
  sim.Lights.Circles.influence(sim,a,b,4)
  reward(sim,a,3,line)
  reward(sim,b,3,line)
  Daily.benefit(sim,{"fun":15,"social":22},["cooking","music","painting"][pick],3)
 elif kind==4:
  h.data.fixed=int(s.day)
  h.data.grid={}
  line="The lights are back! The cafe served hot cocoa."
  Daily.benefit(sim,{"hunger":14,"fun":10},"coding",3)
 else:
  if kind==0:
   var name=animal(s,a)[0]
   line=sim.PEOPLE[a]+" brought "+name+" home from the park."
   reward(sim,a,3+2*int(project(s)==1),line)
  elif kind==1:
   var tips=5+6*int(project(s)==2)
   s.cash+=tips
   line=sim.PEOPLE[a]+" and I drew a crowd on the beach. Tips +$%d."%tips
   reward(sim,a,2,line)
  else:
   var link=couple(s,a,b)
   var w=R.world(s)
   if not link.get("fight",0) or w.help==s.day or pick not in [0,1]:return false
   var r=Love.record(sim,a,b,true)
   w.help=int(s.day)
   if pick==0:
    link.fight=0
    sim.Lights.Circles.influence(sim,a,b,8)
    Love.note(r,s,"help",6,-24)
   else:Love.note(r,s,"wait",0,-4)
   line=Love.names(sim,a,b)+(" made up at the station." if pick==0 else " agreed to take a day apart.")
   for id in [a,b]:reward(sim,id,2,line)
  h.data.street=int(s.day)
  h.data.live={}
  Daily.benefit(sim,{"fun":11,"social":12},["sport","music","painting"][kind],2)
 sim.advance(MINUTES[kind])
 publish(h,line)
 return true

static func step(s,event):
 var d=read(s)
 if event[0]==3:return int(d.rsvp.step)
 var p=d.live
 if p.get("day")==s.day and p.kind==event[0] and p.a==event[1] and p.b==event[2]:return int(p.step)
 return 0

static func cue(s,event,i):
 var seed_value=R.number(s,int(s.day)*59+event[1]*31+i*17)
 return (seed_value+i)%3

# Each tap flips one window and its orthogonal neighbors.
static func grid_for(s):
 var g=read(s).grid
 if g.get("day")==s.day:return int(g.mask)
 var k=int(s.day)%3
 return 511^POWERS[k]^POWERS[4]^POWERS[8-k]

static func hint(mask):
 var best=10
 var answer=-1
 for bits in range(1,512):
  var board=mask
  var count=0
  var first=-1
  for i in 9:
   if bits&(1<<i):
    count+=1
    board^=POWERS[i]
    if first<0:first=i
  if board==511 and count<best:
   answer=first
   best=count
 return answer

func play(h,event,choice):
 var s=h.s
 if not event or event!=story(s) or not Num.integer(choice,0,8):return false
 var kind=event[0]
 var a=event[1]
 var b=event[2]
 if not ready(h,MINUTES[kind]):return false
 if kind==4:
  var mask=grid_for(s)^POWERS[choice]
  if mask==511:return announce(h,a,b,kind,0)
  h.data.grid={"day":int(s.day),"mask":mask}
  h.save()
  return true
 var n=step(s,event)
 if n>=[2,4,2,3][kind]:return announce(h,a,b,kind,choice)
 if choice!=(n if kind==2 else cue(s,event,n)):
  h.toast("Listen to the other side first." if kind==2 else "Almost. Look at the clue and try again.")
  return false
 if n+1==[2,4,9,9][kind]:return announce(h,a,b,kind,choice)
 if kind==3:h.data.rsvp.step=n+1
 else:h.data.live={"day":int(s.day),"kind":kind,"a":a,"b":b,"step":n+1}
 h.save()
 return true

func pitch(h,project_id,idea):
 if h.data.vote or h.data.canvass or not Num.integer(project_id,1,3) or project_id==leader(h.s):return false
 if not ready(h,10):return false
 if idea!=project_id:
  h.toast("Try a message that matches your project.")
  return false
 h.data.canvass=project_id
 h.sim.advance(10)
 h.save()
 h.toast("One council member changed their vote.")
 return true

func cast(h,choice):
 if h.data.vote or not Num.integer(choice,1,3) or not ready(h,10):return false
 var totals=count(h.s,choice,int(h.data.canvass))
 var result=winner(totals,choice)
 h.data.vote={"day":int(h.s.day),"choice":choice,"winner":result,"counts":totals}
 h.sim.advance(10)
 publish(h,"The park welcomes the "+PROJECTS[result]+".")
 return true

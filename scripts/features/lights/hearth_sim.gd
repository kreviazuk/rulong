extends RefCounted
const Pets=preload("res://scripts/features/lights/pets_book.gd")
const B=preload("res://scripts/features/lights/hearth_book.gd")
const Together=B.Together
const P=B.P
const A=B.A
const D=B.Daily
const V=B.Visits
const CROPS=["Radish","Tomato","Pumpkin"]
const COLORS=["Apricot","Sea salt","Blossom","Pine"]
const DELIVERY=[4,7,11]
const VALUE=[12,24,36]
var members={}
var plan={}
var visual={}
var wait={}
var minutes=0.
var busy={}
var motive={}
var last_action={}
var saved_at=0.
var served={}
var smoke_at=-1
var smoke_until=0.

static func point(i):
 return Vector2(int(i)%9,(int(i)%54)/9)

func prepare(h):
 served.clear()
 var d=h.data
 if d.is_empty():d.merge(B.initial(h.s))
 D.state(h.sim)
 if d.day!=h.s.day:B.overnight(h.sim)
 var base=h.sim.extension_state("lights").get_or_add("build",{})
 if base.is_empty():base.merge(P.create(0))
 plan=base
 if plan.owned:h.sim.Lights.Town.open(h.sim)
 members=B.roster(h.sim)
 for k in d.actors.keys():
  if not B.roster(h.sim,true).has(k):d.actors.erase(k)
 visual.clear()
 busy.clear()
 motive.clear()
 wait.clear()
 var n=0
 for k in members:
  var pos=[49,40,41,48,50][n]
  n+=1
  var r=d.actors.get_or_add(k,B.new_actor(k,h.s.day,(n*3+int(members[k].id))%10,pos))
  if plan.cells[int(r.cell)][1]!=0:r.cell=P.ENTRY
  if not plan.owned:
   r.queue.clear()
   r.progress=0
  for i in range(r.queue.size()-1,-1,-1):
   var j=r.queue[i]
   if (j[2]!="" and not members.has(j[2])) or (j[2]=="" and int(plan.cells[int(j[0])][1]) not in A.info(j[1])[0]):
    r.queue.remove_at(i)
    if not i:r.progress=0
  if not r.progress:r.erase("watched")
  visual[k]={"at":point(r.cell),"pose":"idle","target":-1,"route":[]}
  if r.progress>0:
   visual[k].pose=A.info(r.queue[0][1])[6]
   visual[k].target=int(r.queue[0][0])%54
  wait[k]=n+1.
 if not members.has(d.selected):d.selected="me"
 for s in d.locks.keys():
  var cell=plan.cells[int(s)]
  if not B.roster(h.sim,true).has(d.locks[s]) or (int(cell[1]) not in [1,29] and cell[2]!=2 and cell[3]!=2):d.locks.erase(s)
 Together.restore(self,h)
 h.save()

func reserve(h):
 busy.clear()
 for k in members:
  var r=h.data.actors[k]
  if not r.queue.is_empty() and r.progress>0 and r.queue[0][2]=="":busy[int(r.queue[0][0])]=k

func path(h,k,dest):
 var start=int(h.data.actors[k].cell)
 var cells=plan.cells
 var locks=h.data.locks
 for index in locks:
  if locks[index]==k:continue
  var row=cells[int(index)]
  if int(row[1]) in [1,29]:continue
  if is_same(cells,plan.cells):cells=cells.duplicate()
  row=row.duplicate()
  if row[2]==2:row[2]=1
  if row[3]==2:row[3]=1
  cells[int(index)]=row
 var level=start/54
 var floor_to=dest/54
 var steps=[]
 if floor_to!=level:
  var first=P.route(cells,level,start%54,P.ENTRY)
  if first.is_empty():return []
  for i in first:steps.append(level*54+int(i))
  start=P.ENTRY
 var last=P.route(cells,floor_to,start%54,dest%54)
 if last.is_empty():return []
 for i in last:steps.append(floor_to*54+int(i))
 return steps

func wear(i):
 return int(P.USE[int(plan.cells[i][1])][5])

func reason(h,k,j,planned=false):
 var d=h.data
 var i=int(j[0])
 var id=int(plan.cells[i][1])
 var op=j[1]
 var a=A.info(op)
 if not plan.owned:return "Buy a lot first"
 if members[k].age<a[7]:return "Available at age %d"%a[7]
 if k=="me" and op in ["train","10","20","dance"]:
  var body=h.sim.Lights.Vitality.body(h.s)
  if body.get("sick",0):return "Rest or visit the clinic before training"
  if body.get("sessions",0)>=3:return "Three workouts done. Rest until tomorrow."
 if not j[2].is_empty():
  if not members.has(j[2]) or k==j[2]:return "They're out"
  if op=="feedbaby" and members[j[2]].age>=3:return "They can eat on their own"
 elif id not in a[0]:return "Furniture moved. Queue the task again."
 if id in [1,29] and d.locks.get(str(i),k)!=k:return "Bed belongs to "+B.roster(h.sim,true)[d.locks[str(i)]].name
 if j[2]=="" and wear(i):
  var broken=plan.wear[wear(i)]>=4
  if broken and op!="repair":return "Broken. Repair it first."
  if not broken and op=="repair":return "Already fixed"
 if op in ["3","6","31","bake","party"]:
  var meals=h.s.meals
  if planned:
   for step in h.data.actors[k].queue:
    if step[1]=="supply":meals+=3
    if step[1] in ["6","3","bake","31","party"]:meals-=2 if step[1]=="party" else 1
  if meals<(2 if op=="party" else 1):return "Get food at the fridge or computer"
 if op=="supply" and h.s.cash<12:return "Three meals cost $12"
 if op=="18" and plan.water==h.s.day:return "Tree watered today"
 if op=="tidy" and plan.clean==h.s.day:return "Already clean"
 if op in A.PET or op in ["22","30"]:
  if B.pet(h.s,d)==0:return "Adopt a pet first"
  if op in A.PET and (d[op]==h.s.day or (op=="feed" and B.pet(h.s,d)==2 and B.dog(h.s).get("feed")==h.s.day)):return "Done today. Try tomorrow."
 if op in A.FARM:
  var state=B.plants(h.s,d)
  if op=="sow" and state:return "Crops are still growing"
  if op=="water" and state!=1:return "Water once after sowing"
  if op in ["sell","pick"] and state!=3:return "Plant, water and wait until ripe"
 if B.needs(h.s,d.actors[k],k)[1]<a[3]:return "Rest to regain energy"
 return ""

func queue(h,k,i,op,to="",front=false,automatic=false):
 var r=h.data.actors[k]
 var job=[int(i),op,to]
 var msg=reason(h,k,job,not front)
 if msg=="" and r.queue.size()>=6:msg="Six tasks per person at a time"
 if msg=="" and path(h,k,int(i)).is_empty():msg="Path blocked. Check doors and furniture."
 if msg!="":
  if not automatic:h.toast(msg)
  return false
 if Together.busy(h.data,k) or Together.busy(h.data,to):Together.release(self,h)
 if front:
  reset(h,k)
  r.queue.push_front(job)
 else:r.queue.append(job)
 if not automatic:
  h.toast(members[k].name+"  ·  "+A.info(op)[1]+" queued")
  h.save()
 return true

func reset(h,k):
 served.erase(k)
 var r=h.data.actors[k]
 r.erase("watched")
 r.progress=0
 motive.erase(k)
 visual[k].route.clear()
 visual[k].at=point(r.cell)
 visual[k].pose="idle"
 visual[k].target=-1
 wait[k]=3.

func cancel(h,k,index):
 var r=h.data.actors[k]
 if index<0 or index>=r.queue.size():return
 r.queue.remove_at(index)
 if index==0:reset(h,k)
 h.save()

const PRIORITIES=[["6","3","31","juice","7"],["29","1","21","2"],["4","wash","26"],["5"],["cards","tale"],["25","2","11","13","9","16"]]

# A tap requests a single task, even if autonomy is off. Compare routes
# after the normal checks for age, access, wear and available supplies.
func meet_need(h,k,n):
 if not plan.owned or n<0 or n>=PRIORITIES.size():return false
 var best=[]
 var score=INF
 var r=h.data.actors[k]
 if n==4:
  for other in members:
   if other==k or Together.busy(h.data,other) or not h.data.actors[other].queue.is_empty():continue
   var cell=int(h.data.actors[other].cell)
   if reason(h,k,[cell,"chat",other],true)!="":continue
   var steps=path(h,k,cell)
   if not steps.is_empty() and steps.size()<score:
    best=[cell,"chat",other]
    score=steps.size()
 if best.is_empty():
  var prefer=0.
  for op in PRIORITIES[n]:
   var ids=A.info(op)[0]
   for i in plan.cells.size():
    if int(plan.cells[i][1]) not in ids or reason(h,k,[i,op,""],true)!="":continue
    var steps=path(h,k,i)
    if steps.is_empty():continue
    var cost=steps.size()+prefer+(24 if busy.get(i,k)!=k else 0)
    if cost<score:
     best=[i,op,""]
     score=cost
   prefer+=3.
 if best.is_empty():
  h.toast("No suitable action for "+D.LABELS[n]+" right now")
  return false
 for task in r.queue:
  if task[1]==best[1] and task[2]==best[2]:
   h.toast(A.info(best[1])[1]+" is already queued")
   return false
 return queue(h,k,best[0],best[1],best[2])

# Score personal wishes and unfinished household work alongside basic needs.
# A task still goes through the same path, lock and resource checks as a tap.
func auto(h,k):
 var d=h.data
 var r=d.actors[k]
 if not r.free or not r.queue.is_empty() or Together.busy(d,k):return
 var stats=B.needs(h.s,r,k)
 var t=int(r.trait)
 var goal=int(r.goal)
 var candidates=[]
 var routine=h.sim.Lights.Routines.preference(h,k)
 if not routine.is_empty():candidates.append(routine)
 var personality=h.sim.Lights.Roots.preference(h.s,k)
 if not personality.is_empty():candidates.append(personality)
 var promise=h.sim.Lights.Tensions.request(h.s,k)
 if not promise.is_empty():candidates.append([86,promise,"Keep my promise",""])
 var spare=int(h.s.meals)
 var taken=busy.duplicate()
 var caring=[]
 for key in members:
  var q=d.actors[key].queue
  for step in q:
   if step[1] in ["3","6","31","bake","party"]:spare-=2 if step[1]=="party" else 1
  if not q.is_empty():
   var first=q[0]
   if first[2]=="":taken[int(first[0])]=key
   else:caring.append(first[2])
 if k in caring:return
 for n in 6:
  if stats[n]>=55:continue
  var pressure=(60-int(stats[n]))*3
  candidates.append([pressure,PRIORITIES[n],D.LABELS[n],""])
 for who in members:
  if who==k or who in caring or Together.busy(d,who):continue
  var other=d.actors[who]
  if not other.queue.is_empty():continue
  # A declined invitation must not immediately turn into an automatic hug.
  if members[who].age>=3 and (who=="me" or not other.free) and d.get("together",{}).get("next",0)>h.s.time:continue
  var needs=B.needs(h.s,other,who)
  if members[who].age<3 and needs[0]<50:
   candidates.append([165,["feedbaby"],"Baby is hungry",who])
  if B.mood(h.s,other,who) in [2,3,11]:
   candidates.append([96,["makeup","hug"],"Cheer up "+members[who].name,who])
  var score=clampi(72-int(stats[4]),0,60)+(31 if goal==3 or t==3 else 0)
  if stats[4]<40:score+=100
  candidates.append([score,["joke" if t==8 else "chat","hug"],"Family time",who])
 if k=="me" or k.begins_with("p"):
  var roles=h.sim.Lights.Bonds.family_state(h.s)
  if roles.since>0 and not roles.apart:
   for n in 3:
    if roles.chores[n]==h.s.day or roles.assigned[n]!=int(k!="me"):continue
    candidates.append([77,[["26"],["tidy"],["party","3"]][n],"My turn at home",""])
 if h.s.day>plan.clean:
  candidates.append([88 if t==6 or h.s.day-plan.clean>=3 else 17,["tidy"],"Housework",""])
 if B.pet(h.s,d) and d.feed!=h.s.day:candidates.append([81,["feed"],"Pet care",""])
 if plan.wear.has(4):candidates.append([82 if t==5 or goal==5 else 42,["repair"],"Broken appliance",""])
 if (h.s.time>=1080 or h.s.time<625) and members.size()>1 and stats[0]<67:
  candidates.append([105,["party"],"Eat together",""])
 if B.plants(h.s,d) in [1,3] or goal==4:
  candidates.append([73,["pick","water","sow","18"],"Garden care",""])
 if int(r.counts[goal])<5:
  candidates.append([46,A.CATEGORIES[goal],A.GOALS[goal],""])
 var likes=[["3","bake","7"],["13","edit","song"],["10","20","train"],["cards","tale"],["17","18"],["14","23"],["4","26"],["21","1"],["9","11"],["16","15"]]
 candidates.append([39,likes[t],A.NATURE[t],""])
 candidates.append([1,["2","25","16","1","8"],"Free time",""])
 candidates.sort_custom(func(a,b):return a[0]>b[0])
 for choice in candidates:
  var target=choice[3]
  for op in choice[1]:
   if choice[0]<70 and last_action.get(k)==op:continue
   if op in ["3","6","31","bake","party"] and (stats[0]>=74 or spare<(2 if op=="party" else 1)):continue
   if target!="":
    if queue(h,k,int(d.actors[target].cell),op,target,false,true):
     motive[k]=choice[2]
     return
    continue
   var ids=A.info(op)[0]
   for i in plan.cells.size():
    if taken.has(i) or int(plan.cells[i][1]) not in ids:continue
    if queue(h,k,i,op,"",false,true):
     motive[k]=choice[2]
     return

func walk(h,k,dt):
 var obj=visual[k]
 var goal=int(obj.route[1])
 obj.at=obj.at.move_toward(point(goal),dt*2.6)
 obj.pose="walk"
 obj.target=goal%54
 if obj.at==point(goal):
  h.data.actors[k].cell=goal
  obj.route.pop_front()

func move(h,k,dt):
 if Together.busy(h.data,k):return
 var r=h.data.actors[k]
 var obj=visual[k]
 if r.queue.is_empty():
  if not r.free:return
  wait[k]-=dt
  if wait[k]<=0:
   wait[k]=4.
   var requested=not h.sim.Lights.Routines.preference(h,k).is_empty() or not h.sim.Lights.Tensions.request(h.s,k).is_empty()
   if requested or not Together.propose(self,h,k):auto(h,k)
  return
 var j=r.queue[0]
 var i=int(j[0])
 if j[2]!="":
  var partner=h.data.actors[j[2]]
  if i!=int(partner.cell):
   i=int(partner.cell)
   j[0]=i
   reset(h,k)
 if r.progress>0:return
 if obj.route.is_empty():
  var msg=reason(h,k,j)
  if msg=="":
   obj.route=path(h,k,i)
   if j[2]!="" and obj.route.size()>1 and int(obj.route[-2])/54==i/54:obj.route.pop_back()
   if obj.route.is_empty():msg="Can't pass. Try moving furniture."
  if msg!="":
   cancel(h,k,0)
   h.toast(msg)
   return
 if obj.route.size()>1:
  walk(h,k,dt)
  return
 if j[2]=="" and busy.get(i,k)!=k:
  obj.pose="idle"
  return
 if j[2]=="":busy[i]=k
 obj.pose=A.info(j[1])[6]
 obj.target=i%54

func step(h,dt,override_speed=-1):
 var speed=int(h.data.speed) if override_speed<0 else override_speed
 if not plan.owned or not speed or h.s.time>=1439:return
 reserve(h)
 # A single clock advances all family members. Movement never skips a wall.
 var scale=speed
 for k in members:
  var r=h.data.actors[k]
  if not r.queue.is_empty() and r.queue[0][1] in ["1","29"] and r.progress>0 and k==h.data.selected:scale=4
 var elapsed=dt*scale
 for k in members:
  if served.has(k) and (not h.data.actors[k].queue.is_empty() or h.time>served[k].until):served.erase(k)
  move(h,k,elapsed)
 Together.travel(self,h,elapsed)
 minutes+=elapsed*4.
 while minutes>=1. and h.s.time<1439:
  minutes-=1.
  var before=int(h.s.time)
  h.sim.advance(1.,0,false)
  var decay=D.Pace.decay(h.s)
  if decay and before/60!=int(h.s.time)/60:h.s.energy=maxi(0,h.s.energy-2/decay)
  for k in members:
   var r=h.data.actors[k]
   if k!="me" and decay:
    for index in 6:
     var span=decay*[9,30,19,12,26,22][index]
     if before/span!=int(h.s.time)/span:r.needs[index]=maxi(0,int(r.needs[index])-1)
   if r.queue.is_empty() or visual[k].pose in ["idle","walk"] and r.queue[0][1]!="0":continue
   var other=r.queue[0][2]
   if other!="" and r.queue[0][0]!=h.data.actors[other].cell:
    reset(h,k)
    continue
   if r.queue[0][1]=="0" and int(r.cell)!=int(r.queue[0][0]):continue
   r.progress+=1
   if r.progress>=A.cost(r.queue[0][1],int(r.trait)):finish(h,k)
  Together.minute(self,h)
  h.sim.Lights.Tensions.minute(h)
  saved_at+=1
  if saved_at>=30:
   saved_at=0
   h.save()
 if h.s.time>=1439:
  h.data.speed=0
  h.toast("It's late. Tap Sleep at bottom right.")
  h.save()


func finish(h,k):
 var d=h.data
 var r=d.actors[k]
 var j=r.queue.pop_front()
 var i=int(j[0])
 var op=j[1]
 last_action[k]=op
 var to=j[2]
 var a=A.info(op)
 var msg=reason(h,k,j)
 var careful=r.get("watched",false)
 reset(h,k)
 if msg!="":
  h.toast(msg)
  h.save()
  return
 if op=="0":
  h.save()
  return
 var change=a[4].duplicate()
 var quality=int(d.quality.get(str(i),0))
 var cost=int(a[3])
 var skill=a[5]
 var emotion=8 if skill!="" else 1
 var result=a[1]
 var tag=wear(i)
 if to!="":
  var other=d.actors[to]
  var angry=int(other.trait)==9 or B.mood(h.s,other,to) in [3,5,10]
  var points=2
  if op=="tease" and angry:
   B.feel(h.s,other,3)
   emotion=4
   points=0
   result="Prank upset "+members[to].name
  else:
   if op=="feedbaby":B.benefit(h.sim,to,other,{"hunger":56},0)
   if op=="makeup":points=3 if B.mood(h.s,other,to)==3 else 1
   if op=="hug" and not k.begins_with("c") and not to.begins_with("c"):emotion=7
   B.feel(h.s,other,emotion)
   B.benefit(h.sim,to,other,{"social":17,"fun":12},0)
   result+=" with "+members[to].name
  if points:
   B.gain(h,k,members[k],points)
   B.gain(h,to,members[to],points)
   for who in [k,to]:
    if who.begins_with("p"):V.remember(h.sim,members[who].id,result)
 elif op=="repair":
  plan.wear[tag]=0
  emotion=6
 elif op=="supply":
  h.sim.pay(12)
  h.s.meals+=3
 elif op=="tidy":plan.clean=h.s.day
 elif op in A.FARM:
  if op=="sow":
   d.plant=h.s.day
   result="Planted "+CROPS[d.crop]+". Don't forget to water!"
  elif op=="water":
   d.water=h.s.day
   result="Watered. Harvest on day %d"%(d.water+d.crop+1)
  else:
   if op=="sell":
    h.s.cash+=VALUE[d.crop]
    h.s.pay+=VALUE[d.crop]
    result=CROPS[d.crop]+"  ·  Earned $%d"%VALUE[d.crop]
   else:
    h.s.meals+=DELIVERY[d.crop]
    result="Food +%d"%DELIVERY[d.crop]
   d.plant=0
   d.water=0
   emotion=6
 elif op=="18":
  if plan.water>plan.harvest and h.s.day>plan.water:
   plan.harvest=plan.water
   h.s.meals+=1
   result="Fruit picked. Food +1"
  else:plan.water=h.s.day
 elif op in A.PET:
  d[op]=h.s.day
  var dog=B.dog(h.s) if B.pet(h.s,d)==2 else {}
  if dog.is_empty():d.bond=mini(100,int(d.bond)+4)
  else:
   if op=="feed":dog.feed=h.s.day
   dog.bond=mini(100,int(dog.bond)+4)
  result+="  ·  Bond %d"%dog.get("bond",d.bond)
  var bonus=Pets.together(h.s,B.pet(h.s,d),op)
  if bonus!="":result+="  ·  "+bonus
 elif op in A.CREATIVE:
  d.works=mini(999999,int(d.works)+1)
  result="Work no. %d done  ·  "%d.works+result
  emotion=6
 if op in ["3","6","31","bake","party"]:
  h.s.meals-=2 if op=="party" else 1
  if op in ["bake","31"] and not careful and D.level(h.s,"cooking")==0 and (h.s.day+int(plan.wear[tag]))%4==0:
   change={"fun":-4}
   emotion=2
   result="Burnt! Try less heat next time."
   if h.sim.Lights.Town.smoke(h.sim):
    smoke_at=i
    smoke_until=h.time+18.
    result="Kitchen fire! Everyone is safe. Check Life Stories."
   plan.clean=maxi(1,int(h.s.day)-3)
 if op in ["3","31","party","bake"]:
  if careful:change.fun=change.get("fun",0)+4
  served[k]={"op":op,"target":i%54,"until":h.time+4.,"burnt":emotion==2,"result":result if emotion==2 else ("Served!   ·   "+a[1]+("   ·   Heat just right   +4 fun" if careful else ""))}
 if op in ["party","tale","cards"]:
  var count=0
  for who in members:
   if who!=k and (op!="tale" or who.begins_with("c")):
    B.benefit(h.sim,who,d.actors[who],{"social":14,"fun":14,"hunger":42 if op=="party" else 0},0)
    B.feel(h.s,d.actors[who],1)
    B.gain(h,who,members[who],2)
    count+=1
  if count:result+="  ·  Group of %d"%(count+1)
 if tag and op!="repair" and to=="":plan.wear[tag]=mini(4,int(plan.wear[tag])+1)
 if cost<0:cost-=quality*4+(10 if r.trait==7 else 0)
 if r.trait==9 and to=="":change.social=change.get("social",0)+4
 if r.trait==8 and change.has("fun"):change.fun+=7
 if quality>0:change.fun=change.get("fun",0)+4*quality
 if h.s.day-plan.clean>=3:change.fun=change.get("fun",0)-5
 B.benefit(h.sim,k,r,change,cost,skill)
 var growth=h.sim.Lights.Roots.home(h.sim,k,op)
 h.sim.Lights.Routines.finished(h,k,op)
 h.sim.Lights.Vitality.home(h.sim,k,op,change)
 if op=="26":h.sim.Lights.Bonds.chore(h.sim,k,0)
 if op=="tidy":h.sim.Lights.Bonds.chore(h.sim,k,1)
 if op in ["party","3","31","bake"] and emotion!=2:h.sim.Lights.Bonds.chore(h.sim,k,2)
 if op in A.CATEGORIES[int(r.goal)]:
  var idx=int(r.goal)
  r.counts[idx]=mini(5,int(r.counts[idx])+1)
  if r.counts[idx]==5 and not (int(r.badges)&(1<<idx)):
   r.badges=int(r.badges)|(1<<idx)
   emotion=9
   h.s.cash+=30
   result="Wish granted! "+A.GOALS[idx]+"  +$30"
   h.sim.event(members[k].name+" "+result)
 B.feel(h.s,r,emotion)
 if growth!="":result+="  ·  "+growth
 B.note(h,members[k].name+"  ·  "+result)
 h.sim.Lights.Tensions.finished(h,k,op,to)
 h.save()

func people(h,level):
 var list=[]
 var pair=Together.current(h.data)
 var together=Together.ready(self,pair)
 for k in members:
  var r=h.data.actors[k]
  if int(r.cell)/54!=level:continue
  var v=visual[k]
  var paired=together and (pair.by==k or pair.to==k)
  list.append({"key":k,"id":members[k].id,"age":members[k].age,"x":v.at.x,"y":v.at.y,
   "pose":v.pose,"target":v.target,"active":h.data.selected==k,
   "paired":paired,"listener":paired and Together.speaker(pair)!=k})
  if served.has(k) and v.pose=="idle":
   list.back().dish=served[k].op
   list.back().target=served[k].target
   list.back().fraction=1.
   list.back().burnt=served[k].burnt
  elif v.pose=="work" and not r.queue.is_empty() and r.queue[0][1] in ["3","31","party","bake"]:
   var op=r.queue[0][1]
   list.back().dish=op
   list.back().fraction=clampf((r.progress+minutes)/A.cost(op,int(r.trait)),0.,1.)
 var guest=B.N.villa_visitor(h.s)
 if level==0 and guest>0 and not members.has("p"+str(guest)):
  var spot=P.ENTRY
  for i in [31,30,23,38,41,50]:
   if plan.cells[i][1]==0 and not P.route(plan.cells,0,P.ENTRY,i).is_empty():
    spot=i
    break
  list.append({"key":"guest","id":guest,"age":28,"x":spot%9,"y":spot/9,"pose":"talk","target":P.ENTRY,"active":false})
 return list

func decor(h):
 return {"body":h.sim.Lights.Vitality.body(h.s),"theme":int(h.data.theme),"turns":h.data.turns,"locks":h.data.locks,
  "young":Pets.describe(h.s),"pet":B.pet(h.s,h.data),"plants":B.plants(h.s,h.data),"style":h.s.extensions.get("wardrobe",{}).get("style",[0,0,0,0])}

# Moves and structural changes are transactional. Reject a layout that would
# trap an occupant or leave an inaccessible piece of furniture on this floor.
func edit(h,level,proposed):
 for i in 54:
  var n=level*54+i
  if proposed[n][1]!=0 and (i==P.ENTRY or P.route(proposed,level,P.ENTRY,i).is_empty()):
   h.toast("Leave room for entry and furniture")
   return false
 for r in h.data.actors.values():
  var idx=int(r.cell)
  if proposed[idx][1]!=0 or (idx/54==level and P.route(proposed,level,P.ENTRY,idx%54).is_empty()):
   h.toast("Someone's here. Move them first.")
   return false
 Together.release(self,h)
 plan.cells=proposed
 for k in members:
  var r=h.data.actors[k]
  reset(h,k)
  for n in range(r.queue.size()-1,-1,-1):
   var job=r.queue[n]
   if job[2]=="" and int(proposed[int(job[0])][1]) not in A.info(job[1])[0]:r.queue.remove_at(n)
 return true

func adoption(h,cat):
 if not Pets.adopt(h.sim,1 if cat else 2):return
 h.sim.event("Froth is home!" if cat else "Chestnut is home!")
 B.note(h,("Froth" if cat else "Chestnut")+" moved in and wants to play!")
 h.save()

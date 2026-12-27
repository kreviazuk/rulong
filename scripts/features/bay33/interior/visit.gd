extends RefCounted

# Walking is a tour of the current draft. Only an explicit Use on a confirmed
# plan runs the household resolver. It operates on a diskless life, so none
# of the nested Home Life saves can publish part of an action.
const Draft=preload("res://scripts/features/bay33/interior/rules/draft.gd")
const World=preload("res://scripts/features/lights/hearth_sim.gd")
const Desk=preload("res://scripts/features/lights/desk.gd")
const Life=preload("res://scripts/life.gd")
const H=World.B
const P=World.P
const A=World.A
var party={}
var route=[]
var goal=-1
var requested=false
var action_time=0.
var duration=0.
var world=World.new()
var desk=Desk.new()

func setup(m):
 party.clear()
 route.clear()
 requested=false
 action_time=0.
 goal=-1
 m.arrived=-1
 world.plan=m.draft.plan
 world.members=m.members
 desk.data=m.draft.home.duplicate(true)
 var n=0
 for key in m.members:
  var info=m.members[key]
  var pos=[49,40,41,48,50][n]
  n+=1
  var person=desk.data.actors.get_or_add(key,H.new_actor(key,desk.data.day,(n*3+int(info.id))%10,pos))
  var at=int(person.cell)
  if world.plan.cells[at][1]!=0:at=P.ENTRY
  person.cell=at
  party[key]={"key":key,"info":info,"cell":at,"pos":World.point(at),"yaw":0.,
   "moving":false,"pose":"idle","target":-1}
 show_floor(m)

func show_floor(m):
 m.people.clear()
 for p in party.values():
  if p.cell/P.SIZE==m.level:m.people.append(p)

func stop(m):
 if party.has(m.actor):
  var p=party[m.actor]
  p.pos=World.point(p.cell)
  p.moving=false
  p.pose="idle"
  p.target=-1
 route.clear()
 action_time=0.
 goal=-1
 requested=false
 m.arrived=-1

func busy():
 return requested or action_time>0. or not route.is_empty()

func approach(m,at):
 if action_time>0. or requested:return "busy"
 var steps=world.path(desk,m.actor,at)
 if steps.is_empty():return "path"
 stop(m)
 route=steps
 goal=at
 if route[0]==party[m.actor].cell:route.pop_front()
 if route.is_empty():_arrive(m)
 return ""

func _arrive(m):
 var p=party[m.actor]
 p.moving=false
 p.pose="idle"
 p.target=goal%P.SIZE
 var delta=p.pos-World.point(goal)
 if delta.length_squared()>.01:p.yaw=atan2(delta.x,delta.y)
 m.arrived=goal

func request(m):
 if not m.draft.owned:return "preview"
 if m.draft.dirty:return "draft"
 if requested or action_time>0.:return "busy"
 if goal<0 or m.selected<0 or m.level*P.SIZE+m.selected!=goal or Draft.price(m.item)<=0:return "empty"
 requested=true
 m.receipt=""
 return ""

func advance(h,m,dt):
 if action_time>0.:
  action_time=maxf(0.,action_time-dt)
  if action_time==0.:
   party[m.actor].pose="idle"
   m.show_message("done")
  return
 if not route.is_empty():
  var p=party[m.actor]
  var next=route[0]
  var dest=World.point(next)
  var delta=p.pos-dest
  if delta.length_squared()>.001:p.yaw=atan2(delta.x,delta.y)
  p.moving=true
  p.pose="walk"
  p.target=next%P.SIZE
  p.pos=p.pos.move_toward(dest,dt*2.85)
  if p.pos==dest:
   p.cell=route.pop_front()
   desk.data.actors[m.actor].cell=p.cell
   show_floor(m)
   if route.is_empty():_arrive(m)
 if not requested or m.arrived!=goal:return
 requested=false
 var op=str(m.item)
 var error=_use(h,m,op)
 if error!="":
  m.warn(error)
  return
 duration=clampf(A.info(op)[2]*.10,2.3,4.2)
 action_time=duration
 party[m.actor].pose=A.info(op)[6]
 m.receipt=op
 m.draft.begin(h)
 world.plan=m.draft.plan

func _use(h,m,op):
 if not is_same(h.s,h.sim.s) or not h.sim.is_solo() or h.sim.source=="blocked" or h.sim.choosing or not h.has_method("save_interior"):return "save"
 if not m.draft.current(h) or not m.draft.owned or int(m.draft.plan.cells[goal][1])!=int(op):return "stale"
 var copy=Desk.new()
 copy.sim=Life.new(false)
 copy.sim.s.merge(h.s.duplicate(true),true)
 copy.s=copy.sim.s
 copy.data=copy.s.extensions.lights.get_or_add("hearth",{})
 if copy.data.is_empty():copy.data.merge(H.initial(copy.s))
 if copy.data.day!=copy.s.day:H.overnight(copy.sim)
 var w=World.new()
 w.plan=copy.s.extensions.lights.build
 w.members=H.roster(copy.sim)
 var who=m.actor
 if not w.members.has(who):return "stale"
 # The builder can enter before Home Life has retired obsolete bed keys.
 # Do not look up a missing resident or strip the old assignment here.
 if int(op) in [1,29] and copy.data.locks.get(str(goal),who)!=who:return "locked"
 var person=copy.data.actors.get_or_add(who,desk.data.actors[who].duplicate(true))
 if not person.queue.is_empty() or H.Together.busy(copy.data,who):return "busy"
 for other in copy.data.actors.values():
  for job in other.queue:
   if job[2]==who or int(job[0])==goal:return "busy"
 if w.path(copy,who,goal).is_empty():return "path"
 var job=[goal,op,""]
 var error=w.reason(copy,who,job)
 if error!="":return error
 var minutes=A.cost(op,int(person.trait))
 if copy.s.time+minutes>1439:return "late"
 person.cell=party[who].cell
 # Recheck at the actual approach cell, including the final door and bed lock.
 if w.path(copy,who,goal).size()!=1:return "path"
 _elapse(copy,w,minutes)
 error=w.reason(copy,who,job)
 if error!="":return error
 w.visual[who]={"route":[]}
 person.queue.append(job)
 w.finish(copy,who)
 return _publish(h,copy.s)

# Use Home Life's single household clock without running offscreen autonomy.
func _elapse(copy,w,minutes):
 var start=int(copy.s.time)
 copy.sim.advance(minutes,0,false)
 var decay=World.D.Pace.decay(copy.s)
 if not decay:return
 var end=int(copy.s.time)
 copy.s.energy=maxi(0,copy.s.energy-(end/60-start/60)*(2/decay))
 for key in w.members:
  if key=="me" or not copy.data.actors.has(key):continue
  var needs=copy.data.actors[key].needs
  for i in 6:
   var span=decay*[9,30,19,12,26,22][i]
   needs[i]=maxi(0,int(needs[i])-(end/span-start/span))

func _publish(h,candidate):
 if h.sim.local and not h.sim.valid(candidate):return "invalid"
 var original=h.s
 var dirty=h.sim.dirty
 h.s=candidate
 h.sim.s=candidate
 h.sim.dirty=true
 var ok=h.call("save_interior")
 h.s=original
 h.sim.s=original
 if not ok is bool or not ok:
  h.sim.dirty=dirty
  return "save"
 Draft.sync(original,candidate)
 return ""

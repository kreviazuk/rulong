extends RefCounted

const Yard=preload("res://scripts/features/bay32/villa/rules/yard.gd")
const Desk=preload("res://scripts/features/lights/desk.gd")
const World=preload("res://scripts/features/lights/hearth_sim.gd")
const Life=preload("res://scripts/life.gd")
const B=World.B
const A=World.A
const REQUESTS=[
 ["Plant a flower bed by the sea.",17],
 ["Grow a fruit tree on the terrace.",18],
 ["Add a lounger for sunbathing.",21],
 ["Put in a fountain for the garden.",24],
 ["Light the path with a floor lamp.",8]]
const STATIONS={"sow":"garden","water":"garden","pick":"garden","sell":"garden",
 "18":"tree","20":"pool","23":"car"}
const BUSY="Finish the current household task first."
const LOCKED="No accessible fixture in this home."
const SAVE_FAILED="Save failed. Nothing changed."
var receipt=""

# Run the old household resolver on a diskless life. Its nested saves cannot
# write a partial action to the live slot. Keep references held by both indoor
# editors and by Life's other modules, even after a successful save.
static func _sync(target,source):
 var keys
 if source is Dictionary:
  for key in target.keys():
   if not source.has(key):target.erase(key)
  keys=source.keys()
 else:
  target.resize(source.size())
  keys=range(source.size())
 for key in keys:
  var old=target.get(key) if target is Dictionary else target[key]
  var next=source[key]
  if old==next:continue
  if (old is Array and next is Array) or (old is Dictionary and next is Dictionary):_sync(old,next)
  else:target[key]=next

static func _publish(h,candidate):
 var live=h.s
 var dirty=h.sim.dirty
 h.s=candidate
 h.sim.s=candidate
 var saved=Yard.persist(h)
 h.s=live
 h.sim.s=live
 if not saved:
  h.sim.dirty=dirty
  return false
 _sync(live,candidate)
 return true

# Indoors a walking actor pays the same number of work minutes via step().
# Here the player has already walked to the fixture. Keep other queues paused
# and prevent Town from dispatching a second, off-screen household routine.
static func _advance(desk,world,minutes):
 var before=int(desk.s.time)
 desk.sim.advance(minutes,0,false)
 var decay=World.D.Pace.decay(desk.s)
 if not decay:return
 var now=int(desk.s.time)
 if before/60!=now/60:desk.s.energy=maxi(0,desk.s.energy-2/decay)
 for key in world.members:
  if key=="me" or not desk.data.actors.has(key):continue
  var needs=desk.data.actors[key].needs
  for i in needs.size():
   var interval=decay*[9,30,19,12,26,22][i]
   needs[i]=maxi(0,int(needs[i])-(now/interval-before/interval))

func perform(h,actor:String,op:String,crop:int=0)->String:
 receipt=""
 if not STATIONS.has(op) or (op=="sow" and crop not in range(World.CROPS.size())):return "Choose a garden task."
 if not is_same(h.s,h.sim.s) or not h.sim.is_solo():return SAVE_FAILED
 var yard=Yard.read(h.s,actor)
 if not yard.owned:return "This is a preview. Buy a lot to begin."
 var index=int(yard[STATIONS[op]])
 if index<0 or (op=="23" and yard.garage<0):return LOCKED
 var desk=Desk.new()
 desk.sim=Life.new(false)
 desk.sim.s.merge(h.s.duplicate(true),true)
 desk.s=desk.sim.s
 desk.data=desk.s.extensions.lights.get_or_add("hearth",{})
 if desk.data.is_empty():desk.data.merge(B.initial(desk.s))
 if desk.data.day!=desk.s.day:B.overnight(desk.sim)
 var world=World.new()
 world.plan=desk.s.extensions.lights.build
 world.members=B.roster(desk.sim)
 if not world.members.has(actor):return "This person is away."
 # Match Home Life's starting traits. Do not run its automatic walk logic:
 # it could cancel pending jobs, reopen locks or divert a partner here.
 var order=world.members.keys().find(actor)+1
 var personality=(order*3+int(world.members[actor].id))%10
 var person=desk.data.actors.get_or_add(actor,B.new_actor(actor,desk.s.day,personality,B.P.ENTRY))
 if not person.queue.is_empty() or B.Together.busy(desk.data,actor):return BUSY
 for member in desk.data.actors.values():
  for job in member.queue:
   if job[2]==actor:return BUSY
   if job[2]=="" and (job[0]==index or (op in A.FARM and job[1] in A.FARM)):
    return "Another family member has reserved this task."
 var job=[index,op,""]
 var reason=world.reason(desk,actor,job)
 if reason!="":return reason
 if world.path(desk,actor,index).is_empty():return LOCKED
 var minutes=A.cost(op,int(person.trait))
 if desk.s.time+minutes>1439:return "Too late today. Try again tomorrow."
 if op=="sow":desk.data.crop=crop
 var fruit=world.plan.water>world.plan.harvest and desk.s.day>world.plan.water
 _advance(desk,world,minutes)
 # The forecast or passive energy loss can invalidate the job mid-action.
 reason=world.reason(desk,actor,job)
 if reason!="":return reason
 world.visual[actor]={"route":[]}
 person.queue.append(job)
 world.finish(desk,actor)
 if not desk.sim.valid(desk.s) or not _publish(h,desk.s):return SAVE_FAILED
 match op:
  "sow":receipt="Seeds planted. Water them next."
  "water":receipt="Watered. Harvest on day %d"%(desk.data.water+desk.data.crop+1)
  "pick":receipt="Food +%d"%World.DELIVERY[desk.data.crop]
  "sell":receipt="Harvest sold for $%d"%World.VALUE[desk.data.crop]
  "18":receipt="Fruit picked. Food +1" if fruit else "Tree watered. Pick fruit tomorrow."
  "20":receipt="Swim complete. Fresh and clean!"
  "23":receipt="Car serviced. Ready to go!"
 return ""

extends RefCounted

# Hearth.step, queue and Visits.interact all save internally. Group these
# synchronous operations into one Life write, including any *other* family
# jobs finishing in the same minute. Do not replace Desk / Life references.
const FIELDS=["visual","wait","minutes","busy","motive","last_action","served",
 "saved_at","smoke_at","smoke_until"]

static func run(h,work:Callable)->String:
 var sim=h.sim
 var world=h.game.world
 if sim.source=="blocked" or sim.choosing or not sim.is_solo() or not is_same(sim.s,h.s):return "save"
 var lights=h.s.extensions.get("lights",{})
 if not is_same(lights.get("build"),world.plan) or not is_same(lights.get("hearth"),h.data):return "home"
 if not sim.valid(h.s):return "save"
 var before=h.s.duplicate(true)
 # A cook may be resuming a different family member's previous session
 # later. Its token is the identity of its queue entry, even for two
 # identical meals in a row. Keep the references as well as their values.
 var entries={}
 for key in h.data.actors:entries[key]=h.data.actors[key].queue.duplicate()
 var runtime={}
 for field in FIELDS:runtime[field]=world.get(field)
 runtime=runtime.duplicate(true)
 var toast=[h.message,h.until]
 var dirty=sim.dirty
 var disk=sim.local
 sim.local=false
 var error=work.call()
 sim.local=disk
 if error=="":
  if sim.valid(h.s):
   sim.dirty=true
   var result=h.call("save")
   if not (result is bool and not result) and sim.saved and (not disk or not sim.dirty):return ""
  error="save"
 _restore(h.s,before)
 for key in entries:
  var actor=h.data.actors[key]
  for i in entries[key].size():entries[key][i].assign(actor.queue[i])
  actor.queue=entries[key]
 for field in FIELDS:world.set(field,runtime[field])
 h.message=toast[0]
 h.until=toast[1]
 sim.dirty=dirty
 return error

static func _restore(record,original):
 for key in record.keys():
  if not original.has(key):record.erase(key)
 for key in original:
  var old=original[key]
  var value=record.get(key)
  if old is Dictionary and value is Dictionary:
   _restore(value,old)
  else:
   record[key]=old

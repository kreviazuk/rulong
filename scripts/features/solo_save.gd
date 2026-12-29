extends RefCounted

# Activity payouts advance the town clock and can affect needs, the garden,
# schedules and the diary. Restore those values in place if the write fails
# so the live desk, room and vocabulary book keep their original references.
static func _restore(dst:Dictionary,before:Dictionary):
 for key in dst.keys():
  if not before.has(key):dst.erase(key)
 for key in before:
  if dst.get(key) is Dictionary and before[key] is Dictionary:
   _restore(dst[key],before[key])
  elif dst.get(key) is Array and before[key] is Array:
   dst[key].assign(before[key])
  else:dst[key]=before[key]

static func commit(sim,change:Callable)->bool:
 if not sim.is_solo() or sim.source=="blocked" or sim.choosing:return false
 var before=sim.s.duplicate(true) if sim.local else {}
 var dirty=sim.dirty
 change.call()
 sim.dirty=true
 sim.save()
 if not sim.local or (sim.saved and not sim.dirty):return true
 _restore(sim.s,before)
 sim.dirty=dirty
 return false

extends RefCounted

# The original filename always belongs to the first story, including all
# pre-0.21 families. Only the selector changes when moving between saves.
const Life=preload("res://scripts/life.gd")
var primary
var other
var selector

func _init(base):
 primary=base
 other=base.trim_suffix(".json")+"-second.json"
 selector=base+".active"

func current():
 var second=FileAccess.file_exists(selector) and FileAccess.get_file_as_string(selector)=="2"
 if second and (FileAccess.file_exists(other) or FileAccess.file_exists(other+".bak") or FileAccess.file_exists(other+".writing")):
  return other
 return primary

func alternate(sim):
 return other if sim.path==primary else primary

func switch_to(sim):
 if sim.choosing or sim.source=="blocked" or not sim.local:return false
 if sim.dirty:sim.save()
 if not sim.saved or sim.source=="new":return false
 var target=alternate(sim)
 var dest=Life.new(true,target,true)
 if dest.source=="blocked":return false
 if dest.choosing:
  if not dest.choose_start("family" if sim.is_solo() else "solo") or not dest.saved:return false
 if dest.is_solo()==sim.is_solo():return false
 var file=FileAccess.open(selector+".writing",FileAccess.WRITE)
 if not file:return false
 file.store_string("2" if target==other else "1")
 file.flush()
 var ok=file.get_error()==OK
 file.close()
 return ok and DirAccess.open("user://").rename(selector+".writing",selector)==OK and current()==target

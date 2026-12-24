extends SceneTree
# Read a pre-learning backup only. Never pass this path to Life as its writable slot.
const Life=preload("res://scripts/life.gd")
const Learn=preload("res://scripts/features/learning_book.gd")
const Estate=preload("res://scripts/features/estate_book.gd")
var slot="user://qa-learning-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
func write_copy(data):
 var file=FileAccess.open(slot,FileAccess.WRITE)
 if file==null:return false
 file.store_string(data)
 file.close()
 return true

func upgrade(path):
 var original=FileAccess.get_file_as_string(path)
 var raw=JSON.parse_string(original)
 if not raw is Dictionary or raw.get("version")!=1 or not raw.get("state") is Dictionary:return false
 var old=raw.state
 if old.get("extensions",{}).has("learning") or not write_copy(original):return false
 var sim=Life.new(true,slot)
 if sim.fallback or not sim.valid(sim.s):return false
 var loaded=JSON.parse_string(JSON.stringify(sim.s))
 for k in old:
  if not loaded.has(k) or old[k]!=loaded[k]:return false
 var base=Learn.count_all(sim.s)
 for i in 5000:
  var id=str(i)
  var row=Learn.row(sim.s,id)
  if not Learn.lock_in(sim,id,row[0],row[1]):return false
  var total=Learn.count_all(sim.s)
  if total!=i+1+base:return false
  if total in Estate.GOALS:
   if not Estate.unlock(sim,total):return false
   sim=Life.new(true,slot)
   if sim.fallback or Learn.count_all(sim.s)!=total or Estate.read(sim.s).get("deed")!=total:return false
 sim.save()
 var final=Life.new(true,slot)
 if final.fallback or not final.valid(final.s) or Learn.count_all(final.s)!=base+5000:return false
 if not Estate.owned(final.s,6) or Learn.lock_in(final,"0","",""):return false
 for key in ["book","bank","cash","home","talk","bad","count","rent","day","meals"]:
  if final.s[key]!=old[key]:return false
 # Keep a full second copy, then emulate an interrupted write.
 final.save()
 if not write_copy('{"version":1,"state":{}}'):return false
 var restored=Life.new(true,slot)
 return restored.fallback and Learn.count_all(restored.s)==base+5000 and Estate.owned(restored.s,6) and FileAccess.get_file_as_string(path)==original

func _init():
 var args=OS.get_cmdline_user_args()
 if args.size()!=2 or args[0]!="--smoke" or not FileAccess.file_exists(args[1]):
  quit(2)
  return
 var files=[slot,slot+".bak",slot+".writing"]
 for name in files:
  if FileAccess.file_exists(name):
   quit(2)
   return
 var ok=upgrade(args[1])
 for name in files:
  if FileAccess.file_exists(name):DirAccess.remove_absolute(ProjectSettings.globalize_path(name))
 print("Upgrade to 0.16 with 5000 expressions, seven reloads and backup recovery: ",ok)
 quit(0 if ok else 1)

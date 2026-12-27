extends SceneTree

# Run once per process against 0.32.0 (seed) and the integration (upgrade,
# cold). Use --smoke --coast seed|upgrade|cold UNIQUE_ID in a fresh HOME.
# With no phase, exercise the same round trip in a single smoke test.
const Life=preload("res://scripts/life.gd")
const Slots=preload("res://scripts/features/life_slots.gd")
const Park=preload("res://scripts/features/word_park_book.gd")
const Legacy=preload("res://scripts/features/daily_legacy.gd")
const Daily=preload("res://scripts/features/daily_book.gd")
const BASE="res://scripts/features/bay33/"
var slots
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label)
 return ok

func write(path,value):
 var file=FileAccess.open(path,FileAccess.WRITE)
 if not check(file!=null,"write scratch copy"):return false
 file.store_string(value)
 file.close()
 return check(FileAccess.get_file_as_string(path)==value,"scratch copy matches")

func pair(path):
 return [FileAccess.get_file_as_string(path),FileAccess.get_file_as_string(path+".bak")]

func family():
 return pair(slots.primary)+[FileAccess.get_file_as_string(slots.selector)]

func _seed():
 for path in [slots.primary,slots.other]:
  for suffix in ["",".bak",".writing",".active",".fixture"]:
   if not check(not FileAccess.file_exists(path+suffix),"only fresh paths"):return
 for kind in ["family","solo"]:
  var sim=Life.new(true,slots.primary if kind=="family" else slots.other,true)
  if not check(sim.choose_start(kind) and sim.saved,"create "+kind):return
  sim.hire()
  sim.mastered(0,1)
  sim.s.bank=3318 if kind=="solo" else 3319
  sim.s.bike=true
  if kind=="solo":
   var park=Park.new()
   if not check(park.load_catalog(),"word park catalog"):return
   park.sync(sim)
   park.submit(sim,park.levels[0].words[0],true)
   park.submit(sim,park.levels[0].words[1],false)
   var img=Image.create(420,210,false,Image.FORMAT_RGB8)
   img.fill(Color("badcca"))
   var photo=[int(sim.s.day),480,22,"Alex","Harbor",Marshalls.raw_to_base64(img.save_jpg_to_buffer(.8))]
   var town=sim.extension_state("lights")
   town.phone={"chat":{},"post":0,"topic":0,"order":[],"album":[photo]}
   town.bay32_yacht={"owned":true,"trips":7,"rescues":3,"finds":2}
   town.lanes={"plays":[1,2,0],"best":[30,0,0],"outing":1}
  if not check(sim.valid(sim.s),"valid old "+kind):return
  sim.save()
  check(sim.saved and sim.source=="primary","previous format on disk")
 if not write(slots.selector,"1"):return
 write(slots.primary+".fixture",JSON.stringify({"family":family(),"solo":pair(slots.other)}))

func _upgrade(snapshot):
 var sim=slots.open_life()
 if not check(sim.source=="primary" and sim.is_solo() and sim.path==slots.other,"original second solo slot"):return
 var old=JSON.parse_string(snapshot.solo[0]).state
 check(old==JSON.parse_string(JSON.stringify(sim.s)),"all old fields unchanged")
 check(pair(slots.other)==snapshot.solo and family()==snapshot.family,"preview writes nothing")
 var town=sim.s.extensions.lights
 var memories=load(BASE+"dialogue/rules/memory.gd").new()
 var journal=load(BASE+"journal/rules/book.gd")
 var visitor=load(BASE+"visitors/rules/book.gd")
 var park=Park.new()
 if not check(park.load_catalog(),"load catalog after upgrade"):return
 park.sync(sim)
 check(park.studied==1 and park.missed_count==1,"word park known and missed IDs")
 for key in [memories.KEY,journal.KEY,visitor.KEY]:
  check(not town.has(key),"lazy key "+key)
  var bad=sim.s.duplicate(true)
  bad.extensions.lights[key]={"junk":1}
  check(not sim.valid(bad),"reject malformed "+key)
 town[visitor.KEY]={"day":1,"story":"help","id":1,"choice":"accept","seen":false}
 check(memories.sync(sim.s,0) and memories.events(sim.s,0).size()==1,"accepted visitor appears in chat")
 if not check(memories.events(sim.s,1).is_empty(),"other neighbor knows nothing"):return
 var id=memories.events(sim.s,0)[0].id
 check(memories.forget(sim.s,0,id) and memories.events(sim.s,0).is_empty(),"forget visitor memory")
 var notes=journal.write({},town.phone.album,0,"My first morning here.")
 town[journal.KEY]=notes
 check(not notes.is_empty() and sim.valid(sim.s),"annotate 0.32 photo")
 sim.save()
 check(sim.saved and pair(slots.other)[1]==snapshot.solo[0],"old primary kept as backup")
 check(family()==snapshot.family,"family files intact after upgrade")

func _cold(snapshot):
 var sim=slots.open_life()
 if not check(sim.source=="primary" and sim.is_solo() and sim.path==slots.other,"cold load"):return
 var current=JSON.parse_string(JSON.stringify(sim.s))
 var town=current.extensions.lights
 for key in ["bay33_visitors","bay33_dialogue","bay33_journal"]:
  check(town.has(key),"cold valid key "+key)
  town.erase(key)
 check(current==JSON.parse_string(snapshot.solo[0]).state,"only the three keys changed")
 var memories=load(BASE+"dialogue/rules/memory.gd").new()
 check(memories.events(sim.s,0).is_empty(),"forget survives restart")
 var old=pair(slots.other)
 if not write(slots.other,"{"):return
 var fallback=slots.open_life()
 if not check(fallback.fallback and fallback.valid(fallback.s) and fallback.path==slots.other,"0.32 backup restores"):return
 check(JSON.parse_string(JSON.stringify(fallback.s))==JSON.parse_string(snapshot.solo[0]).state,"restore all original fields")
 check(FileAccess.get_file_as_string(slots.other)=="{","no destructive auto-repair")
 if not write(slots.other,old[0]):return
 sim=slots.open_life()
 Daily.state(sim)
 sim.s.day=97
 if not check(Legacy.inherit_home(sim) and sim.saved,"next generation inherits"):return
 var heir=slots.open_life()
 var next=heir.s.extensions.lights
 check(not next.has("bay33_visitors") and not next.has("bay33_dialogue"),"no inherited relationships")
 check(next.get("bay33_journal")==JSON.parse_string(old[0]).state.extensions.lights.bay33_journal,"heir keeps photo captions")
 check(next.phone.album==town.phone.album and next.bay32_yacht==town.bay32_yacht,"heir keeps photos and yacht")
 check(family()==snapshot.family,"original family slot, backup and preference unchanged")

func _init():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 var phase="all"
 var token="%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
 if args.size()>2:
  if args.size()!=4 or args[2] not in ["seed","upgrade","cold"] or not args[3].is_valid_identifier():
   quit(2)
   return
  phase=args[2]
  token=args[3]
 slots=Slots.new("user://qa-bay33-upgrade-"+token+".json")
 if phase=="seed":check(not ResourceLoader.exists(BASE+"social.gd"),"seed must use 0.32")
 if not failures and phase in ["seed","all"]:_seed()
 if not failures and phase!="seed":
  var snapshot=JSON.parse_string(FileAccess.get_file_as_string(slots.primary+".fixture"))
  if check(snapshot is Dictionary and snapshot.has_all(["family","solo"]),"scratch fixture"):
   if phase in ["upgrade","all"]:_upgrade(snapshot)
   if not failures and phase in ["cold","all"]:_cold(snapshot)
 print("Bay33 upgrade %s: %d checks, failures=%d"%[phase,checks,failures])
 quit(1 if failures else 0)

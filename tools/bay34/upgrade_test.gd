extends "res://tools/bay33/upgrade_test.gd"

# Use the same isolated HOME and token for three separate invocations.
# Run seed with the 0.33 executable/project, upgrade and cold with 0.34.
const STORE="res://scripts/features/bay34/save.gd"

func seed_previous():
 super._seed()
 if failures:return
 var fixture=slots.primary+".fixture"
 var snapshot=JSON.parse_string(FileAccess.get_file_as_string(fixture))
 super._upgrade(snapshot)
 check(write(fixture,JSON.stringify({"family":family(),"solo":pair(slots.other)})),"freeze 0.33 save")

func records(day):
 var store=load(STORE)
 var entry=store.Cases.EMPTY.duplicate()
 entry.active=true
 entry.bits=1
 return {
  store.Fossil.KEY:store.Fossil.initial(),
  store.Flowers.KEY:store.Flowers.empty_data(),
  store.Garden.KEY:store.Garden.fresh(day),
  store.Cases.KEY:{"0":entry},
  store.Receipt.KEY:{"id":"foodtruck:8716:17"}
 }

func apply_update(snapshot):
 var sim=slots.open_life()
 var old=JSON.parse_string(snapshot.solo[0]).state
 if not check(sim.source=="primary" and sim.is_solo() and sim.path==slots.other,"same slot"):return
 check(old==JSON.parse_string(JSON.stringify(sim.s)),"existing 0.33 values")
 check(pair(slots.other)==snapshot.solo and family()==snapshot.family,"read leaves slots intact")
 var town=sim.s.extensions.lights
 var updated=records(sim.s.day)
 for key in updated:
  check(not town.has(key),"optional key "+key)
  var bad=sim.s.duplicate(true)
  bad.extensions.lights[key]={"bad":1}
  check(not sim.valid(bad),"reject invalid "+key)
  town[key]=updated[key]
 if not check(sim.valid(sim.s),"combined record"):return
 sim.dirty=true
 sim.save()
 check(sim.saved and pair(slots.other)[1]==snapshot.solo[0],"0.33 backup")
 check(family()==snapshot.family,"family slot preserved")

func read_again(snapshot):
 var sim=slots.open_life()
 if not check(sim.source=="primary" and sim.path==slots.other,"cold load"):return
 var current=JSON.parse_string(JSON.stringify(sim.s))
 var updated=JSON.parse_string(JSON.stringify(records(sim.s.day)))
 var town=current.extensions.lights
 for key in updated:
  check(town.get(key)==updated[key],"persisted "+key)
  town.erase(key)
 check(current==JSON.parse_string(snapshot.solo[0]).state,"all previous fields unchanged")
 var park=Park.new()
 if not check(park.load_catalog(),"picture dictionary"):return
 park.sync(sim)
 check(park.studied==1 and park.missed_count==1,"preserve known words and mistakes")
 var old=pair(slots.other)
 if not write(slots.other,"{"):return
 var recovered=slots.open_life()
 check(recovered.fallback and recovered.path==slots.other,"original backup opens")
 check(JSON.parse_string(JSON.stringify(recovered.s))==current,"restore 0.33 values")
 check(FileAccess.get_file_as_string(slots.other)=="{","no destructive repair")
 if not write(slots.other,old[0]):return
 sim=slots.open_life()
 Daily.state(sim)
 sim.s.day=97
 if not check(Legacy.inherit_home(sim) and sim.saved,"generation rollover"):return
 var heir=slots.open_life().s.extensions.lights
 check(not heir.has("bay34_mystery"),"personal investigations reset")
 for key in updated:
  if key!="bay34_mystery":check(heir.get(key)==updated[key],"household keeps "+key)
 check(family()==snapshot.family,"family, backup and selector intact")

func _init():
 var args=OS.get_cmdline_user_args()
 if args.slice(0,2)!=PackedStringArray(["--smoke","--coast"]) or args.size() not in [2,4]:
  quit(2)
  return
 var phase="all"
 var token="test_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
 if args.size()==4:
  phase=args[2]
  token=args[3]
  if phase not in ["seed","upgrade","cold"] or not token.is_valid_identifier():
   quit(2)
   return
 slots=Slots.new("user://qa-bay34-"+token+".json")
 if phase=="seed":check(not ResourceLoader.exists(STORE),"0.33 project only")
 if not failures and phase in ["seed","all"]:seed_previous()
 if not failures and phase!="seed":
  var snapshot=JSON.parse_string(FileAccess.get_file_as_string(slots.primary+".fixture"))
  if check(snapshot is Dictionary and snapshot.has_all(["family","solo"]),"upgrade fixture"):
   if phase in ["upgrade","all"]:apply_update(snapshot)
   if not failures and phase in ["cold","all"]:read_again(snapshot)
 print("Bay34 upgrade %s: %d checks, failures=%d"%[phase,checks,failures])
 quit(1 if failures else 0)

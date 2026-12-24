extends SceneTree

# Run "seed" against a previous exported resource pack, then "read" with
# the current release. A per-run scratch name is mandatory, even with --smoke.
func snapshot(s):
 var ext=s.extensions
 return JSON.parse_string(JSON.stringify({
  "cash":s.cash,"rent":s.rent,"employed":s.employed,"friends":s.friends,
  "book":s.book,"learning":ext.get("learning"),"growth":ext.get("growth"),
  "errands_en":ext.get("errands_en"),"inventory":[s.coffee,s.bread,s.bike],
  "hearth":ext.get("hearth"),"streetlife":ext.get("streetlife")
 }))

func seed_fixture(Life,slot):
 for path in [slot,slot.trim_suffix(".json")+"-second.json"]:
  for suffix in ["",".bak",".writing",".active"]:
   if FileAccess.file_exists(path+suffix):return false
 var sim=Life.new(false)
 sim.hire()
 sim.shift(3,3)
 sim.rent()
 sim.mastered(0,1)
 sim.mastered(15,13,16)
 sim.s.extensions.growth={"birthdays":[{"day":1,"choice":0}]}
 sim.s.coffee=2
 sim.s.bread=3
 sim.s.bike=true
 if ResourceLoader.exists("res://scripts/features/coast_home_book.gd"):
  sim.extension_state("hearth").meal=sim.s.day
 if ResourceLoader.exists("res://scripts/features/coast_stories.gd"):
  sim.extension_state("streetlife")["ribbon-knot"]=sim.s.day
 if ResourceLoader.exists("res://scripts/features/trade_coach.gd"):
  load("res://scripts/features/trade_coach.gd").mark(sim,"market-dinner",false)
 if not sim.valid(sim.s) or sim.s.extensions.has("life_path"):return false
 sim.path=slot
 sim.local=true
 sim.save()
 sim.save()
 return sim.saved

func read_back(Life,slot):
 if not FileAccess.file_exists(slot):return false
 var before=JSON.parse_string(FileAccess.get_file_as_string(slot)).state
 var loaded=Life.new(true,slot,true)
 if loaded.source!="primary" or loaded.choosing or not loaded.with_ruby() or not loaded.has_child():return false
 if loaded.choose_start("solo") or loaded.s.extensions.has("life_path"):return false
 var expected=snapshot(before)
 var actual=snapshot(loaded.s)
 for key in expected:
  if actual[key]!=expected[key]:
   printerr("FAIL legacy field ",key)
   return false
 var archive=FileAccess.get_file_as_bytes(slot)
 var backup=FileAccess.get_file_as_bytes(slot+".bak")
 var slots=load("res://scripts/features/life_slots.gd").new(slot)
 var solo=slots.open_life()
 if not solo.is_solo() or solo.path!=slots.other or solo.s.cash!=500 or not solo.saved:return false
 solo.hire("cashier")
 solo.save()
 var again=slots.open_life()
 if not again.is_solo() or again.fallback or again.careers.current()!="cashier":return false
 if FileAccess.get_file_as_bytes(slot)!=archive or FileAccess.get_file_as_bytes(slot+".bak")!=backup:return false
 for path in [slot,slots.other]:
  for suffix in ["",".bak"]:
   if DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))!=OK:return false
 return true

func _init():
 var args=OS.get_cmdline_user_args()
 if args.size()!=3 or args[0]!="--smoke" or args[1] not in ["seed","read"] or not args[2].is_valid_int():
  quit(2)
  return
 var slot="user://qa-life-upgrade-"+args[2]+".json"
 var Life=load("res://scripts/life.gd")
 var result=seed_fixture(Life,slot) if args[1]=="seed" else read_back(Life,slot)
 print("Life upgrade fixture ",args[1],": ",result)
 quit(0 if result else 1)

extends SceneTree

const Life=preload("res://scripts/life.gd")
const Slots=preload("res://scripts/features/life_slots.gd")
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label)
 return ok

func write_scratch(path,text):
 var file=FileAccess.open(path,FileAccess.WRITE)
 file.store_string(text)
 file.close()

func check_legacy(slot):
 var sim=Life.new(false)
 sim.hire()
 sim.shift(3,3)
 sim.rent()
 sim.mastered(0,1)
 sim.s.extensions.growth={"birthdays":[{"day":1,"choice":0}]}
 sim.s.extensions.streetlife={"ribbon-knot":1}
 sim.s.extensions.hearth={"meal":1}
 sim.s.extensions.errands_en={"market-dinner":{"seen":true,"due":2,"weak":false}}
 sim.s.bread=3
 sim.s.bank=41
 sim.s.bike=true
 sim.path=slot
 sim.local=true
 sim.save()
 var record=JSON.parse_string(JSON.stringify(sim.s))
 var old=Life.new(true,slot,true)
 check(not old.choosing and old.source=="primary" and not old.s.extensions.has("life_path"),"legacy primary")
 check(not old.choose_start("solo") and old.with_ruby() and old.has_child() and not old.is_solo(),"legacy stays family")
 for name in ["cash","bank","rent","bread","bike","employed","orders","shift","friends","book","extensions","xp"]:
  check(record[name]==JSON.parse_string(JSON.stringify(old.s[name])),"legacy "+name)
 old.save()
 var good=FileAccess.get_file_as_string(slot+".bak")
 write_scratch(slot,"{")
 var recovered=Life.new(true,slot,true)
 check(recovered.fallback and recovered.with_ruby() and not recovered.choosing,"legacy backup")
 recovered.save()
 check(FileAccess.get_file_as_string(slot+".bak")==good and Life.new(true,slot,true).source=="primary","do not rotate corrupt primary into backup")
 var slots=Slots.new(slot)
 var archive=FileAccess.get_file_as_string(slot)
 var solo=slots.open_life()
 check(solo.path==slots.other and solo.saved and not FileAccess.file_exists(slots.selector),"new independent life")
 check(solo.is_solo() and solo.s.day==1 and solo.s.cash==500 and not solo.housed() and not solo.s.bike,"clean wallet")
 solo.s.cash=444
 solo.save()
 write_scratch(slots.selector,"1")
 var resumed=slots.open_life()
 check(resumed.path==slots.other and resumed.s.cash==444 and FileAccess.get_file_as_string(slots.selector)=="1","ignore active family")
 write_scratch(slots.other,"bad")
 var fallback=slots.open_life()
 check(fallback.is_solo() and fallback.fallback and fallback.s.cash==500,"solo backup before fresh life")
 DirAccess.open("user://").remove(slots.other+".bak")
 var blocked=slots.open_life()
 blocked.save()
 check(blocked.source=="blocked" and FileAccess.get_file_as_string(slots.other)=="bad","damaged life preserved")
 write_scratch(slots.other,archive)
 var full=slots.open_life()
 full.save()
 check(full.source=="blocked" and FileAccess.get_file_as_string(slots.other)==archive,"two occupied family slots")
 check(FileAccess.get_file_as_string(slot)==archive and FileAccess.get_file_as_string(slot+".bak")==good,"legacy files byte identical")

func check_order(slot):
 var slots=Slots.new(slot)
 write_scratch(slots.selector,"2")
 var first=slots.open_life()
 check(first.path==slot and first.is_solo() and first.saved and not FileAccess.file_exists(slots.other),"stale selector on first launch")
 first.s.cash=432
 first.save()
 var family=Life.new(true,slots.other,true)
 family.choose_start("family")
 var archived=FileAccess.get_file_as_string(slots.other)
 check(slots.open_life().s.cash==432 and FileAccess.get_file_as_string(slots.other)==archived,"primary life despite secondary family")
 write_scratch(slots.other,"bad")
 check(slots.open_life().s.cash==432,"damaged alternate does not hide good life")
 write_scratch(slots.other,FileAccess.get_file_as_string(slot+".bak"))
 check(slots.open_life().path==slots.other,"honor previous preference for two lives")
 write_scratch(slot,"bad")
 write_scratch(slot+".bak","bad")
 write_scratch(slots.selector,"1")
 check(slots.open_life().path==slots.other,"valid life despite corrupt primary pair")

func check_broken(slot):
 write_scratch(slot+".writing","unfinished")
 var slots=Slots.new(slot)
 var orphan=slots.open_life()
 orphan.save()
 check(orphan.source=="blocked" and not orphan.choosing and not FileAccess.file_exists(slot),"orphan temporary file")
 write_scratch(slot,"truncated")
 write_scratch(slot+".bak",'{"version":1,"state":{}}')
 var broken=slots.open_life()
 check(broken.source=="blocked" and not broken.choose_start("solo") and not broken.choosing,"both saves broken")
 broken.save()
 check(not FileAccess.file_exists(slots.other),"do not replace unreadable files with empty life")
 check(FileAccess.get_file_as_string(slot)=="truncated" and FileAccess.get_file_as_string(slot+".bak")=='{"version":1,"state":{}}' and FileAccess.get_file_as_string(slot+".writing")=="unfinished","no file overwritten")

func check_new(slot):
 var sim=Life.new(true,slot,true)
 sim.save()
 check(sim.choosing and not FileAccess.file_exists(slot) and not sim.choose_start("unknown"),"only empty slots allow initialization")
 check(sim.choose_start("solo") and not sim.choose_start("family") and sim.s.cash==500 and not sim.with_ruby(),"solo confirmed once")
 var p=sim.s.extensions.life_path
 check(p.partner=="single" and p.start=="solo" and not p.parent and p.companion=="none","independent state")
 var test=sim.s.duplicate(true)
 for bad in [null,[],{},true,"solo"]:
  test.extensions.life_path=bad
  check(not sim.valid(test),"malformed story")
 for key in p:
  test.extensions.life_path=p.duplicate()
  test.extensions.life_path[key]=123
  check(not sim.valid(test),"bad "+key)
 test.extensions.life_path=p.duplicate()
 test.extensions.life_path.companion="ruby"
 check(not sim.valid(test),"no stray companion")
 test.extensions.life_path.parent=true
 test.extensions.life_path.companion="none"
 check(sim.valid(test) and Life.LifePath.has_child(test) and not Life.LifePath.with_ruby(test),"parent walking alone")
 sim.hire("taxi")
 check(sim.quest()[0]==14,"alternate career")
 sim.careers.finish(sim,"taxi",1,1)
 sim.record_grocery()
 sim.rent()
 sim.sleep_at(1)
 sim.save()
 var saved=sim.s.cash
 test=sim.s.duplicate(true)
 test.extensions.life_path={}
 write_scratch(slot,JSON.stringify({"version":1,"state":test}))
 var from_backup=Life.new(true,slot,true)
 check(from_backup.fallback and from_backup.is_solo() and not from_backup.choosing and from_backup.s.cash==saved and from_backup.s.day==2 and from_backup.housed(),"valid solo backup")
 from_backup.save()
 check(Life.new(true,slot,true).source=="primary","repair without replay")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 var slot="user://qa-path-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 var slots=Slots.new(slot)
 var files=[slot,slot+".bak",slot+".writing",slots.other,slots.other+".bak",slots.other+".writing",slots.selector,slots.selector+".writing"]
 for file in files:
  if FileAccess.file_exists(file):
   quit(2)
   return
 for test in [check_legacy,check_order,check_broken,check_new]:
  test.call(slot)
  for file in files:
   if FileAccess.file_exists(file):DirAccess.open("user://").remove(file)
 print("Life path tests: ",checks," checks, failures=",failures)
 quit(1 if failures else 0)

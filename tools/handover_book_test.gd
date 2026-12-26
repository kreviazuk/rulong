extends SceneTree

# --headless --audio-driver Dummy -s tools/handover_book_test.gd -- --smoke
const Life=preload("res://scripts/life.gd")
const Book=preload("res://scripts/features/handover_book.gd")
const Legacy=preload("res://scripts/features/daily_legacy.gd")
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL handover ",label)
 return ok

func blocked(sim,ops):
 var before=sim.s.duplicate(true)
 for op in ops:
  check(not Book.act(sim,op) and sim.s==before,"no change for "+op)

func invalid(sim,entry):
 var s=sim.s.duplicate(true)
 s.extensions[Book.KEY]=entry
 check(not Book.valid(s) and not sim.valid(s),"invalid record "+str(entry))

func validation():
 var sim=Life.new(false)
 var old=sim.s.duplicate(true)
 old.erase("extensions")
 check(Book.valid(old) and sim.valid(old) and Book.read(old)==Book.EMPTY,"old save")
 sim.choose_start("family")
 blocked(sim,Book.ANSWERS.keys())
 var started=Book.EMPTY.merged({"started":true},true)
 invalid(sim,started)
 sim=Life.new(false)
 sim.choose_start("solo")
 var before=sim.s.duplicate(true)
 check(Book.read(sim.s).is_read_only() and not Book.boat(sim.s) and sim.s==before,"unopened save stays untouched")
 for record in [[],false,null,1,{},{"started":true},started.merged({"boat":true})]:
  invalid(sim,record)
 for key in Book.EMPTY:
  var broken=started.duplicate()
  broken.erase(key)
  invalid(sim,broken)
  if key in ["ending","day"]:continue
  for value in ["true",1,null]:invalid(sim,started.merged({key:value},true))
 for value in [-2,2,.5,true,"0",null,INF,NAN]:
  invalid(sim,started.merged({"ending":value},true))
 for value in [-1,2,.5,true,"1",null,INF,NAN]:
  invalid(sim,started.merged({"day":value},true))
 for patch in [{"started":false,"deli":true},{"started":false,"travel":true},{"solved":true},
  {"deli":true,"solved":true},{"travel":true,"solved":true},{"ending":0,"day":1},{"day":1},{"thanks":true}]:
  invalid(sim,started.merged(patch,true))
 var solved=started.merged({"deli":true,"travel":true,"solved":true},true)
 for patch in [{"ending":1},{"day":1},{"thanks":true},{"ending":0,"day":1,"thanks":true}]:
  invalid(sim,solved.merged(patch,true))
 sim.s.extensions[Book.KEY]=solved.merged({"ending":1.0,"day":1.0},true)
 var p=Book.read(sim.s)
 check(p.ending is int and p.day is int and p.is_read_only() and sim.valid(sim.s),"JSON number normalization")
 sim.s.extensions[Book.KEY].ending=2
 blocked(sim,Book.ANSWERS.keys())

func play(sim,op):
 check(Book.act(sim,op),"progress "+op)
 check(Book.Learning.row(sim.s,"handover-"+op).slice(0,2)==Book.ANSWERS[op],"learn "+op)
 check(sim.s.today.count(Book.JOURNAL[op])==1 and sim.valid(sim.s),"one journal event "+op)
 blocked(sim,[op])

func branch(first,ending):
 var sim=Life.new(false)
 sim.choose_start("solo")
 var second="travel" if first=="deli" else "deli"
 var s=sim.s
 s.extensions.independent={"items":[3,5,8]}
 var before=s.duplicate(true)
 blocked(sim,["","skip","deli","travel","solve","reserve","deliver","thanks"])
 play(sim,"start")
 blocked(sim,["solve","reserve","deliver","thanks"])
 play(sim,first)
 var p=Book.read(s)
 check(p.started and p[first] and not p[second],"only the first clue")
 blocked(sim,["solve","reserve","deliver","thanks"])
 play(sim,second)
 check(not Book.read(s).solved,"understanding both clues still needs a deduction")
 blocked(sim,["reserve","deliver","thanks"])
 play(sim,"solve")
 blocked(sim,["thanks"])
 play(sim,ending)
 blocked(sim,Book.ANSWERS.keys())
 p=Book.read(s)
 check(p.ending==(0 if ending=="reserve" else 1) and p.day==1 and not p.thanks,"committed route")
 for key in before:
  if key not in ["extensions","today","done"]:check(s[key]==before[key],"unchanged "+key)
 for key in before.extensions:check(s.extensions[key]==before.extensions[key],"preserve "+key)
 check(sim.sleep_at(3) and Book.JOURNAL[ending] in s.diary.back().lines,"route in yesterday's diary")
 if first=="travel":sim.sleep_at(3)
 check(not Book.boat(s) and s.today.is_empty(),"wait for player to open crew note")
 play(sim,"thanks")
 check(Book.boat(s) and Book.Learning.count_all(s)==6,"paper boat and six answers")
 blocked(sim,Book.ANSWERS.keys())
 check(sim.sleep_at(3) and s.diary.back().lines.count(Book.JOURNAL.thanks)==1,"keepsake once")
 blocked(sim,["thanks","start"])
 s.day=100
 check(Legacy.inherit_home(sim) and Book.read(s)==Book.EMPTY and not Book.boat(s),"new generation")
 check(sim.Daily.read(s).archive.back().memories.get(Book.KEY,{}).get("thanks",false),"archived boat")

func reload_progress(slot):
 var sim=Life.new(true,slot,true)
 if not check(sim.choose_start("solo"),"scratch life"):return
 sim.s.extensions.other={"work":42}
 for op in ["start","travel","deli","solve","deliver","thanks"]:
  if op in ["deli","thanks"]:sim.sleep_at(3)
  if not check(Book.act(sim,op) and sim.saved,"save "+op):return
  var saved=Book.read(sim.s)
  sim=Life.new(true,slot)
  if not check(sim.source=="primary" and Book.read(sim.s)==saved and sim.s.extensions.other.work==42,"reopen "+op):return
  blocked(sim,[op])
 check(Book.boat(sim.s) and Book.read(sim.s).day==2 and sim.s.day==3,"route date survives another morning")
 # Corrupt only the temporary primary, leaving the pre-letter backup intact.
 var data=JSON.parse_string(FileAccess.get_file_as_string(slot))
 data.state.extensions[Book.KEY].day=3
 var file=FileAccess.open(slot,FileAccess.WRITE)
 if not check(file!=null,"open scratch primary"):return
 file.store_string(JSON.stringify(data))
 file.close()
 sim=Life.new(true,slot)
 if not check(sim.fallback and Book.read(sim.s).ending==1 and not Book.boat(sim.s),"reject premature thanks and resume from backup"):return
 check(Book.act(sim,"thanks") and sim.saved and not sim.fallback,"restore note")
 sim=Life.new(true,slot)
 check(sim.source=="primary" and Book.boat(sim.s) and Book.Learning.count_all(sim.s)==6,"one boat after recovery")
 blocked(sim,Book.ANSWERS.keys())
 # A second session cannot take over an existing slot. Reject the whole
 # checkpoint, including the journal and English entry, if saving fails.
 var other=Life.new(false,slot)
 other.choose_start("solo")
 other.local=true
 blocked(other,["start"])
 check(other.source=="blocked" and not other.saved,"occupied save refused")
 blocked(other,Book.ANSWERS.keys())
 var disk=Life.new(true,slot)
 check(disk.source=="primary" and Book.boat(disk.s) and disk.s.extensions.other.work==42,"primary unchanged after collision")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 validation()
 branch("deli","reserve")
 branch("travel","deliver")
 var slot="user://qa-handover-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 var files=[slot,slot+".bak",slot+".writing"]
 for path in files:
  if not check(not FileAccess.file_exists(path),"unused scratch slot"):
   quit(1)
   return
 reload_progress(slot)
 var dir=DirAccess.open("user://")
 for path in files:
  if FileAccess.file_exists(path):check(dir.remove(path)==OK,"clean scratch slot")
 print("Handover book: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

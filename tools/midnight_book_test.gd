extends SceneTree

# --headless --audio-driver Dummy -s tools/midnight_book_test.gd -- --smoke
const Life=preload("res://scripts/life.gd")
const Legacy=preload("res://scripts/features/daily_legacy.gd")
const Book=preload("res://scripts/features/midnight_book.gd")
const STEPS=["board","post","cafe","summon","home"]
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL midnight ",label)
 return ok

func act(sim,op):
 match op:
  "board":return Book.board(sim,3,1425)
  "summon":
   var p=Book.read(sim.s)
   return Book.summon(sim,p.stamp,p.rings)
  "home":return Book.home(sim)
 return Book.clue(sim,op)

func blocked(sim,ops):
 var before=sim.s.duplicate(true)
 for op in ops:
  check(not act(sim,op) and sim.s==before,"unchanged after rejected "+op)

func invalid(sim,entry):
 var s=sim.s.duplicate(true)
 s.extensions[Book.KEY]=entry
 check(not Book.valid(s) and not sim.valid(s) and Book.read(s)==Book.EMPTY,"invalid record "+str(entry))

func validation():
 var sim=Life.new(false)
 var old=sim.s.duplicate(true)
 old.erase("extensions")
 check(Book.valid(old) and sim.valid(old) and Book.read(old)==Book.EMPTY,"old save")
 sim.choose_start("family")
 blocked(sim,STEPS)
 var started=Book.EMPTY.merged({"boarded":true},true)
 invalid(sim,started)
 sim=Life.new(false)
 sim.choose_start("solo")
 var before=sim.s.duplicate(true)
 check(Book.read(sim.s).is_read_only() and sim.s==before,"read unopened trip")
 for record in [[],false,null,1,{},{"boarded":true},started.merged({"ticket":true})]:
  invalid(sim,record)
 for key in Book.EMPTY:
  var broken=started.duplicate()
  broken.erase(key)
  invalid(sim,broken)
  if key in ["stamp","rings"]:continue
  for value in ["true",1,null]:invalid(sim,started.merged({key:value},true))
 for value in [-1,2,.5,true,"0",null,INF,NAN]:
  invalid(sim,started.merged({"stamp":value},true))
 for value in [1,4,2.5,true,"2",null,INF,NAN]:
  invalid(sim,started.merged({"rings":value},true))
 for patch in [{"post":true},{"cafe":true},{"called":true},{"home":true},{"stamp":1},{"rings":3}]:
  invalid(sim,Book.EMPTY.merged(patch,true))
 for patch in [{"called":true},{"post":true,"called":true},{"cafe":true,"called":true},
  {"home":true},{"post":true,"cafe":true,"home":true}]:
  invalid(sim,started.merged(patch,true))
 sim.s.extensions[Book.KEY]=JSON.parse_string(JSON.stringify(Book.EMPTY))
 check(Book.valid(sim.s) and Book.read(sim.s)==Book.EMPTY,"empty trip from JSON")
 sim.s.extensions[Book.KEY]=started.merged({"stamp":1.0,"rings":3.0},true)
 var p=Book.read(sim.s)
 check(p.stamp is int and p.rings is int and p.is_read_only() and sim.valid(sim.s),"JSON number normalization")
 sim.s.extensions[Book.KEY].stamp=2
 blocked(sim,STEPS)

func progress(sim,op):
 if not check(act(sim,op),"progress "+op):return false
 var answer=Book.line(Book.read(sim.s),op)
 var learned=false
 for row in Book.Learning.bonus(sim.s).values():
  if row.slice(0,2)==answer:learned=true
 check(learned and answer[0].length()<75 and answer[1]!="","short bilingual expression "+op)
 check(sim.s.today.count(Book.JOURNAL.get(op,answer[0]))==1 and sim.valid(sim.s),"one diary entry "+op)
 blocked(sim,[op])
 return true

func play(first):
 var sim=Life.new(false)
 sim.choose_start("solo")
 var second="cafe" if first=="post" else "post"
 var s=sim.s
 s.extensions.other={"items":[3,5,8]}
 var before=s.duplicate(true)
 blocked(sim,["", "skip","post","cafe","summon","home"])
 for args in [[2,1425],[4,1425],[3,705],[3,1424],[3,1426],[3,1440]]:
  check(not Book.board(sim,args[0],args[1]) and s==before,"reject departure "+str(args))
 check("platform three" in Book.ANNOUNCEMENT[0] and "a quarter to midnight" in Book.ANNOUNCEMENT[0],"departure announcement")
 progress(sim,"board")
 blocked(sim,["called","summon","home"])
 progress(sim,first)
 var p=Book.read(s)
 check(p[first] and not p[second] and not p.called,"one clue")
 blocked(sim,["summon","home"])
 progress(sim,second)
 blocked(sim,["home"])
 var both=s.duplicate(true)
 for stamp in [-1,0,1,2]:
  for rings in [1,2,3,4]:
   if stamp!=p.stamp or rings!=p.rings:
    check(not Book.summon(sim,stamp,rings) and s==both,"wrong return "+str([stamp,rings]))
 progress(sim,"summon")
 check(Book.read(s).called and not Book.read(s).home,"train arrived, no ticket yet")
 progress(sim,"home")
 blocked(sim,STEPS)
 check(Book.read(s).home and Book.Learning.count_all(s)==5,"one ticket and five expressions")
 for key in before:
  if key not in ["extensions","today","done"]:check(s[key]==before[key],"preserve "+key)
 for key in before.extensions:check(s.extensions[key]==before.extensions[key],"preserve "+key)
 check(sim.sleep_at(3) and s.diary.back().lines.count(Book.JOURNAL.home)==1,"one souvenir entry")
 blocked(sim,STEPS)
 s.day=100
 check(Legacy.inherit_home(sim) and Book.read(s)==Book.EMPTY,"new generation can play again")
 check(sim.Daily.read(s).archive.back().memories.get(Book.KEY,{}).get("home",false),"ticket archived")

func draw(day,world_seed):
 var sim=Life.new(false)
 sim.choose_start("solo")
 sim.s.day=day
 sim.s.extensions.seasons={"seed":world_seed}
 check(Book.board(sim,3,1425),"draw clues")
 var p=Book.read(sim.s)
 check(("moon" if p.stamp==0 else "star") in Book.line(p,"post")[0],"matching stamp")
 check(("twice" if p.rings==2 else "three times") in Book.line(p,"cafe")[0],"matching rings")
 return [p.stamp,p.rings]

func variations():
 var days=[]
 var seeds=[]
 for i in range(1,25):
  var pair=draw(i,1)
  check(draw(i,1)==pair,"repeatable choice")
  if not days.has(pair):days.append(pair)
  pair=draw(1,i)
  if not seeds.has(pair):seeds.append(pair)
 check(days.size()==4 and seeds.size()==4,"seed and date each vary both clues")

func reload_progress(slot):
 var sim=Life.new(true,slot,true)
 if not check(sim.choose_start("solo"),"scratch life"):return
 sim.s.extensions.other={"work":42}
 for op in ["board","cafe","post","summon","home"]:
  if op=="post":
   var trip=Book.read(sim.s)
   check(sim.sleep_at(3) and Book.read(sim.s)==trip,"sleep keeps original clues")
  # Each write must roll back if another session already owns the slot.
  var other=Life.new(false,slot)
  other.s.merge(sim.s.duplicate(true),true)
  other.local=true
  blocked(other,[op])
  check(other.source=="blocked" and not other.saved and not other.dirty,"rollback "+op)
  if not progress(sim,op) or not check(sim.saved,"save "+op):return
  var saved=Book.read(sim.s)
  sim=Life.new(true,slot)
  if not check(sim.source=="primary" and Book.read(sim.s)==saved and sim.s.extensions.other.work==42,"resume "+op):return
  blocked(sim,[op])
 # Damage only this test's primary. Recover the return trip from its backup.
 var data=JSON.parse_string(FileAccess.get_file_as_string(slot))
 data.state.extensions[Book.KEY].called=false
 var file=FileAccess.open(slot,FileAccess.WRITE)
 if not check(file!=null,"open scratch primary"):return
 file.store_string(JSON.stringify(data))
 file.close()
 sim=Life.new(true,slot)
 if not check(sim.fallback and Book.read(sim.s).called and not Book.read(sim.s).home,"reject premature ticket"):return
 check(Book.home(sim) and sim.saved and not sim.fallback,"recover return")
 sim=Life.new(true,slot)
 check(sim.source=="primary" and Book.read(sim.s).home and Book.Learning.count_all(sim.s)==5,"recover once")
 blocked(sim,STEPS)

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 validation()
 variations()
 play("post")
 play("cafe")
 var slot="user://qa-midnight-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 var files=[slot,slot+".bak",slot+".writing"]
 for path in files:
  if not check(not FileAccess.file_exists(path),"unused scratch slot"):
   quit(1)
   return
 reload_progress(slot)
 var dir=DirAccess.open("user://")
 for path in files:
  if FileAccess.file_exists(path):check(dir.remove(path)==OK,"clean scratch slot")
 print("Midnight book: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

extends SceneTree

# --headless --audio-driver Dummy -s tools/dawn_book_test.gd -- --smoke
const Book=preload("res://scripts/features/dawn_book.gd")
const Legacy=preload("res://scripts/features/daily_legacy.gd")
const Life=preload("res://scripts/life.gd")
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  printerr("FAIL dawn ",label)
  failures+=1
 return ok

func act(sim,step,choice=0):
 match step:
  0:return Book.start(sim)
  1:return Book.beach(sim)
  2:return Book.guess(sim,18)
  3:return Book.meet(sim)
  4:return Book.finish(sim,Book.read(sim.s).birds,choice)
 return false

func blocked(sim,except=-1):
 var before=sim.s.duplicate(true)
 for step in 5:
  if step!=except:check(not act(sim,step) and before==sim.s,"reject step "+str(step))

func invalid(sim,record):
 var s=sim.s.duplicate(true)
 s.extensions[Book.KEY]=record
 check(not Book.valid(s) and not sim.valid(s) and Book.read(s)==Book.EMPTY,"invalid record "+str(record))

func validation():
 var sim=Life.new(false)
 var old=sim.s.duplicate(true)
 old.erase("extensions")
 check(sim.valid(old) and Book.valid(old) and Book.read(old)==Book.EMPTY,"legacy save")
 sim.choose_start("family")
 blocked(sim)
 var found={"stage":1,"birds":4,"choice":-1}
 invalid(sim,found)
 sim=Life.new(false)
 sim.choose_start("solo")
 var before=sim.s.duplicate(true)
 check(Book.read(sim.s).is_read_only() and sim.s==before,"no record created by reading")
 for record in [null,[],{},false,1,found.merged({"token":true})]:invalid(sim,record)
 for key in found:
  var short=found.duplicate()
  short.erase(key)
  invalid(sim,short)
  for value in [null,3.5,"1",true,NAN,INF]:invalid(sim,found.merged({key:value},true))
 for patch in [{"stage":0},{"stage":-1},{"stage":6},{"birds":2},{"birds":6},
  {"choice":-2},{"stage":5,"choice":2},{"stage":5}]:invalid(sim,found.merged(patch,true))
 for step in 5:
  for choice in [0,1]:invalid(sim,found.merged({"stage":step,"choice":choice},true))
 sim.s.extensions[Book.KEY]=JSON.parse_string(JSON.stringify(Book.EMPTY))
 check(Book.valid(sim.s) and Book.read(sim.s)==Book.EMPTY,"empty JSON record")
 sim.s.extensions[Book.KEY]=JSON.parse_string(JSON.stringify(found))
 var p=Book.read(sim.s)
 check(p==found and p.is_read_only() and p.stage is int and p.birds is int and p.choice is int,"JSON normalization")
 sim.s.extensions[Book.KEY].birds=6
 blocked(sim)
 sim.s.extensions.erase(Book.KEY)
 for seed_value in [null,0,-1,2.5,"10",2147483648]:
  sim.s.extensions.seasons={"seed":seed_value}
  check(not Book.start(sim) and not sim.s.extensions.has(Book.KEY),"invalid seed")
 sim.s.extensions.erase("seasons")
 sim.choosing=true
 blocked(sim)
 sim.choosing=false
 sim.source="blocked"
 blocked(sim)

func play(choice):
 var sim=Life.new(false)
 sim.choose_start("solo")
 var s=sim.s
 s.extensions.other={"home":17}
 var before=s.duplicate(true)
 var birds=0
 for step in 5:
  blocked(sim,step)
  var unchanged=s.duplicate(true)
  if step==2:
   for place in [-1,0,16,17,19,20,99]:
    check(not Book.guess(sim,place) and s==unchanged,"wrong island "+str(place))
  if step==4:
   for count in range(2,7):
    for ending in [-1,0,1,2]:
     if count==birds and ending in [0,1]:continue
     check(not Book.finish(sim,count,ending) and s==unchanged,"retry "+str([count,ending]))
  if not check(act(sim,step,choice),"advance "+str(step)):return
  var p=Book.read(s)
  if step==0:birds=p.birds
  check(p.stage==step+1 and p.birds==birds and p.choice==(choice if step==4 else -1) and sim.valid(s),"one step")
  var i=step+choice if step==4 else step
  var row=Book.Learning.bonus(s).get("dawn-"+Book.EXPRESSIONS[i],[])
  check(row.slice(0,2)==Book.LINES[i] and Book.Learning.count_all(s)==step+1,"English "+str(i))
  check(s.today.count(Book.JOURNAL[i])==1 and s.done.count(Book.JOURNAL[i])==1,"one diary entry")
 blocked(sim)
 check(not Book.finish(sim,birds,1-choice) and Book.read(s).choice==choice,"ending locked")
 for key in before:
  if key not in ["extensions","today","done"]:check(s[key]==before[key],"unchanged "+key)
 for key in before.extensions:check(s.extensions[key]==before.extensions[key],"unchanged "+key)
 var card=Book.read(s)
 check(sim.sleep_at(3) and s.diary.back().lines.count(Book.JOURNAL[4+choice])==1,"overnight diary")
 blocked(sim)
 s.day=100
 if not check(Legacy.inherit_home(sim) and Book.read(s)==Book.EMPTY,"fresh generation"):return
 check(sim.Daily.read(s).archive.back().memories.get(Book.KEY)==card,"parent's card archived")
 for step in 5:check(act(sim,step,1-choice),"new generation "+str(step))
 check(Book.Learning.count_all(s)==6 and Book.read(s).choice==1-choice,"only the other ending adds a phrase")

func flock(day,world_seed):
 var sim=Life.new(false)
 sim.choose_start("solo")
 sim.s.day=day
 sim.s.extensions.seasons={"seed":world_seed}
 check(Book.start(sim),"seeded start")
 return Book.read(sim.s).birds

func variations():
 var dates={}
 var worlds={}
 for i in range(1,17):
  var count=flock(i,1)
  check(count in [3,4,5] and count==flock(i,1),"deterministic flock")
  dates[count]=true
  worlds[flock(1,i)]=true
 check(dates.size()==3 and worlds.size()==3,"both date and seed vary the flock")

func reload_progress(slot):
 var sim=Life.new(true,slot,true)
 if not check(sim.choose_start("solo"),"scratch save"):return
 for step in 5:
  if step==2:
   var p=Book.read(sim.s)
   check(sim.sleep_at(3) and p==Book.read(sim.s),"same flock tomorrow")
  # The current file belongs to the first instance. A competing new save
  # must restore the entire state, including the learning book and journal.
  var other=Life.new(false,slot)
  other.s.merge(sim.s.duplicate(true),true)
  other.local=true
  var before=other.s.duplicate(true)
  check(not act(other,step) and other.source=="blocked" and not other.saved and not other.dirty and other.s==before,"rollback "+str(step))
  if not check(act(sim,step) and sim.saved,"save "+str(step)):return
  var saved=Book.read(sim.s)
  sim=Life.new(true,slot)
  if not check(sim.source=="primary" and saved==Book.read(sim.s) and saved.stage==step+1,"reload "+str(step)):return
  check(not act(sim,step),"no duplicate after reload")
 # A missing ending in this test's primary should recover the prior visit.
 var data=JSON.parse_string(FileAccess.get_file_as_string(slot))
 data.state.extensions[Book.KEY].choice=-1
 var file=FileAccess.open(slot,FileAccess.WRITE)
 if not check(file!=null,"open scratch file"):return
 file.store_string(JSON.stringify(data))
 file.close()
 sim=Life.new(true,slot)
 if not check(sim.fallback and Book.read(sim.s).stage==4,"fallback to Rowan"):return
 check(act(sim,4,1) and sim.saved and not sim.fallback,"finish recovered visit")
 sim=Life.new(true,slot)
 check(sim.source=="primary" and Book.read(sim.s).choice==1 and Book.Learning.count_all(sim.s)==5,"recovered once")
 blocked(sim)

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 validation()
 variations()
 for choice in 2:play(choice)
 var slot="user://qa-dawn-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 var files=[slot,slot+".bak",slot+".writing"]
 for path in files:
  if not check(not FileAccess.file_exists(path),"unused slot"):
   quit(1)
   return
 reload_progress(slot)
 var dir=DirAccess.open("user://")
 for path in files:
  if FileAccess.file_exists(path):check(dir.remove(path)==OK,"scratch cleanup")
 print("Dawn book: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

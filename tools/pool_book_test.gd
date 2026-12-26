extends SceneTree

# --headless --audio-driver Dummy -s tools/pool_book_test.gd -- --smoke
const Life=preload("res://scripts/life.gd")
const Book=preload("res://scripts/features/pool_book.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL pool book ",label)
 return ok

func game(level,winner,shots):
 return {"level":level,"winner":winner,"shots":shots}

func reject(sim,records,label):
 var s=sim.s.duplicate(true)
 s.extensions[Book.KEY]=records
 check(not Book.valid(s) and not sim.valid(s),"reject "+label)

func validation():
 var sim=Life.new(false)
 var legacy=sim.s.duplicate(true)
 legacy.erase("extensions")
 check(Book.valid(legacy) and sim.valid(legacy) and Book.read(legacy,0).is_empty(),"legacy save")
 var good={"day":1,"played":3,"wins":2,"best":16}
 check(sim.choose_start("family") and sim.valid(sim.s),"family save")
 var before=sim.s.duplicate(true)
 check(not Book.finish(sim,game(0,0,10),0) and sim.s==before,"family unchanged")
 reject(sim,{"20":good},"solo history in family save")
 sim=Life.new(false)
 check(sim.choose_start("solo"),"solo start")
 before=sim.s.duplicate(true)
 for level in 3:check(Book.read(sim.s,level).is_empty(),"no previous games")
 for invalid in [game(3,0,15),game(0,-1,12),game(1,0,0),game(2,2,10)]:
  check(not Book.finish(sim,invalid,1) and sim.s==before,"unfinished or invalid result")
 check(sim.valid(sim.s) and Book.KEY not in sim.s.extensions,"reading never creates records")
 for bad in [[],null,true,{"20":[]},{"20":{}},{"20":null}]:
  reject(sim,bad,str(bad))
 for id in [20,"020","-1","0","16","Kai","3.0"]:
  reject(sim,{id:good},"rival "+str(id))
 for key in good:
  var incomplete=good.duplicate()
  incomplete.erase(key)
  reject(sim,{"20":incomplete},"missing "+key)
 for pair in [["day",0],["day",2],["day",1.5],["played",0],["played",97],["played","3"],
   ["wins",-1],["wins",4],["wins",false],["wins",0],["best",0],["best",-1],
   ["best",2.5],["best",2147483648],["best",INF]]:
  var bad=good.duplicate()
  bad[pair[0]]=pair[1]
  reject(sim,{"20":bad},str(pair))
 sim.s.extensions[Book.KEY]={"20":good}
 check(sim.valid(sim.s) and sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"valid records survive JSON")

func career():
 var sim=Life.new(false)
 sim.choose_start("solo")
 var before=sim.s.duplicate(true)
 var who=Book.RIVALS[0]
 var entry="I played pool with %s."%sim.PEOPLE[who]
 check(Book.finish(sim,game(0,1,22),0),"first game counts even after a loss")
 check(Book.read(sim.s,0)=={"day":1,"played":1,"wins":0,"best":0},"loss sets no best")
 check(sim.greet(who)==1 and sim.s.today==[entry],"friendship and diary")
 check(sim.s.time==before.time+15 and sim.s.cash==before.cash and sim.s.energy==before.energy,"one game costs fifteen minutes")
 check(sim.Daily.value(sim.s,"fun")==95 and sim.Daily.value(sim.s,"social")==77,"fun and social after elapsed time")
 check(Learning.count_all(sim.s)==2 and Learning.row(sim.s,"pool-ask").slice(0,2)==Book.ASK,"invitation in English book")
 check(Learning.row(sim.s,"pool-break-0").slice(0,2)==Book.REPLIES[0] and not Learning.has(sim.s,"pool-break-1"),"chosen reply only")
 # The return value reports the daily friendship award, even when a rematch saves a win.
 for shots in [24,31,9]:
  check(not Book.finish(sim,game(0,0,shots),1),"same-day rematch")
  check(Book.read(sim.s,0).best==mini(24,shots),"shortest win")
 check(not Book.finish(sim,game(0,1,2),0),"loss after a win")
 check(Book.read(sim.s,0)=={"day":1,"played":5,"wins":3,"best":9},"short loss never replaces best")
 check(sim.s.time==before.time+75 and sim.greet(who)==1 and sim.s.today==[entry],"rematches cost time without extra bond")
 check(Learning.count_all(sim.s)==3 and Learning.row(sim.s,"pool-break-1").slice(0,2)==Book.REPLIES[1],"second reply and no duplicate phrases")
 for i in [1,2]:
  check(Book.finish(sim,game(i,0,18+i),0) and sim.greet(Book.RIVALS[i])==1,"separate daily award")
  check(Book.read(sim.s,i)=={"day":1,"played":1,"wins":1,"best":18+i},"separate record")
 check(sim.sleep_at(3) and sim.s.diary.back().lines.size()==3 and entry in sim.s.diary.back().lines,"three diary entries")
 check(Book.finish(sim,game(0,0,11),1) and sim.greet(who)==2 and sim.s.today==[entry],"new day fresh award")
 check(Book.read(sim.s,0)=={"day":2,"played":6,"wins":4,"best":9} and Book.read(sim.s,1).day==1,"records across days")
 check(Learning.count_all(sim.s)==3 and sim.valid(sim.s),"learning retained")
 sim.s.time=1424.25
 before=sim.s.duplicate(true)
 check(not Book.available(sim.s) and not Book.finish(sim,game(2,0,7),1) and sim.s==before,"late game has no effects")
 sim.s.time=1424.
 check(Book.available(sim.s) and Book.finish(sim,game(2,0,7),1) and sim.s.time==1439. and sim.valid(sim.s),"last full game of day")

func round_trip(slot):
 var sim=Life.new(false,slot)
 sim.choose_start("solo")
 sim.s.extensions.independent={"points":17}
 sim.local=true
 Book.finish(sim,game(1,0,21),0)
 Book.finish(sim,game(1,0,13),1)
 var current=Life.new(true,slot)
 if not check(current.source=="primary" and Book.read(current.s,1).get("best")==13,"load shorter win"):return
 check(current.s.extensions.independent.points==17 and Learning.count_all(current.s)==3,"other progress preserved")
 var data=JSON.parse_string(FileAccess.get_file_as_string(slot))
 Book.read(data.state,1).wins=99
 var file=FileAccess.open(slot,FileAccess.WRITE)
 if not check(file!=null,"open scratch primary"):return
 file.store_string(JSON.stringify(data))
 file.close()
 var previous=Life.new(true,slot)
 if not check(previous.fallback and Book.read(previous.s,1).get("best")==21,"recover backup after invalid win count"):return
 check(not Book.finish(previous,game(1,0,17),1) and previous.saved and not previous.fallback,"repair without a duplicate award")
 var repaired=Life.new(true,slot)
 check(repaired.source=="primary" and Book.read(repaired.s,1).get("best")==17 and repaired.greet(Book.RIVALS[1])==1,"resume from recovered game")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 validation()
 career()
 var slot="user://qa-pool-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 var files=[slot,slot+".bak",slot+".writing"]
 for path in files:
  if not check(not FileAccess.file_exists(path),"unused scratch slot"):
   quit(1)
   return
 round_trip(slot)
 var dir=DirAccess.open("user://")
 for path in files:
  if FileAccess.file_exists(path):check(dir.remove(path)==OK,"remove scratch file")
 print("Pool book: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

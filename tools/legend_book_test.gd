extends SceneTree

# --headless --audio-driver Dummy -s tools/legend_book_test.gd -- --smoke
const Life=preload("res://scripts/life.gd")
const Book=preload("res://scripts/features/legend_book.gd")
const Pool=preload("res://scripts/features/pool_book.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL legend book ",label)
 return ok

func reject(sim,record):
 var s=sim.s.duplicate(true)
 s.extensions[Book.KEY]=record
 check(not Book.valid(s) and not sim.valid(s),"reject "+str(record))

func validation():
 var sim=Life.new(false)
 var old=sim.s.duplicate(true)
 old.erase("extensions")
 check(Book.valid(old) and sim.valid(old) and Book.stage(old)==0 and not Book.chalk(old),"old save without extensions")
 check(sim.choose_start("family") and sim.valid(sim.s),"family start")
 var before=sim.s.duplicate(true)
 check(not Book.invite(sim) and not Book.pass_shot(sim,0,1,false) and sim.s==before,"leave family untouched")
 reject(sim,{"day":1,"cleared":[]})
 sim=Life.new(false)
 check(sim.choose_start("solo") and Book.read(sim.s).is_empty() and Book.KEY not in sim.s.extensions,"read without writing")
 for bad in [[],true,null,{},{"day":1},{"cleared":[]},{"day":1,"cleared":[],"chalk":true}]:
  reject(sim,bad)
 for day in [0,2,1.5,"1",true,null,INF]:
  reject(sim,{"day":day,"cleared":[]})
 var shot={"shots":1,"assisted":false}
 for entries in [1,{},null,[true],[{}],[shot,null],[shot,shot,shot,shot],[{"shots":1}],[{"assisted":true}]]:
  reject(sim,{"day":1,"cleared":entries})
 for value in [0,-3,2.5,"2",false,null,2147483648,INF,NAN]:
  reject(sim,{"day":1,"cleared":[{"shots":value,"assisted":true}]})
 for hint in [1,0,null,"false",[]]:
  reject(sim,{"day":1,"cleared":[{"shots":1,"assisted":hint}]})
 sim.s.extensions[Book.KEY]={"day":1,"cleared":[shot,shot]}
 check(sim.valid(sim.s) and sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"JSON integer conversion")

func progress():
 var sim=Life.new(false)
 sim.choose_start("solo")
 Pool.finish(sim,{"winner":0,"level":0,"shots":18},0)
 var before=sim.s.duplicate(true)
 check(not Book.pass_shot(sim,0,1,false) and sim.s==before,"park invitation required")
 check(Book.invite(sim) and Book.stage(sim.s)==1 and Book.read(sim.s).day==sim.s.day,"invitation")
 check(Learning.row(sim.s,"legend-invite").slice(0,2)==Book.INVITE,"invitation in English book")
 var invited=sim.s.duplicate(true)
 check(not Book.invite(sim) and sim.s==invited,"duplicate invitation")
 for index in [-1,1,2,3]:
  check(not Book.pass_shot(sim,index,1,false) and sim.s==invited,"no skipped levels")
 for shots in [-1,0,2147483648]:
  check(not Book.pass_shot(sim,0,shots,false) and sim.s==invited,"invalid attempts")
 var count=Learning.count_all(sim.s)
 var sport=sim.Daily.points(sim.s,"sport")
 for i in 3:
  var assisted=i==1
  check(Book.pass_shot(sim,i,i+1,assisted) and Book.stage(sim.s)==i+2,"pass "+str(i))
  check(Book.read(sim.s).cleared[i]=={"shots":i+1,"assisted":assisted},"remember attempts and assistance")
  check(Learning.count_all(sim.s)==count+i+1 and Learning.row(sim.s,"legend-shot-"+str(i)).slice(0,2)==Book.LESSONS[i],"record lesson")
  check(Book.chalk(sim.s)==(i==2) and sim.s.today.count(Book.CHALK)==int(i==2),"chalk only after third shot")
  check((sim.Daily.points(sim.s,"sport")>sport)==(i==2),"sport only after third shot")
  var now=sim.s.duplicate(true)
  check(not Book.pass_shot(sim,i,1,false) and not Book.invite(sim) and sim.s==now,"replay has no side effects")
  check(sim.valid(sim.s),"valid progress "+str(i))
 check(sim.s.time==before.time and sim.s.energy==before.energy and sim.s.cash==before.cash,"practice is free")
 check(sim.s.extensions[Pool.KEY]==before.extensions[Pool.KEY] and sim.s.friends==before.friends,"regular matches unchanged")
 check(sim.sleep_at(3) and Book.CHALK in sim.s.diary.back().lines,"keepsake in diary")
 var next_day=sim.s.duplicate(true)
 check(Book.chalk(sim.s) and not Book.pass_shot(sim,2,1,false) and sim.s==next_day,"no second reward tomorrow")

func round_trip(slot):
 var sim=Life.new(true,slot,true)
 if not check(sim.choose_start("solo"),"temporary life"):return
 sim.s.extensions.independent={"points":17}
 Book.invite(sim)
 for index in 3:
  sim=Life.new(true,slot)
  if not check(sim.source=="primary" and Book.stage(sim.s)==index+1,"resume stage "+str(index+1)):return
  if index==1:check(sim.sleep_at(3),"overnight break")
  check(Book.pass_shot(sim,index,5-index,index==2) and Book.read(sim.s).day==sim.s.day,"checkpoint")
 sim=Life.new(true,slot)
 if not check(sim.source=="primary" and Book.chalk(sim.s),"reopen after final shot"):return
 check(sim.s.extensions.independent.points==17 and Learning.count_all(sim.s)==4,"other state and English survive")
 var cleared=Book.read(sim.s).cleared
 check(cleared[0].shots==5 and not cleared[0].assisted and cleared[2].shots==3 and cleared[2].assisted,"attempts on disk")
 var sport=sim.Daily.points(sim.s,"sport")
 # Corrupt only the disposable primary. Resume the first two shots from its backup.
 var data=JSON.parse_string(FileAccess.get_file_as_string(slot))
 Book.read(data.state).cleared.back().shots=0
 var file=FileAccess.open(slot,FileAccess.WRITE)
 if not check(file!=null,"open test primary"):return
 file.store_string(JSON.stringify(data))
 file.close()
 sim=Life.new(true,slot)
 if not check(sim.fallback and Book.stage(sim.s)==3 and not Book.chalk(sim.s),"recover previous shot"):return
 check(Book.pass_shot(sim,2,1,false) and sim.saved and not sim.fallback,"repair by completing the missing shot")
 sim=Life.new(true,slot)
 check(sim.source=="primary" and Book.chalk(sim.s) and sim.Daily.points(sim.s,"sport")==sport,"exactly one reward after recovery")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 validation()
 progress()
 var slot="user://qa-legend-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 var files=[slot,slot+".bak",slot+".writing"]
 for path in files:
  if not check(not FileAccess.file_exists(path),"unused scratch slot"):
   quit(1)
   return
 round_trip(slot)
 var dir=DirAccess.open("user://")
 for path in files:
  if FileAccess.file_exists(path):check(dir.remove(path)==OK,"remove scratch file")
 print("Legend book: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

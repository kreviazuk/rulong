extends SceneTree
const Life=preload("res://scripts/life.gd")
const Progress=preload("res://scripts/features/cafe_progress.gd")
const Book=preload("res://scripts/features/learning_book.gd")
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if ok:return
 failures+=1
 printerr("FAIL cafe progress ",label)

func schedule():
 var sim=Life.new(false)
 var s=sim.s
 var before=s.duplicate(true)
 var empty={"orders":0,"solo":0,"assisted":0,"transfers":0,"last_help":-1,"due":0,
  "target":-1,"today_solo":0,"today_assisted":0}
 check(Progress.info(s)==empty and Progress.due(s)==-1 and sim.valid(s),"old save")
 for bad in [[7,0],[0,4],[4,-1]]:Progress.record(sim,bad[0],bad[1])
 check(not sim.dirty and before==s,"read and invalid inputs are side-effect free")
 Progress.record(sim,4,0)
 Progress.record(sim,10,2)
 check(sim.dirty and sim.valid(s) and Progress.info(s).due==0,"no task before cafe")
 Progress.record(sim,0,3)
 var info=Progress.info(s)
 check(info.orders==3 and info.solo==1 and info.assisted==2 and info.last_help==3,"count help")
 check(info.target==4 and info.due==2 and Progress.due(s)==-1,"bakery tomorrow")
 Progress.record(sim,4,0)
 check(Progress.info(s).transfers==0 and Progress.info(s).today_solo==2,"early visit")
 s.day=2
 check(Progress.info(s).today_solo==0 and Progress.info(s).today_assisted==0,"today reset")
 Progress.record(sim,10,0)
 Progress.record(sim,0,0)
 check(Progress.due(s)==4 and Progress.info(s).transfers==0,"wrong shop")
 Progress.record(sim,4,1)
 Progress.record(sim,4,0)
 check(Progress.info(s).due==3 and Progress.info(s).target==4 and Progress.info(s).transfers==0,"assisted then same day")
 for visit in [[4,3],[10,7],[0,14],[4,30],[10,30],[0,30]]:
  s.day=Progress.info(s).due
  check(Progress.due(s)==visit[0],"next shop")
  s.day+=1
  var old=Progress.info(s).transfers
  check(Progress.due(s)==visit[0],"overdue shop")
  Progress.record(sim,visit[0],0)
  info=Progress.info(s)
  check(info.transfers==old+1 and info.due==s.day+visit[1],"interval "+str(visit))
  Progress.record(sim,info.target,0)
  check(Progress.info(s).transfers==old+1 and Progress.due(s)==-1,"no same-day advance")
  check(sim.valid(JSON.parse_string(JSON.stringify(s))),"valid snapshot")
 check(Book.count_all(s)==0 and Book.due(s).is_empty(),"separate from phrase rewards")
 var stripped=s.duplicate(true)
 stripped.extensions.erase("learning")
 before.day=s.day
 check(stripped==before,"no other simulation changes")

func storage():
 var slot="user://qa-cafe-progress-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 var files=[slot,slot+".bak",slot+".writing"]
 for file in files:
  if FileAccess.file_exists(file):
   check(false,"reserved test slot")
   return
 var sim=Life.new(true,slot,true)
 check(sim.choose_start("solo"),"original solo save")
 Progress.record(sim,0,0)
 check(sim.dirty and Progress.info(Life.new(true,slot).s).orders==0,"caller controls save")
 sim.save()
 var next=Life.new(true,slot)
 check(next.source=="primary" and Progress.info(next.s)==Progress.info(sim.s),"reopen")
 next.s.day=2
 Progress.record(next,4,0)
 next.save()
 var saved=Life.new(true,slot)
 check(saved.source=="primary" and Progress.info(saved.s).transfers==1 and Progress.info(saved.s).target==10,"continue after load")
 for pair in [["last_help",4],["today_solo",9],["day",3],["transfers",-1],["due",10],["solo",1.5],["assisted","2"]]:
  var bad=saved.s.duplicate(true)
  bad.extensions.learning.cafe[pair[0]]=pair[1]
  check(not saved.valid(bad),"invalid "+pair[0])
 saved.s.extensions.learning.cafe.erase("due")
 saved.save()
 var backup=Life.new(true,slot)
 check(backup.fallback and Progress.info(backup.s).transfers==1,"recover previous valid review")
 for file in files:
  if FileAccess.file_exists(file):check(DirAccess.open("user://").remove(file)==OK,"isolated slot cleanup")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 schedule()
 storage()
 print("Cafe progress: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

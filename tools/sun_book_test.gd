extends SceneTree

# --headless --audio-driver Dummy -s tools/sun_book_test.gd -- --smoke
const Book=preload("res://scripts/features/sun_book.gd")
const Life=preload("res://scripts/life.gd")
const Legacy=preload("res://scripts/features/daily_legacy.gd")
const OPS=["start","photo","left","right","unlock","send","claim"]
const ROUTE=["start","photo","right","left","left","left","unlock","send","claim"]
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  printerr("FAIL sun ",label)
  failures+=1
 return ok

func act(sim,op,choice):
 match op:
  "start":return Book.start(sim)
  "photo":return Book.photo(sim)
  "left":return Book.turn(sim,0)
  "right":return Book.turn(sim,1)
  "unlock":return Book.unlock(sim)
  "send":return Book.send(sim,choice)
  "claim":return Book.claim(sim,[0,20][choice])
 return false

func blocked(sim,allowed=[]):
 var before=sim.s.duplicate(true)
 for op in OPS:
  if op not in allowed:
   var routes=2 if op in ["send","claim"] else 1
   for choice in routes:check(not act(sim,op,choice) and before==sim.s,"blocked "+op)

func invalid(sim,record):
 var s=sim.s.duplicate(true)
 s.extensions[Book.KEY]=record
 check(not Book.valid(s) and not sim.valid(s) and Book.read(s)==Book.EMPTY and not Book.ready(s),"invalid record "+str(record))

func validation():
 var sim=Life.new(false)
 var old=sim.s.duplicate(true)
 old.erase("extensions")
 check(sim.valid(old) and Book.valid(old) and Book.read(old)==Book.EMPTY,"legacy save")
 sim.choose_start("family")
 blocked(sim)
 invalid(sim,Book.EMPTY)
 sim=Life.new(false)
 sim.choose_start("solo")
 var before=sim.s.duplicate(true)
 check(Book.read(sim.s).is_read_only() and not Book.ready(sim.s) and sim.s==before,"read creates no record")
 var p={"stage":2,"left":1,"right":3,"choice":-1,"day":0}
 for record in [false,1,null,[],{},p.merged({"stamp":true})]:invalid(sim,record)
 for key in p:
  var short=p.duplicate()
  short.erase(key)
  invalid(sim,short)
  for value in [null,0.5,"1",true,NAN,INF]:invalid(sim,p.merged({key:value},true))
 for patch in [{"stage":-1},{"stage":6},{"left":-1},{"right":4},{"choice":0},{"day":1}]:
  invalid(sim,p.merged(patch,true))
 for step in 6:
  var row=Book.EMPTY.merged({"stage":step},true)
  if step!=2:
   for side in ["left","right"]:invalid(sim,row.merged({side:1},true))
  if step<4:
   invalid(sim,row.merged({"choice":1,"day":1},true))
  else:
   for choice in [-2,-1,0,1,2]:
    for day in [-1,0,1,2]:
     if step==4 and choice in [0,1] and day==1:continue
     invalid(sim,row.merged({"choice":choice,"day":day},true))
 for record in [Book.EMPTY,p]:
  sim.s.extensions[Book.KEY]=JSON.parse_string(JSON.stringify(record))
  var read=Book.read(sim.s)
  check(Book.valid(sim.s) and read.is_read_only() and read==record,"JSON round trip")
  for key in read:check(read[key] is int,"normalized "+key)
 sim.s.extensions[Book.KEY].left=4
 blocked(sim)
 for day in [0,-1,2.5,true,null,"2",INF,NAN]:
  var copy=before.duplicate(true)
  copy.day=day
  copy.extensions[Book.KEY]=p
  check(not Book.valid(copy) and not Book.ready(copy),"invalid current day")
 sim.s.extensions.erase(Book.KEY)
 sim.source="blocked"
 blocked(sim)
 sim.source="new"
 sim.choosing=true
 blocked(sim)

func puzzle():
 var sim=Life.new(false)
 sim.choose_start("solo")
 if not check(Book.start(sim) and Book.photo(sim),"reach courtyard"):return
 var first=sim.s.duplicate(true)
 for side in [-1,2,3]:check(not Book.turn(sim,side) and sim.s==first,"invalid side")
 for x in 4:
  for y in 4:
   var p=Book.read(sim.s)
   var before=sim.s.duplicate(true)
   check(p.left==(1+x)%4 and p.right==(3+y)%4 and sim.valid(sim.s),"independent dials")
   if p.left==0 and p.right==0:
    check(Book.unlock(sim) and Book.read(sim.s).stage==3,"only aligned sun opens the door")
    sim.s.merge(before,true)
   else:check(not Book.unlock(sim) and sim.s==before,"misaligned sun")
   check(Book.turn(sim,1),"advance right")
  check(Book.turn(sim,0),"advance left")
 check(sim.s==first,"full turns give no diary, reward or extra phrase")

func play(choice):
 var sim=Life.new(false)
 sim.choose_start("solo")
 var s=sim.s
 s.extensions.other={"home":17}
 var before=s.duplicate(true)
 var expected=0
 for op in ROUTE:
  if op=="claim":
   var sent=Book.read(s)
   check(sent.day==s.day and sent.choice==choice and not Book.ready(s),"cannot collect today")
   blocked(sim)
   check(sim.sleep_at(3) and s.diary.back().lines.count(Book.JOURNAL[3+choice])==1,"postcard in yesterday's diary")
   check(Book.ready(s) and sent==Book.read(s),"reply tomorrow")
   var unchanged=s.duplicate(true)
   for place in [-1,0,1,12,20,21,22]:
    if place!=[0,20][choice]:check(not Book.claim(sim,place) and s==unchanged,"wrong place")
  if op=="send":
   for key in before:
    if key not in ["extensions","today","done"]:check(s[key]==before[key],"unchanged "+key)
   for key in before.extensions:check(s.extensions[key]==before.extensions[key],"unchanged "+key)
   var unchanged=s.duplicate(true)
   for bad in [-1,2]:check(not Book.send(sim,bad) and s==unchanged,"invalid delivery")
  var allowed=["left","right"] if op in ["left","right"] else [op]
  if op=="unlock":allowed.append_array(["left","right"])
  blocked(sim,allowed)
  if not check(act(sim,op,choice),"advance "+op):return
  if op in ["left","right"]:continue
  var index=[0,1,2,3+choice,5+choice][expected]
  expected+=1
  var row=Book.Learning.bonus(s).get("sun-"+Book.EXPRESSIONS[index],[])
  check(row.slice(0,2)==Book.LINES[index] and Book.Learning.count_all(s)==expected,"expression "+op)
  check(s.today.count(Book.JOURNAL[index])==1 and s.done.count(Book.JOURNAL[index])==1,"one diary entry")
  check(Book.read(s).stage==expected and sim.valid(s),"valid stage "+op)
 blocked(sim)
 check(not Book.ready(s),"single postmark")
 var card=Book.read(s)
 s.day=100
 if not check(Legacy.inherit_home(sim) and Book.read(s)==Book.EMPTY,"fresh generation"):return
 check(sim.Daily.read(s).archive.back().memories.get(Book.KEY)==card,"postmark archived")
 for op in ROUTE:
  if op=="claim":s.day+=3
  check(act(sim,op,1-choice),"new generation "+op)
 check(Book.Learning.count_all(s)==7 and Book.read(s).choice==1-choice,"both endings learned")

func reload_progress(slot):
 var sim=Life.new(true,slot,true)
 if not check(sim.choose_start("solo"),"scratch save"):return
 for op in ROUTE:
  if op in ["right","claim"]:check(sim.sleep_at(3),"overnight "+op)
  var other=Life.new(false,slot)
  other.s.merge(sim.s.duplicate(true),true)
  other.local=true
  var before=other.s.duplicate(true)
  check(not act(other,op,1) and other.source=="blocked" and not other.saved and not other.dirty and other.s==before,"save rollback "+op)
  if not check(act(sim,op,1) and sim.saved,"save "+op):return
  var saved=Book.read(sim.s)
  sim=Life.new(true,slot)
  if not check(sim.source=="primary" and saved==Book.read(sim.s),"reload "+op):return
 # Damage the final checkpoint. Yesterday's card and today's reply survive.
 var data=JSON.parse_string(FileAccess.get_file_as_string(slot))
 data.state.extensions[Book.KEY].left=1
 var file=FileAccess.open(slot,FileAccess.WRITE)
 if not check(file!=null,"open scratch file"):return
 file.store_string(JSON.stringify(data))
 file.close()
 sim=Life.new(true,slot)
 if not check(sim.fallback and Book.ready(sim.s),"backup with pending reply"):return
 check(Book.claim(sim,20) and sim.saved and not sim.fallback,"recover postmark")
 sim=Life.new(true,slot)
 check(sim.source=="primary" and Book.read(sim.s).stage==5 and Book.Learning.count_all(sim.s)==5,"recovered once")
 blocked(sim)

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 validation()
 puzzle()
 for choice in 2:play(choice)
 var slot="user://qa-sun-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 var files=[slot,slot+".bak",slot+".writing"]
 for path in files:
  if not check(not FileAccess.file_exists(path),"unused slot"):
   quit(1)
   return
 reload_progress(slot)
 var dir=DirAccess.open("user://")
 for path in files:
  if FileAccess.file_exists(path):check(dir.remove(path)==OK,"scratch cleanup")
 print("Sun book: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

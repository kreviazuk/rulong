extends SceneTree

# --headless --audio-driver Dummy -s tools/dive_book_test.gd -- --smoke
const Life=preload("res://scripts/life.gd")
const Book=preload("res://scripts/features/dive_book.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const Legacy=preload("res://scripts/features/daily_legacy.gd")
const ROUTE=[3,6,0,4,1,2,7,5,8]
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL dive book ",label)
 return ok

func solo():
 var sim=Life.new(false)
 sim.choose_start("solo")
 return sim

func reject(sim,book):
 var copy=sim.s.duplicate(true)
 copy.extensions[Book.KEY]=book
 check(not Book.valid(copy) and not sim.valid(copy) and Book.count(copy)==0 and not Book.claimed(copy),"reject "+str(book))

func validation():
 var sim=solo()
 var s=sim.s
 var old=s.duplicate(true)
 old.erase("extensions")
 check(Book.valid(old) and sim.valid(old) and Book.start_zone(old)==0 and Book.count(old)==0,"legacy without extensions")
 var before=s.duplicate(true)
 check(Book.target(s,1)==3 and not Book.found(s,4) and Book.date(s,4)==0 and not Book.claimed(s) and s==before,"read without writing")
 var family=Life.new(false)
 family.choose_start("family")
 var other=family.s.duplicate(true)
 check(Book.capture(family,0,0)!="" and Book.claim(family)!="" and other==family.s,"family unchanged")
 reject(family,Book.EMPTY)
 sim.source="blocked"
 check(Book.capture(sim,0,0)!="" and Book.claim(sim)!="" and s==before,"blocked slot")
 sim.source="new"
 sim.choosing=true
 check(Book.capture(sim,0,0)!="" and Book.claim(sim)!="" and s==before,"unselected slot")
 sim.choosing=false
 for bad in [-1,9,true,false,null,.5,"0",INF,NAN]:
  check(not Book.found(s,bad) and Book.date(s,bad)==0 and Book.capture(sim,0,bad)!="" and s==before,"invalid id "+str(bad))
  check(Book.target(s,bad)==-1 and Book.capture(sim,bad,0)!="" and s==before,"invalid zone "+str(bad))
 check(Book.target(s,3)==-1 and Book.capture(sim,3,0)!="" and s==before,"unknown zone")
 for bad in [false,[],null,{},{"compass":0},{"dates":Book.EMPTY.dates},Book.EMPTY.merged({"extra":1})]:reject(sim,bad)
 for bad in [null,{},"",true,[],[1,1,1,1,1,1,1,1],[1,1,1,1,1,1,1,1,1,1]]:
  reject(sim,{"dates":bad,"compass":0})
 for bad in [-1,2,null,true,"1",.5,INF,NAN]:
  reject(sim,{"dates":[bad,0,0,0,0,0,0,0,0],"compass":0})
  reject(sim,{"dates":[1,1,1,1,1,1,1,1,1],"compass":bad})
 s.day=3
 reject(sim,{"dates":[0,0,0,2,1,0,0,0,0],"compass":0})
 reject(sim,{"dates":[1,1,1,1,1,1,1,1,3],"compass":2})
 # All 512 album layouts. Each zone independently allows just its first
 # zero, one, two or three photos. Opening the chest requires all nine.
 var layouts=0
 for mask in 512:
  var book=Book.EMPTY.duplicate(true)
  var legal=true
  for zone in 3:
   if ((mask>>(3*zone))&7) not in [0,1,3,7]:legal=false
  for id in 9:
   if mask&(1<<id):book.dates[id]=1
  s.extensions[Book.KEY]=book
  check(Book.valid(s)==legal and sim.valid(s)==legal,"photo layout "+str(mask))
  if legal:layouts+=1
  book.compass=3
  check(Book.valid(s)==(mask==511),"compass layout "+str(mask))
 check(layouts==64,"all legal layouts")
 s.extensions[Book.KEY].dates[0]=0
 before=s.duplicate(true)
 check(Book.capture(sim,0,0)!="" and Book.claim(sim)!="" and s==before,"do not overwrite an invalid album")

func explore():
 var sim=solo()
 var s=sim.s
 s.cash=0
 s.extensions.independent={"bag":["souvenir"]}
 var seen={}
 var targets=[0,3,6]
 check(Book.ROWS.size()==9 and Book.ZONES.size()==3,"three dive sites")
 for id in ROUTE:
  var zone=id/3
  var row=Book.ROWS[id]
  check(row.size()==6 and not row[2].to_lower().contains(row[0].to_lower()) and not row[3].contains(row[1]),"clue hides name "+str(id))
  check(row[4].begins_with("I ") and row[4].to_lower().contains(row[0].to_lower()),"caption names subject "+str(id))
  var before=s.duplicate(true)
  check(Book.claim(sim)!="" and s==before,"no early compass")
  for area in 3:
   check(Book.target(s,area)==targets[area],"next target "+str(area))
   for wrong in 9:
    if wrong!=targets[area]:
     check(Book.capture(sim,area,wrong)!="" and s==before,"reject missed shot %d/%d"%[area,wrong])
  if not check(Book.capture(sim,zone,id)=="" and sim.valid(s),"photo "+str(id)):return
  seen[id]=s.day
  targets[zone]=-1 if id%3==2 else id+1
  var first=0 if targets[0]!=-1 else (1 if targets[1]!=-1 else 2)
  check(Book.start_zone(s)==first and Book.count(s)==seen.size(),"resume at first unfinished site")
  check(s.cash==0 and s.time==before.time+5 and s.friends==before.friends and s.energy==before.energy,"five minutes per photo")
  check(Learning.count_all(s)==seen.size() and Learning.row(s,"dive-photo-%d"%id).slice(0,2)==row.slice(4,6),"one caption learned")
  var copy=JSON.parse_string(JSON.stringify(s))
  check(sim.valid(copy) and Book.target(copy,zone)==targets[zone] and Book.start_zone(copy)==first,"JSON recovery")
  for n in 9:
   check(Book.found(copy,n)==seen.has(n) and Book.date(copy,n)==seen.get(n,0),"original capture date "+str(n))
  if seen.size()==4:
   s.day=97
   check(Legacy.inherit_home(sim) and Book.count(s)==4 and not sim.Daily.read(s).archive.back().memories.has(Book.KEY),"family inherits partial collection")
  check(sim.sleep_at(3),"continue the next day")
 var before=s.duplicate(true)
 if not check(Book.claim(sim)=="" and Book.claimed(s) and sim.valid(s),"open chest"):return
 check(s.time==before.time and s.cash==before.cash and s.extensions.independent==before.extensions.independent and Learning.count_all(s)==9,"free keepsake stays in album")
 var done=s.duplicate(true)
 check(Book.claim(sim)!="" and Book.capture(sim,2,8)!="" and s==done,"no repeat after opening")
 s.day=205
 check(Legacy.inherit_home(sim) and Book.claimed(s) and Book.claim(sim)!="" and s.extensions[Book.KEY]==done.extensions[Book.KEY],"compass stays in family")

func round_trip(slot):
 var sim=Life.new(true,slot,true)
 if not check(sim.choose_start("solo"),"scratch save"):return
 sim.s.time=1435.
 var before=sim.s.duplicate(true)
 check(Book.capture(sim,0,0)!="" and sim.s==before,"no midnight overflow")
 sim.s.time=1434.5
 check(Book.capture(sim,0,0)!="" and sim.s.time==1434.5,"no truncated photo time after walking")
 sim.s.time=1434.
 if not check(Book.capture(sim,0.,0.)=="" and sim.s.time==1439 and sim.sleep_at(3),"last possible photo"):return
 for n in range(1,10):
  sim=Life.new(true,slot)
  if not check(sim.source=="primary" and Book.count(sim.s)==n and Book.date(sim.s,0)==1,"restore "+str(n)):return
  if n==4:
   sim.s.day=97
   if not check(Legacy.inherit_home(sim) and sim.saved,"pass on unfinished album"):return
   sim=Life.new(true,slot)
   check(sim.source=="primary" and Book.count(sim.s)==4 and Book.date(sim.s,3)==2 and Book.target(sim.s,1)==4,"resume inherited clues")
   check(Learning.count_all(sim.s)==4 and sim.Daily.read(sim.s).archive.size()==1,"first heir keeps photo captions")
  var replay=sim.s.duplicate(true)
  check(Book.capture(sim,0,0)!="" and sim.s==replay,"first date immutable")
  # Simulate another game instance creating the slot before this write.
  var other=Life.new(false,slot)
  other.s.merge(replay.duplicate(true),true)
  other.local=true
  var error=Book.claim(other) if n==9 else Book.capture(other,n/3,n)
  check(error!="" and not other.saved and other.s==replay and not other.dirty,"failed save rolls back "+str(n))
  if n<9:check(Book.capture(sim,n/3,n)=="" and sim.saved,"write photo "+str(n))
 sim.s.time=1439.
 check(Book.claim(sim)=="" and sim.saved and sim.s.time==1439,"free claim at midnight boundary")
 sim=Life.new(true,slot)
 if not check(sim.source=="primary" and Book.claimed(sim.s) and Book.claim(sim)!="","claim restored"):return
 sim.s.day=205
 if not check(Legacy.inherit_home(sim) and sim.saved,"pass on completed album"):return
 sim=Life.new(true,slot)
 check(sim.source=="primary" and sim.Daily.read(sim.s).archive.size()==2 and Book.claimed(sim.s) and Book.claim(sim)!="","second heir keeps one compass")
 check(Book.date(sim.s,0)==1 and Book.date(sim.s,3)==2 and Book.date(sim.s,8)==97 and Learning.count_all(sim.s)==9,"dates and captions survive both handovers")
 sim.save()
 var data=JSON.parse_string(FileAccess.get_file_as_string(slot))
 data.state.extensions[Book.KEY].dates[8]=0
 var file=FileAccess.open(slot,FileAccess.WRITE)
 if not check(file!=null,"open scratch primary"):return
 file.store_string(JSON.stringify(data))
 file.close()
 sim=Life.new(true,slot)
 check(sim.fallback and Book.claimed(sim.s) and Book.claim(sim)!="" and Book.date(sim.s,8)==97,"bad primary recovers completed album")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 validation()
 explore()
 var slot="user://qa-dive-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 var files=[slot,slot+".bak",slot+".writing"]
 for path in files:
  if not check(not FileAccess.file_exists(path),"unused scratch slot"):
   quit(1)
   return
 round_trip(slot)
 var dir=DirAccess.open("user://")
 for path in files:
  if FileAccess.file_exists(path):check(dir.remove(path)==OK,"scratch cleanup")
 print("Dive book: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

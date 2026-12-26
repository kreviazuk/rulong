extends RefCounted

const Learning=preload("res://scripts/features/learning_book.gd")
const LifePath=preload("res://scripts/features/life_path.gd")
const KEY="midnight"
const EMPTY={"boarded":false,"post":false,"cafe":false,"called":false,"home":false,"stamp":0,"rings":2}
const ANNOUNCEMENT_LINES=["The train to Bellwick leaves from","platform three at a quarter to midnight."]
const ANNOUNCEMENT=[ANNOUNCEMENT_LINES[0]+" "+ANNOUNCEMENT_LINES[1],"The Bellwick train leaves from platform 3 at 11:45 PM."]
const STAMPS=[
 ["Use the moon stamp for the return trip.","Use · moon · trip"],
 ["Use the star stamp for the return trip.","Use · star · trip"]]
const BELLS=[
 ["Ring the bell twice to call the train.","Ring · bell · train"],
 ["Ring the bell three times to call the train.","Ring · bell · train"]]
const RETURN=["There's my train! It's time to head home.","There's · train · home"]
const TICKET=["Can I keep this ticket as a souvenir?","Keep · ticket · souvenir"]
const JOURNAL={
 "board":"I took the last train to Bellwick from platform three at 11:45 p.m.",
 "summon":"I picked the right stamp and rang the bell. My train pulled in!",
 "home":"I made it home from Bellwick with a souvenir ticket."}

static func _solo(s):
 var ext=s.get("extensions")
 return ext is Dictionary and LifePath.valid(ext) and LifePath.is_solo(s) and Learning.integer(s.get("day"),1,INF)

static func valid(s):
 var ext=s.get("extensions",{})
 if not ext is Dictionary:return false
 if not ext.has(KEY):return true
 var p=ext[KEY]
 if not _solo(s) or not p is Dictionary or p.size()!=EMPTY.size():return false
 for key in ["boarded","post","cafe","called","home"]:
  if not p.get(key) is bool:return false
 if not Learning.integer(p.get("stamp"),0,1) or not Learning.integer(p.get("rings"),2,3):return false
 if not p.boarded:return not (p.post or p.cafe or p.called or p.home) and p.stamp==0 and p.rings==2
 if p.called and not (p.post and p.cafe):return false
 return not p.home or p.called

static func read(s):
 var ext=s.get("extensions",{})
 if not ext is Dictionary or not ext.has(KEY) or not valid(s):return EMPTY
 var p=ext[KEY].duplicate()
 p.stamp=int(p.stamp)
 p.rings=int(p.rings)
 p.make_read_only()
 return p

static func line(p,op:String):
 match op:
  "board":return ANNOUNCEMENT
  "post":return STAMPS[int(p.stamp)]
  "cafe":return BELLS[int(p.rings)-2]
  "summon":return RETURN
  "home":return TICKET
 return []

# Only the model clock moves. The two clues are drawn once, independently
# of the global RNG, and travel with the save even if the player sleeps.
static func board(sim,platform:int,minutes:int)->bool:
 var s=sim.s
 if platform!=3 or minutes!=1425 or not _solo(s) or not valid(s) or read(s).boarded:return false
 var seasons=s.extensions.get("seasons",{})
 if not seasons is Dictionary or not Learning.integer(seasons.get("seed",1),1,2147483647):return false
 var rng=RandomNumberGenerator.new()
 rng.seed=int(seasons.get("seed",1))+int(s.day)*1093
 var p=EMPTY.duplicate()
 p.boarded=true
 p.stamp=rng.randi_range(0,1)
 p.rings=rng.randi_range(2,3)
 return _record(sim,p,"board")

static func clue(sim,op:String)->bool:
 var p=read(sim.s).duplicate()
 if op not in ["post","cafe"] or not p.boarded or p[op]:return false
 p[op]=true
 return _record(sim,p,op)

static func summon(sim,stamp:int,rings:int)->bool:
 var p=read(sim.s).duplicate()
 if not p.post or not p.cafe or p.called or stamp!=p.stamp or rings!=p.rings:return false
 p.called=true
 return _record(sim,p,"summon")

static func home(sim)->bool:
 var p=read(sim.s).duplicate()
 if not p.called or p.home:return false
 p.home=true
 return _record(sim,p,"home")

static func _record(sim,p,op):
 if sim.source=="blocked" or sim.choosing:return false
 var s=sim.s
 var before=s.duplicate(true) if sim.local else {}
 var dirty=sim.dirty
 s.extensions[KEY]=p
 var answer=line(p,op)
 # Expressions outlive a generation. Keep both possible clues learnable.
 var id="midnight-"+op
 if op=="post":id+="-"+str(p.stamp)
 if op=="cafe":id+="-"+str(p.rings)
 Learning.lock_in(sim,id,answer[0],answer[1])
 sim.event(JOURNAL.get(op,answer[0]))
 sim.save()
 if sim.local and not sim.saved:
  s.merge(before,true)
  sim.dirty=dirty
  return false
 return true

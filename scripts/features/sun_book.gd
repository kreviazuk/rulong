extends RefCounted

const Learning=preload("res://scripts/features/learning_book.gd")
const LifePath=preload("res://scripts/features/life_path.gd")
const KEY="sun"
const EMPTY={"stage":0,"left":0,"right":0,"choice":-1,"day":0}
const PLACES=[0,20]
const LINES=[
 ["Look east from the red flag.","Face east at the red flag."],
 ["I can see the golden tip!","There's the golden tip!"],
 ["The old post office is open!","The old post office is open!"],
 ["I'll mail it back to the cafe.","I'll send it to the café."],
 ["I'll leave it for the next hiker.","I'll leave it for another hiker."],
 ["Your photo's up on our cafe wall!","Your photo is up in the café!"],
 ["I found your card just as the sun came up!","I found your card at sunrise!"]]
const EXPRESSIONS=["east","tip","open","mail","leave","wall","sunrise"]
const JOURNAL=[
 "Mia found a torn postcard in an old coffee tin. It said to look east from the red flag.",
 "I lined up the golden tip of the pyramid and took the missing photo.",
 "I matched the two halves of the sun and found our old post office.",
 "I mailed the postcard back to the cafe.",
 "I left the postcard for the next hiker.",
 "Mia put my photo on the cafe wall. I kept the sun postmark.",
 "A hiker left me a message in the summit logbook. I kept the sun postmark."]

static func _solo(s):
 var ext=s.get("extensions")
 return ext is Dictionary and LifePath.valid(ext) and LifePath.is_solo(s) and Learning.integer(s.get("day"),1,INF)

static func valid(s):
 var ext=s.get("extensions",{})
 if not ext is Dictionary:return false
 if not ext.has(KEY):return true
 var p=ext[KEY]
 if not _solo(s) or not p is Dictionary or p.size()!=EMPTY.size():return false
 if not Learning.integer(p.get("stage"),0,5):return false
 if not Learning.integer(p.get("left"),0,3) or not Learning.integer(p.get("right"),0,3):return false
 if not Learning.integer(p.get("choice"),-1,1) or not Learning.integer(p.get("day"),0,s.day):return false
 if p.stage!=2 and (p.left!=0 or p.right!=0):return false
 if p.stage<4:return p.choice==-1 and p.day==0
 return p.choice>=0 and p.day>0 and (p.stage==4 or s.day>p.day)

static func read(s):
 var ext=s.get("extensions",{})
 if not ext is Dictionary or not ext.has(KEY) or not valid(s):return EMPTY
 var p=ext[KEY].duplicate()
 for key in EMPTY:p[key]=int(p[key])
 p.make_read_only()
 return p

static func start(sim)->bool:
 if not _solo(sim.s) or not valid(sim.s) or read(sim.s).stage!=0:return false
 return _record(sim,EMPTY.duplicate(),0)

static func photo(sim)->bool:
 var p=read(sim.s).duplicate()
 if p.stage!=1:return false
 p.left=1
 p.right=3
 return _record(sim,p,1)

static func turn(sim,side:int)->bool:
 var p=read(sim.s).duplicate()
 if p.stage!=2 or side not in [0,1]:return false
 var key="left" if side==0 else "right"
 p[key]=(p[key]+1)%4
 return _record(sim,p)

static func unlock(sim)->bool:
 var p=read(sim.s).duplicate()
 if p.stage!=2 or p.left!=0 or p.right!=0:return false
 return _record(sim,p,2)

static func send(sim,choice:int)->bool:
 var p=read(sim.s).duplicate()
 if p.stage!=3 or choice not in [0,1]:return false
 p.choice=choice
 p.day=int(sim.s.day)
 return _record(sim,p,3+choice)

static func ready(s)->bool:
 var p=read(s)
 return p.stage==4 and s.day>p.day

static func claim(sim,place:int)->bool:
 if not ready(sim.s):return false
 var p=read(sim.s).duplicate()
 if place!=PLACES[p.choice]:return false
 return _record(sim,p,5+p.choice)

# Every quarter-turn is a checkpoint. Only story milestones add a sentence
# and a diary entry. Stage 5 is the postmark, independent of the chosen route.
static func _record(sim,p,line:int=-1)->bool:
 if sim.source=="blocked" or sim.choosing:return false
 var s=sim.s
 var before=s.duplicate(true) if sim.local else {}
 var dirty=sim.dirty
 s.extensions[KEY]=p
 sim.dirty=true
 if line>=0:
  p.stage+=1
  Learning.lock_in(sim,"sun-"+EXPRESSIONS[line],LINES[line][0],LINES[line][1])
  sim.event(JOURNAL[line])
 sim.save()
 if sim.local and not sim.saved:
  s.merge(before,true)
  sim.dirty=dirty
  return false
 return true

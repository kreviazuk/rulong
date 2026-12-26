extends RefCounted

const Learning=preload("res://scripts/features/learning_book.gd")
const LifePath=preload("res://scripts/features/life_path.gd")
const KEY="handover"
const EMPTY={"started":false,"deli":false,"travel":false,"solved":false,"ending":-1,"day":0,"thanks":false}
const ANSWERS={
 "start":["Got a minute after your shift?","Got · minute · shift"],
 "deli":["He asked you to save six bento boxes.","Asked · save · boxes"],
 "travel":["The last ferry gets in at 9:10 p.m.","Last · ferry · m"],
 "solve":["To find out why your crew misses dinner.","Find · out · dinner"],
 "reserve":["Let's hold six meals at the counter.","Hold · six · counter"],
 "deliver":["Let's take six meals to the pier.","Six · meals · pier"],
 "thanks":["I'll keep this little paper boat.","Keep · little · boat"]}
const JOURNAL={
 "start":"I met Reed at the counter at shift change.",
 "deli":"Reed asked Tess to save six bento boxes. The deli closes at 9 p.m.",
 "travel":"Finn showed me the ferry schedule. The last boat gets in at 9:10 p.m.",
 "solve":"Reed took a shift to find out why his crew kept missing dinner.",
 "reserve":"We saved six meals for the crew at the counter.",
 "deliver":"We sent six meals to the pier for the crew.",
 "thanks":"The crew sent me a thank-you note and a little paper boat."}

static func _solo(s):
 return s.has("extensions") and LifePath.valid(s.extensions) and LifePath.is_solo(s) and Learning.integer(s.get("day"),1,INF)

static func valid(s):
 var ext=s.get("extensions",{})
 if not ext is Dictionary:return false
 if not ext.has(KEY):return true
 if not _solo(s):return false
 var p=ext[KEY]
 if not p is Dictionary or p.size()!=EMPTY.size():return false
 for key in ["started","deli","travel","solved","thanks"]:
  if not p.get(key) is bool:return false
 if not Learning.integer(p.get("ending"),-1,1) or not Learning.integer(p.get("day"),0,s.day):return false
 if not p.started:return p==EMPTY
 if p.solved and not (p.deli and p.travel):return false
 if p.ending<0:return p.day==0 and not p.thanks
 return p.solved and p.day>0 and (not p.thanks or s.day>p.day)

# UI reads never create an extension or hand out a writable save reference.
static func read(s):
 var ext=s.get("extensions",{})
 if not ext is Dictionary or not ext.has(KEY) or not valid(s):return EMPTY
 var p=ext[KEY].duplicate()
 p.ending=int(p.ending)
 p.day=int(p.day)
 p.make_read_only()
 return p

static func boat(s):return read(s).thanks

static func act(sim,op:String)->bool:
 var s=sim.s
 if op not in ANSWERS or sim.source=="blocked" or not valid(s) or not _solo(s):return false
 var p=s.extensions.get(KEY,EMPTY).duplicate()
 match op:
  "start":
   if p.started:return false
   p.started=true
  "deli","travel":
   if not p.started or p[op]:return false
   p[op]=true
  "solve":
   if not p.deli or not p.travel or p.solved:return false
   p.solved=true
  "reserve","deliver":
   if not p.solved or p.ending>=0:return false
   p.ending=0 if op=="reserve" else 1
   p.day=int(s.day)
  "thanks":
   if p.ending<0 or p.thanks or s.day<=p.day:return false
   p.thanks=true
 # The route, journal and expression belong to the same checkpoint.
 var before=s.duplicate(true) if sim.local else {}
 s.extensions[KEY]=p
 var answer=ANSWERS[op]
 Learning.lock_in(sim,"handover-"+op,answer[0],answer[1])
 sim.event(JOURNAL[op])
 sim.save()
 if sim.local and not sim.saved:
  s.merge(before,true)
  return false
 return true

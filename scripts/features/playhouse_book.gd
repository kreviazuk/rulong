extends RefCounted

# A production uses its first performance date, cast and ending forever.
# Encores can earn missing stars and alternate endings but no more income.
const Family=preload("res://scripts/features/ruby_book.gd")
const PLAYS=["meadow","forest","castle","market","island","train","stars"]
const MINUTES=20
const ALL=7
const STEPS=["prop","say","end"]
const CAST=["together","solo"]
static var shows=JSON.parse_string(FileAccess.get_file_as_string("res://data/plays.json"))
var family=Family.new()

static func integer(n):
 return (n is int or n is float) and is_finite(n) and n>=0 and int(n)==n
static func valid(d,today):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if not integer(today) or not d.get("record") is Dictionary or not d.get("pending") is Dictionary:return false
 if not d.get("order") is Array or d.order.size()!=d.record.size():return false
 var last=0
 var ids=[]
 for id in d.order:
  if id not in PLAYS or id in ids:return false
  ids.append(id)
  var r=d.record.get(id)
  if not r is Dictionary or r.get("cast") not in CAST or not r.get("debut") is bool:return false
  for key in ["day","stars","ending","seen","visits"]:
   if not integer(r.get(key)):return false
  if r.day<1 or r.day<last or r.day>today or r.stars>ALL or r.ending>1:return false
  if r.visits<1 or r.seen>3 or not (int(r.seen)&(1<<int(r.ending))):return false
  if r.seen==3 and r.visits<2:return false
  last=r.day
 for id in d.pending:
  var p=d.pending[id]
  if id not in PLAYS or id in ids or not p is Dictionary or p.get("cast") not in CAST or p.get("id")!=id:return false
  if p.get("language") not in ["cn","en","audio"] or p.get("phase") not in STEPS or not p.get("debut") is bool:return false
  for key in ["started","i","stars"]:
   if not integer(p.get(key)):return false
  if p.started<1 or p.started>today or p.i>3 or (p.i==3)!=(p.phase=="end") or p.stars>ALL:return false
  if (int(p.stars)>>(1+int(p.i)))!=(ALL>>(1+int(p.i))):return false
 return true

func read(sim):return sim.s.extensions.get("playhouse",{})
func state(sim):
 var d=sim.extension_state("playhouse")
 if d.is_empty():d.merge({"record":{},"pending":{},"order":[]})
 return d
func records(sim):return read(sim).get("record",{})
func pending(sim):return read(sim).get("pending",{})
func record(sim,id):return records(sim).get(id,{})
func star_count(mask):
 var result=0
 for i in 3:result+=(int(mask)>>i)&1
 return result
func stats(sim):
 var stars=0
 var endings=0
 var weak=0
 for row in records(sim).values():
  stars+=star_count(row.stars)
  endings+=star_count(row.seen)
  weak+=int(row.stars!=ALL)
 return {"tickets":records(sim).size(),"stars":stars,"endings":endings,"weak":weak}
func family_counts(sim):
 var d=family.read(sim)
 var solo=int(d.get("solo",0))
 return {"solo":solo,"together":int(d.get("total",0))-solo}
func director(sim):
 # The most recent week's distinct activities influence the next opening.
 var bias=0
 for r in family.records(sim).values():
  if r.day>sim.s.day-7:bias+=1 if r.branch=="solo" else -1
 if bias==0:
  var counts=family_counts(sim)
  bias=counts.solo-counts.together
 return "solo" if bias>0 else "together"
func cast_for(sim,id):
 if records(sim).has(id):return record(sim,id).cast
 if pending(sim).has(id):return pending(sim)[id].cast
 return director(sim)
func unlock(sim,id):
 var n=PLAYS.find(id)
 if n<0:return false
 if n==0 or pending(sim).has(id) or records(sim).has(id) or records(sim).size()>=n:return true
 return family_counts(sim)[CAST[(n-1)%2]]>=(n+1)/2
func condition(sim,id):
 var n=PLAYS.find(id)
 if n<1:return ""
 var role=CAST[(n-1)%2]
 var times=(n+1)/2
 var route="Together" if role=="together" else "Solo"
 return "Choose %s %d / %d times or earn %d tickets."%[route,mini(times,family_counts(sim)[role]),times,n]
func next_show(sim):
 for id in PLAYS:
  if pending(sim).has(id):return id
 for id in PLAYS:
  if unlock(sim,id) and not records(sim).has(id):return id
 for id in PLAYS:
  if record(sim,id).stars!=ALL or record(sim,id).seen!=3:return id
 return PLAYS[0]
func yesterday(sim):
 var result=[]
 for id in read(sim).get("order",[]):
  if record(sim,id).day==sim.s.day-1:result.append(id)
 return result
func begin(sim,id,language):
 if not unlock(sim,id) or language not in ["cn","en","audio"]:return {}
 var repeat=records(sim).has(id)
 if not repeat and sim.s.time>1439-MINUTES:return {}
 if pending(sim).has(id):return pending(sim)[id]
 var p={"id":id,"i":0,"phase":"prop","stars":ALL,"cast":cast_for(sim,id),"started":sim.s.day,"language":language}
 p.debut=record(sim,id).debut if repeat else family.records(sim).is_empty()
 if not repeat:state(sim).pending[id]=p
 return p
func miss(p):
 if p.phase not in ["prop","say"]:return
 p.stars=int(p.stars)&~(1<<int(p.i))
func place(id,p,item,spot):
 if p.get("id")!=id or p.get("phase")!="prop" or id not in PLAYS:return false
 var cue=shows[id].cues[int(p.i)]
 if item!=cue.item or spot!=cue.spot:
  miss(p)
  return false
 p.phase="say"
 return true
func speak_line(id,p,pieces):
 if p.get("id")!=id or p.get("phase")!="say" or id not in PLAYS:return false
 if pieces!=range(shows[id].cues[int(p.i)].reply.size()):
  miss(p)
  return false
 p.i+=1
 p.phase="end" if p.i==3 else "prop"
 return true
func finish(sim,id,p,ending,repeat):
 if id not in PLAYS or p.get("id")!=id or ending not in [0,1] or p.get("phase")!="end" or p.get("i")!=3:return {}
 if repeat!=records(sim).has(id):return {}
 var r=record(sim,id)
 var fresh=not repeat
 if fresh:
  if pending(sim).get(id)!=p or sim.s.time>1439-MINUTES:return {}
  r={"day":sim.s.day,"ending":ending,"stars":0,"visits":0,"cast":p.cast,"debut":p.debut,"seen":0}
  var d=state(sim)
  d.order.append(id)
  d.record[id]=r
  d.pending.erase(id)
 var bonus=0
 var bond=0
 if fresh:
  bonus=18
  var old=sim.greet(16)
  sim.reward(16,3)
  bond=sim.greet(16)-old
  sim.s.xp+=bonus
  sim.advance(MINUTES)
  sim.event("Ruby and I put on a play called "+shows[id].name+".")
 var before=star_count(r.stars)
 var new_ending=not (int(r.seen)&(1<<ending))
 r.seen=int(r.seen)|(1<<ending)
 r.stars=int(r.stars)|int(p.stars)
 r.visits+=1
 p.phase="done"
 return {"id":id,"ending":ending,"first":fresh,"new_ending":new_ending,"cast":r.cast,
  "stars":int(p.stars),"gained":star_count(r.stars)-before,"xp":bonus,"bond":bond}

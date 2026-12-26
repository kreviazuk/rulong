extends RefCounted

const KEY="pool_legend"
const Learning=preload("res://scripts/features/learning_book.gd")
const Path=preload("res://scripts/features/life_path.gd")
const INVITE=["Want to play pool at the arcade?","Play · pool · arcade"]
const LESSONS=preload("res://scripts/features/legend_shots.gd").CALLS
const CHALK="I took home Walter's blue chalk."

static func read(s):
 return s.get("extensions",{}).get(KEY,{})

# The invitation unlocks shot one. Each cleared shot unlocks exactly one
# new step. The last record doubles as the permanent keepsake flag.
static func stage(s):
 var r=read(s)
 return 0 if r.is_empty() else 1+r.cleared.size()

static func chalk(s):
 return stage(s)==LESSONS.size()+1

static func valid(s):
 if not s.get("extensions",{}).has(KEY):return true
 var r=read(s)
 if not Path.is_solo(s) or not r is Dictionary or r.size()!=2:return false
 if not Learning.integer(r.get("day"),1,s.day):return false
 if not r.get("cleared") is Array or r.cleared.size()>LESSONS.size():return false
 for entry in r.cleared:
  if not entry is Dictionary or entry.size()!=2 or not entry.get("assisted") is bool:return false
  if not Learning.integer(entry.get("shots"),1,2147483647):return false
 return true

static func invite(sim):
 if not sim.is_solo() or sim.s.extensions.has(KEY):return false
 sim.s.extensions[KEY]={"day":sim.s.day,"cleared":[]}
 Learning.lock_in(sim,"legend-invite",INVITE[0],INVITE[1])
 sim.event("I invited Walter to play pool at Maple Arcade.")
 sim.save()
 return true

static func pass_shot(sim,index:int,shots:int,assisted:bool):
 if not sim.is_solo() or index not in range(LESSONS.size()) or stage(sim.s)!=index+1:return false
 if shots<1 or shots>2147483647:return false
 var r=read(sim.s)
 r.day=sim.s.day
 r.cleared.append({"shots":shots,"assisted":assisted})
 var line=LESSONS[index]
 Learning.lock_in(sim,"legend-shot-"+str(index),line[0],line[1])
 if chalk(sim.s):
  sim.Daily.benefit(sim,{},"sport",2)
  sim.event(CHALK)
 sim.dirty=true
 sim.save()
 return true

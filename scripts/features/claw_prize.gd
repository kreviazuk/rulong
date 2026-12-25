extends RefCounted

const KEY="claw_prize"
const Path=preload("res://scripts/features/life_path.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const QUESTION=["Where will you put it?","你打算把它放在哪儿？"]
const LINES=[
 ["On the shelf by my bed.","放在床边的架子上。"],
 ["Right next to my pillow.","就放在我的枕头旁边。"]]

static func owned(s):
 var data=s.get("extensions",{}).get(KEY)
 return data is Dictionary and data.get("fox") is bool and data.fox

static func valid(s):
 if not s.get("extensions",{}).has(KEY):return true
 return Path.is_solo(s) and owned(s) and s.extensions[KEY].size()==1

# Only the physical landing in the bin calls this. A saved trophy belongs
# to the household, even before the player rents their first apartment.
static func award(sim):
 if not sim.is_solo() or owned(sim.s):return false
 sim.extension_state(KEY).fox=true
 sim.event("I won a maple fox at the arcade.")
 sim.save()
 return true

static func answer(sim,i):
 if i not in range(LINES.size()) or not owned(sim.s):return
 Learning.lock_in(sim,"arcade-where",QUESTION[0],QUESTION[1])
 Learning.lock_in(sim,"arcade-fox-"+str(i),LINES[i][0],LINES[i][1])
 sim.save()

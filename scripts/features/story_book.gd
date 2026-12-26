extends RefCounted
# A story can be paused independently of the others. Save story and route IDs,
# never the order on the shelf or the position of an answer in the shuffled list.
var catalog=JSON.parse_string(FileAccess.get_file_as_string("res://data/stories.json"))
var stories={}
var routes={}
func _init():configure(true)

# Rebuild only the visible catalogue. Saved branches remain keyed by their original IDs.
func configure(family):
 stories=catalog.duplicate()
 if not family:
  for key in stories.keys():
   if stories[key].who==16:stories.erase(key)
  if stories.has("capsule") and stories.capsule.routes.has("letters"):
   stories.capsule=stories.capsule.duplicate(true)
   stories.capsule.routes.letters.reaction=["Me? I still remember my old desk! Pass me a pen.","Still · remember · pen"]
 routes.clear()
 for id in stories:
  for branch in stories[id].routes:
   routes[code(id,branch)]=[id,branch]

static func code(id,branch):return id+"."+branch

# HUD and room menus run before a player opts in. Never allocate a story save on a read.
func read(g):
 return g.s.extensions.get("stories",{})
func state(g):
 var s=g.sim.extension_state("stories")
 for key in ["pending","collected","echo"]:
  if not s.get(key) is Dictionary:s[key]={}
 return s

func pending(g,id):
 var record=read(g).get("pending",{}).get(id)
 if record is Dictionary and stories.has(id) and stories[id].routes.has(record.get("branch","")):
  return record
 return {}

func active(g):
 var s=read(g)
 var id=s.get("current","")
 if stories.has(id) and not pending(g,id).is_empty():return id
 for other in s.get("pending",{}):
  if not pending(g,other).is_empty():return other
 return ""

func target(g,id):
 var r=pending(g,id)
 if r.is_empty():return stories[id].start
 var route=stories[id].routes[r.branch]
 return route.end if r.get("found")==true else route.find

func saved(g,key):
 var record=read(g).get("collected",{}).get(key)
 if record is Dictionary and routes.has(key) and (record.get("day") is int or record.get("day") is float):
  return record
 return {}

func count(g,id=""):
 var total=0
 for k in routes:
  if (id=="" or routes[k][0]==id) and not saved(g,k).is_empty():total+=1
 return total

func choose(g,id,branch):
 if not stories.has(id) or not stories[id].routes.has(branch):return false
 if g.venues.key_at(g.room)!=stories[id].start or not pending(g,id).is_empty():return false
 var s=state(g)
 s.pending[id]={"branch":branch,"found":false}
 s.current=id
 g.venues.emit_event(g,"story_chosen",{"story":id,"branch":branch})
 g.sim.save()
 return true

func collect(g,id,branch):
 var record=pending(g,id)
 if record.is_empty() or record.branch!=branch or record.get("found")==true:return false
 var route=stories[id].routes[branch]
 if g.venues.key_at(g.room)!=route.find:return false
 record.found=true
 state(g).current=id
 g.venues.emit_event(g,"story_item",{"story":id,"branch":branch,"item":route.items[0]})
 g.sim.save()
 return true

# Return null on a stale delivery, false on a replay and true on first completion.
func deliver(g,id,branch,clean):
 var record=pending(g,id)
 if record.is_empty() or record.branch!=branch or record.get("found")!=true:return null
 var route=stories[id].routes[branch]
 if g.venues.key_at(g.room)!=route.end:return null
 var s=state(g)
 var key=code(id,branch)
 var first=saved(g,key).is_empty()
 s.pending.erase(id)
 if first:
  s.collected[key]={"day":g.s.day,"clean":clean,"reviews":0}
  g.s.xp+=20
  g.sim.reward(int(route.to),3)
  if route.to!=stories[id].who:g.sim.reward(int(stories[id].who),2)
 elif clean:s.collected[key].clean=true
 s.echo[route.end]=key
 s.last=key
 g.sim.advance(15)
 g.sim.event(route.diary)
 g.venues.emit_event(g,"story_completed",{"story":id,"branch":branch,"item":route.items[0],"first":first,"clean":clean})
 g.sim.save()
 return first

func rehearse(g,key,clean):
 var saved_route=saved(g,key)
 if saved_route.is_empty():return
 if clean:saved_route.clean=true
 saved_route.reviews=int(saved_route.get("reviews",0))+1
 g.venues.emit_event(g,"story_reviewed",{"code":key,"clean":clean})
 g.sim.save()

func greeting(g,place):
 var key=read(g).get("echo",{}).get(place,"")
 if saved(g,key).is_empty():return []
 var pair=routes[key]
 var route=stories[pair[0]].routes[pair[1]]
 return route.after if route.end==place else []

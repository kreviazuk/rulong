extends RefCounted

# Only a finished watch followed by a successful tow creates an invitation.
# The bulletin is derived from dates, so reading a paper never writes a save.
const Save=preload("res://scripts/features/solo_save.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const Pier=preload("res://scripts/features/breakwater/story.gd")
const KEY="harbor_dispatch"
const DINER=11
const OSCAR=12
const INVITE="Join the rescue crew for dinner"
const LINE="We saved you a seat. Dinner's on us!"
const MARKET=[
 "Mia pours the market's first coffee",
 "Family stalls stay on the pier",
 "Pier vendors sign a one-season lease",
 "Pier vote gives Holt a soup cart"]
const CREW="Sunset Diner hosts the rescue crew"

static func valid(s)->bool:
 var ext=s.get("extensions",{})
 if not ext is Dictionary:return false
 if not ext.has(KEY):return true
 var d=ext[KEY]
 if not d is Dictionary or not Learning.integer(d.get("watch"),1,s.day):return false
 for k in d:
  if k not in ["watch","tow","meal"]:return false
 if not d.has("tow"):return not d.has("meal")
 if not Learning.integer(d.tow,d.watch,s.day):return false
 return not d.has("meal") or Learning.integer(d.meal,d.tow+1,s.day)

static func pending(s)->bool:
 var d=s.get("extensions",{}).get(KEY,{})
 return d.has("watch") and not d.has("tow")

static func invited(s)->bool:
 var d=s.get("extensions",{}).get(KEY,{})
 return d.has("tow") and s.day>d.tow and not d.has("meal")

static func record(sim,key):
 var s=sim.s
 if key=="beacon" and not s.extensions.has(KEY):
  s.extensions[KEY]={"watch":int(s.day)}
  sim.event("After my watch, the keeper asked me to help the rescue crew at Lantern Quay.")
 elif key=="rescue" and pending(s):
  s.extensions[KEY].tow=int(s.day)
  sim.event("We towed the boat home. Oscar invited the crew to Sunset Diner tomorrow.")

static func editions(s,rows:Array,archive:bool)->Array:
 var stories=[]
 var tow=s.get("extensions",{}).get(KEY,{}).get("tow")
 if tow!=null:stories.append([int(tow)+1,CREW])
 var ending=Pier.outcome(s)
 if ending>=0:stories.append([int(s.extensions[Pier.KEY].get("settled",1))+1,MARKET[ending]])
 var result=[]
 for story in stories:
  if s.day==story[0] or (archive and s.day>story[0]):
   result.append(story if archive else "Day %d    %s"%story)
 if result.is_empty():return rows
 if archive:
  result.append_array(rows)
  result.sort_custom(func(a,b):return a[0]>b[0])
 else:result.append_array(rows)
 return result

func register(v):
 v.add_action("diner","crew",INVITE,dinner,available,true)

func available(g):
 return g.sim.is_solo() and invited(g.s) and g.StoreHours.is_open(DINER,g.s.time)

func dinner(g):
 if g.page!="site" or g.room!=DINER or not available(g):return
 var ok=Save.commit(g.sim,func():
  g.s.extensions[KEY].meal=int(g.s.day)
  g.sim.advance(28,-45)
  g.Life.Daily.benefit(g.sim,{"hunger":60,"fun":8})
  g.sim.reward(OSCAR,2)
  g.sim.event("I shared dinner with Oscar and the rescue crew.")
 )
 if not ok:
  g.notice("没能保存，座位还给你留着。" if g.language.chinese else "Couldn't save. Your seat is still here.")
  return
 g.say_english(LINE)
 g.feedback=LINE
 g.feedback_target="site"
 g.display("result")

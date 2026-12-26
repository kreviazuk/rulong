extends RefCounted

const Book=preload("res://scripts/features/handover_book.gd")
const AFTER={"start":"brief","deli":"tess_note","travel":"finn_note","solve":"truth",
 "reserve":"plan","deliver":"plan","thanks":"boat"}
const CLUES={
 "tess":["A dozen is twelve. How many is half?","Dozen · twelve · half"],
 "finn":["Ten past nine means after nine.","Ten · past · after"],
 "reason":["Compare the closing time with the last ferry.","Compare · closing · ferry"]}
const LINES={
 "meet":["Just handing over the till. Do I know you?","Handing · till · know"],
 "recognize":["The missing millionaire? That's me. I traded my suit for an apron.","Missing · millionaire · apron"],
 "before":["See that new cashier? I know him from the ferry. Ask him about his pin.","See · new · pin"],
 "brief":["I came to check something our reports missed. Talk to Tess and Finn.","Came · check · finn"],
 "tess":["We close the deli at nine. Reed asked me to keep half a dozen bentos aside.","Close · deli · aside"],
 "finn":["I showed Reed the timetable. The last ferry docks at ten past nine at night.","Showed · reed · night"],
 "tess_note":["Six boxes, all with different names. I pack up at nine every night.","Six · boxes · night"],
 "finn_note":["The crew can't leave until everyone is off the boat. That's after 9:10 p.m.","Crew · can't · m"],
 "reason":["Think of the six names and the last ferry. Why did I take this job?","Think · six · job"],
 "truth":["Our report said 'sold out'. It never counted the six people who went home hungry.","Report · said · hungry"],
 "choice":["I worked one shift and saw the empty shelf myself. How can we get them supper?","Worked · shift · supper"],
 "boat":["They folded their note into a little boat. It's yours to keep.","Folded · their · keep"]}
const ENDINGS=[
 ["I'll put their names on the bags. Come back tomorrow and see how it went.","Put · their · went"],
 ["I'll meet the boat with a cart. Come back tomorrow and see how it went.","Meet · boat · went"]]
const LETTERS=[
 ["Six bags with our names on them. For once, nobody had to race the clock. Thank you!","Six · bags · clock"],
 ["Reed was waiting on the pier with six hot meals. We ate under the stars. Thank you!","Reed · waiting · stars"]]
const GO=[
 ["to_reed",["Walk to Reed at the counter","Walk · reed · counter"]],
 ["to_tess",["Find Tess at the deli","Find Tess at the deli"]],
 ["to_finn",["Find Finn in Travel","Find Finn in Travel"]]]
const LEAVE=["close",["See you later.","See you soon."]]

static func entry(p,who,day):
 if who==1:return "before" if not p.started else ("tess_note" if p.deli else "tess")
 if who==2:return "before" if not p.started else ("finn_note" if p.travel else "finn")
 if not p.started:return "meet"
 if p.thanks:return "boat"
 if p.ending>=0:return "letter" if day>p.day else "plan"
 if p.solved:return "truth"
 return "reason" if p.deli and p.travel else "brief"

static func speech(scene,p):
 if scene=="plan":return ENDINGS[p.ending]
 if scene=="letter":return LETTERS[p.ending]
 return LINES[scene]

static func answer(op):
 return [op,Book.ANSWERS[op]]

static func options(scene,p):
 match scene:
  "meet":return [["recognize",["Wait, you own Bay Ferries!","Wait · own · ferries"]],LEAVE]
  "recognize":return [answer("start"),LEAVE]
  "before":return [GO[0],LEAVE]
  "brief":
   var routes=[]
   if not p.deli:routes.append(GO[1])
   if not p.travel:routes.append(GO[2])
   return routes
  "tess":return [
   ["miss2",["He only needs two bento boxes.","Only · needs · boxes"]],
   answer("deli"),
   ["miss12",["He asked for a full dozen.","Asked · full · dozen"]]]
  "finn":return [
   ["miss50",["It gets in at 8:50 p.m.","Gets · 8:50 · m"]],
   ["miss9",["It docks at nine sharp.","Docks · nine · sharp"]],
   answer("travel")]
  "tess_note","finn_note":
   var next=0 if p.deli and p.travel else (2 if p.deli else 1)
   return [GO[next],LEAVE]
  "reason":return [
   ["miss_job",["You wanted to hire a new cook.","Wanted · hire · cook"]],
   answer("solve"),
   ["miss_sell",["You wanted to sell ferry tickets.","Wanted · sell · tickets"]]]
  "truth":
   if p.thanks:return [["boat",["Back to the paper boat","Back to the paper boat"]]]
   return [["choice",["Let's make a plan.","Let's make a plan."]]]
  "choice":return [answer("reserve"),answer("deliver")]
  "plan":return [["close",["I'll stop by tomorrow.","Stop · by · tomorrow"]]]
  "letter":return [LEAVE] if p.thanks else [answer("thanks")]
  "boat":return [["letter",["Read the crew's note again","Read the crew's note again"]],
   ["truth",["Why did you work here, Reed?","Why · work · reed"]]]
 return []

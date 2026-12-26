extends RefCounted

const KEY="pool_matches"
const Learning=preload("res://scripts/features/learning_book.gd")
const Path=preload("res://scripts/features/life_path.gd")
const RIVALS=[20,3,15]
const MINUTES=15
const ASK=["Want to play a game of pool?","Game of pool?"]
const REPLIES=[["Sure, I'll break.","I'll break."],["Sure, you break.","You break."]]
const REMARKS=[
 [["You got me! One more game?","You won! Rematch?"],["That was fun. Let's play again!","Fun! Let's go again."]],
 [["Nice win! Can I get a rematch?","Great shot! Again?"],["Good game! Want another round?","Good game! Rematch?"]],
 [["Well played. You earned that win.","Great win!"],["Let's practice a few shots together.","Let's practice."]]]

static func read(s,level):
 return s.get("extensions",{}).get(KEY,{}).get(str(RIVALS[level]),{})

static func valid(s):
 var ext=s.get("extensions",{})
 if not ext.has(KEY):return true
 if not Path.is_solo(s) or not ext[KEY] is Dictionary:return false
 for id in ext[KEY]:
  if not id is String or not id.is_valid_int() or int(id) not in RIVALS or str(int(id))!=id:return false
  var r=ext[KEY][id]
  if not r is Dictionary or not Learning.integer(r.get("day"),1,s.day):return false
  if not Learning.integer(r.get("played"),1,r.day*96) or not Learning.integer(r.get("wins"),0,r.played):return false
  if not Learning.integer(r.get("best"),0,2147483647) or (r.best>0)!=(r.wins>0):return false
 return true

static func available(s):
 return s.time+MINUTES<=1439

# Keep live positions and unfinished racks out of the save. Best counts both
# players' strokes, so a win by foul also has a meaningful positive score.
static func finish(sim,game,starter):
 if not sim.is_solo() or not available(sim.s) or game.winner not in [0,1] or game.shots<1:return false
 if game.level not in range(RIVALS.size()) or starter not in [0,1]:return false
 var who=RIVALS[game.level]
 var r=sim.extension_state(KEY).get_or_add(str(who),{"day":0,"played":0,"wins":0,"best":0})
 var first=r.day!=sim.s.day
 r.day=sim.s.day
 r.played+=1
 if game.winner==0:
  r.wins+=1
  if r.best==0 or game.shots<r.best:r.best=game.shots
 if first:
  sim.reward(who)
  sim.event("I played pool with %s."%sim.PEOPLE[who])
 var reply=REPLIES[starter]
 Learning.lock_in(sim,"pool-ask",ASK[0],ASK[1])
 Learning.lock_in(sim,"pool-break-"+str(starter),reply[0],reply[1])
 sim.advance(MINUTES)
 sim.Daily.benefit(sim,{"fun":24,"social":10})
 sim.Lights.CITY.league.record(sim,"pool",1 if game.winner==0 else 0)
 sim.save()
 return first

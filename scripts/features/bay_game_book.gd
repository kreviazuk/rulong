extends RefCounted

const KEY="bay_games"
const Learning=preload("res://scripts/features/learning_book.gd")
const Path=preload("res://scripts/features/life_path.gd")
const KINDS=["gomoku","reversi","mahjong"]
const TITLES=["Gomoku","Reversi","Seaside Mahjong"]
const NAMES=["Gomoku","Reversi","Mahjong"]
const MINUTES=[10,15,20]
const TIPS=[
 ["Build two lines at once to trap me.","Threaten two lines at once so I can't block both."],
 ["In Reversi, corners are pure gold!","Corners are gold in Reversi!"],
 ["Don't rush to claim every discard.","Think twice before claiming a discard."]]

static func read(s,kind):
 return s.get("extensions",{}).get(KEY,{}).get(kind,{})

static func valid(s):
 var ext=s.get("extensions",{})
 if not ext.has(KEY):return true
 var games=ext[KEY]
 if not games is Dictionary or not Path.is_solo(s):return false
 for kind in games:
  var r=games[kind]
  if kind not in KINDS or not r is Dictionary:return false
  if not Learning.integer(r.get("day"),1,s.day):return false
  if not Learning.integer(r.get("played"),1,r.day*144):return false
  if not Learning.integer(r.get("wins"),0,r.played) or not Learning.integer(r.get("draws"),0,r.played-r.wins):return false
  if not Learning.integer(r.get("won"),0,r.day) or (r.wins>0)!=(r.won>0):return false
 return true

static func finish(sim,kind,result):
 var index=KINDS.find(kind)
 if index<0 or not sim.is_solo() or result not in ["win","loss","draw"]:return []
 if sim.s.time+MINUTES[index]>1439:return []
 var games=sim.extension_state(KEY)
 var r=games.get_or_add(kind,{"played":0,"wins":0,"draws":0,"day":0,"won":0})
 var rewards=["%d min played"%MINUTES[index]]
 if r.day!=sim.s.day:
  sim.event("I played %s at the Harbor Inn."%NAMES[index])
 r.day=sim.s.day
 r.played+=1
 if result=="draw":r.draws+=1
 if result=="win":
  r.wins+=1
  if r.won!=sim.s.day:
   r.won=sim.s.day
   sim.s.xp+=5
   rewards.append("First win +5 XP")
 # Keep the original lesson IDs so moving indoors never awards a second copy.
 if Learning.lock_in(sim,"park-game-"+kind,TIPS[index][0],TIPS[index][1]):rewards.append("New phrase +1")
 sim.advance(MINUTES[index])
 sim.Daily.benefit(sim,{"fun":28,"social":8})
 sim.save()
 return rewards

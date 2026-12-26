extends RefCounted

const Book=preload("res://scripts/features/learning_book.gd")
const KEY="darts"
const PARTNERS=[8,11,3,14,12]
const MINUTES=5
const OPTIONS=[
 {"en":"Sure, I'm in!","zh":"Count me in!","hint":"I'm in"},
 {"en":"No thanks, I'll pass.","zh":"No thanks.","hint":"I'll pass"},
 {"en":"How about tomorrow?","zh":"How about tomorrow?","hint":"tomorrow"}
]

static func read(s):return s.extensions.get(KEY,{})

static func valid(r,day):
 if not r is Dictionary:return false
 if r.is_empty():return true
 if not Book.integer(r.get("asked"),1,day) or not Book.integer(r.get("choice"),0,2):return false
 if not Book.integer(r.get("partner"),1,15) or int(r.partner) not in PARTNERS:return false
 if not r.has("played"):return not (r.has("who") or r.has("score") or r.has("best") or r.has("won"))
 if not Book.integer(r.played,1,r.asked) or not Book.integer(r.get("won",0),0,r.played):return false
 if not Book.integer(r.get("who"),1,15) or int(r.who) not in PARTNERS:return false
 return Book.integer(r.get("score"),0,180) and Book.integer(r.get("best"),r.score,180)

static func partner(s):
 var r=read(s)
 if r.get("asked",0)==s.day or (r.get("choice",-1)==2 and r.asked==s.day-1):return int(r.partner)
 return PARTNERS[((int(s.day)-1)/2)%PARTNERS.size()]

static func invite(g,who):
 var r=read(g.s)
 if r.get("choice",-1)==2 and r.asked==g.s.day-1:
  return ["You said today might work. Still up for darts?","Said · today · darts"]
 if r.get("who",-1)==who and r.played>=g.s.day-1:
  return ["You scored %d last time. Fancy a rematch?"%int(r.score),"Last time you scored %d. Rematch?"%int(r.score)]
 if g.sim.greet(who)>=4:return ["Hey, I've saved you three darts. Want a game?","Hey · i've · game"]
 return ["Fancy a game of darts? Three throws each!","Fancy · game · each"]

static func choose(g,who,index,solo):
 var r=g.sim.extension_state(KEY)
 r.asked=g.s.day
 r.partner=who
 r.choice=index
 var key="darts-invite-"+str(index)
 var phrase=OPTIONS[index]
 if Book.lock_in(g.sim,key,phrase.en,phrase.zh) and Book.has(g.s,key):
  Book.review(g.sim,key,solo)
 g.venues.estate.sync(g)
 g.sim.dirty=true
 g.sim.save()

static func finish(g,who,board):
 var r=g.sim.extension_state(KEY)
 var reward=[]
 var first=r.get("played",0)!=g.s.day
 r.who=who
 r.played=g.s.day
 r.score=board.score
 r.best=maxi(int(r.get("best",0)),board.score)
 if first:
  g.sim.reward(who,2)
  reward.append("Bond +2")
  g.sim.event("I played darts with "+g.Life.PEOPLE[who]+".")
 if board.score>board.rival_score and r.get("won",0)!=g.s.day:
  r.won=g.s.day
  g.s.coffee+=1
  reward.append("Drink +1")
  g.sim.event("I won a drink at the dartboard.")
 g.sim.advance(MINUTES)
 g.sim.Lights.CITY.league.record(g.sim,"darts",board.score)
 g.sim.save()
 reward.append("Best %d"%int(r.best))
 return "   ·   ".join(reward)

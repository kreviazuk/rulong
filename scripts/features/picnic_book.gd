extends RefCounted

const Daily=preload("res://scripts/features/daily_book.gd")
const LifePath=preload("res://scripts/features/life_path.gd")
const Events=preload("res://scripts/features/daily_events.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const KEY="picnic"
const LETTER=Events.BIRTHDAY_PICNIC
const MINUTES=Events.ROWS[LETTER][7]
const COST=[0,5,8]
const GIFTS=["Handwritten card","Sunflowers","Strawberry cake"]
const REPLIES={
 "yes":["I'd love to! See you at the park.","Love · see · park"],
 "tomorrow":["Could we meet tomorrow instead?","Meet · tomorrow · instead"],
 "no":["I can't make it, but happy birthday!","Can't · happy · birthday"]}
const WISH=["Make a wish and blow out the candles!","Wish · blow · candles"]

static func read(s):return s.get("extensions",{}).get(KEY,{})

# An unopened letter is derived from the daily ticket. The stored host then
# stays fixed across a change of date, even if tomorrow brings another letter.
static func current(s):
 if not s.has("extensions") or not LifePath.is_solo(s):return {}
 var p=read(s)
 if not p.is_empty() and p.day>=s.day:
  return {"who":int(p.who),"sent":int(p.sent),"day":int(p.day),"state":p.state,"gift":int(p.gift)}
 if Daily.read(s).get("response",0)==s.day:return {}
 var pick=Events.today(s)
 if pick[0]!=LETTER:return {}
 return {"who":pick[1],"sent":int(s.day),"day":int(s.day),"state":"open","gift":-1}

static func _record(s,who):
 return read(s).get("memories",{}).get(str(int(who)),{})

static func memory(s,who):return int(_record(s,who).get("gift",-1))
static func recalled(s,who):return _record(s,who).get("recalled",false)

static func recall(sim,who):
 var record=_record(sim.s,who)
 if not record.is_empty() and not record.recalled:
  record.recalled=true
  sim.dirty=true

static func _plan(name,tomorrow):
 return "I'm going to %s's birthday picnic %s."%[name,"tomorrow" if tomorrow else "today"]

static func reply(sim,op):
 var s=sim.s
 var p=current(s)
 if op not in REPLIES or p.get("state") not in ["open","booked"]:return "Unavailable"
 var when=int(s.day)+int(op=="tomorrow")
 var name=sim.PEOPLE[p.who]
 if p.state=="booked":
  if when>p.sent+1:return "Can't reschedule again."
  if op!="no" and p.day==when:return "Already booked for that day."
  if p.sent==s.day:s.today.erase(_plan(name,p.day>s.day))
 # A postponed party must never answer the following day's unrelated mail.
 if p.sent==s.day:
  var a=Daily.state(sim)
  a.response=s.day
  a.letter=LETTER
  a.choice=2 if op=="no" else 1
 p.memories=read(s).get("memories",{})
 p.day=when
 if op=="no":
  p.state="declined"
  p.gift=-1
  sim.event("I wished %s a happy birthday but couldn't make it."%name)
 else:
  p.state="booked"
  sim.event(_plan(name,when>s.day))
 s.extensions[KEY]=p
 Learning.lock_in(sim,"picnic-"+op,REPLIES[op][0],REPLIES[op][1])
 sim.save()
 return ""

static func gift(sim,index):
 if current(sim.s).get("state")!="booked" or not Learning.integer(index,0,COST.size()-1):return "Unavailable"
 var p=read(sim.s)
 if p.gift!=index:
  p.gift=int(index)
  sim.dirty=true
  sim.save()
 return ""

# Merely opening the picnic or leaving partway through never charges the gift.
static func check_in(sim):
 var s=sim.s
 var p=current(s)
 if p.get("state")!="booked":return "Accept the invitation first."
 if p.day>s.day:return "Picnic tomorrow"
 if p.gift<0:return "Choose a gift first."
 if s.time+MINUTES>=1440:return "Not enough time today."
 if s.cash<COST[p.gift]:return "Short on cash. Try the free card."
 return ""

static func finish(sim):
 var error=check_in(sim)
 if error!="":return error
 var p=read(sim.s)
 var index=int(p.gift)
 var who=int(p.who)
 p.state="done"
 p.memories[str(who)]={"gift":index,"recalled":false}
 sim.pay(COST[index])
 sim.advance(MINUTES,3)
 Daily.benefit(sim,Events.ROWS[LETTER][9])
 sim.reward(who,2)
 Learning.lock_in(sim,"picnic-wish",WISH[0],WISH[1])
 var name=sim.PEOPLE[who]
 sim.s.today.erase(_plan(name,false))
 sim.event("%s · Birthday picnic. Gave a %s and blew out the candles."%[name,GIFTS[index]])
 sim.save()
 return ""

static func valid(s):
 if not s.get("extensions",{}).has(KEY):return true
 var p=read(s)
 if not p is Dictionary or not LifePath.is_solo(s) or not Learning.integer(s.get("day"),1,INF):return false
 if not Learning.integer(p.get("who"),1,20) or int(p.who) not in Events.PEOPLE:return false
 if not Learning.integer(p.get("sent"),1,s.day) or not Learning.integer(p.get("day"),p.sent,p.sent+1):return false
 if p.get("state") not in ["booked","declined","done"] or not Learning.integer(p.get("gift"),-1,COST.size()-1):return false
 if p.state!="booked" and p.day>s.day:return false
 if p.state=="declined" and p.gift!=-1:return false
 var a=Daily.read(s)
 if not a is Dictionary or not Learning.integer(a.get("response"),p.sent,s.day):return false
 var choice=2 if p.state=="declined" and p.day==p.sent else 1
 if a.response==p.sent and (a.get("letter")!=LETTER or a.get("choice")!=choice):return false
 if not p.get("memories") is Dictionary:return false
 for id in p.memories:
  if not id is String or not id.is_valid_int() or str(int(id))!=id or int(id) not in Events.PEOPLE:return false
  var m=p.memories[id]
  if not m is Dictionary or not Learning.integer(m.get("gift"),0,COST.size()-1) or not m.get("recalled") is bool:return false
 return p.state!="done" or (p.gift>=0 and memory(s,p.who)==p.gift)

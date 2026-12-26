extends RefCounted

const Friends=preload("res://scripts/features/friend_book.gd")
const Climate=preload("res://scripts/features/climate.gd")
const Daily=preload("res://scripts/features/daily_book.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const Lines=preload("res://scripts/features/camp_lines.gd")
const KEY="camp"
const MINUTES=90
const PARK=17
const LIGHT=18
const SITES={PARK:["Flower Island Park","花屿公园"],LIGHT:["Lighthouse Island","灯塔岛"]}
const SAVING="露营进度未保存，请检查存档后重试"
const LATE="快到午夜了，明天再来吧"
const LESSONS=[
 ["Put up the tent poles first.","先把帐杆支起来。"],
 ["Pull the canvas over the poles.","把帐篷布搭到杆子上。"],
 ["Put the veggie skewers on the grill.","把蔬菜串放到烤架上。"],
 ["Take them off when the arrow hits green!","箭头进入绿色区域就把烤串取下来！"]]

# Match the coast's daylight bands at the time of the group portrait.
static func light(minute):
 if minute<360 or minute>=1170:return 2
 return 1 if minute<405 or minute>=1020 else 0

static func _key(site,season):return "%d-%d"%[site,season]

static func _row(s,r,field,last):
 if not r is Dictionary or not Friends.eligible(s,r.get("who")):return false
 if not Learning.integer(r.get("site"),PARK,LIGHT) or not Learning.integer(r.get("day"),1,s.day):return false
 if field=="choice" and not Learning.integer(r.get("minute"),MINUTES,1439):return false
 return r.size()==(5 if field=="choice" else 4) and Learning.integer(r.get(field),0,last)

static func valid(s):
 var ext=s.get("extensions",{})
 if not ext is Dictionary:return false
 if not ext.has(KEY):return true
 var b=ext[KEY]
 if not b is Dictionary or not b.get("album") is Dictionary or b.size()!=1+int(b.has("pending")):return false
 if not Friends.LifePath.valid(ext) or not Friends.LifePath.is_solo(s) or not Learning.integer(s.get("day"),1,INF):return false
 var dates=[]
 for key in b.album:
  var card=b.album[key]
  if not _row(s,card,"choice",1) or int(card.day) in dates:return false
  if not key is String or key!=_key(card.site,Climate.season(card.day)):return false
  dates.append(int(card.day))
 if b.has("pending"):
  if not _row(s,b.pending,"step",4):return false
  for day in dates:
   if day>=b.pending.day:return false
 return true

static func _read(s):
 return s.get("extensions",{}).get(KEY,{}) if valid(s) else {}

# JSON stores numbers as floats. Hand out normalized copies to the UI.
static func _copy(row):
 var r={}
 for k in row:r[k]=int(row[k])
 return r

static func pending(s):return _copy(_read(s).get("pending",{}))
static func album(s):
 var cards={}
 var data=_read(s).get("album",{})
 for k in data:cards[k]=_copy(data[k])
 return cards
static func record(s,site,season):
 if not Learning.integer(site,PARK,LIGHT) or not Learning.integer(season,0,3):return {}
 return _copy(_read(s).get("album",{}).get(_key(site,season),{}))

static func today(s):
 for card in _read(s).get("album",{}).values():
  if card.day==s.day:return _copy(card)
 return {}

static func blocked(sim):
 if sim.choosing or sim.source=="blocked" or not valid(sim.s) or not sim.is_solo():return SAVING
 if not today(sim.s).is_empty():return "今天已经露营过了"
 if sim.s.time+MINUTES>=1440:return LATE
 return ""

static func plan(sim,who,site):
 var error=blocked(sim)
 if error!="":return error
 if not Friends.eligible(sim.s,who) or not Learning.integer(site,PARK,LIGHT):return "请选择同行的朋友和营地"
 if not pending(sim.s).is_empty():return "已经约好露营了"
 return _save(sim,{"who":int(who),"site":int(site),"day":int(sim.s.day),"step":0})

static func cancel(sim):
 if sim.choosing or sim.source=="blocked" or pending(sim.s).is_empty():return "无法取消"
 return _save(sim,{})

static func advance(sim,expected_step):
 var error=blocked(sim)
 if error!="":return error
 var p=pending(sim.s)
 if not Learning.integer(expected_step,0,3) or p.get("step")!=expected_step:return "请按顺序准备"
 p.step+=1
 return _save(sim,p)

static func finish(sim,choice):
 var error=blocked(sim)
 if error!="":return error
 var p=pending(sim.s)
 if p.get("step")!=4 or not Learning.integer(choice,0,1):return "还没选好回答"
 var card={"day":int(sim.s.day),"who":p.who,"site":p.site,"choice":int(choice),"minute":int(sim.s.time)+MINUTES}
 return _save(sim,{},card)

# A trip may span several days. Only the fireside answer spends time, and
# the season of that answer determines which of the eight photos to replace.
static func _save(sim,p,card={}):
 var s=sim.s
 var before=s.duplicate(true) if sim.local else {}
 var dirty=sim.dirty
 var b={"album":album(s)}
 if not p.is_empty():b.pending=p
 if not card.is_empty():
  b.album[_key(card.site,Climate.season(card.day))]=card
  sim.advance(MINUTES)
  Daily.benefit(sim,{"hunger":36,"social":26,"fun":28},"cooking")
  sim.reward(card.who,2)
  sim.event("I went camping with %s at %s."%[sim.PEOPLE[card.who],SITES[card.site][0]])
  var reply=Lines.story(card.who).choices[card.choice]
  Learning.lock_in(sim,"camp-reply-%d-%d"%[card.who,card.choice],reply[0],reply[1])
  for i in LESSONS.size():Learning.lock_in(sim,"camp-gear-"+str(i),LESSONS[i][0],LESSONS[i][1])
 s.extensions[KEY]=b
 sim.dirty=true
 sim.save()
 if sim.local and not sim.saved:
  s.merge(before,true)
  sim.dirty=dirty
  return SAVING
 return ""

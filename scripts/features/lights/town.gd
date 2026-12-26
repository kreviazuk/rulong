extends RefCounted

const Daily=preload("res://scripts/features/daily_book.gd")
const Num=preload("res://scripts/features/learning_book.gd")
const Climate=preload("res://scripts/features/climate.gd")
const Fair=preload("res://scripts/features/lights/town_fair.gd")
const UI=preload("res://scripts/features/lights/town_ui.gd")
const TABS=["Build the Bay","New neighbors","Festivals"]
const PROJECTS=[
 ["Breezy Garden","Plant flowers for all seasons on the hill.","+1 shell for volunteer work and festivals per level."],
 ["Marina","Repair the pier to welcome visitors.","+1 customer per shop per level."],
 ["Crescent Court","Add seaside homes with terraces.","+2 homes per level, up to five families."],
 ["Gull Clock Tower","Have the clockmaker fit gears and a bell.","+3 seconds in festivals per level."],
 ["Pine Library","Host free workshops for newcomers.","+1 skill point for volunteers per level."],
 ["Lantern Walk","Hang warm glass lights along the path.","+1 customer per shop per level."]]
# Guest households use their own keys so they neither displace original NPCs
# nor depend on a particular generation of the player.
const FAMILIES=[
 ["Piper","Gardener","Growing blue roses by the sea.",1,0,2],
 ["Felix","Shipwright","Touring with a daughter and seeking a studio.",2,1,3],
 ["Juno","Baker","Baking croissants for new arrivals.",1,2,0],
 ["Nana Lin","Clockmaker","Three generations of clockmakers who love chimes.",3,3,4],
 ["Ash","Author","Here with two cats, seeking picture book ideas.",1,4,2],
 ["Belle","Violinist","Planning a family concert at the night market.",2,5,1],
 ["Rye","Chef","Shops for seafood at the pier every weekend.",2,1,0],
 ["Jules","Engineer","Wants to teach robotics at the library.",1,4,4]]
const PROJECT_COST=[3,6]
const CASH_COST=[28,58]
const CAP=999999
var mode="map"
var project=0
var focus=-1
var note=""
var fair
var gift=0
var season=0
var arena=preload("res://scripts/features/lights/town_fair_stage.gd").new()

func mount(_h,g):arena.mount(g)
func release():arena.release()

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=8:return false
 for k in ["worked","fairday","greeted"]:
  if not Num.integer(d.get(k),0,s.day):return false
 if not Num.integer(d.get("shells"),0,CAP) or not Num.integer(d.get("friends"),0,255):return false
 if not d.get("projects") is Array or d.projects.size()!=PROJECTS.size():return false
 for n in d.projects:
  if not Num.integer(n,0,2):return false
 if not d.get("best") is Array or d.best.size()!=4:return false
 for n in d.best:
  if not Num.integer(n,0,100):return false
 if not d.get("residents") is Dictionary or d.residents.size()>capacity(d):return false
 for k in d.residents:
  if not k is String or k not in ["0","1","2","3","4","5","6","7"]:return false
  var a=d.residents[k]
  if not a is Dictionary or a.size()!=3:return false
  if not Num.integer(a.get("since"),1,s.day) or not Num.integer(a.get("until"),a.since+2,a.since+8):return false
  if not Num.integer(a.get("bond"),0,3) or a.bond>int(s.day)-int(a.since)+1:return false
  if a.bond==3 and not (int(d.friends)&(1<<int(k))):return false
 return true

static func capacity(d):return 1+2*int(d.projects[2])

static func occupied(d,day):
 var ids=[]
 for key in d.residents:
  if d.residents[key].until>=day:ids.append(int(key))
 return ids

static func population(d,day):
 var n=0
 for id in occupied(d,day):n+=FAMILIES[id][3]
 return n

static func applicants(d,day):
 var ids=[]
 var living=occupied(d,day)
 for i in FAMILIES.size():
  var k=posmod(int(day)-1+i,FAMILIES.size())
  if k not in living:ids.append(k)
  if ids.size()==2:break
 return ids

func start(h):
 if h.data.is_empty():
  h.data.merge({"shells":0,"worked":0,"fairday":0,"greeted":0,"best":[0,0,0,0],
   "projects":[0,0,0,0,0,0],"residents":{},"friends":0})
 season=Climate.season(h.s.day)

func tick(h,dt):
 if mode!="playing":return
 if fair.day!=h.s.day:
  mode="fair"
  fair=null
  arena.clear()
  return
 fair.tick(dt)
 if fair.finished:finish(h)

func volunteer(h):
 var d=h.data
 if d.worked==h.s.day:return h.toast("Done volunteering today")
 if h.s.time+40>1439 or h.s.energy<5:return h.toast("Rest and try tomorrow")
 var shells=3+int(d.projects[0])
 d.worked=h.s.day
 d.shells=mini(CAP,int(d.shells)+shells)
 var skill=posmod(int(h.s.day)-1,Daily.SKILLS.size())
 Daily.benefit(h.sim,{"social":9,"fun":5},Daily.SKILLS[skill],1+int(d.projects[4]))
 h.sim.advance(40,5)
 note="Volunteered   ·   Shells +%d   ·   Practiced %s"%[shells,Daily.TITLES[skill]]
 h.sim.event("Build the Bay   ·   "+note)
 h.save()

func build(h):
 var d=h.data
 var level=int(d.projects[project])
 if level==2:return h.toast("Already fully built")
 if d.shells<PROJECT_COST[level]:return h.toast("Earn shells by volunteering or at festivals")
 if h.s.time+15>1439:return h.toast("Too late. Build tomorrow.")
 if not h.sim.pay(CASH_COST[level]):return h.toast("Not enough cash to donate. Try a shift.")
 d.shells-=PROJECT_COST[level]
 d.projects[project]+=1
 h.sim.advance(15)
 note="%s  ·  Level %d built"%[PROJECTS[project][0],level+1]
 h.sim.event(note)
 h.save()

func move_in(h,id):
 var d=h.data
 if id not in applicants(d,h.s.day):return
 if occupied(d,h.s.day).size()>=capacity(d):return h.toast("Full. Expand Crescent Court for two more homes.")
 if h.s.time+10>1439:return h.toast("Too late to move today")
 # Remove only expired leases, at the next successful move-in.
 for k in d.residents.keys():
  if d.residents[k].until<h.s.day:d.residents.erase(k)
 var extra_days=int(d.projects[FAMILIES[id][4]])
 d.residents[str(id)]={"since":int(h.s.day),"until":int(h.s.day)+2+extra_days,"bond":0}
 focus=id
 h.sim.advance(10)
 note=FAMILIES[id][0]+" and family moved in"
 h.sim.event(note)
 h.save()

func visit(h,id):
 var d=h.data
 if id not in occupied(d,h.s.day):return
 if d.greeted==h.s.day:return h.toast("Visit one new family each day")
 if h.s.time+20>1439:return h.toast("They're asleep. Come back tomorrow.")
 var a=d.residents[str(id)]
 a.bond=mini(3,int(a.bond)+1)
 a.until=mini(int(a.since)+8,int(a.until)+1)
 d.greeted=h.s.day
 d.shells=mini(CAP,int(d.shells)+1)
 var k=FAMILIES[id][5]
 Daily.benefit(h.sim,{"social":14,"fun":6},Daily.SKILLS[k])
 h.sim.advance(20)
 note="%s helped with %s   ·   Shells +1"%[FAMILIES[id][0],Daily.TITLES[k]]
 if a.bond==3 and not (int(d.friends)&(1<<id)):
  d.friends=int(d.friends)|(1<<id)
  d.shells=mini(CAP,int(d.shells)+3)
  note="Made a close friend! 3 bonus shells"
 h.sim.event(note)
 h.save()

func begin(h):
 if h.data.fairday!=h.s.day:
  if h.s.energy<2:return h.toast("Rest to regain energy")
  if h.s.time+30>1439:return h.toast("Too late. Try the festival tomorrow.")
 season=Climate.season(h.s.day)
 fair=Fair.new()
 fair.begin(season,h.s.day,20+int(h.data.projects[3])*3)
 mode="playing"

func finish(h):
 if mode!="playing" or fair.day!=h.s.day:return
 mode="result"
 arena.clear()
 var d=h.data
 d.best[season]=maxi(int(d.best[season]),fair.score)
 gift=0
 if d.fairday!=h.s.day:
  gift=1+fair.score/25+int(d.projects[0])
  if Climate.weekend(h.s.day):gift*=2
  d.shells=mini(CAP,int(d.shells)+gift)
  d.fairday=h.s.day
  h.sim.advance(30,2)
  Daily.benefit(h.sim,{"fun":12,"social":8})
  h.sim.event("%s   ·   Won %d shells"%[Climate.FESTIVALS[season],gift])
 h.save()

func input(h,kind,p):
 if mode=="playing":
  if fair.day!=h.s.day:return
  fair.input(kind,p)
  if fair.finished:finish(h)
  return
 if kind!="down":return
 for i in 3:
  if Rect2(15+i*162,12,151,48).has_point(p):
   mode=["map","homes","fair"][i]
   note=""
   season=Climate.season(h.s.day)
   if mode=="homes":
    var ids=occupied(h.data,h.s.day)+applicants(h.data,h.s.day)
    focus=ids[0]
   return
 match mode:
  "map":
   for j in PROJECTS.size():
    if UI.plot(j).has_point(p):
     project=j
     note=""
     return
   if Rect2(678,278,295,55).has_point(p):build(h)
   elif Rect2(678,347,295,54).has_point(p):volunteer(h)
  "homes":
   var living=occupied(h.data,h.s.day)
   var all=living+applicants(h.data,h.s.day)
   for j in all.size():
    if UI.room(j).has_point(p):
     focus=all[j]
     note=""
     return
   if Rect2(659,321,297,67).has_point(p):
    if focus in living:visit(h,focus)
    else:move_in(h,focus)
  "fair","result":
   if Rect2(645,325,307,67).has_point(p):begin(h)

func draw(h):
 if mode=="playing":fair.draw(h,arena)
 else:UI.draw(h,self)

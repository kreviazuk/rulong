extends RefCounted

const N=preload("res://scripts/features/neighborhood_book.gd")
const D=preload("res://scripts/features/first_date_book.gd")
const Art=preload("res://scripts/features/lights/family_art.gd")
const Num=preload("res://scripts/features/learning_book.gd")
const TABS=["Couple","Chores","Budget","Status"]
const PLANS=["Paint the sunset","Bike to a picnic","Make dessert"]
const WISHES=["Wants to capture sunset colors","Wants a picnic in the sea breeze","Wants to learn to make dessert"]
const JOBS=["Laundry","Tidy lounge","Cook"]
const ROLES=["Me","Partner"]
const COUPLE=["Cuddle at sunset","Picnic hand in hand","Bake with love"]
const NOTES=["Your seascape hangs by the window","Today the breeze smells of lemons and bread","Half a cookie each"]
var who=1
var actor=0
var tab=0
var ask=""
var heading=""
var detail=""
var outing=-1
var progress=0
var sparkle=0.
var paired=-1
var last_outing=-1

static func defaults(s):
 return {"pair":N.partner(s),"since":int(N.family(s).get("since",0)),"shared":false,"apart":false,
  "wallet":0,"shift":0,"chores":[0,0,0],"assigned":[0,1,0],"out":0,"photos":0,"last":0,"tension":0}

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=12 or not Num.integer(d.get("pair"),-1,20) or (d.pair!=-1 and not D._adult(d.pair)):return false
 for k in ["since","out","last","shift"]:
  if not Num.integer(d.get(k),0,s.day):return false
 if not d.get("shared") is bool or not d.get("apart") is bool:return false
 if not Num.integer(d.get("wallet"),0,9999999) or not Num.integer(d.get("photos"),0,7) or not Num.integer(d.get("tension"),0,6):return false
 if (d.pair==-1 and d.since!=0) or (d.since==0 and (d.shared or d.apart or d.wallet)):return false
 for k in ["assigned","chores"]:
  if not d.get(k) is Array or d[k].size()!=3:return false
  for v in d[k]:
   if not Num.integer(v,0,1 if k=="assigned" else s.day):return false
 return true

# The old street can change the household at any time. Personal pay is
# scoped to the actual relationship. Same-day work and visit limits survive.
static func read(h):
 var d=h.data
 if not d.is_empty() and d.pair==N.partner(h.s) and d.since==N.family(h.s).get("since",0):return d
 var n=defaults(h.s)
 for k in ["shift","chores","out","last","photos"]:
  if d.has(k):n[k]=d[k]
 return n

func start(h):
 paired=N.partner(h.s)
 who=int(D.active(h.s).get("who",1))
 actor=0

func tick(_h,dt):
 sparkle=maxf(0.,sparkle-dt)

func _save(h,d,msg):
 if not is_same(d,h.data):h.data.merge(d,true)
 h.save()
 sparkle=2.
 if msg!="":h.toast(msg)

func _prompt(op,title,msg):
 ask=op
 heading=title
 detail=msg

# Both relationship screens use the same transition. Never detach a
# household with children or a baby on the way, even from an old prompt.
static func end_relationship(sim,id):
 var s=sim.s
 var f=N.family(s)
 if N.partner(s)!=id or f.get("due",0)>0:return false
 if not f.is_empty() and f.step!="married":return false
 if D.phase(s,id)!="dating":return false
 if not f.is_empty():N.data(s).erase("family")
 if not D.decide(sim,id,false):
  if not f.is_empty():N.data(s).family=f
  return false
 return true

func _resolve(h,op):
 var s=h.s
 var f=N.family(s)
 var d=read(h)
 if op=="express":
  if h.sim.greet(who)>=D.MIN_BOND and D.express(h.sim,who,true):
   h.toast("Feelings shared. Pick a time in First Date." if D.phase(s,who)=="accepted" else "Take it slowly. See Heart to Heart.")
  return
 if op=="live" or op=="wed" or op=="ask" or op=="apart":
  if N.finish(h.sim,who,op):
   h.sim.Lights.Bonds.record(h.sim,who,"family",N.ACTIVITIES[op][0]+" · "+N.ACTIVITIES[op][4],2 if op!="apart" else 0)
   _save(h,read(h),N.ACTIVITIES[op][0]+". A day to remember!")
   start(h)
  else:h.toast(N.blocked(h.sim,who,op))
  return
 if op=="end":
  if paired!=who or not end_relationship(h.sim,who):return
  _save(h,read(h),"We'll meet as friends")
  start(h)
  return
 if f.is_empty() or who!=N.partner(s):return
 if op=="sleep":
  d.apart=not d.apart
  if not d.apart:d.tension=0
  h.sim.Lights.Bonds.record(h.sim,who,"family","We took some space." if d.apart else "We decided to share a room again.",0 if d.apart else 2)
  _save(h,d,"Take a break and talk when ready" if d.apart else "Made up and living together again")
 elif op=="share":
  d.shared=not d.shared
  _save(h,d,"Next shift's pay goes to the bank" if d.shared else "Your partner keeps your next shift's pay")

func _can(h,minutes):
 if h.s.time+minutes>1439:
  h.toast("Too late. Make plans tomorrow.")
  return false
 return true

func _scene_point():
 return Vector2(111+130*progress,88+sin(progress*4.+1.)*11)

func _outing(h,p):
 if p.distance_to(_scene_point())>36:return
 progress+=1
 if progress<3:return
 var d=read(h)
 var s=h.s
 var i=outing
 outing=-1
 if d.out==s.day or not _can(h,35):return
 var liked=i==who%3
 last_outing=i
 d.out=s.day
 d.photos=int(d.photos)|(1<<i)
 d.tension=maxi(0,d.tension-(3 if liked else 1))
 h.sim.advance(35,3)
 h.sim.reward(who,3 if liked else 1)
 h.sim.Lights.Bonds.record(h.sim,who,"romance" if N.partner(s)==who else "shared",NOTES[i],3 if liked else 1)
 N.Daily.benefit(h.sim,{"social":24,"fun":18},["painting","sport","cooking"][i])
 _save(h,d,NOTES[i]+("  ·  Just right!" if liked else ""))

func _chores(h,d,p):
 if Rect2(505,350,437,57).has_point(p):
  if d.last==h.s.day:
   h.toast("You discussed chores today")
   return
  if not _can(h,15):return
  h.sim.advance(15)
  d.last=h.s.day
  d.tension=maxi(0,d.tension-3)
  N.Daily.benefit(h.sim,{"social":14})
  _save(h,d,"Chores assigned!" if not N.family(h.s).is_empty() else "Take some quiet time")
  return
 var together=not N.family(h.s).is_empty()
 for i in 3:
  var y=143+i*65
  if not Rect2(505,y,441,55).has_point(p):continue
  if d.chores[i]==h.s.day:
   h.toast("Already done today")
   return
  if p.x<788:
   if not together:
    h.toast("Move in together to share chores")
    return
   d.assigned[i]=1-int(d.assigned[i])
   _save(h,d,"Reassigned "+JOBS[i]+" chores")
   return
  if not _can(h,20):return
  if i==2 and h.s.meals<1:
   h.toast("Prepare one meal kit first")
   return
  if actor==0 and h.s.energy<4:
   h.toast("Rest to regain energy")
   return
  d.chores[i]=h.s.day
  if actor==0 and i<2:h.sim.Lights.Bonds.worked(h.s,i)
  h.sim.advance(20,4 if actor==0 else 0)
  if i==2:h.s.meals-=1
  N.Daily.benefit(h.sim,[{"hygiene":23},{"fun":19},{"hunger":46}][i],"cooking" if actor==0 and i==2 else "")
  if together:
   if actor!=d.assigned[i]:
    d.tension=mini(6,d.tension+2)
    h.sim.Lights.Bonds.record(h.sim,who,"family",JOBS[i]+" · We had to cover for each other.",-1)
   else:
    h.sim.Lights.Bonds.record(h.sim,who,"family",JOBS[i]+" · We each took a turn.",1)
    h.sim.reward(who,1)
    d.tension=maxi(d.tension-1,0)
  _save(h,d,"Covered a shift. Talk about chores." if together and actor!=d.assigned[i] else JOBS[i]+" done!")
  return

func _money(h,d,p):
 var together=not N.family(h.s).is_empty()
 if Rect2(504,173,209,54).has_point(p):
  if actor==0:
   if not h.sim.pay(20):
    h.toast("You need $20 cash")
    return
  elif together and d.wallet>=20:d.wallet-=20
  else:
   h.toast("Your partner needs $20")
   return
  h.s.bank+=20
  _save(h,d,"Deposited $20")
 elif Rect2(726,173,218,54).has_point(p):
  if actor!=0 or h.s.bank<20:
   h.toast("Withdraw yourself with $20 or more in the bank")
   return
  h.s.bank-=20
  h.s.cash+=20
  _save(h,d,"Withdrew $20")
 elif together and Rect2(505,278,438,56).has_point(p):
  if actor!=1:
   h.toast("Tap your partner's name at bottom left to switch")
   return
  if d.shift==h.s.day:
   h.toast("Shift done today")
   return
  if not _can(h,60):return
  d.shift=h.s.day
  h.sim.advance(60)
  if d.shared:
   h.s.bank+=30
   h.sim.Lights.Bonds.worked(h.s,3)
  else:d.wallet=mini(9999999,d.wallet+30)
  _save(h,d,"Shift done. Received $30.")
 elif together and Rect2(505,351,438,55).has_point(p):
  _prompt("share","Separate income?" if d.shared else "Share income?","This affects future pay only. Current balances stay the same.")

func _relation(h,d,p):
 if not Rect2(504,198,441,210).has_point(p):return
 var f=N.family(h.s)
 if p.y<258:
  if who!=paired:
   if D.phase(h.s,who)=="ready" and h.sim.greet(who)>=D.MIN_BOND:
    var old=h.sim.Lights.Residents.attached(h.s,who)
    var msg="This ends your relationship with "+h.sim.PEOPLE[old]+"." if old>0 else "Then you can plan your first date"
    _prompt("express","Tell "+h.sim.PEOPLE[who]+" how you feel?",msg)
   else:h.toast("See Friends' Stories and First Date in the time menu")
   return
  if f.get("step")=="married":
   _prompt("sleep","Make up and share a room?" if d.apart else "Sleep apart for a while?","Dates pause while apart. Children and savings stay the same.")
   return
  var op=N.milestone(h.s)
  var problem=N.blocked(h.sim,who,op)
  if problem!="":h.toast(problem)
  else:_prompt(op,N.ACTIVITIES[op][0]+"?","Take the next step with %s. Takes %d min."%[h.sim.PEOPLE[who],N.ACTIVITIES[op][1]])
 elif p.y>282 and p.y<351 and paired==who:
  if f.get("step") in ["living","engaged"]:
   _prompt("apart","Stop living together?","Stay together and keep savings. Your partner takes their cash.")
  elif f.get("due",0):h.toast("Stay a family while raising kids. You can sleep apart.")
  else:_prompt("end","Get divorced?" if not f.is_empty() else "Break up?","Stay friends. Keep photos, savings and your own cash.")

func input(h,kind,p):
 if kind!="down":return
 if ask!="":
  var op=ask
  ask=""
  if Art.yes(p):_resolve(h,op)
  return
 if outing>=0:
  if Rect2(548,341,354,59).has_point(p):outing=-1
  else:_outing(h,p)
  return
 var index=Art.tab(TABS,p)
 if index>=0:
  tab=index
  return
 var d=read(h)
 if Rect2(22,350,443,62).has_point(p):
  if not N.family(h.s).is_empty():actor=0 if p.x<242 else 1
  elif D.active(h.s).is_empty() and (p.x<102 or p.x>383):
   who=D.ADULTS[posmod(D.ADULTS.find(who)+(1 if p.x>383 else -1),D.ADULTS.size())]
  return
 match tab:
  0:
   for i in 3:
    if not Rect2(506,171+62*i,438,53).has_point(p):continue
    if d.out==h.s.day:h.toast("Already went out today")
    elif d.apart:h.toast("Take a break. Make up in Status first.")
    elif d.tension>=4:h.toast("Discuss chores before going out")
    elif _can(h,35):
     outing=i
     progress=0
    return
  1:_chores(h,d,p)
  2:_money(h,d,p)
  3:_relation(h,d,p)

func draw(h):
 var d=read(h)
 var s=h.s
 var name=h.sim.PEOPLE[who]
 var together=not N.family(s).is_empty()
 var status="Cooling off" if d.apart else (D.relationship(s) if who==paired else ("Close friends" if h.sim.greet(who)>=8 else "Neighbors"))
 Art.room(h)
 if outing>=0:Art.outing(h,outing,progress)
 elif sparkle and last_outing>=0 and tab==0:Art.outing(h,last_outing,3)
 Art.actor(h,153,289,0,1.33,.35+.23*sin(h.time*3) if sparkle or outing>=0 else .08,d.tension<4)
 Art.actor(h,320,289,who,1.35,.35+.23*cos(h.time*3) if sparkle or outing>=0 else .08,d.tension<4)
 if paired==who and not d.apart:Art.heart(h,237,167+5*sin(h.time*2),1.45)
 h.box(29,291,430,32,Art.BLUE,14)
 h.text("%s  ·  %s    Bond %d    Conflict %d / 6"%[name,status,h.sim.greet(who),d.tension],245,307,17,Art.SHELL)
 if together:
  for i in 2:h.btn(23+i*226,350,211,62,"Playing  ·  "+[N.Daily.name_of(s),name][i],Art.GOLD if i==actor else Art.SHELL)
 else:
  if D.active(s).is_empty():
   h.btn(23,350,76,62,"←",Art.SHELL)
   h.btn(385,350,76,62,"→",Art.SHELL)
  h.text("Today with "+name,242,380,20,Art.BLUE,271)
 Art.sidebar(h)
 if outing>=0:
  var point=_scene_point()
  h.dot(point.x,point.y,34+2*sin(h.time*6),"ffed9d9f")
  h.dot(point.x,point.y,26,Art.GOLD)
  h.text("★",point.x,point.y,33,Art.CORAL)
  h.text("Today's mood",725,49,22)
  h.text(PLANS[outing],725,148,24,Art.WATER)
  h.text("Light up three stars in the scene",725,211,20)
  h.text("★".repeat(progress)+"☆".repeat(3-progress),725,271,38,Art.CORAL)
  h.btn(548,341,354,59,"Maybe later",Art.PAPER)
  return
 Art.tabs(h,TABS,tab)
 match tab:
  0:
   h.text("“"+WISHES[who%3]+".”",725,123,22,Art.WATER,420)
   for i in 3:
    var label=(COUPLE if who==paired else PLANS)[i]
    h.btn(506,171+62*i,438,53,label+"   "+("★" if int(d.photos)&(1<<i) else "☆"),Art.GOLD if i==who%3 else "c6eada")
   h.text("Already out today. Try tomorrow." if d.out==s.day else "35 min each   ·   Once a day",725,390,17,Art.WATER)
  1:
   h.text("Tap to reassign. Each chore takes 20 min." if together else "20 min each. Cooking uses a meal kit.",725,115,17)
   for i in 3:
    var y=143+i*65
    h.text(JOBS[i],555,y+26,18,"183a43",106)
    h.btn(614,y,158,55,ROLES[d.assigned[i]] if together else "Me",Art.PAPER)
    h.btn(786,y,161,55,"Done" if d.chores[i]==s.day else "Do it",Art.GOLD if d.chores[i]!=s.day else "e0d9c8")
   h.btn(505,350,437,57,"Discuss chores  ·  15 min" if together else "Time alone  ·  15 min","bde7d1")
  2:
   h.text("Cash  $%d      Bank  $%d"%[s.cash,s.bank],725,132,22)
   h.btn(504,173,209,54,"Deposit $20",Art.GOLD)
   h.btn(726,173,218,54,"Take $20","cde5d8")
   if together:
    h.text("Partner $%d  ·  %s"%[d.wallet,"Shared pay" if d.shared else "Separate pay"],725,252,18)
    h.btn(505,278,438,56,"Partner shift   60 min   +$30","b6e4dc")
    h.btn(505,351,438,55,"Separate pay" if d.shared else "Share pay",Art.GOLD)
   else:h.text("Move in together to manage income",725,309,18,Art.WATER)
  3:
   h.text(name+"  ·  "+status,725,127,22,Art.WATER)
   var step=N.family(s).get("step","")
   var title="How to meet"
   var sub="Go out with a friend, finish their story and share your feelings."
   if paired==who:
    title=("Make up" if d.apart else "Sleep apart") if step=="married" else N.ACTIVITIES[N.milestone(s)][0]
    sub="A new chapter together"
    var end="Move apart" if step in ["living","engaged"] else ("Divorce" if step=="married" else "Break up")
    if N.family(s).get("due",0)>0:end="Raising kids"
    h.btn(504,284,441,62,end,Art.PAPER,Art.CORAL)
   elif D.phase(s,who)=="ready" and h.sim.greet(who)>=D.MIN_BOND:
    title="Share feelings"
    sub="You can stay friends, too"
   elif not D.active(s).is_empty():
    title="Resume first date"
    sub="Open First Date in the time menu"
   h.text(sub,725,166,17,Art.WATER,423)
   h.btn(504,198,441,60,title,Art.GOLD)
   h.text("You choose how each relationship changes",725,393,16,Art.WATER)
 if ask!="":Art.confirm(h,heading,detail)

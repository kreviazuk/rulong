extends RefCounted

const Climate=preload("res://scripts/features/climate.gd")
const Years=preload("res://scripts/features/lights/years.gd")

const KEY="neighborhood"
const Daily=preload("res://scripts/features/daily_book.gd")
const Date=preload("res://scripts/features/first_date_book.gd")
const Learning=preload("res://scripts/features/learning_book.gd")

static func data(s):return s.get("extensions",{}).get(KEY,{})
static func family(s):return data(s).get("family",{})

static func child_age(s):
 var born=int(family(s).get("born",0))
 return -1 if not born else Years.age(s,born)

# The apartment and the first child's lessons used to have their own totals.
# Keep each source intact for older saves, including independent daily caps.
static func child_bond(s):
 var k=s.get("extensions",{}).get("lights",{}).get("kids",{}).get("first",{})
 return mini(100,int(family(s).get("bond",0))+int(k.get("bond",0))+int(k.get("diary",{}).get("care",0)))

static func present(s,k):
 return not k.get("away",false) or Climate.weekend(s.day)

static func child_at_home(s):
 if not family(s).get("born",0):return false
 return present(s,s.extensions.get("lights",{}).get("kids",{}).get("first",{}))

static func guest(s):
 var friend=visitor(s)
 if friend>0:return friend
 var f=family(s)
 # Partners still go to work and see friends. Shared activities bring them home.
 if s.time<540 or s.time>=1140 or (f.get("home",0)==s.day and s.time<f.get("until",0)):
  return int(f.get("who",-1))
 return -1

const CHILDREN=["Robin","Sky","Sam","Sunny"]
const ACTIVITIES={
 "apart":["Live apart",20,"Could we live apart for a while?","Could we live separately for now?","Of course. We can take our time.","Of course. Let's take it slowly.","prop_keys"],
 "bye":["Say goodbye",5,"Thanks for coming over!","Thanks for coming over!","I had a great time. See you soon!","I had fun. See you soon!","prop_bag"],
 "visit":["Visit",30,"Can I come over for tea?","Could I stop by for tea?","Of course. I just put the kettle on.","Yes! I've put the kettle on.","prop_cake"],
 "invite":["Invite over",15,"Would you like to come over today?","Want to visit me today?","I'd love to. I'll bring some fruit!","Sure! I'll bring fruit.","food_apple"],
 "talk":["Share tea",25,"Shall we sit by the window?","Shall we sit near the window?","Let's watch the boats from here.","We can watch the boats from here.","prop_cake"],
 "live":["Move in",30,"Would you like to move in with me?","Would you like to live with me?","Yes! Let's make this our home.","Yes! Let's decorate together.","prop_keys"],
 "ask":["Propose",25,"Will you marry me?","Will you be my spouse?","Yes! I can't wait to tell our friends.","Yes! I can't wait to share the news.","prop_flowers"],
 "wed":["Get married",60,"I promise to listen and grow with you.","I promise to listen and grow with you.","I do. Let's start our next chapter.","I do. Let's begin our life together.","prop_cake"],
 "share":["Share dinner",35,"How about a quiet meal together?","How about a quiet meal together?","Let's take turns cooking this week.","Let's take turns cooking this week.","food_pasta"],
 "baby":["Plan a baby",15,"How do you feel about having a child?","Would you like to raise a child together?","I'd love to. Let's pick a name together.","Yes. Let's choose a name.","prop_teddy"],
 "birth":["Welcome baby",30,"Welcome to our family, little one!","Welcome to our family, little one!","Look at those tiny fingers!","Look at those tiny fingers!","prop_teddy"],
 "play":["Play peekaboo",15,"Where did the little bear go?","Where's Teddy hiding?","Peekaboo! Here it is!","Here I am! Peekaboo!","prop_teddy"],
 "read":["Read together",20,"Shall we read one more page?","One more page together?","Yes! Does the whale find its way home?","Yes! Did the whale find its way home?","prop_book"],
 "study":["Help with homework",30,"Which part do you want help with?","Which part is tricky?","Can you show me how to draw a map?","Could you show me how to draw a map?","prop_pencil"],
 "dream":["Talk about plans",30,"What would you like to do next?","What do you want to do next?","I'd like to explore the bay on my own.","I'd like to see the bay on my own.","prop_camera"]
}
const KIDS=["play","read","study","dream"]

static func partner(s):
 var a=Date.active(s)
 return int(a.who) if a.get("step")=="dating" else -1

static func care(s):
 var age=child_age(s)
 if age<0:return ""
 if age<3:return "play"
 if age<7:return "read"
 return "study" if age<14 else "dream"

static func milestone(s):
 var f=family(s)
 match f.get("step",""):
  "living":return "ask"
  "engaged":return "wed"
  "married":
   if f.born:return care(s)
   return "birth" if f.due else "baby"
 return "live"

static func visitor(s):
 var n=data(s)
 return int(n.guest) if n.get("invited",0)==s.day and s.time<n.get("until",0) else -1

static func villa_visitor(s):
 var home=s.extensions.get("lights",{}).get("build",{})
 return int(home.host) if home.get("owned",false) and home.invite==s.day and s.time<home.until else -1

static func blocked(sim,id,op):
 var s=sim.s
 var n=data(s)
 var f=family(s)
 if not sim.is_solo() or not Date._adult(id) or op not in ACTIVITIES:return "Can't do that now."
 if s.time+ACTIVITIES[op][1]>1439:return "It's late. Come back tomorrow."
 if op in ["invite","visit"]:
  if id==f.get("who"):return "You already live together."
  if villa_visitor(s)>0:return "You have a guest at your seaside house."
  if visitor(s)>0:return "You still have a guest at home."
  if s.time<480 or s.time>=1260:return "Visit between 08:00 and 21:00."
  if n.get("invited" if op=="invite" else "visited",0)==s.day:return "You've made plans today. Try tomorrow."
  if op=="visit":return ""
  var unfinished=sim.Lights.Calls.pending(s)
  if unfinished!="":return unfinished
  if sim.greet(id)<2:return "Visit once and reach bond 2 first."
 if not sim.housed():return "First rent or buy the bayview apartment."
 if op=="invite":return ""
 if op=="bye":return "" if visitor(s)==id else "Your friend has gone home."
 if op=="talk":
  if id!=guest(s):return "They're out. Try again at 19:00."
  return "You've had tea together today." if n.get("talk",0)==s.day else ""
 if id!=partner(s):return "Go on a first date and start a relationship first."
 if op=="apart":return "" if f.get("step") in ["living","engaged"] else "Can't live apart now."
 if visitor(s)>0 and visitor(s)!=id:return "Spend time with your guest first."
 if op=="share" and not f.is_empty():
  if n.get("share",0)==s.day:return "You already ate together today."
  if s.meals<1:return "You need a meal kit to cook together."
  return ""
 if op!=milestone(s):return "You can't make those plans yet."
 if op=="ask" and s.day<=f.since:return "Spend a night together. Propose tomorrow."
 if op=="wed" and s.day<=f.engaged:return "The earliest wedding date is tomorrow."
 if op=="baby" and s.day<=f.wedding:return "Enjoy your wedding day first."
 if op=="birth" and s.day<f.due:return "You can welcome the baby on Day %d."%f.due
 if op in KIDS and not child_at_home(s):return "Your child lives away. Try this weekend."
 if op in KIDS and f.get("care",0)==s.day:return "You played together today. Try tomorrow."
 return ""

static func finish(sim,id,op,child=""):
 if blocked(sim,id,op)!="" or (op=="baby" and child not in CHILDREN):return false
 var s=sim.s
 var n=sim.extension_state(KEY)
 var f=family(s)
 var person=sim.PEOPLE[id]
 var act=ACTIVITIES[op]
 var note=""
 var gains={"social":23,"fun":8}
 sim.advance(act[1])
 match op:
  "apart":
   n.erase("family")
   note="We decided to live apart for now."
  "bye":
   n.until=floori(s.time)
   note="I walked %s to the door."%person
  "visit":
   n.visited=s.day
   sim.Lights.Calls.begin(sim,id)
   note="I visited %s for tea."%person
  "invite":
   n.invited=s.day
   n.guest=id
   n.until=mini(1439,ceili(s.time)+180)
   sim.Lights.Calls.begin(sim,id,true)
   note="%s came over to my place."%person
  "talk","share":
   n[op]=s.day
   if op=="share":
    s.meals-=1
    gains.hunger=45
    note="%s and I cooked dinner together."%person
   else:note="I shared a pot of tea with %s."%person
  "live":
   n.family={"who":id,"step":"living","since":s.day,"engaged":0,"wedding":0,"due":0,"born":0,"name":"","care":0,"bond":0}
   if visitor(s)==id:n.until=floori(s.time)
   note="%s moved in with me."%person
  "ask":
   f.engaged=s.day
   f.step="engaged"
   note="%s and I got engaged!"%person
  "wed":
   f.wedding=s.day
   f.step="married"
   note="%s and I got married!"%person
  "baby":
   f.name=child
   f.due=s.day+2
   note="We chose the name %s for our baby."%child
  "birth":
   f.born=s.day
   sim.Lights.Roots.welcome(sim)
   note="Welcome to the family, %s!"%f.name
  _:
   f.care=s.day
   f.bond=mini(100,int(f.bond)+5)
   note="I spent time with %s. %s"%[f.name,act[2]]
 if family(s).get("who")==id:
  n.family.home=s.day
  n.family.until=mini(1439,ceili(s.time)+120)
 if op not in ["live","apart","bye","ask"]:sim.reward(id,2)
 sim.event(note)
 Learning.lock_in(sim,"family-visit-"+op,act[2],act[3])
 Daily.benefit(sim,gains,"cooking" if op=="share" else "")
 sim.save()
 return true

static func valid(s):
 if not s.get("extensions",{}).has(KEY):return true
 var n=data(s)
 if not n is Dictionary or not Date.LifePath.is_solo(s):return false
 for key in n:
  match key:
   "visited","invited","talk","share":
    if not Learning.integer(n[key],1,s.day):return false
   "guest","until","family":pass
   _:return false
 if n.has("invited") or n.has("guest") or n.has("until"):
  if not n.has("invited") or not Date._adult(n.get("guest")) or not Learning.integer(n.get("until"),1,1439):return false
 if not n.has("family"):return true
 var f=n.family
 if not f is Dictionary or not Date._adult(f.get("who")) or f.who!=partner(s):return false
 if f.get("step") not in ["living","engaged","married"]:return false
 if not Learning.integer(f.get("since"),Date.active(s).day,s.day):return false
 if f.has("home") or f.has("until"):
  if not Learning.integer(f.get("home"),f.since,s.day) or not Learning.integer(f.get("until"),1,1439):return false
 for key in ["engaged","wedding","born","care"]:
  if not Learning.integer(f.get(key),0,s.day):return false
 if not Learning.integer(f.get("due"),0,s.day+2) or not Learning.integer(f.get("bond"),0,100):return false
 if (f.step!="living")!=(f.engaged>0) or (f.step=="married")!=(f.wedding>0):return false
 if (f.engaged and f.engaged<=f.since) or (f.wedding and f.wedding<=f.engaged):return false
 if f.due:
  if not f.wedding or f.due<f.wedding+3 or f.get("name") not in CHILDREN:return false
 elif f.get("name")!="":return false
 if f.born and (not f.due or f.born<f.due):return false
 if f.care and (not f.born or f.care<f.born):return false
 return (f.bond>0)==(f.care>0)

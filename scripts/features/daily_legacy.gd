extends RefCounted

const Kids=preload("res://scripts/features/lights/kids.gd")
const House=preload("res://scripts/features/lights/hearth_book.gd")
const Book=preload("res://scripts/features/daily_book.gd")
const PERSONAL=["neighborhood","first_date","friend_stories","friend_plans","neighbors","picnic","handover","midnight","dawn","sun","camp"]

static func family(s):
 return s.extensions.get("neighborhood",{}).get("family",{})

static func stage(s):
 var age=Book.age(s)
 return "Young adult" if age<35 else ("Middle-aged" if age<60 else "Senior")

static func blocked(s):
 if Book.age(s)<70:return "At 70, you can pass your legacy on."
 var f=family(s)
 if f.get("due",0)>0:
  if not f.born:return "Welcome your baby and help them grow up first."
  if Book.Years.age(s,f.born)<18:return "Wait until your children are at least 18."
 return Kids.blocked(s)

static func heir(s):
 var child=family(s).get("name","")
 if child!="":return Kids.stored(s).get("heir",child)
 return "River" if Book.name_of(s)!="River" else "Casey"

# Time never forces an ending. Build and validate the successor as a copy first.
# The Life instance, tasks and careers share the root state dictionary.
static func inherit_home(sim):
 var s=sim.s
 if not sim.is_solo() or blocked(s)!="" or sim.source=="blocked":return false
 var candidate=s.duplicate(true)
 var current=Book.read(s)
 var successor=Book.initial(s)
 var parent=int(family(s).get("who",0))
 var history={"friends":s.friends.duplicate(),"skills":current.skills.duplicate(),"goals":current.earned.duplicate()}
 var stars=0
 for skill in Book.SKILLS:stars+=Book.level(s,skill)
 var business=s.extensions.get("lights",{}).get("business",{})
 var story="The family photos and diaries went to "+heir(s)
 for k in Kids.profiles(s):
  if k.name!=heir(s):continue
  var entries=k.get("diary",{}).get("turns",[])
  if not entries.is_empty():story=k.name+"  ·  "+Kids.Days.caption(entries.back())
  break
 history.estate={
  "summary":"Cash $%d    Savings $%d    Skill levels %d"%[s.cash,s.bank,stars],
  "stores":"Shops %d    Rentals %d    Postcards %d"%[
   business.get("stores",{}).size(),business.get("rentals",{}).size(),
   s.extensions.get("lights",{}).get("walk",{}).get("cards",{}).size()],
  "story":story}
 sim.Lights.Bequest.pass_on(s,candidate,history)
 Kids.archive(candidate,history)
 sim.Lights.Roots.inherit_home(s,candidate,history,heir(s))
 House.inherit_house(candidate,history)
 # Keep household competitions and daily limits. A new heir chooses
 # their own traits and actions, keeping the player's time settings.
 var town=candidate.extensions.get("lights",{})
 # Keep the resort, case book and arcade records in the family. Personal
 # relationships, movie dates and childhood diaries go in this generation.
 for key in ["ties","childhood","school","cinema","chapters","letters"]:
  if town.has(key):
   history.get_or_add("lights",{})[key]=town[key]
   town.erase(key)
 # The household keeps its camera roll and any paid delivery.
 if town.get("phone",{}):
  town.phone.chat={}
  town.phone.erase("shared")
  town.phone.post=0
  town.phone.topic=0
 town.erase("routines")
 town.erase("tensions")
 # Visitors and conversation indexes belong to a particular resident.
 # Journal captions follow the household's retained camera roll.
 town.erase("bay33_visitors")
 town.erase("bay33_dialogue")
 town.erase("bay34_mystery")
 sim.Lights.Vitality.inherit_home(candidate,history)
 sim.Lights.Town.inherit(candidate,history)
 if town.has("bonds"):
  history.get_or_add("lights",{}).bonds=town.bonds
  town.erase("bonds")
 if not town.get("walk",{}).is_empty():town.walk.route={}
 if not town.get("planner",{}).is_empty():
  history.get_or_add("lights",{}).planner=town.planner.duplicate(true)
  town.planner.traits=[]
  town.planner.queue=[]
  town.planner.last=-1
 for key in PERSONAL:
  if candidate.extensions.has(key):
   history[key]=candidate.extensions[key]
   candidate.extensions.erase(key)
 successor.archive=current.archive.duplicate()
 for relative in current.parents:successor.parents.append(int(relative))
 if parent>0 and parent not in successor.parents:successor.parents.append(parent)
 successor.name=heir(s)
 successor.response=current.response
 if current.has("letter"):successor.letter=current.letter
 successor.choice=current.choice
 successor.gig=current.gig
 successor.archive.append({"day":int(s.day),"name":current.name,"age":Book.age(s),
  "partner":parent,"heir":successor.name,"stars":stars,"memories":history})
 candidate.extensions[Book.KEY]=successor
 candidate.extensions.life_path.partner="single"
 candidate.friends={}
 candidate.met={}
 if parent>0:candidate.friends[str(parent)]=12
 if not sim.valid(candidate):return false
 var old={"bank":s.bank,"extensions":s.extensions,"friends":s.friends,"met":s.met,"today":s.today.duplicate(),"done":s.done.duplicate()}
 for k in ["bank","extensions","friends","met"]:s[k]=candidate[k]
 sim.event("%s passed away peacefully. %s began a new chapter in Maple Bay."%[current.name,successor.name])
 sim.save()
 if sim.local and not sim.saved:
  s.merge(old,true)
  return false
 return true

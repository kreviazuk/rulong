extends RefCounted

const Kids=preload("res://scripts/features/lights/kids.gd")
const House=preload("res://scripts/features/lights/hearth_book.gd")
const Book=preload("res://scripts/features/daily_book.gd")
const PERSONAL=["neighborhood","first_date","friend_stories","friend_plans","neighbors","picnic","handover","midnight","dawn","sun","camp"]

static func family(s):
 return s.extensions.get("neighborhood",{}).get("family",{})

static func stage(s):
 var age=Book.age(s)
 return "青年" if age<35 else ("中年" if age<60 else "老年")

static func blocked(s):
 if Book.age(s)<70:return "年满 70 岁后，可以选择让下一代接手"
 var f=family(s)
 if f.get("due",0)>0:
  if not f.born:return "先迎接宝宝，再陪伴孩子长大"
  if Book.Years.age(s,f.born)<18:return "等孩子满 18 岁后再交接"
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
 var story="把家里的老照片和日记也交给了 "+heir(s)
 for k in Kids.profiles(s):
  if k.name!=heir(s):continue
  var entries=k.get("diary",{}).get("turns",[])
  if not entries.is_empty():story=k.name+"  ·  "+Kids.Days.caption(entries.back())
  break
 history.estate={
  "summary":"现金 %d    存款 %d    技能总计 %d 级"%[s.cash,s.bank,stars],
  "stores":"店铺 %d 家    出租房 %d 处    明信片 %d 张"%[
   business.get("stores",{}).size(),business.get("rentals",{}).size(),
   s.extensions.get("lights",{}).get("walk",{}).get("cards",{}).size()],
  "story":story}
 Kids.archive(candidate,history)
 House.inherit_house(candidate,history)
 # Keep household competitions and daily limits. A new heir chooses
 # their own traits and actions, keeping the player's time settings.
 var town=candidate.extensions.get("lights",{})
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
 var old={"extensions":s.extensions,"friends":s.friends,"met":s.met,"today":s.today.duplicate(),"done":s.done.duplicate()}
 for k in ["extensions","friends","met"]:s[k]=candidate[k]
 sim.event("%s passed away peacefully. %s began a new chapter in Maple Bay."%[current.name,successor.name])
 sim.save()
 if sim.local and not sim.saved:
  s.merge(old,true)
  return false
 return true

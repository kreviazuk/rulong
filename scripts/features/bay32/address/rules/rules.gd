extends RefCounted

# Read-only projections. Opening the directory never starts Town News, Moving
# Day or a visit, and never creates an extension on a pre-lights save.
const Residents=preload("res://scripts/features/lights/residents.gd")
const Moving=preload("res://scripts/features/lights/moving_book.gd")
const Visit=preload("res://scripts/features/lights/visit_book.gd")
const Calls=preload("res://scripts/features/lights/call_book.gd")
const Clock=preload("res://scripts/features/neighborhood_clock.gd")
const Friends=preload("res://scripts/features/friend_book.gd")

# Visit.interact has a local threshold, with no public preview method.
# It remains the authority when the player actually accepts an invitation.
const GOALS=[6,2,4,3,3]

static func _home(s,id):
 var index=Residents.IDS.find(id)
 if index<0:return -1
 var people=Residents.world(s).get("people",[])
 # Same fallback as open_house.start, without calling Residents.setup.
 if people.is_empty():return id%2
 if index>=people.size() or not people[index] is Dictionary:return -1
 var value=people[index].get("home")
 return int(value) if Visit.Num.integer(value,0,Residents.HOMES.size()-1) else -1

static func profile(g,id)->Dictionary:
 if not Visit.D._adult(id):return {}
 id=int(id)
 var s=g.s
 var home=_home(s,id)
 if home<0:return {}
 var family:Array[int]=[id]
 var result={"id":id,"name":g.sim.PEOPLE[id],"home":home,"family":family,
  "household":id,"phase":0,"with_player":Visit.N.family(s).get("who")==id,
  "moved":false,"previous_home":-1,"move_day":0,"packing":false}
 # Relationship order identifies a partner only. Each person's own home
 # always comes from the fixed roster, including after a relationship swap.
 var world=Residents.world(s)
 var slot=Residents.pos(world,id)
 if slot>=0 and slot<18 and slot/2<world.links.size() and not result.with_player:
  var peer=Residents.peer(s,id)
  if peer in Residents.IDS and not Residents.protected(s,id) and not Residents.protected(s,peer):
   result.phase=int(world.links[slot/2].phase)
   if result.phase>=2:
    family.append(peer)
    family.sort()
    # Two existing homes can differ. Keep both doors then, so each
    # invitation opens the same home shown in Visits & Memories.
    if _home(s,peer)==home:result.household=family.front()
 var moving=Moving.read(s)
 var offer=moving.get("offer",{})
 result.packing=offer.get("who")==id and offer.get("home")==home and offer.get("pick",-1)>=0
 # Newest first. An offer alone must never displace a doorplate.
 for row in moving.get("log",[]):
  if row[1]!=id:continue
  if row[3]==home:
   result.moved=true
   result.previous_home=int(row[2])
   result.move_day=int(row[0])
  break
 return result

static func _reserved(s,id):
 if Visit._out(s,id):return true
 var lights=s.extensions.get("lights",{})
 var booth=lights.get("commons",{})
 if booth.get("end",-1)==0 and booth.team.any(func(n):return n==id):return true
 var stall=lights.get("sidewalk",{})
 if stall.get("end",-1)==0 and (stall.a==id or stall.b==id):return true
 if lights.get("cinema",{}).get("active",{}).get("guest")==id:return true
 var picnic=s.extensions.get("picnic",{})
 if picnic.get("day")==s.day and picnic.get("who")==id and picnic.get("state") in ["booked","playing"]:return true
 var plans=Friends.pending(s)
 return plans.get("who")==id and plans.day==s.day

static func _answer(reason,goal=0,until=0,detail="")->Dictionary:
 return {"ok":reason in ["ready","revisit"],"reason":reason,"free":reason=="revisit",
  "goal":goal,"until":until,"detail":detail}

static func eligibility(g,id)->Dictionary:
 if not Visit.D._adult(id) or not g.sim.is_solo():return _answer("invalid")
 id=int(id)
 var s=g.s
 if _home(s,id)<0:return _answer("invalid")
 if Visit.N.family(s).get("who")==id:return _answer("together")
 # Calls.active also reports guests in the player's own house. A host
 # cannot re-enter that invitation through the guest's front door.
 if Visit.visitor(s)>0:return _answer("guest")
 if Calls.active(s)==id:return _answer("revisit",0,int(Calls.read(s).until))
 if s.time<480 or s.time>=1260:return _answer("night")
 if _reserved(s,id):return _answer("away")
 var row=Visit.profile(s,id)
 var block=Visit.check_action(g.sim,id,"visit")
 if block!="":return _answer("hurt" if row.hurt else "used",0,0,block)
 # The base street roster has no home slot at all for some residents.
 # Honor real outings, shifts and Living Town, leaving open hours callable.
 var place=Clock.at(g,id)
 if not place.is_empty():
  # The apartment is also a work site and an evening social stop.
  # Only a home rest or family time means the resident is receiving.
  var town=Clock.Town.read(s)
  var home_time=place[0]=="home" and s.time<1200 and Residents.active(s) and town.get("day")==s.day and town.slot==Clock.Town.period(s.time)
  if not home_time or int(Clock.Town.person(town,id).action) not in [0,3]:
   return _answer("away",0,0,place[1])
 var goal=GOALS[Visit.personality(s,id)]
 if row.trust<goal and g.sim.greet(id)<goal:return _answer("friendship",goal)
 return _answer("ready",goal)

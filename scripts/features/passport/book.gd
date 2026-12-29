extends RefCounted

# Earn a specialty by studying or by passing an exam. Only Word Park
# practice advances word mastery and earns word or level rewards.
const Save=preload("res://scripts/features/solo_save.gd")
const Dispatch=preload("res://scripts/features/harbor/dispatch.gd")
const WordBook=preload("res://scripts/features/word_park_book.gd")
const KEY="bay_passport"
const MAX_PASSES=3
const EXAM_SIZE=10
const EXAM_PASS=9

const TRACKS=[
 {
  "id":"culinary",
  "title":"Culinary & Café",
  "icon":"cupcake",
  "pay":28,
  "opd":[3],
  "tiers":[
   {"course":"","zones":[3],"need":2,"course_label":"OPD · Food (2 levels)","topic":"3D Home Cooking & Word Hunt"},
   {"course":"e","units":[10,11],"need":1,"alt_opd":8,"course_label":"VIU Elementary · U10–11 Food & Kitchen","topic":"3D Cake Patisserie & Café Drink R&D"},
   {"course":"i","units":[25,49],"need":1,"course_label":"VIU Intermediate · U25 Cooking / U49 Cafés","topic":"Night Market Food Truck & Feast Host"}
  ]
 },
 {
  "id":"wheels",
  "title":"Wheels & Motors",
  "icon":"cab",
  "pay":32,
  "opd":[7],
  "tiers":[
   {"course":"","zones":[7],"need":2,"course_label":"OPD · Travel (2 levels)","topic":"Town Bike, Sightseeing Bus & Ben's Ride"},
   {"course":"e","units":[49],"need":1,"alt_opd":6,"course_label":"VIU Elementary · U49 Moving","topic":"Coast Driving License & Woodland Trails"},
   {"course":"i","units":[28,29,30],"need":2,"course_label":"VIU Intermediate · U28–30 Transport & Road","topic":"3D Tire Pitstop Workshop & Pro Racing"}
  ]
 },
 {
  "id":"ocean",
  "title":"Ocean & Marine",
  "icon":"play_island",
  "pay":34,
  "opd":[10,11],
  "tiers":[
   {"course":"","zones":[10,11],"lesson":"Beach","need":2,"course_label":"OPD · Beach (2 levels)","topic":"Snorkeling Album & Lantern Quay Pass"},
   {"course":"e","units":[28,23],"need":1,"alt_opd":8,"course_label":"VIU Elementary · U23 Sports / U28 Weather","topic":"Beach Water Sports, Yacht & Lighthouse Watch"},
   {"course":"i","units":[51,6],"need":1,"course_label":"VIU Intermediate · U6 Nature / U51 Sea Holidays","topic":"Rescue Speedboat, Deep-Sea ROV & Luxury Cruise"}
  ]
 },
 {
  "id":"sky",
  "title":"Sky & Summit",
  "icon":"compass",
  "pay":36,
  "opd":[7,11],
  "tiers":[
   {"course":"","zones":[7,11],"need":2,"course_label":"OPD · Travel / Outdoors (2 levels)","topic":"Island Camping, Stargazing & Airport Terminal"},
   {"course":"e","units":[18,32],"need":1,"alt_opd":8,"course_label":"VIU Elementary · U18 Holidays / U32 Travelling","topic":"Airport Baggage Claim, Balloon & Ski Trip"},
   {"course":"i","units":[46,47],"need":2,"course_label":"VIU Intermediate · U46–47 Air Travel & Bookings","topic":"Flight School Pilot License & Cloud Peak Climb"}
  ]
 },
 {
  "id":"home",
  "title":"Home, Flora & Pets",
  "icon":"house",
  "pay":26,
  "opd":[2,10],
  "tiers":[
   {"course":"","zones":[2,10],"need":2,"course_label":"OPD · Home / Explore (2 levels)","topic":"Apartment Furnishing, Balcony Garden & Pet Walk"},
   {"course":"e","units":[12,13,31],"need":1,"alt_opd":8,"course_label":"VIU Elementary · U12–13 Home / U31 Animals","topic":"3D Floral Workshop, Pet Salon & Build a Home"},
   {"course":"i","units":[8,17,18],"need":1,"course_label":"VIU Intermediate · U17–18 Home / U8 Animals","topic":"Pet Families, Moving Day & Villa Remodeling"}
  ]
 },
 {
  "id":"arts",
  "title":"Arts, Books & Media",
  "icon":"stories",
  "pay":30,
  "opd":[6,11],
  "tiers":[
   {"course":"","zones":[6,11],"need":2,"course_label":"OPD · Community / Leisure (2 levels)","topic":"Travel Photo Journal & 8-Ball Pool"},
   {"course":"e","units":[24,35],"need":1,"alt_opd":8,"course_label":"VIU Elementary · U24 Cinema / U35 The Media","topic":"Library Night Shift, Star Cinema & Dinosaur Dig"},
   {"course":"i","units":[43,54],"need":1,"course_label":"VIU Intermediate · U43 Books & Films / U54 IT","topic":"3D Movie Dubbing Studio & Bay Gazette"}
  ]
 },
 {
  "id":"commerce",
  "title":"Commerce & Work",
  "icon":"briefcase",
  "pay":30,
  "opd":[0,8,9],
  "tiers":[
   {"course":"","zones":[0,8],"need":2,"course_label":"OPD · Daily Life / Careers (2 levels)","topic":"Don Quijote Store, Market & Inn Shifts"},
   {"course":"e","units":[14,19],"need":1,"alt_opd":8,"course_label":"VIU Elementary · U14 Jobs / U19 Shopping","topic":"Full Bay Festival, Storage Auction & Shop Counter"},
   {"course":"i","units":[39,40],"need":2,"course_label":"VIU Intermediate · U39–40 Business & Finance","topic":"Pearl Island Resort & Family Fund Investing"}
  ]
 },
 {
  "id":"bonds",
  "title":"Bonds & Mystery",
  "icon":"chat",
  "pay":28,
  "opd":[0,1],
  "tiers":[
   {"course":"","zones":[0,1],"need":2,"course_label":"OPD · Greetings / Family (2 levels)","topic":"Neighbor Doorbells, Outings & Neighborhood Chat"},
   {"course":"e","units":[7,34,48],"need":2,"alt_opd":8,"course_label":"VIU Elementary · U7 Feelings / U34 Crime / U48 Talk","topic":"Detective Case Files, Romance & Bay Commons"},
   {"course":"i","units":[15,56,67],"need":2,"course_label":"VIU Intermediate · U15 Romance / U56 Crime / U67 Debate","topic":"Town mysteries, the night market & family stories"}
  ]
 }
]

# Keep legacy activity IDs for saved receipts and daily passes. Only these
# professional activities check a license. Everything else is a study topic.
const LICENSES=["bus","drive","pitstop","yacht","beacon","rescue","rov","liner","pilot"]
const GATES={
 "kitchen":["culinary",1,"Hands-on 3D cooking"],
 "wordhunt":["culinary",1,"3D Word Hunt"],
 "patisserie":["culinary",2,"Custom cake patisserie"],
 "cafe_paths":["culinary",2,"Café drink R&D"],
 "foodtruck":["culinary",3,"Night market food truck"],
 "bike":["wheels",1,"Town bicycle"],
 "bus":["wheels",1,"Bay sightseeing bus"],
 "short_ride":["wheels",1,"Station ride with Ben"],
 "drive":["wheels",2,"Coast driving license"],
 "trails":["wheels",2,"Ranch & mountain trails"],
 "pitstop":["wheels",3,"3D Tire Pitstop Workshop"],
 "dive":["ocean",1,"Snorkeling & marine album"],
 "quay":["ocean",1,"Lantern Quay attractions"],
 "water":["ocean",2,"Beach water sports"],
 "yacht":["ocean",2,"Yacht free sailing"],
 "beacon":["ocean",2,"Lighthouse night watch"],
 "rescue":["ocean",3,"Bay rescue speedboat"],
 "rov":["ocean",3,"Deep-sea ROV expedition"],
 "liner":["ocean",3,"Luxury cruise voyage"],
 "camp":["sky",1,"Island camping & stargazing"],
 "terminal":["sky",1,"Airport check-in terminal"],
 "baggage":["sky",2,"Airport baggage claim"],
 "balloon":["sky",2,"Flower Island hot air balloon"],
 "ski":["sky",2,"Frostpine chairlift & skiing"],
 "pilot":["sky",3,"Flight school pilot license"],
 "climb":["sky",3,"Cloud Peak rock climbing"],
 "furnish":["home",1,"Apartment interior furnishing"],
 "greenhouse":["home",1,"Balcony greenhouse garden"],
 "pets":["home",1,"Pet companions & fetch"],
 "florist":["home",2,"3D Floral Workshop"],
 "grooming":["home",2,"South Pier Pet Salon"],
 "build":["home",2,"Build a Home & Courtyard"],
 "pet_families":["home",3,"Pet breeding & training"],
 "moving":["home",3,"Neighbor Moving Day"],
 "interior":["home",3,"Villa full remodeling"],
 "journal":["arts",1,"Travel photo journal"],
 "pool":["arts",1,"8-Ball pool matches"],
 "library":["arts",2,"Library night shift"],
 "cinema":["arts",2,"Metro Market & Star Cinema"],
 "fossil":["arts",2,"Dinosaur fossil excavation"],
 "dubbing":["arts",3,"3D Movie Dubbing Studio"],
 "gazette":["arts",3,"Bay Gazette reporter"],
 "donki":["commerce",1,"Don Quijote store"],
 "festival_all":["commerce",2,"Full Bay Festival & Auction"],
 "shopfront":["commerce",2,"Personal Shop Counter"],
 "islet":["commerce",3,"Pearl Island Resort"],
 "bequest":["commerce",3,"Family Fund & Investing"],
 "address":["bonds",1,"Visit neighbor homes"],
 "friends":["bonds",1,"Friend outings & chat"],
 "cases":["bonds",2,"Detective case files"],
 "friend_stories":["bonds",2,"Heart-to-heart & First Date"],
 "commons":["bonds",2,"Bay Commons community fairs"],
 "mystery":["bonds",3,"3D Town Mysteries"],
 "childhood":["bonds",3,"Growing Together & Family Legacy"]
}

static var _books={}

static func catalog(code:String):
 if not _books.has(code):
  var b=WordBook.new(code)
  if not b.load_catalog():return null
  _books[code]=b
 return _books[code]

static func _int_ok(v,lo:int,hi:int)->bool:
 return (v is int or v is float) and is_finite(v) and v==int(v) and int(v)>=lo and int(v)<=hi

static func valid(record)->bool:
 var ext=record.get("extensions",{})
 if not ext is Dictionary:return false
 if not ext.has(KEY):return true
 var d=ext[KEY]
 if not d is Dictionary:return false
 var top=int(record.get("day",1))
 if not _int_ok(d.get("day",1),1,top):return false
 if not _int_ok(d.get("passes",0),0,MAX_PASSES):return false
 if not _int_ok(d.get("review_day",0),0,top):return false
 var certified=d.get("certified",{})
 if not certified is Dictionary or certified.size()>TRACKS.size():return false
 for id in certified:
  if not id is String or track_by_id(id).id!=id or not _int_ok(certified[id],1,3):return false
 for field in ["trial","paid"]:
  var arr=d.get(field,[])
  if not arr is Array or arr.size()>GATES.size():return false
  var seen={}
  for item in arr:
   if not item is String or not GATES.has(item) or seen.has(item):return false
   seen[item]=true
 for k in d:
  if k not in ["day","passes","review_day","trial","paid","certified"]:return false
 return true

static func read_state(s:Dictionary)->Dictionary:
 var d=s.get("extensions",{}).get(KEY,{})
 if not d is Dictionary:d={}
 var same=int(d.get("day",0))==int(s.get("day",1))
 return {
  "certified":d.get("certified",{}).duplicate(),
  "passes":clampi(int(d.get("passes",0)),0,MAX_PASSES),
  "review_day":int(d.get("review_day",0)),
  "trial":d.get("trial",[]).duplicate() if same else [],
  "paid":d.get("paid",[]).duplicate() if same else []
 }

static func _write_state(sim)->Dictionary:
 var ext=sim.s.extensions
 if not ext.get(KEY) is Dictionary:
  ext[KEY]={"day":int(sim.s.day),"passes":0,"review_day":0,"trial":[],"paid":[]}
 var d=ext[KEY]
 if int(d.get("day",0))!=int(sim.s.day):
  d.day=int(sim.s.day)
  d.trial=[]
  d.paid=[]
 if not d.has("certified"):d.certified={}
 if not d.has("passes"):d.passes=0
 if not d.has("review_day"):d.review_day=0
 if not d.get("trial") is Array:d.trial=[]
 if not d.get("paid") is Array:d.paid=[]
 return d

static func track_index(track_id:String)->int:
 for i in TRACKS.size():
  if TRACKS[i].id==track_id:return i
 return 0

static func track_by_id(track_id:String)->Dictionary:
 return TRACKS[track_index(track_id)]

static func known_map(s:Dictionary,code:String)->Dictionary:
 var save_key=WordBook.KEY if code=="" else "viu_"+code
 var rec=s.get("extensions",{}).get(save_key,{})
 var k=rec.get("known",{}) if rec is Dictionary else {}
 return k if k is Dictionary else {}

static func cleared_opd_levels(s:Dictionary,zones:Array)->int:
 var b=catalog("")
 if b==null:return 0
 var known=known_map(s,"")
 var total=0
 for z in zones:
  if z<0 or z>=b.areas.size():continue
  for lvl in b.areas[z].levels:
   var ok=true
   for w in lvl.words:
    if not known.has(w[WordBook.ID]):
     ok=false
     break
   if ok:total+=1
 return total

static func cleared_viu_units(s:Dictionary,code:String,units:Array)->int:
 var b=catalog(code)
 if b==null:return 0
 var known=known_map(s,code)
 var total=0
 for u in units:
  var idx=u-1
  if idx<0 or idx>=b.areas.size():continue
  var ok=true
  for lvl in b.areas[idx].levels:
   for w in lvl.words:
    if not known.has(w[WordBook.ID]):
     ok=false
     break
   if not ok:break
  if ok:total+=1
 return total

static func cleared_viu_levels(s:Dictionary,code:String,units:Array)->int:
 var b=catalog(code)
 if b==null:return 0
 var known=known_map(s,code)
 var total=0
 for u in units:
  var idx=u-1
  if idx<0 or idx>=b.areas.size():continue
  for lvl in b.areas[idx].levels:
   var ok=true
   for w in lvl.words:
    if not known.has(w[WordBook.ID]):
     ok=false
     break
   if ok:total+=1
 return total

static func tier_progress(s:Dictionary,tier_def:Dictionary)->Dictionary:
 var code=tier_def.course
 if code=="":
  var done=cleared_opd_levels(s,tier_def.zones)
  return {"done":mini(done,tier_def.need),"need":tier_def.need,"met":done>=tier_def.need,"raw":done}
 var units_done=cleared_viu_units(s,code,tier_def.units)
 var met=units_done>=tier_def.need
 if not met and tier_def.has("alt_opd"):
  var opd_zones=tier_def.get("alt_zones",[])
  if not opd_zones.is_empty():
   var opd_done=cleared_opd_levels(s,opd_zones)
   if opd_done>=int(tier_def.alt_opd):met=true
 return {"done":mini(units_done,tier_def.need),"need":tier_def.need,"met":met,"raw":units_done}

static func evaluate_track(s:Dictionary,track:Dictionary)->Dictionary:
 var t0=track.tiers[0]
 var t1=track.tiers[1].duplicate()
 t1.alt_zones=track.opd
 var t2=track.tiers[2]
 var p1=tier_progress(s,t0)
 var p2=tier_progress(s,t1)
 var p3=tier_progress(s,t2)
 # Existing Word Park saves retain their earned stars without any migration.
 var stars=0
 if p3.met:stars=3
 elif p2.met:stars=2
 elif p1.met:stars=1
 var certificates=s.get("extensions",{}).get(KEY,{}).get("certified",{})
 stars=maxi(stars,int(certificates.get(track.id,0)))
 var lvl_count=cleared_opd_levels(s,track.opd) \
  +cleared_viu_levels(s,"e",t1.units) \
  +cleared_viu_levels(s,"i",t2.units)
 var mastery=mini(10,lvl_count/3)
 var bonus_pct=mastery*5
 if stars>=2:bonus_pct+=10
 if stars>=3:bonus_pct+=15
 return {
  "stars":stars,
  "tiers":[p1,p2,p3],
  "cleared_levels":lvl_count,
  "mastery":mastery,
  "bonus_pct":bonus_pct
 }

static func total_stars(s:Dictionary)->int:
 var sum=0
 for t in TRACKS:sum+=evaluate_track(s,t).stars
 return sum

static func requires_license(gate_key:String)->bool:
 return gate_key in LICENSES

static func gate_unlocked(s:Dictionary,gate_key:String)->bool:
 if not requires_license(gate_key):return true
 var state=read_state(s)
 if gate_key in state.trial:return true
 var spec=GATES[gate_key]
 var track=track_by_id(spec[0])
 return evaluate_track(s,track).stars>=int(spec[1])

# Resolve OPD topics by title instead of page offsets. This keeps the
# recommended lesson and exam on the same subject when the book changes.
static func _lessons(b,tier:Dictionary,exam:bool)->Array:
 var opd=tier.course==""
 var zones=tier.zones if opd else tier.units.map(func(u):return u-1)
 var result=[]
 for z in zones:
  if z<0 or z>=b.areas.size():continue
  for level in b.areas[z].levels:
   if tier.has("lesson") and level.title!=tier.lesson:continue
   result.append(level)
   if exam and opd and result.size()>=tier.need:return result
  if exam and not opd and tier.need==1:break
 return result

static func next_target(s:Dictionary,track:Dictionary,desired_tier:int=-1)->Dictionary:
 var idx=desired_tier-1 if desired_tier in [1,2,3] else mini(2,evaluate_track(s,track).stars)
 var tier=track.tiers[idx]
 var b=catalog(tier.course)
 var lessons=_lessons(b,tier,false) if b!=null else []
 if lessons.is_empty():return {"course":"","zone":0,"level":0,"tier":idx+1}
 var known=known_map(s,tier.course)
 for lvl in lessons:
  for w in lvl.words:
   if not known.has(w[WordBook.ID]):
    return {"course":tier.course,"zone":lvl.zone,"level":lvl.number,"tier":idx+1}
 return {"course":tier.course,"zone":lessons[0].zone,"level":lessons[0].number,"tier":idx+1}

static func exam_pool(s:Dictionary,track:Dictionary,tier_num:int)->Dictionary:
 var tier=track.tiers[clampi(tier_num-1,0,2)]
 var b=catalog(tier.course)
 var known=known_map(s,tier.course)
 var fresh=[]
 var familiar=[]
 if b!=null:
  for lvl in _lessons(b,tier,true):
   for word in lvl.words:
    if known.has(word[WordBook.ID]):familiar.append(word)
    else:fresh.append(word)
 fresh.shuffle()
 familiar.shuffle()
 fresh.append_array(familiar)
 return {"course":tier.course,"words":fresh.slice(0,EXAM_SIZE)}

static func _commit(sim,change:Callable)->bool:
 return Save.commit(sim,func():change.call(_write_state(sim)))

# One certificate write, no synthetic correct answers, no cash, no removal
# of previous mistakes. Passing a lower level cannot revoke a higher one.
static func certify_tier(sim,track:Dictionary,tier_num:int)->bool:
 if tier_num not in [1,2,3] or not track.has("id") or track_by_id(track.id).id!=track.id:return false
 if int(read_state(sim.s).certified.get(track.id,0))>=tier_num:return true
 return _commit(sim,func(d):d.certified[track.id]=tier_num)

static func award_review_pass(sim)->bool:
 var st=read_state(sim.s)
 if st.review_day==int(sim.s.day) or st.passes>=MAX_PASSES:return false
 return _commit(sim,func(d):
  d.passes=st.passes+1
  d.review_day=int(sim.s.day)
 )

static func use_day_pass(sim,gate_key:String)->bool:
 if not requires_license(gate_key) or gate_unlocked(sim.s,gate_key):return false
 var st=read_state(sim.s)
 if st.passes<=0:return false
 return _commit(sim,func(d):
  d.passes=st.passes-1
  d.trial.append(gate_key)
 )

static func settle_payout(sim,gate_key:String,town_event:String="")->Dictionary:
 if not GATES.has(gate_key) or not gate_unlocked(sim.s,gate_key):return {}
 if gate_key in read_state(sim.s).paid:
  # Someone who towed a boat before the watch can still answer the call
  # that same day, but never receive a second daily bonus.
  if (gate_key=="rescue" and Dispatch.pending(sim.s)) or (town_event!="" and town_event not in sim.s.today):
   Save.commit(sim,func():
    Dispatch.record(sim,gate_key)
    if town_event!="":sim.event(town_event)
   )
  return {}
 var spec=GATES[gate_key]
 var track=track_by_id(spec[0])
 var info=evaluate_track(sim.s,track)
 var amount=roundi(float(track.pay)*(1.0+float(info.bonus_pct)/100.0))
 var paid=_commit(sim,func(d):
  d.paid.append(gate_key)
  if town_event!="":sim.event(town_event)
  Dispatch.record(sim,gate_key)
  sim.s.cash+=amount
  sim.s.pay+=amount
  sim.advance(20,4)
  sim.event("Daily activity bonus · "+spec[2]+" +$"+str(amount))
 )
 if not paid:return {}
 return {"amount":amount,"bonus_pct":info.bonus_pct,"title":spec[2],"track":track.title}

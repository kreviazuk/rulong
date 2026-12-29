extends RefCounted

signal saving

# This game has its own save file. No changes to any other game's data.
const Lights=preload("res://scripts/features/lights/book.gd")
const Years=preload("res://scripts/features/lights/years.gd")
const Pace=preload("res://scripts/features/lights/pace.gd")
const StallLedger=preload("res://scripts/features/stall_ledger.gd")
const DeliveryBook=preload("res://scripts/features/delivery_book.gd")
const RubyBook=preload("res://scripts/features/ruby_book.gd")
const PlayhouseBook=preload("res://scripts/features/playhouse_book.gd")
const Neighbors=preload("res://scripts/features/neighbors.gd")
const Household=preload("res://scripts/household.gd")
var tasks
var careers
const Careers=preload("res://scripts/career_progress.gd")
const Market=preload("res://scripts/features/market_catalog.gd")
const CafeItems=preload("res://scripts/features/cafe_items.gd")
const CafeGuestBook=preload("res://scripts/features/cafe_guest_book.gd")
const CafeCoaching=preload("res://scripts/features/cafe_coaching.gd")
const CafePaths=preload("res://scripts/features/cafe_path_book.gd")
const CafeSpecial=preload("res://scripts/features/cafe_special_book.gd")
const LifePath=preload("res://scripts/features/life_path.gd")
const PATH="user://maple-bay-v1.json"
const KEY=["cafe","home","market","inn","bakery","clinic","school","garage","bank","library","florist","diner","post","museum","station"]
const EN=["Maple Café","Bayview Apartments","Fresh Market","Harbor Inn","Honey Bakery","Health Clinic","Oak School","Auto Garage","Bay Bank","Public Library","Flower Shop","Sunset Diner","Post Office","Art Museum","Bay Station"]
const ZH=EN # Legacy field name used by venue extensions.
const PEOPLE=["Alex","Mia","Arthur","Kai","Olivia","Louis","Chloe","Emma","Hugo","Leo","Rosa","Daisy","Oscar","June","Eli","Ben","Ruby","Frank","Ivy","Noah","Lily"]
const JOB=["Apply for a job and make coffee","Rent, cook and relax","Shop for food and snacks","First three nights free","Buy bread for energy","Rest and recover","Family conversation practice","Buy a bike","Deposit or withdraw cash","Review saved phrases","Give a neighbor flowers","Order a meal","Run a delivery","Browse art and describe a painting","Ride anywhere in town"]
const Climate=preload("res://scripts/features/climate.gd")
const SeasonBook=preload("res://scripts/features/season_book.gd")
const GrowthBook=preload("res://scripts/features/growth_book.gd")
const NightBook=preload("res://scripts/features/coast_night.gd")
const ShortRideBook=preload("res://scripts/features/short_ride_book.gd")
const DartRecord=preload("res://scripts/features/dart_record.gd")
const WordParkBook=preload("res://scripts/features/word_park_book.gd")
const LearningBook=preload("res://scripts/features/learning_book.gd")
const FriendBook=preload("res://scripts/features/friend_book.gd")
const FriendStory=preload("res://scripts/features/friend_story_book.gd")
const FirstDate=preload("res://scripts/features/first_date_book.gd")
const Furnish=preload("res://scripts/features/coast_home_layout.gd")
const HomeWords=preload("res://scripts/features/home_word_book.gd")
const BayGames=preload("res://scripts/features/bay_game_book.gd")
const LegendBook=preload("res://scripts/features/legend_book.gd")
const HandoverBook=preload("res://scripts/features/handover_book.gd")
const MidnightBook=preload("res://scripts/features/midnight_book.gd")
const DawnBook=preload("res://scripts/features/dawn_book.gd")
const SunBook=preload("res://scripts/features/sun_book.gd")
const PoolBook=preload("res://scripts/features/pool_book.gd")
const ClawPrize=preload("res://scripts/features/claw_prize.gd")
const Daily=preload("res://scripts/features/daily_book.gd")
const Festival=preload("res://scripts/features/festival/catalog.gd")
const Camp=preload("res://scripts/features/camp_book.gd")
const Dive=preload("res://scripts/features/dive_book.gd")
const Stars=preload("res://scripts/features/stars_book.gd")
const Picnic=preload("res://scripts/features/picnic_book.gd")
const Neighborhood=preload("res://scripts/features/neighborhood.gd")
const Pastimes=preload("res://scripts/features/pastimes.gd")
const Estate=preload("res://scripts/features/estate.gd")
const Journey=preload("res://scripts/features/journey.gd")
const Wardrobe=preload("res://scripts/features/wardrobe.gd")
const HarborDispatch=preload("res://scripts/features/harbor/dispatch.gd")
const PierStory=preload("res://scripts/features/breakwater/story.gd")
const PatisserieBook=preload("res://scripts/features/bay35/patisserie/rules/book.gd")
const PassportBook=preload("res://scripts/features/passport/book.gd")
const DAYS=["Mon","Tue","Wed","Thu","Fri","Sat","Sun"]
var s={"extensions":{},"day":1,"time":480.0,"cash":500,"bank":0,"energy":92,"meals":0,"bread":0,"coffee":0,"rent":0,"rate":80,"deal":false,"employed":false,"shift":0,"pay":0,"orders":0,"talk":0,"friends":{},"book":{},"bad":[],"met":{},"count":{},"home":[1.8,3.15],"bike":false,"ride_on":true,"route":-1,"posts":0,"today":[],"diary":[],"flowers":0,"visit":{},"cn":true,"compact":true,"recall":false,"pace":true,"goal":0,"done":[],"kid":0,"xp":0,"last_rest":0}
var local=true
var saved=true
var dirty=false
var fallback=false
var path=PATH
var talks=[]
var source="new"
var choosing=false
func _init(use_disk=true,slot=PATH,offer_start=false):
 s.soundscape=1
 careers=Careers.new(s)
 tasks=Household.new(s)
 path=slot
 local=use_disk
 talks=JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogues.json"))
 choosing=offer_start
 if not local:return
 # A leftover temporary file may be the only copy after a crash.
 if FileAccess.file_exists(path+".writing"):source="blocked"
 for file in [path,path+".bak"]:
  if not FileAccess.file_exists(file):continue
  source="blocked"
  var handle=FileAccess.open(file,FileAccess.READ)
  if handle==null:continue
  var parser=JSON.new()
  var result=parser.parse(handle.get_as_text())
  handle.close()
  if result!=OK:continue
  var obj=parser.data
  if obj is Dictionary and obj.get("version")==1 and obj.get("state") is Dictionary:
   var record=obj.state
   if not valid(record):continue
   for k in s:
    if not record.has(k):continue
    if typeof(s[k])==TYPE_INT:s[k]=int(record[k])
    elif typeof(s[k])==typeof(record[k]):s[k]=record[k]
   fallback=file!=path
   source="backup" if fallback else "primary"
   break
 choosing=offer_start and source=="new"
 _apply_family()

func _apply_family():
 if has_child():return
 tasks.configure(false)
 LearningBook.adapt_solo_dialogues(talks)

func has_child():return LifePath.has_child(s)
func with_ruby():return LifePath.with_ruby(s)
func is_solo():return LifePath.is_solo(s)
func choose_start(start):
 if source!="new" or start not in ["solo","family"] or s.extensions.has(LifePath.KEY):return false
 if local and not choosing:return false
 s.extensions[LifePath.KEY]=LifePath.initial(start)
 choosing=false
 _apply_family()
 dirty=true
 save()
 return true
func record_grocery():
 if not LifePath.first_day(s) or LifePath.bought_food(s):return
 s.extensions[LifePath.KEY].groceries=true
 dirty=true

func _natural(n):
 return (n is int or n is float) and is_finite(n) and n>=0 and n==int(n)
func valid(record):
 if not _natural(record.get("soundscape",1)) or record.get("soundscape",1)>2:return false
 if not _natural(record.get("coffee",0)):return false
 if not tasks.valid(record) or not careers.valid(record):return false
 var ext=record.get("extensions",{})
 if not ext is Dictionary or not LifePath.valid(ext) or not RubyBook.valid(ext.get("ruby",{}),record.get("day",0)):return false
 if not PatisserieBook.valid(ext.get(PatisserieBook.KEY,{})):return false
 if not _natural(record.get("day")) or not SeasonBook.valid(ext.get("seasons",{}),record.get("day",0)):return false
 if not Years.valid(record):return false
 if not GrowthBook.valid(ext.get("growth",{}),record.get("day",0)):return false
 if not Market.valid(ext.get(Market.KEY,{}),record.day):return false
 if not CafeItems.valid(ext.get(CafeItems.KEY,{})):return false
 if not CafeGuestBook.valid(ext.get("cafe_guests",{}),record.day):return false
 if not CafeCoaching.valid(record) or not CafePaths.valid(record):return false
 if not CafeSpecial.valid(record):return false
 for book in Careers.ASSESSMENTS.values():
  if not book.valid(record,Careers.LEVELS):return false
 if not LearningBook.valid(ext.get("learning",{}),record.day):return false
 if not FriendBook.valid(record):return false
 if not FriendStory.valid(record):return false
 if not FirstDate.valid(record):return false
 if not ClawPrize.valid(record):return false
 if not PoolBook.valid(record) or not LegendBook.valid(record):return false
 if not HandoverBook.valid(record):return false
 if not MidnightBook.valid(record):return false
 if not DawnBook.valid(record):return false
 if not SunBook.valid(record):return false
 if not Furnish.valid(record):return false
 if not HomeWords.valid(record):return false
 if not BayGames.valid(record):return false
 if not Daily.valid(record):return false
 if not Picnic.valid(record):return false
 if not Camp.valid(record):return false
 if not Dive.valid(record):return false
 if not Stars.valid(record):return false
 if not Festival.valid(record):return false
 if not Neighborhood.valid(record) or not Pastimes.valid(record):return false
 if not Lights.valid(record):return false
 if not DartRecord.valid(ext.get(DartRecord.KEY,{}),record.day):return false
 if not WordParkBook.valid(ext.get(WordParkBook.KEY,{})):return false
 if not PassportBook.valid(record) or not PierStory.valid(record) or not HarborDispatch.valid(record):return false
 for code in WordParkBook.COURSES:
  if not WordParkBook.valid(ext.get("viu_"+code,{})):return false
 if not NightBook.valid(ext.get(NightBook.KEY,{}),record.day):return false
 if not ShortRideBook.valid(ext.get(ShortRideBook.KEY,{}),record.day):return false
 if not Wardrobe.valid(ext.get("wardrobe",{}),record.day):return false
 if not Estate.valid(ext.get("estate",{}),record.day) or not Journey.valid(ext.get("journey",{}),record.day):return false
 if not Neighbors.valid(ext.get("neighbors",{}),record.get("day",0)):return false
 if not PlayhouseBook.valid(ext.get("playhouse",{}),record.get("day",0)):return false
 if not StallLedger.valid(record.get("extensions",{}).get("stall",{})):return false
 var deliveries=record.get("extensions",{}).get("deliveries",{})
 if not DeliveryBook.valid(deliveries):return false
 if not deliveries.is_empty() and record.extensions.get("stall",{}).is_empty():return false
 var deed=record.get("extensions",{}).get("residence",{})
 if not deed is Dictionary or not deed.get("owned",false) is bool:return false
 var m=record.get("extensions",{}).get("motors",{})
 if not m is Dictionary or not m.get("owned",[]) is Array or not m.get("haggled",[]) is Array:return false
 if not m.get("active","") is String or not _natural(m.get("parked",7)) or not _natural(m.get("journeys",0)):return false
 if m.get("parked",7)>=KEY.size() or (m.get("active","")!="" and m.active not in m.owned):return false
 if deed.get("owned",false) and (not _natural(deed.get("day")) or not _natural(deed.get("price"))):return false
 var stories=record.get("extensions",{}).get("stories",{})
 if not stories is Dictionary:return false
 for section in ["pending","collected","echo"]:
  if not stories.get(section,{}) is Dictionary:return false
 for progress in stories.get("pending",{}).values():
  if not progress is Dictionary or not progress.get("branch") is String or not progress.get("found") is bool:return false
 for entry in stories.get("collected",{}).values():
  if not entry is Dictionary or not _natural(entry.get("day")) or not _natural(entry.get("reviews",0)):return false
 var outings=record.get("extensions",{}).get("outings",{})
 if not outings is Dictionary or not outings.get("completed",[]) is Array or not outings.get("memories",{}) is Dictionary:return false
 if not (record.get("home") is Array and record.home.size()==2):return false
 for n in record.home:
  if not (n is float or n is int) or not is_finite(float(n)):return false
 if abs(record.home[0])>29 or abs(record.home[1])>26:return false
 for key in ["day","time","cash","energy","rate","shift","bank","route","rent"]:
  var v=record.get(key)
  if not (v is float or v is int) or not is_finite(float(v)):return false
  if key!="route" and v<0:return false
 if record.route< -1 or record.route>=15 or record.day<1 or record.time>=1440:return false
 if not (record.get("book") is Dictionary and record.get("bad") is Array and record.get("diary") is Array):return false
 for code in record.book.keys()+record.bad:
  if not code is String:return false
  var fields=code.split("-")
  if fields.size()!=2 or not fields[0].is_valid_int() or not fields[1].is_valid_int():return false
  var venue=int(fields[0])
  if venue<0 or venue>=talks.size() or int(fields[1]) not in range(talks[venue].size()):return false
 for entry in record.diary:
  if not (entry is Dictionary and entry.get("lines") is Array and entry.has("cash") and entry.has("day") and entry.has("earned")):return false
 return true
# Feature code stores JSON data under its own permanent name, never in the base schema.
func extension_state(name):
 if not s.extensions.get(name) is Dictionary:s.extensions[name]={}
 return s.extensions[name]
func save():
 if not local or choosing or source=="blocked":return
 # A second instance may have finished its opening while this one waited.
 if source=="new" and (FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak")):
  source="blocked"
  saved=false
  return
 var file=FileAccess.open(path+".writing",FileAccess.WRITE)
 if file==null:
  saved=false
  dirty=true
  return
 saving.emit()
 file.store_string(JSON.stringify({"version":1,"state":s},"",false))
 file.flush()
 var ok=file.get_error()==OK
 file.close()
 var dir=DirAccess.open("user://")
 if ok and dir.file_exists(path) and not fallback:ok=dir.rename(path,path+".bak")==OK
 if ok:ok=dir.rename(path+".writing",path)==OK
 if ok:
  fallback=false
  source="primary"
 saved=ok
 dirty=not ok
func time_label():
 var t=int(s.time)
 return "%02d:%02d"%[t/60,t%60]
func day_label():return "Day %d   %s"%[s.day,DAYS[(s.day-1)%7]]
func weather():return Climate.at_time(s.day,s.time)
func night():return s.time>=1125
func late():return s.time>=1380
const COMMON_NAMES={"clinic":"the health clinic","garage":"the auto garage","library":"the public library","florist":"the flower shop","post":"the post office","museum":"the art museum"}
func spoken_place(i):return COMMON_NAMES.get(KEY[i],EN[i])
const DEED_COST=960
const LEASE_EVENT="I rented a seaside apartment."
func owns_home():return s.extensions.get("residence",{}).get("owned",false)==true
func housed():return owns_home() or s.rent>=s.day
func lease_label():
 if owns_home():return "Owned   ·   Rent free"
 return "Paid through day "+str(s.rent) if housed() else "Not rented"
func apartment_quote():
 var deposit=80 if LEASE_EVENT in s.done else 0
 var unused=floori(float(s.rate)*clampi(s.rent-s.day+1,0,7)/7)
 var price=maxi(0,DEED_COST-deposit-unused)
 return {"deposit":deposit,"unused":unused,"price":price,"cash":mini(s.cash,price),"bank":maxi(0,price-s.cash)}
func buy_home(quote):
 if owns_home() or quote!=apartment_quote() or quote.bank>s.bank:return false
 s.cash-=quote.cash
 s.bank-=quote.bank
 var deed=extension_state("residence")
 deed.owned=true
 deed.day=s.day
 deed.price=quote.price
 reward(KEY.find("home")+1,6)
 advance(30)
 event("I bought my own apartment by the bay.")
 save()
 return true
func greet(id):return int(s.friends.get(str(id),0))
func advance(minutes,drain=0,away=true):
 var before=int(s.time)
 s.time=minf(1439,s.time+minutes)
 if before!=int(s.time):
  Daily.elapse(self,before,int(s.time))
  if is_solo():
   Lights.Forecast.elapse(self,before,int(s.time))
   Lights.Town.advance(self,s.time,away)
 s.energy=clampi(s.energy-drain,0,100)
 dirty=true
func passive(dt):
 if not s.pace or late():return
 var speed=Pace.speed(s) if is_solo() else 1
 if speed==0:return
 var start=int(s.time/60)
 advance(dt*.83*speed)
 var decay=Pace.decay(s) if is_solo() else 1
 if decay and int(s.time/60)>start:s.energy=maxi(0,s.energy-2/decay)
func event(text):
 if not text in s.today:s.today.append(text)
 if not text in s.done:s.done.append(text)
 dirty=true
func pay(cost):
 if s.cash<cost:return false
 s.cash-=cost
 dirty=true
 return true
func quest():
 if late() or s.energy<18:return [1 if housed() else 3,"Rest at home" if housed() else "Find a bed for tonight"]
 if s.shop_started or s.prep>0:
  if tasks.missing().is_empty():return [1,"Cook with Ruby" if has_child() else "Cook in the shared kitchen"]
  return [2,"Buy groceries"]
 if s.route>=0:return [s.route,"Deliver to "+ZH[s.route]]
 if LifePath.first_day(s):return LifePath.suggestion(self)
 var work=careers.current()
 if not careers.hired(work):return [0,"Interview with Mia"]
 if not housed() and s.cash>=s.rate+(0 if LEASE_EVENT in s.done else 80):return [1,"Visit Bayview Apartments"]
 if careers.blocked()=="":return [KEY.find(careers.jobs[work].place),"Go to work · "+careers.jobs[work].title]
 if housed() and s.meals==0 and s.energy<87 and s.cash>=12:return [2,"Shop for dinner"]
 if s.meals>0 and housed() and s.energy<87:return [1,"Cook at home"]
 if s.posts==0 and s.time<1200:return [12,"Try a post office errand"]
 return [1 if housed() else 3,"End the day and write a journal entry"]
func reward(n,amount=1):
 s.friends[str(n)]=mini(100,greet(n)+amount)
 s.met[str(n)]=true
 dirty=true
func mastered(scene_id,idx,who=-1,clean=true):
 var code=str(scene_id)+"-"+str(idx)
 var fresh=not s.book.has(code)
 s.book[code]=int(s.book.get(code,0))+1
 if clean:s.bad.erase(code)
 var person=scene_id+1 if who<0 else who
 LearningBook.review(self,"b:"+code,clean)
 if fresh:
  extension_state("learning").get_or_add("bookdays",{})[code]=s.day
  s.talk+=1
  s.xp+=10
  reward(person,2)
  if s.talk==1:event("I made a new friend in Maple Bay.")
 if int(s.count.get(str(scene_id),0))%talks[scene_id].size()==idx:
  s.count[str(scene_id)]=int(s.count.get(str(scene_id),0))+1
 advance(4)
 Daily.benefit(self,{"social":8})
 save()
 return fresh
func mistake(scene_id,idx):
 var code=str(scene_id)+"-"+str(idx)
 if not code in s.bad:s.bad.append(code)
 dirty=true
func rent():
 var deposit=0 if LEASE_EVENT in s.done else 80
 if owns_home():return "You own this home. No rent due."
 if housed():return "Rent is paid for this week."
 if not pay(s.rate+deposit):return "Short on cash? Try the inn."
 s.rent=s.day+6
 reward(2,4)
 advance(35)
 event(LEASE_EVENT)
 save()
 return "Moved in! Rent paid through day "+str(s.rent)+" "
func hire(key="barista"):
 return careers.hire(self,key)
func shift(correct,total):
 return careers.finish(self,"barista",correct,total).get("wage",0)
func sleep_at(which):
 if which==4 and not s.extensions.get("lights",{}).get("build",{}).get("owned",false):return false
 if which==1 and not housed():return false
 if is_solo():Daily.state(self)
 if which==3 and s.day>3 and not pay(24):
  event("The inn offered me a night in the guest room.")
 var orders=LearningBook.CafeProgress.info(s)
 if orders.today_solo+orders.today_assisted>0:
  var note="Orders  ·  %d solo, %d with hints"%[orders.today_solo,orders.today_assisted]
  if orders.target>=0 and orders.due<=s.day+1:note+="  ·  Tomorrow, visit "+LearningBook.ZH[orders.target]
  event(note)
 if is_solo():Lights.Town.advance(self,1439,false)
 if s.today.is_empty():event("I spent a quiet day exploring the town.")
 s.diary.append({"day":s.day,"earned":s.pay,"cash":s.cash,"talk":LearningBook.count_all(s),"lines":s.today.duplicate()})
 if s.diary.size()>120:s.diary.pop_front()
 var earnings=s.pay
 s.day+=1
 s.time=480.0
 s.shift=0
 s.pay=0
 s.posts=0
 s.energy=100
 s.today=[]
 Daily.rested(self)
 Lights.Planner.rested(s)
 Lights.Residents.checkin(self)
 if is_solo():
  Lights.Hearth.overnight(self)
  Lights.MODULES.business.overnight(self)
  Lights.Vitality.overnight(self)
  Lights.Bonds.overnight(self)
  Lights.Tensions.overnight(self)
  Lights.Town.overnight(self)
  Lights.Moving.overnight(self)
  Lights.Bequest.overnight(self,earnings)
  Lights.Forecast.overnight(self)
 save()
 return true

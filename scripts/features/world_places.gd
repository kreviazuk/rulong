extends RefCounted

# Read the real map destinations. Dialogue may suggest an ID but never starts a trip.
const Life=preload("res://scripts/life.gd")
const Guide=preload("res://scripts/features/coast_guide.gd")
const District=preload("res://scripts/features/coast_district.gd")
const Hours=preload("res://scripts/features/coast_night.gd")
const Catalog=preload("res://scripts/features/trade_catalog.gd")
const Menu=preload("res://scripts/features/cafe_items.gd")
const Words=preload("res://scripts/features/trade_guards.gd")
const LANDMARKS=["Maple Park","White Sand Beach","Flower Island Park","Lighthouse Island","Bay Airport","Cloud Peak","Sun Pyramid"]
const AREAS={"海岸大道":"Coast Avenue","商业街":"Shopping Street","枫叶公园":"Maple Park","海滨车站":"the station district",
 "住宅区":"the residential district","白沙滩":"White Sand Beach","橡树北街":"North Oak Street","港湾南街":"South Harbor Street",
 "花屿公园":"Flower Island Park","灯塔岛":"Lighthouse Island","海湾机场":"Bay Airport","松岚山脉":"the mountain trail",
 "云顶峰":"Cloud Peak","太阳金字塔":"Sun Pyramid","松岚大桥":"the mountain bridge","潮汐栈桥":"the boardwalk",
 "枫红大桥":"the garden bridge","晴空大桥":"the airport bridge","海风大桥":"the airport bridge","单词游乐场":"Word Park"}
const ALIASES={
 0:"cafe|coffee shop",1:"apartment[s]?|my home",2:"market|supermarket|grocery store",3:"inn|hotel|hostel",
 4:"bakery|baker's",5:"clinic",6:"school",7:"garage|bike shop",8:"bank",9:"library",10:"florist|flower shop",
 11:"restaurant|diner",12:"post office",13:"museum|art gallery",14:"station",17:"flower island|island park",
 Guide.WORD_PARK:"word park|word playground|amusement park|ferris wheel|vocabulary park",
 Guide.ARCADE:"arcade|entertainment cent(?:er|re)|claw machine|claw game|pool table|pool hall|play pool|billiards|eight ball",
 15:"park",16:"beach",18:"lighthouse",19:"airport",21:"pyramid",20:"peak|mountain[s]?|summit",
 Guide.DONKI:"don quijote|don quixote|donki|convenience store|discount store"}
static var goals=[]
static var districts=[]

static func name_en(id:int)->String:
 if id<0 or id>=Guide.NAMES.size():return "Maple Bay"
 if id==Guide.DONKI:return "Don Quijote"
 if id==Guide.WORD_PARK:return "Word Park"
 if id==Guide.ARCADE:return "Maple Arcade"
 return Life.EN[id] if id<Guide.PARK else LANDMARKS[id-Guide.PARK]

static func name_zh(id:int)->String:
 if id<0 or id>=Guide.NAMES.size():return "枫叶湾"
 return Life.ZH[id] if id<Guide.PARK else Guide.NAMES[id]

static func _read(obj,key):
 return obj.get(key) if obj is Dictionary or (obj is Object and is_instance_valid(obj)) else null

# Entering a room releases the 3D stage. Cache only the fixed door coordinates
# and district labels, never references to the stage or the player's position.
static func _map(d):
 if not goals.is_empty():return
 if d==null:d=District.new()
 var guide=Guide.new()
 for i in Guide.NAMES.size():
  var goal=guide.goal(d,i)
  goals.append(goal)
  districts.append(d.name_at(goal))

static func _distance(p,q):
 if p.x*q.x>=0.:return p.distance_to(q)
 # The crosswalk is the sole link between the two sides of Coast Avenue.
 var curb=Vector2(signf(p.x)*Guide.CROSS.x,Guide.CROSS.y)
 return p.distance_to(curb)+2.*Guide.CROSS.x+q.distance_to(Vector2(-curb.x,curb.y))

static func locate(g)->Dictionary:
 var room=_read(g,"room")
 # These storefronts have their own scenes and no legacy Life room index.
 if _read(g,"page")=="screen/donki":room=Guide.DONKI
 elif _read(g,"page") in ["screen/arcade","screen/pool"]:room=Guide.ARCADE
 var coast=_read(_read(g,"venues"),"coast")
 if _read(g,"page")=="screen/legend" and _read(coast,"active")==false:room=Guide.ARCADE
 var point=_read(coast,"point")
 var district=_read(_read(coast,"stage"),"district")
 if not district is District:district=null
 var inside=room is int and (room==0 or room in District.ENTRIES)
 var result={"here":-1,"nearby":[],"hint":"","inside":inside,"area":""}
 if not inside and not point is Vector2:return result
 _map(district)
 if inside:
  result.here=room
  point=goals[room]
 elif district!=null:
  result.here=district.entrance(point)
  result.area=district.name_at(point)
 if not inside and coast is Object and coast.has_method("at_cafe") and coast.at_cafe():result.here=0
 var distances=[]
 for i in goals.size():
  var gap=_distance(point,goals[i])
  if not inside and result.here<0 and gap<(4. if i>=Guide.PARK and i not in District.ENTRIES else 2.):result.here=i
  distances.append(gap)
 result.point=point
 var ids=range(goals.size())
 ids.sort_custom(func(a,b):return distances[a]<distances[b])
 var labels=PackedStringArray()
 for i in ids:
  if i==result.here:continue
  if distances[i]>36. or labels.size()==3:break
  labels.append(name_en(i))
  result.nearby.append(i)
 if result.here>=0:result.hint=("Inside " if inside else "At ")+name_en(result.here)+"."
 else:result.hint="In "+AREAS.get(result.area,"Maple Bay")+"."
 if not labels.is_empty():result.hint+=" Nearby: "+", ".join(labels)+"."
 return result

static func _has(t,pattern):
 return Words._has(t,"\\b(?:"+pattern+")\\b")

static func _reply(en,zh,target=-1)->Dictionary:
 return {"pair":[en,zh],"target":target}

static func route(id,places):
 _map(null)
 var en=name_en(id)
 var zh=name_zh(id)
 if places.get("here",-1)==id:
  if places.get("inside",false):return _reply("You're already inside "+en+".","你就在"+zh+"里。")
  return _reply("You're right at "+en+".","你就在"+zh+"旁边。",id)
 var point=places.get("point")
 if point is Vector2 and point.x*goals[id].x<0.:
  return _reply("Use the crosswalk on Coast Avenue, then follow the route to "+en+".","先走海岸大道的斑马线，再跟着路线去"+zh+"。",id)
 if id==Guide.DONKI:
  return _reply("Don Quijote is on Shopping Street, across from the post office.","唐吉诃德在商业街，邮局正对面。",id)
 if id==Guide.ARCADE:
  return _reply("Maple Arcade is on Shopping Street, just east of the post office.","娱乐中心在商业街，紧挨着邮局东侧。",id)
 if id==Guide.WORD_PARK:
  return _reply("Look for the Ferris wheel on North Oak Street, east of the school.","沿橡树北街从学校往东走，摩天轮下就是单词游乐场。",id)
 if id>=Guide.FIRST_HIGHLAND:
  return _reply("Follow the marked mountain trail to "+en+".","沿松岚山路的路标去"+zh+"。",id)
 if id>=Guide.FIRST_ISLAND:
  return _reply("Follow the bridges to "+en+".","沿海湾的桥前往"+zh+"。",id)
 if id==Guide.BEACH:return _reply("White Sand Beach is west of Coast Avenue.","白沙滩在海岸大道西侧。",id)
 if id==Guide.PARK:return _reply("Maple Park is east of the market.","枫叶公园在超市东边。",id)
 var zone=districts[id]
 return _reply("Look for "+en+" near "+AREAS.get(zone,"Maple Bay")+".",zh+"在"+zone+"一带。",id)

static func hours(id,minutes,target):
 if not Hours.HOURS.has(id):
  if id in [Guide.DONKI,Guide.WORD_PARK,Guide.ARCADE] or id in Catalog.SHOPS:return _reply(name_en(id)+" is open now.",name_zh(id)+"现在营业。",target)
  return _reply("I don't have opening hours for "+name_en(id)+".","我没有"+name_zh(id)+"的营业时间。",target)
 var span=Hours.HOURS[id]
 var start=Hours.clock(span[0])
 var end=Hours.clock(span[1])
 var open=Hours.is_open(id,minutes)
 return _reply(name_en(id)+(" is open" if open else " is closed")+" now. Hours are "+start+" to "+end+".",
  name_zh(id)+("正在营业" if open else "现在打烊了")+"，营业时间 "+start+"–"+end+"。",target)

# Nearby food must be ready to eat. Fresh Market's meal kits require cooking.
static func _food(places,minutes,budget,drink):
 var point=places.get("point")
 var options=[0] if drink else [0,4,11]
 if point is Vector2:options.sort_custom(func(a,b):return _distance(point,goals[a])<_distance(point,goals[b]))
 for id in options:
  if not Hours.is_open(id,minutes):continue
  var item=""
  var cn=""
  var cost=0
  var food_id=-1
  if drink:
   var q=Catalog.quote(0,{"kind":"price","size":"small","temp":"hot","drink":"coffee","sugar":"regular sugar","qty":1})
   cost=q.cost
   food_id=4
   item="a small coffee"
   cn="小杯咖啡"
  elif id==0:
   for i in range(Menu.FIRST_PASTRY,Menu.ITEMS.size()):
    var pastry=Menu.ITEMS[i]
    if cost==0 or pastry.price<cost:
     cost=pastry.price
     food_id=i
     item="a "+pastry.en
     cn=pastry.zh
  else:
   cost=Catalog.quote(id,{"kind":"price","qty":1}).cost
   item="a bread roll" if id==4 else "the dinner special"
   cn="餐包" if id==4 else "晚餐"
  if cost>budget:continue
  var inside=places.get("here",-1)==id and places.get("inside",false)
  var reply=_reply("Try "+item+" at "+name_en(id)+" for $%d."%cost,
   name_zh(id)+"的"+cn+"只要 $%d。"%cost,-1 if inside else id)
  if inside and id==0:reply.merge({"item":food_id,"size_name":"small","iced":false,"qty":1,"target":0},true)
  return reply
 return _reply("I can't find anything open in that budget.","这个预算下，暂时找不到正在营业又合适的店。")

static func answer(g,text:String,places:Dictionary,budget:int)->Dictionary:
 var t=Words.clean(text.to_lower().replace("é","e"))
 if _has(t,"where (?:am i|are we)|what (?:place|area) is this|where exactly am i"):
  var here=places.get("here",-1)
  if here>=0:
   var inside=places.get("inside",false)
   return _reply(("You're inside " if inside else "You're at ")+name_en(here)+".","你在"+name_zh(here)+("里。" if inside else "附近。"))
  var area=places.get("area","")
  if area in AREAS:return _reply("You're around "+AREAS[area]+".","你在"+area+"一带。")
  return _reply("I can't see your exact location.","我看不到你的确切位置。")
 var directions=_has(t,"where|where's|whereabouts|nearby|near (?:me|here|us)|around here|nearest|closest|anywhere|directions|which way|how (?:do|can|could|would) (?:i|we) (?:get to|walk to|go to|reach)|how to get to|take me to|show me the way|how far|find me")
 var wants_hours=_has(t,"open|opens|opening|closed|closes|closing|hours|what time does .+ close|when does .+ close")
 if not directions and not wants_hours and not _has(t,"is there (?:a|an)"):return {}
 var state=_read(g,"s")
 var minutes=_read(state,"time")
 var id=-1
 for candidate in ALIASES:
  if _has(t,ALIASES[candidate]):
   id=candidate
   break
 if wants_hours and id<0 and _has(t,"this (?:shop|store|place)|are you (?:still )?open|do you (?:open|close)|is it (?:still )?open"):id=places.get("here",-1)
 if id>=0:
  if wants_hours and minutes!=null:return hours(id,minutes,-1 if places.get("inside",false) and places.get("here")==id else id)
  return route(id,places)
 if not directions or _has(t,"where (?:is|are) (?:my|our)|where do you (?:like|usually)"):return {}
 if _has(t,"food|eat|bite|hungry|snack|meal|drink|coffee|thirsty") and minutes!=null:
  _map(null)
  return _food(places,minutes,budget,_has(t,"drink|coffee|thirsty"))
 if _has(t,"groceries|grocery shopping|shopping|meal kits?|flowers?|bread|rolls?|bicycles?|bikes?"):
  id=2
  if _has(t,"flowers?"):id=10
  elif _has(t,"bread|rolls?"):id=4
  elif _has(t,"bicycles?|bikes?"):id=7
  if minutes!=null and not Hours.is_open(id,minutes):return hours(id,minutes,-1)
  return route(id,places)
 if _has(t,"what's nearby|what is nearby|what's around here|what is around here") and not places.get("nearby",[]).is_empty():
  id=places.nearby[0]
  return _reply(name_en(id)+" is close by.",name_zh(id)+"就在附近。",id)
 return {}

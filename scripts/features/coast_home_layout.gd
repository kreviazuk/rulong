extends RefCounted

# Keep the old English puzzle and its three saved designs intact. Only the
# ownership list and colour scheme are shared between the two floor plans.
const Plan=preload("res://scripts/features/decor_layout.gd")
const Nav=preload("res://scripts/features/coast_home_nav.gd")
const Path=preload("res://scripts/features/life_path.gd")
const Prize=preload("res://scripts/features/claw_prize.gd")
const FOX="maple_fox"
const KEY="home_layout"
const ORIGIN=Vector2(-5.7,-3.45)
const CELL=.30
const FLOOR=Rect2i(0,0,38,24)
const EXTENDED=Rect2i(0,0,38,36)
const BACK=Vector2(0,6.79)
const UPGRADES="apartment"
const PRICE=180
const WALLS=["Cream Stripe","Mint Check","Rose Dots"]
const FLOORS=["Pale Maple","Walnut","Jade Tile"]
const EXTRA={
 "bath":["Bathtub","Bathtub",0,6,3],"toilet":["Toilet","Toilet",0,3,3],
 "computer":["Computer desk","Desk",68,5,3],"runner":["Treadmill","Treadmill",58,3,6],
 FOX:["Maple fox plush","Maple Fox",0,3,3]}
const ENTRY=Vector2(-.99,1.17)
const GALLEY=Vector2(-4.02,-2.36)
const EXIT=Vector2(0,3.18)
# The built-in kitchen, dining set and wooden screen belong to the building.
const FITTED=[Rect2i(0,0,11,2),Rect2i(0,10,9,5),Rect2i(26,0,2,8)]
const KITCHEN={
 "pot":["Soup pot","Soup pot"],"pan":["Frying pan","Frying pan"],"kettle":["Kettle","Kettle"],
 "toaster":["Toaster","Toaster"],"coffee":["Coffee maker","Coffee maker"],"blender":["Blender","Blender"],
 "rice":["Rice cooker","Rice cooker"],"oven":["Oven","Oven"],"board":["Cutting board","Cutting board"]}
const DEFAULT={
 "rug":[15,5,0],"sofa":[15,1,0],"plant":[23,2,0],"bed":[31,0,0],
 "desk":[32,10,0],"chair":[34,15,2],"bath":[0,19,0],"toilet":[6,19,0],
 "kettle":[0,6,0],"pot":[3,6,0],"pan":[6,6,0],"board":[9,6,0],"toaster":[0,3,1]}
const PAGES=[
 ["pot","pan","kettle","toaster","coffee","blender","rice","oven","board"],
 ["sofa","armchair","table","rug","lamp","tv","tank","kitty","plant"],
 ["bed","stand","wardrobe","dresser","bear","chair","desk","bookshelf","cart"],
 ["canvas","globe","piano","computer","runner","bath","toilet"]]

# The catalogue, its thumbnail atlas and Room English share this snapshot.
# Rebuild it on entry, since the player may have visited the arcade.
static func catalogue(s):
 if not Prize.owned(s):return PAGES
 var pages=PAGES.duplicate(true)
 pages[-1].append(FOX)
 return pages

static func upgrades(s):return s.extensions.get(UPGRADES,{})
static func enlarged(s):return upgrades(s).get("expanded",false)
static func floor_box(big):return EXTENDED if big else FLOOR

static func change(sim,field,choice):
 if not sim.housed() or not sim.is_solo():return "Move into the apartment first."
 if field=="expanded":
  if enlarged(sim.s):return "Already expanded"
  if not passable(read(sim.s),null,true):return "Move the furniture away from the door first."
  if choice!=1 or not sim.pay(PRICE):return "Not enough cash"
  sim.extension_state(UPGRADES).expanded=true
  sim.event("I added a studio to my apartment.")
 elif field in ["wall","floor"] and choice in range(3):
  sim.extension_state(UPGRADES)[field]=choice
  sim.event("I changed the look of my apartment.")
 else:return "Choose a style first."
 sim.save()
 return ""

static func valid_upgrades(data):
 if not data is Dictionary or not data.get("expanded",false) is bool:return false
 for key in ["floor","wall","chilled"]:
  var n=data.get(key,0)
  if not (n is int or n is float) or not is_finite(n) or n<0 or n>(12 if key=="chilled" else 2) or n!=int(n):return false
 var bought=data.get("appliances",[])
 if not bought is Array or bought.size()>EXTRA.size():return false
 for id in bought:
  if not id is String or id not in EXTRA or EXTRA[id][2]<=0 or bought.count(id)>1:return false
 return true

static func info(id):
 if id in EXTRA:return EXTRA[id]
 return KITCHEN[id] if id in KITCHEN else Plan.FURNITURE[id]
static func english(id):
 return info(id)[0]
static func owned(s,id):
 if id==FOX:return Prize.owned(s)
 if id in EXTRA:return EXTRA[id][2]==0 or id in upgrades(s).get("appliances",[])
 if id in KITCHEN or id in Plan.BASE:return true
 var old=s.extensions.get("decor")
 return old is Dictionary and old.get("owned") is Array and id in old.owned

static func price(s,id):return 0 if owned(s,id) else info(id)[2]
static func theme(s):
 var old=s.extensions.get("decor")
 return old.theme if old is Dictionary and old.get("theme") in Plan.THEMES else "honey"

static func size_for(id,turn):
 if id in EXTRA:
  var d=EXTRA[id]
  return Vector2i(d[3],d[4]) if int(turn)%2==0 else Vector2i(d[4],d[3])
 if id in KITCHEN:return Vector2i(3,2) if int(turn)%2==0 else Vector2i(2,3)
 return Plan.size_for(id,turn)*2

static func rect(id,p):return Rect2i(Vector2i(int(p[0]),int(p[1])),size_for(id,p[2]))
static func world(box):return Rect2(ORIGIN+Vector2(box.position)*CELL,Vector2(box.size)*CELL)
static func center(id,p):return world(rect(id,p)).get_center()
static func blocks(items):
 var boxes=[]
 for box in FITTED:boxes.append(world(box))
 for id in items:
  if id!="rug":boxes.append(world(rect(id,items[id])))
 return boxes

static func position_ok(p):
 if not p is Array or p.size()!=3:return false
 for n in p:
  if not (n is int or n is float) or not is_finite(n) or n<0 or n>FLOOR.size.x or n!=int(n):return false
 return p[2]<4

static func clear(items,id,p,big=false):
 if not position_ok(p):return false
 var area=rect(id,p)
 if not floor_box(big).encloses(area):return false
 for box in FITTED:
  if area.intersects(box):return false
 if id=="rug":return true
 for spot in ([ENTRY,GALLEY,EXIT,BACK] if big else [ENTRY,GALLEY,EXIT]):
  if world(area).grow(.24).has_point(spot):return false
 for other in items:
  if other!=id and other!="rug" and area.intersects(rect(other,items[other])):return false
 return true

static func passable(items,nav=null,big=false):
 if nav==null:nav=Nav.new(blocks(items),big)
 else:nav.configure(blocks(items),big)
 for target in ([GALLEY,EXIT,BACK] if big else [GALLEY,EXIT]):
  var route=nav.route(ENTRY,target)
  if route.is_empty() or not route[-1].is_equal_approx(target):return false
 return true

static func locate(items,id,turn=0,big=false):
 var rows=floor_box(big).size.y
 for z in range(9,rows+9):
  for x in FLOOR.size.x:
   var p=[(x+10)%FLOOR.size.x,z%rows,turn]
   if clear(items,id,p,big):return p
 return [0,0,turn]

static func read(s):
 var data=s.extensions.get(KEY)
 if data is Dictionary:
  var restored={}
  for id in data.items:
   var p=data.items[id]
   restored[id]=[int(p[0]),int(p[1]),int(p[2])]
  return restored
 var old=s.extensions.get("decor")
 if not old is Dictionary or not old.get("placed") is Dictionary:return DEFAULT.duplicate(true)
 # Translate the private studio's coarser grid. Respect storage, and move
 # pieces off the fixed screen, kitchen and entry if the two plans differ.
 var result={}
 for id in DEFAULT:
  if id in KITCHEN:result[id]=DEFAULT[id].duplicate()
 for id in old.placed:
  var pos=old.placed[id]
  if id not in Plan.FURNITURE or not owned(s,id) or not Plan._valid_vec(pos):continue
  var point=[11+int(pos[0])*2,int(pos[1])*2,int(pos[2])]
  if not clear(result,id,point):point=locate(result,id,point[2])
  if clear(result,id,point):result[id]=point
 if not passable(result):
  # A legacy layout may close the aisle. Keep everything that fits and
  # return only the blocking pieces to storage, without rewriting decor.
  var room={}
  for id in result:
   room[id]=result[id]
   if id not in KITCHEN and not passable(room):room.erase(id)
  return room
 return result

static func valid(record):
 var ext=record.get("extensions",{})
 if ext.has(UPGRADES) and (not Path.is_solo(record) or not valid_upgrades(ext[UPGRADES])):return false
 if not ext.has(KEY):return true
 var data=ext[KEY]
 if not Path.is_solo(record) or not data is Dictionary or data.size()!=1 or not data.get("items") is Dictionary:return false
 if data.items.size()>KITCHEN.size()+Plan.FURNITURE.size()+EXTRA.size():return false
 var big=enlarged(record)
 var checked={}
 for id in data.items:
  var p=data.items[id]
  if (id not in Plan.FURNITURE and id not in KITCHEN and id not in EXTRA) or not owned(record,id):return false
  if not clear(checked,id,p,big):return false
  checked[id]=p
 return passable(checked,null,big)

# A preview has no side effects. A purchase and its new position reach disk
# in the same save, so storing and taking out the same item costs nothing.
static func apply(sim,items,id,p,trial):
 if not sim.is_solo() or not p is Array or (id not in KITCHEN and id not in Plan.FURNITURE and id not in EXTRA):return "This item is unavailable."
 if id==FOX and not owned(sim.s,id):return "Win this prize at the arcade first."
 if not trial and not sim.housed():return "Renew your lease first."
 var big=not trial and enlarged(sim.s)
 var next=items.duplicate(true)
 if p.is_empty():
  if id not in items:return "Already in storage."
  next.erase(id)
 else:
  if not clear(items,id,p,big):return "Try an empty spot."
  next[id]=p.duplicate()
 if not passable(next,null,big):return "Leave a path to the kitchen and door."
 if not trial:
  var cost=price(sim.s,id)
  if cost>0:
   if not sim.pay(cost):return "Not enough cash. Previewing is free."
   if id in EXTRA:sim.extension_state(UPGRADES).get_or_add("appliances",[]).append(id)
   else:Plan.state(sim).owned.append(id)
   sim.event("I bought a new piece of furniture.")
  sim.s.extensions[KEY]={"items":next}
  sim.event("I decorated my room.")
  sim.save()
 items.clear()
 items.merge(next.duplicate(true))
 return ""

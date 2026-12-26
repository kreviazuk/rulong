extends RefCounted

# Stable product IDs. The aisle and the order of the cards are presentation only.
const Household=preload("res://scripts/household.gd")
const KEY="market"
const ROOT="res://assets/venues/market/products/"
const MAX_CART=40
const DAILY=12
static var _sections=[]
static var _items={}
static var _pics={}

static func departments()->Array:
 if _sections.is_empty():
  _sections=JSON.parse_string(FileAccess.get_file_as_string("res://data/market.json"))
  for i in _sections.size():
   var section=_sections[i]
   for j in section.items.size():
    var entry=section.items[j]
    entry.aisle=i
    entry.dept=section.id
    entry.slot=j
    entry.price=int(entry.price)
    entry.energy=int(entry.energy)
    _items[entry.id]=entry
 return _sections

static func item(id)->Dictionary:
 if _items.is_empty():departments()
 return _items.get(id,{})

static func path(id)->String:
 return ROOT+item(id).dept+"/"+id

static func picture(id):
 if not _pics.has(id):_pics[id]=load(path(id)+".png")
 return _pics[id]

static func spoken(row)->String:
 match row.id:
  "baguette":return "a baguette"
  "steak":return "a steak"
  "pizza":return "a frozen pizza"
  "granola_bar":return "a granola bar"
  "tuna":return "a can of tuna"
  "soap":return "a bar of soap"
  "salt":return "a salt shaker"
 var name=row.en.to_lower()
 var unit=name if row.unit=="each" else row.unit+" of "+name
 return ("an " if unit[0] in "aeiou" else "a ")+unit

static func price(s,id)->int:
 var entry=item(id)
 if entry.is_empty():return 0
 # The original 18 refundable ingredients keep their kitchen receipt price.
 if not Household.GOODS.has(id) and (entry.slot+entry.aisle+int(s.day))%5==0:
  return maxi(1,entry.price-1)
 return entry.price

static func available(s,id)->int:
 if item(id).is_empty():return 0
 var data=s.extensions.get(KEY,{})
 return DAILY-int(data.get("sold",{}).get(id,0)) if data.get("day",-1)==s.day else DAILY

static func count(cart)->int:
 var n=0
 for qty in cart.values():n+=int(qty)
 return n

static func total(s,cart)->int:
 var sum=0
 for id in cart:sum+=price(s,id)*int(cart[id])
 return sum

static func owned(s,id)->int:
 return int(s.extensions.get(KEY,{}).get("bag",{}).get(id,0))+(1 if id in s.food else 0)

static func inventory(s)->Array:
 var result=[]
 for section in departments():
  for entry in section.items:
   if owned(s,entry.id)>0:result.append(entry.id)
 return result

static func _integer(n,high)->bool:
 return (n is int or n is float) and is_finite(n) and n>=1 and n<=high and n==int(n)

static func valid(data,day)->bool:
 if not data is Dictionary:return false
 if data.is_empty():return true
 if not _integer(data.get("day"),day):return false
 for key in ["bag","sold"]:
  var rows=data.get(key,{})
  if not rows is Dictionary:return false
  for id in rows:
   if not id is String or item(id).is_empty() or not _integer(rows[id],DAILY if key=="sold" else 999):return false
 return true

static func _deduct(bag,id):
 if bag[id]==1:bag.erase(id)
 else:bag[id]-=1

# A kitchen slot holds one of each ingredient. Overflow stays in the counted
# inventory and refills the slot after cooking. Legacy task carts stay disjoint.
static func refill(s,id):
 if id not in Household.GOODS or id in s.food or id in s.cart:return
 var bag=s.extensions.get(KEY,{}).get("bag",{})
 if bag.get(id,0)>0:
  _deduct(bag,id)
  s.food.append(id)

static func consume(g,id)->String:
 var row=item(id)
 if row.is_empty() or owned(g.s,id)<1:return "Used up"
 var bag=g.s.extensions.get(KEY,{}).get("bag",{})
 var energy=int(row.energy)
 var minutes=3
 if energy<=0:
  if row.aisle>=10:
   if g.room!=1:return "Use this at your apartment"
   minutes=6
   energy=4
  else:return "Cook with this ingredient"
 var key="hygiene" if row.aisle>=10 else "hunger"
 if g.Life.Daily.full(g.sim,key):return "Energy full. Save for later."
 if bag.has(id):_deduct(bag,id)
 elif g.sim.tasks.can_return(id):g.s.food.erase(id)
 else:return "Reserved for cooking"
 var gain=mini(energy,100-g.s.energy)
 g.sim.advance(minutes,-gain)
 g.Life.Daily.benefit(g.sim,{"hygiene":18} if row.aisle>=10 else {"hunger":maxi(12,energy)})
 g.sim.event(("I used " if row.aisle>=10 else "I enjoyed ")+row.en.to_lower()+" from Fresh Market.")
 g.sim.save()
 if gain==0:return row.zh+("  ·  Hygiene %d" if key=="hygiene" else "  ·  Fullness %d")%g.Life.Daily.value(g.s,key)
 return row.zh+"  ·  Energy +%d"%gain

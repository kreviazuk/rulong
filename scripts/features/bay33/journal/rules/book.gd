extends RefCounted

# The phone owns the only copy of each photograph. A digest identifies all six
# fields, not a day, slot, or JPEG alone. Identical frames share an ordered
# bucket with one slot per occurrence, including unwritten legacy frames.
const KEY="bay33_journal"
const MAX_TEXT=160
const Phone=preload("res://scripts/features/lights/phone.gd")
const Memory=preload("res://scripts/features/lights/town_memory.gd")
const Climate=preload("res://scripts/features/climate.gd")
const Num=preload("res://scripts/features/learning_book.gd")
const SKY={
 "Clear":"The sky was clear.",
 "Breezy":"A breeze was blowing.",
 "Cloudy":"Clouds filled the sky.",
 "Light rain":"A light rain was falling.",
 "Light snow":"It was snowing gently."
}
# Same order as TownMemory.LINES. These may be family memories from an
# earlier generation, never evidence that a companion joined that activity.
const MEMORIES=[
 "a game of bowling","a pony race","a fishing trip","a travel stamp",
 "starting college","opening a business","buying a cottage","the park vote",
 "a turn at the pottery wheel","a train ride","getting the power back",
 "a day at school"
]

static func line_ok(line):
 if not line is String or line.length()>MAX_TEXT or line.strip_edges().is_empty():return false
 var letter=false
 for i in line.length():
  var c=line.unicode_at(i)
  if c>=65 and c<=90 or c>=97 and c<=122:letter=true
  if (c<32 or c>126) and line[i] not in "éÉ’‘“”–—…":return false
 return letter

static func _context_ok(e):
 if not e is Dictionary or e.size()!=6:return false
 if not line_ok(e.get("place")) or e.place.length()>48:return false
 if e.get("text")!="" and not line_ok(e.get("text")):return false
 if not Num.integer(e.get("topic"),-1,MEMORIES.size()-1):return false
 if e.get("mode") not in ["scene","selfie","pair","legacy"]:return false
 if e.mode=="pair":
  if not Num.integer(e.get("who"),1,20):return false
 elif not Num.integer(e.get("who"),-1,-1):return false
 if e.mode=="legacy":return e.get("weather")=="" and e.topic==-1 and e.text!=""
 return e.get("weather") is String and e.weather in SKY

static func valid(d,_s):
 # Orphans are possible after the old phone replaces a photo. Accept the
 # bounded data on load; reconcile it with the album on the next explicit save.
 if not d is Dictionary or d.size()>Phone.CAP:return false
 var count=0
 for key in d:
  if not key is String or key.length()!=64 or key!=key.to_lower() or key[0] in "+-" or not key.is_valid_hex_number():return false
  var bucket=d[key]
  if not bucket is Array or bucket.is_empty():return false
  count+=bucket.size()
  if count>Phone.CAP:return false
  var used=false
  for e in bucket:
   if e is Dictionary and e.is_empty():continue
   if not _context_ok(e):return false
   used=true
  if not used:return false
 return true

static func _key(row):
 if not row is Array or row.size()!=6:return ""
 if not Num.integer(row[0],1,2147483647) or not Num.integer(row[1],0,1439) or not Num.integer(row[2],18,100):return ""
 if not row[3] is String or row[3].length()>24 or not row[4] is String or row[4].length()>48:return ""
 if not Phone.Walk.photo_ok(row[5]):return ""
 # JSON turns ints into floats. Normalise before hashing.
 return (JSON.stringify([int(row[0]),int(row[1]),int(row[2]),row[3],row[4]])+row[5]).sha256_text()

static func _keys(album):
 var keys=[]
 if album is Array and album.size()<=Phone.CAP:
  for row in album:keys.append(_key(row))
 return keys

static func _match(d,keys):
 var out={}
 for key in d:
  # A count mismatch means an outside edit affected identical frames. No
  # reliable way to tell which one: retire that bucket instead of guessing.
  if keys.count(key)==d[key].size():out[key]=d[key].duplicate(true)
 return out

static func clean(d,album):
 if not valid(d,null) or not album is Array or album.size()>Phone.CAP:return d
 return _match(d,_keys(album))

static func _slots(out,keys,key):
 if not out.has(key):
  out[key]=[]
  for i in keys.count(key):out[key].append({})
 return out[key]

# Call before deleting from the album, including an approved oldest replacement.
static func remove(d,album,index):
 var keys=_keys(album)
 if not valid(d,null) or not Num.integer(index,0,keys.size()-1):return d
 var out=_match(d,keys)
 var key=keys[int(index)]
 if out.has(key):
  out[key].remove_at(keys.slice(0,int(index)).count(key))
  if out[key].all(func(e):return e.is_empty()):out.erase(key)
 return out

# The old phone inserts an uncaptioned frame. Reserve its place in any
# matching bucket so a same-minute duplicate cannot steal a caption.
static func insert_legacy(d,album,row):
 var out=remove(d,album,album.size()-1) if album.size()==Phone.CAP else clean(d,album)
 var key=_key(row)
 if out.has(key):out[key].push_front({})
 return out

static func record(d,album,s,mode:String,who:int,place:String,weather:String=""):
 if not valid(d,s) or mode=="legacy":return d
 var keys=_keys(album)
 if keys.is_empty() or keys[0]=="":return d
 var key=keys.pop_front()
 var topics=Memory.topics(s)
 var row=album[0]
 var e={
  "mode":mode,"who":who,"place":place,"text":"",
  "weather":Climate.at_time(row[0],row[1]) if weather=="" else weather,
  "topic":-1 if topics.is_empty() else topics[(int(row[0])+int(row[1]))%topics.size()]
 }
 if not _context_ok(e):return d
 var out=_match(d,keys)
 _slots(out,keys,key).push_front(e)
 return out

# Array equality in Godot distinguishes JSON floats from new integer fields.
static func _same(a,b):
 if not a is Array or a.size()!=6:return false
 for i in 3:
  if not Num.integer(a[i],int(b[i]),int(b[i])):return false
 return a[3]==b[3] and a[4]==b[4] and a[5]==b[5]

static func entry(d,album,index):
 if not valid(d,null) or d.is_empty() or not album is Array or album.size()>Phone.CAP:return {}
 if not Num.integer(index,0,album.size()-1):return {}
 var row=album[int(index)]
 var key=_key(row)
 if not d.has(key):return {}
 # Looking up a single page should not decode the rest of the album.
 var rank=0
 var count=0
 for i in album.size():
  if _same(album[i],row):
   count+=1
   if i<index:rank+=1
 if count!=d[key].size():return {}
 return d[key][rank].duplicate()

static func _legacy(row):
 var place=row[4] if line_ok(row[4]) else "Maple Bay"
 return {"mode":"legacy","who":-1,"place":place,"text":"","weather":"","topic":-1}

static func write(d,album,index,line):
 if not valid(d,null) or not line_ok(line):return d
 var keys=_keys(album)
 if not Num.integer(index,0,keys.size()-1):return d
 var key=keys[int(index)]
 if key=="":return d
 var out=_match(d,keys)
 var slots=_slots(out,keys,key)
 var rank=keys.slice(0,int(index)).count(key)
 if slots[rank].is_empty():slots[rank]=_legacy(album[int(index)])
 slots[rank].text=line.strip_edges()
 return out

static func _location(place):
 match place:
  "Café","Apartments","Market","Inn","Bakery","Clinic","School","Garage","Bank","Library","Diner","Post Office","Gallery","Station","Park","Beach","Arcade":
   return "by the "+place.to_lower()
  "Florist":return "by the flower shop"
  "Sky Wheel","Sun Pyramid":return "by the "+place
  "Shops":return "by the shops"
  "Homes":return "in the neighborhood"
  "Home":return "at home"
  "Maple Park","Flower Island Park","Word Park","Maple Bay":return "in "+place
 if place.ends_with(" St") or place.ends_with(" Avenue") or place.ends_with(" Island") or place.ends_with(" Bridge") or place.ends_with(" Pier"):
  return "on "+place
 return "at "+place

static func _context(d,album,index):
 if not album is Array or album.size()>Phone.CAP or not Num.integer(index,0,album.size()-1):return {}
 var e=entry(d,album,index)
 if not e.is_empty():return e
 var row=album[int(index)]
 return {} if _key(row)=="" else _legacy(row)

static func suggest(d,album,index,variant:int):
 var e=_context(d,album,index)
 if e.is_empty():return ""
 var where=_location(e.place)
 var subject="I stopped to take a photo"
 var second="I wanted to remember this view"
 var third="I saved this moment"
 match e.mode:
  "legacy":
   return [
    "This photo was taken %s."%where,
    "Here is a memory from day %d %s."%[int(album[int(index)][0]),where],
    "This picture takes me back to a moment %s."%where
   ][posmod(variant,3)]
  "selfie":
   subject="I took a selfie"
   second="I turned the camera on myself"
   third="I posed for a selfie"
  "pair":
   var name=load("res://scripts/life.gd").PEOPLE[int(e.who)]
   subject=name+" and I posed for a photo"
   second="I took a photo with "+name
   third=name+" and I faced the camera"
 var sky=SKY[e.weather]
 var extra=" I thought of %s."%MEMORIES[int(e.topic)] if e.topic>=0 else ""
 match posmod(variant,3):
  0:return "%s %s. %s%s"%[subject,where,sky,extra]
  1:return "%s %s %s."%[sky,second,where]
  _:return "%s %s.%s"%[third,where,extra]

static func hint(d,album,index):
 var e=_context(d,album,index)
 if e.is_empty():return ""
 return load("res://scripts/features/bay33/journal/feedback/hints.gd").explain(e.mode,e.weather,int(e.topic))

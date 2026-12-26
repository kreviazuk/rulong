extends RefCounted

# Only finished rounds have an entry. The entry itself is the stamp, so
# even a zero-score finish counts and a second flag can never go stale.
const Num=preload("res://scripts/features/learning_book.gd")
const STOPS={25:"rings",26:"stars",27:"dash",31:"wheel"}
const HALL=["aquarium","glass","radio","photos"]
const MAXIMUM=999999

static func valid(data,_s):
 if not data is Dictionary or data.size()>STOPS.size()+HALL.size():return false
 for code in data:
  if not code is String or (code not in HALL and not STOPS.values().has(code)):return false
  var entry=data[code]
  if not entry is Dictionary or entry.size()!=2:return false
  if not Num.integer(entry.get("best"),0,MAXIMUM) or not Num.integer(entry.get("plays"),1,MAXIMUM):return false
 return true

static func record(h,code,points):
 if not points is int or points<0 or points>MAXIMUM:return false
 if not code in HALL and not STOPS.values().has(code):return false
 if not h.sim.is_solo() or not valid(h.data,h.s):return false
 var previous=h.data.get(code,{})
 h.data[code]={"best":maxi(int(previous.get("best",0)),points),"plays":mini(MAXIMUM,int(previous.get("plays",0))+1)}
 h.save()
 return true

# Read-only, including on a first visit to the map. Arcade games keep
# their original limits, outing bonus and single source of truth.
static func station(s,id):
 var lights=s.get("extensions",{}).get("lights",{})
 var result={"best":0,"plays":0,"stamps":0,"total":0}
 if id in [28,29,30]:
  var lanes=lights.get("lanes",{})
  result.total=1
  if not lanes.is_empty():
   result.best=int(lanes.best[id-28])
   result.plays=int(lanes.plays[id-28])
   result.stamps=int(result.plays>0)
 elif id==32 or id in STOPS:
  var data=lights.get("quay",{})
  var codes=HALL if id==32 else [STOPS[id]]
  result.total=codes.size()
  for code in codes:
   if not data.has(code):continue
   result.best=maxi(result.best,int(data[code].best))
   result.plays+=int(data[code].plays)
   result.stamps+=1
 return result

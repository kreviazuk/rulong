extends RefCounted

const OPEN=480
const LATEST=[1335,1155,1275]
const DESTINATIONS=["diner","florist","museum"]
# Prefer lunch, morning flowers or an afternoon exhibit when two slots fit.
const ORDER=[[1,2,0],[0,1,2],[1,0,2]]
const STARTS=[[540,720,1080],[540,810,1080],[600,840,1080]]
const WORKPLACES={"cafe":1,"bakery":5,"library":10,"florist":11,"diner":12,"museum":14}
static var _neighbors=JSON.parse_string(FileAccess.get_file_as_string("res://data/neighbors.json"))

static func _whole(n):
 return n is int or (n is float and is_finite(n) and n==int(n))

static func _priority(who,entry,slot,target,weekday):
 var place=entry[0]
 if place==target:return 4
 # June visits the apartments on her delivery route.
 if place=="home" and who!=13:return 3
 # Ivy runs on weekday mornings. Weekend warm-ups are a group activity.
 if who==18 and weekday and slot==0 and place=="school":return 3
 if WORKPLACES.has(place) and WORKPLACES[place]!=who:return 2
 return 1 if slot==2 else 0

static func window(who,kind,day):
 if not _whole(who) or who<1 or who>20 or who==16:return {}
 if not _whole(kind) or kind<0 or kind>=DESTINATIONS.size() or not _whole(day) or day<1:return {}
 var agenda=_neighbors[str(int(who))].agenda
 var offset=3 if (int(day)-1)%7>=5 else 0
 var k=int(kind)
 var best=-1
 var slot=0
 for candidate in ORDER[k]:
  var priority=_priority(who,agenda[offset+candidate],candidate,DESTINATIONS[k],offset==0)
  if priority>best:
   best=priority
   slot=candidate
 var entry=agenda[offset+slot]
 # Keep the whole 45-minute outing inside the same part of the day.
 var last=[720-45,1080-45,LATEST[k]][slot]
 if k==0 and slot==1:last=14*60
 return {"start":STARTS[k][slot],"last":last,"slot":slot,"place":entry[0],"activity":entry[1]}

static func _clock(minutes):
 return "%02d:%02d"%[int(minutes)/60,int(minutes)%60]

static func label(w):
 if not w is Dictionary or not _whole(w.get("start")) or not _whole(w.get("last")):return ""
 return _clock(w.start)+" – "+_clock(w.last)

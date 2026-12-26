extends RefCounted

const LifePath=preload("res://scripts/features/life_path.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const KEY="dive"
const MINUTES=5
const PER_ZONE=3
const ZONES=[["Coral Garden","珊瑚花园"],["Kelp Forest","海草林"],["Shipwreck Cove","沉船湾"]]
# Stable photo IDs. The clue describes the animal before its name is revealed.
const ROWS=[
 ["Clownfish","小丑鱼","Find the orange one with white stripes.","找找身上有白条纹的橙色小家伙。","I spotted a clownfish in the coral.","我在珊瑚丛里发现了一条小丑鱼。"],
 ["Butterflyfish","蝴蝶鱼","Find a yellow fish with a black eye stripe.","找找眼部有黑色条纹的黄色小鱼。","I got a close-up of a butterflyfish.","我给一条蝴蝶鱼拍了张特写。"],
 ["Starfish","海星","Find the pink one with five points.","找找粉红色的五角小家伙。","I counted five points on a starfish.","我数了数，海星有五个角。"],
 ["Sea turtle","海龟","Find a green swimmer with a patterned shell.","谁是绿色的，背上还有带花纹的壳？","I watched a sea turtle glide past.","我看着一只海龟从身边滑过。"],
 ["Octopus","章鱼","Can you spot eight purple arms?","能找到八条紫色的触手吗？","I saw an octopus wave an arm.","我看到一只章鱼挥了挥触手。"],
 ["Seahorse","海马","Look for a curled golden tail.","找找卷起来的金黄色尾巴。","I found a seahorse in the kelp.","我在海带丛里找到了一只海马。"],
 ["Ray","鳐鱼","Look for wide wings and a long, thin tail.","找找宽大的双翼和细长的尾巴。","I saw a blue-gray ray glide past the wreck.","我看到一条蓝灰色的鳐鱼从沉船旁滑过。"],
 ["Jellyfish","水母","Find a pale bell with pink ribbons.","找找垂着粉色丝带的浅色小铃铛。","I watched a jellyfish drift by.","我看着一只水母慢慢漂过。"],
 ["Crab","螃蟹","Look for two big red claws.","找找两只红色的大钳子。","I took a photo of a bright red crab.","我拍到了一只鲜红的螃蟹。"]]
const EMPTY={"dates":[0,0,0,0,0,0,0,0,0],"compass":0}
const SAVING="图鉴未保存，请检查存档后重试"

static func _solo(s):
 var ext=s.get("extensions")
 return ext is Dictionary and LifePath.valid(ext) and LifePath.is_solo(s) and Learning.integer(s.get("day"),1,INF)

static func valid(s)->bool:
 var ext=s.get("extensions",{})
 if not ext is Dictionary:return false
 if not ext.has(KEY):return true
 var book=ext[KEY]
 if not _solo(s) or not book is Dictionary or book.size()!=2:return false
 if not book.get("dates") is Array or book.dates.size()!=ROWS.size():return false
 if not Learning.integer(book.get("compass"),0,s.day):return false
 # Zones can be visited in any order, but each clue follows the previous one.
 for id in ROWS.size():
  var day=book.dates[id]
  if not Learning.integer(day,0,s.day):return false
  if book.compass>0 and (day==0 or day>book.compass):return false
  if day>0 and id%PER_ZONE!=0:
   var previous=book.dates[id-1]
   if previous==0 or day<previous:return false
 return true

static func _read(s):
 return s.get("extensions",{}).get(KEY,EMPTY) if valid(s) else EMPTY

static func count(s)->int:
 var total=0
 for day in _read(s).dates:
  if day>0:total+=1
 return total

static func date(s,id)->int:
 if not Learning.integer(id,0,ROWS.size()-1):return 0
 return int(_read(s).dates[int(id)])

static func found(s,id)->bool:return date(s,id)>0
static func claimed(s)->bool:return _read(s).compass>0

static func target(s,zone)->int:
 if not Learning.integer(zone,0,ZONES.size()-1):return -1
 var dates=_read(s).dates
 var first=int(zone)*PER_ZONE
 for id in range(first,first+PER_ZONE):
  if dates[id]==0:return id
 return -1

static func start_zone(s)->int:
 for zone in ZONES.size():
  if target(s,zone)>=0:return zone
 return ZONES.size()-1

static func _writable(sim):
 return not sim.choosing and sim.source!="blocked" and _solo(sim.s) and valid(sim.s)

static func too_late(s):
 return s.time+MINUTES>1439

static func capture(sim,zone,id)->String:
 if not _writable(sim):return SAVING
 if not Learning.integer(id,0,ROWS.size()-1) or not Learning.integer(zone,0,ZONES.size()-1):return "请选择海域和拍摄对象"
 if found(sim.s,id):return "这张照片已经收录了"
 if target(sim.s,zone)!=id:return "再看看线索，找找其他生物吧"
 if too_late(sim.s):return "快到午夜了，明天再来拍照吧"
 return _save(sim,int(id))

static func claim(sim)->String:
 if not _writable(sim):return SAVING
 if claimed(sim.s):return "黄铜罗盘已经收进图鉴了"
 if count(sim.s)<ROWS.size():return "集齐九张照片就能打开宝箱"
 return _save(sim,-1)

static func _save(sim,id:int)->String:
 var s=sim.s
 var before=s.duplicate(true) if sim.local else {}
 var dirty=sim.dirty
 var book=_read(s).duplicate(true)
 if id>=0:
  book.dates[id]=int(s.day)
  sim.advance(MINUTES)
  Learning.lock_in(sim,"dive-photo-%d"%id,ROWS[id][4],ROWS[id][5])
 else:
  book.compass=int(s.day)
  sim.event("I found a brass compass in the shipwreck's treasure chest.")
 s.extensions[KEY]=book
 sim.dirty=true
 sim.save()
 if sim.local and not sim.saved:
  s.merge(before,true)
  sim.dirty=dirty
  return SAVING
 return ""

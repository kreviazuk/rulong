extends RefCounted

# The model names are local to the scene. Resolve them by the exact meaning
# in Word Park (milk as groceries, fan as an appliance), never by spelling.
const SETS={
 "cafe":{
  "table":{"teapot":"055-016","mug":"055-025","wine_glass":"083-014","bowl":"055-002","plate":"055-001"},
  "sweets":{"cake":"073-018","pancakes":"080-005","donut":"079-015","muffin":"079-016","cookies":"073-017"},
  "lunch":{"hamburger":"079-001","fries":"079-002","pizza":"079-010","hot_dog":"079-006","sandwich":"079-026"}},
 "market":{
  "fruit":{"apples":"068-001","bananas":"068-002","grapes":"068-003","pears":"068-004","watermelons":"068-018"},
  "vegetables":{"carrots":"069-003","broccoli":"069-013","corn":"069-012","mushrooms":"069-027","eggplants":"069-023"},
  "groceries":{"milk":"066-005","eggs":"066-007","cheese":"066-004","bread":"067-003","fish":"066-001"}},
 "home":{
  "decor":{"alarm_clock":"058-023","lamp":"058-024","vase":"055-023","houseplant":"056-004","candle":"056-019"},
  "play":{"basketball":"235-008","crayons":"059-014","blocks":"059-019","doll":"059-021","baseball":"235-009"},
  "household":{"basket":"056-003","picture_frame":"058-003","throw_pillow":"056-002","toaster":"054-011","fan":"055-019"}}}
const SPELLINGS={"plate":"dish / plate","fries":"French fries"}
const MIN_QUESTIONS=5
var layout=[]
var fallback=[]
var _queue=[]
var _asked={}
var _retry_slots={}

func catalog(book):
 var rooms={}
 for name in SETS:
  var items=[]
  for group in SETS[name]:
   var ids=SETS[name][group]
   for key in ids:
    var id=ids[key]
    var word=book.words.get(id)
    if word!=null and word[book.EN]==SPELLINGS.get(key,key.replace("_"," ")):
     items.append({"id":id,"key":key,"group":group})
  rooms[name]=items
 return rooms

func begin(book,room:String,review:bool,source:Array):
 _queue.clear()
 _asked.clear()
 _retry_slots.clear()
 fallback=[]
 layout=catalog(book).get(room,[])
 if layout.size()!=15:
  layout=[]
  fallback=source.duplicate()
  return false
 layout.shuffle()
 var items={}
 for item in layout:items[item.id]=item
 var known=book.progress.get("known",{})
 var missed=book.progress.get("missed",{})
 var learned=[]
 for word in source:
  var id=word[book.ID]
  if not items.has(id):
   fallback.append(word)
  elif not review and known.has(id):
   learned.append(items[id])
  else:_offer(items[id])
 # A review preview holds only the first ten cards. Other mistakes in
 # the same room should still come before unrelated practice items.
 if review:
  for id in missed:
   if _queue.size()>=MIN_QUESTIONS:break
   if items.has(id):_offer(items[id])
 for item in learned:
  if _queue.size()>=MIN_QUESTIONS:break
  _offer(item)
 var candidates=_candidates()
 for studied in [false,true]:
  for item in candidates:
   if _queue.size()>=MIN_QUESTIONS:break
   if known.has(item.id)==studied:_offer(item)
 return true

# Question order must not reveal where an object is on the shelf.
func _candidates():
 var pool=layout.duplicate()
 pool.shuffle()
 return pool

func _offer(item):
 if not _asked.has(item.id):
  _asked[item.id]=true
  _queue.append(item)

func current():
 return {} if _queue.is_empty() else _queue[0]

func remaining():
 return _queue.size()

func record(correct:bool):
 if _queue.is_empty():return
 var item=_queue.pop_front()
 if not correct and not _retry_slots.has(item.id):
  _retry_slots[item.id]=layout.find(item)
  # One intervening question, even when the last target was missed.
  # A second miss stays in the original review list for another visit.
  if _queue.is_empty():_bridge(item)
  _queue.insert(mini(1,_queue.size()),item)
 if not _queue.is_empty():
  var next=current()
  if _retry_slots.has(next.id):_relocate(next)

func _bridge(item):
 var candidates=_candidates()
 for other in candidates:
  if other.group==item.group and not _asked.has(other.id):
   _offer(other)
   return
 for other in candidates:
  if not _asked.has(other.id):
   _offer(other)
   return

func _relocate(item):
 var old=_retry_slots[item.id]
 if layout[old]!=item:return
 # Keep the same plausible distractors but move across the display.
 var dest=(old+randi_range(5,10))%layout.size()
 layout[old]=layout[dest]
 layout[dest]=item

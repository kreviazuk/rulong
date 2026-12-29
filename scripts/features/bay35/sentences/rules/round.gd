extends RefCounted

# Stable sense IDs, checked against the loaded catalogue. A spelling search
# would confuse the spoon in Dining Room with the verb in Food Safety.
const WORDS = {
 "cup":["083-015","cup"], "apple":["068-001","apples"],
 "pear":["068-004","pears"], "orange":["068-005","oranges"],
 "lemon":["068-007","lemons"], "carrot":["069-003","carrots"],
 "tomato":["069-006","tomatoes"], "spoon":["055-005","spoon"],
 "fork":["055-003","fork"], "bowl":["055-002","bowl"],
 "mug":["055-025","mug"], "glass":["083-022","glass"],
 "pencil":["007-012","pencil"], "eraser":["007-011","eraser"],
 "pen":["007-014","pen"], "ruler":["017-017","ruler"],
 "textbook":["007-018","textbook"], "notebook":["007-022","spiral notebook"],
 "chalk":["007-010","chalk"], "key":["051-012","key"],
 "letter":["136-007","letter"], "ball":["059-012","ball"],
 "seashell":["231-023","seashell"], "starfish":["218-014","starfish"],
 "rock":["219-008","rock"], "hat":["090-001","hat"],
 "bottle":["074-001","bottles"], "box":["074-006","boxes"],
 "basket":["056-003","basket"], "put":["009-024","put"],
 "move":["249-021","move"], "give":["015-025","give"],
 "in":["025-006","in"], "next to":["025-009","next to"],
 "under":["025-010","under"], "on":["025-011","on"],
 "one":["016-005","one"], "two":["016-006","two"]
}
const ROOMS = ["kitchen","classroom","beach"]
const ALT = {"in":"into","on":"onto","under":"beneath","next to":"beside"}
const LOCATION = {"in":"inside","on":"on top of","under":"below","next to":"beside"}
const CONTRAST = {"in":"on","on":"in","under":"next to","next to":"under"}
const VERBS = {"put":"put","place":"put","move":"move","give":"give","hand":"give"}
const NUMBERS = {"one":1,"two":2}

# Each entry is one instruction or an ordered pair. Only these combinations
# need props. In a pair the two objects always have distinct destinations.
func _lessons():
 return {
  "kitchen":[
   [_put("cup","in","box")],
   [_put("apple","in","basket"),_move("cup","next to","basket")],
   [_put("apple","in","basket",2)],
   [_give("spoon")],
   [_move("bowl","under","box")],
   [_put("cup","on","box")],
   [_move("pear","next to","basket",2)],
   [_give("fork")],
   [_put("lemon","in","box")],
   [_put("mug","next to","basket"),_move("carrot","in","basket")],
   [_put("tomato","on","box")],
   [_move("glass","next to","box")],
   [_put("orange","in","basket",2)],
   [_give("mug")],
   [_put("fork","next to","box"),_move("spoon","on","box")]
  ],
  "classroom":[
   [_put("pencil","in","box")],
   [_put("textbook","on","box"),_move("pen","next to","box")],
   [_put("eraser","in","basket",2)],
   [_give("ruler")],
   [_move("notebook","under","box")],
   [_put("chalk","in","box")],
   [_move("pencil","next to","basket",2)],
   [_give("letter")],
   [_put("key","on","box")],
   [_put("ruler","next to","basket"),_move("eraser","under","basket")],
   [_put("pen","in","box",2)],
   [_give("pencil")],
   [_move("letter","next to","box")],
   [_put("cup","next to","box")],
   [_put("notebook","on","box"),_move("chalk","next to","box")]
  ],
  "beach":[
   [_put("seashell","in","basket")],
   [_put("hat","on","box"),_move("ball","next to","box")],
   [_put("rock","in","box",2)],
   [_give("bottle")],
   [_move("starfish","under","basket")],
   [_put("ball","next to","basket",2)],
   [_give("seashell")],
   [_move("cup","under","box")],
   [_put("bottle","in","basket")],
   [_put("rock","next to","box"),_move("starfish","on","box")],
   [_move("seashell","in","box",2)],
   [_give("hat")],
   [_put("apple","on","box")],
   [_move("ball","under","basket")],
   [_put("cup","next to","basket"),_move("lemon","in","basket")]
  ]
 }

func _put(item,prep,place,count=1):
 return {"verb":"put","item":item,"count":count,"prep":prep,"place":place}

func _move(item,prep,place,count=1):
 return {"verb":"move","item":item,"count":count,"prep":prep,"place":place}

func _give(item):
 return {"verb":"give","item":item,"count":1,"prep":"to","place":"Mia"}

func _chunks(step,first):
 var verb = step.verb.capitalize() if first else step.verb
 var noun = ["two",step.item+"s"] if step.count == 2 else ["the "+step.item]
 return [verb]+noun+[step.prep,"Mia" if step.verb == "give" else "the "+step.place]

func _clue(steps):
 var step = steps[0]
 if step.verb == "give":return "Mia needs the %s."%step.item
 if steps.size() == 2:
  var second = steps[1]
  return "First, the %s %s the %s. Then, the %s %s the %s."%[
   step.item,LOCATION[step.prep],step.place,second.item,LOCATION[second.prep],second.place]
 var subject = "Two %ss belong"%step.item if step.count == 2 else "The %s belongs"%step.item
 return "%s %s the %s."%[subject,LOCATION[step.prep],step.place]

func _bank(answer,steps):
 var options = answer.duplicate()
 var first = steps[0]
 if first.verb == "give":
  # Also permits the double object form "Hand Mia the pen".
  options.append_array(["Hand","Put","in","the box"])
 elif steps.size() == 2:
  options.append_array(["Place",ALT[first.prep]])
 else:
  options.append_array(["Place",ALT[first.prep],CONTRAST[first.prep]])
  if first.count == 2:
   options.append_array(["one",first.item])
  else:
   options.append_array(["Give","to","Mia"])
 return options

func _shuffle(task,turn):
 # Do not disturb the town's global random sequence.
 var rng = RandomNumberGenerator.new()
 rng.seed = hash([task.room,task.id,turn])
 var tiles = task.bank
 for i in range(tiles.size()-1,0,-1):
  var j = rng.randi_range(0,i)
  var held = tiles[i]
  tiles[i] = tiles[j]
  tiles[j] = held

func catalog(book):
 var available = {}
 for term in WORDS:
  var pair = WORDS[term]
  var card = book.words.get(pair[0])
  if card is Array and card.size() > book.EN and card[book.ID] == pair[0] and card[book.EN] == pair[1]:
   available[term] = pair[0]
 var tasks = []
 var lessons = _lessons()
 for room in ROOMS:
  for steps in lessons[room]:
   var keys = []
   var answer = []
   var names = []
   for step in steps:
    keys.append(step.item)
    if step.verb != "give":
     keys.append_array([step.prep,step.place])
    keys.append(step.verb)
    if step.count == 2:keys.append_array(["two","one"])
    names.append("%s-%d-%s-%s-%s"%[step.verb,step.count,step.item,step.prep,step.place])
    if not answer.is_empty():answer.append("then")
    answer.append_array(_chunks(step,answer.is_empty()))
   var ids = []
   for key in keys:
    if not available.has(key):
     ids.clear()
     break
    if not ids.has(available[key]):ids.append(available[key])
   if ids.is_empty():continue
   var task = {
    "id":room+"-"+"-then-".join(names).replace(" ","-"), "ids":ids, "room":room, "steps":steps,
    "answer":answer, "bank":_bank(answer,steps), "clue":_clue(steps),
    "target":" ".join(answer).replace(" then ",", then ")+"."
   }
   _shuffle(task,0)
   tasks.append(task)
 return tasks

func retheme(task,room):
 if room not in ROOMS:return {}
 var copy = task.duplicate(true)
 copy.room = room
 _shuffle(copy,1)
 return copy

func _rotate(pool,turn):
 if pool.is_empty():return []
 var start = posmod(turn*5,pool.size())
 return pool.slice(start)+pool.slice(0,start)

# An abstract sense (e.g. an entire greeting) has no physical model. Print
# that exact entry on a card and use it in a real sorting or handoff task.
# The alternate word is from this same preview, never an unrelated homonym.
func _card_task(book,room,id,other,design,turn):
 var word = book.words[id][book.EN]
 var label = "the “%s” card"%word
 var step
 match design:
  0:step = _put("card","in","box")
  1:step = _move("card","next to","basket")
  2:step = _give("card")
  3:step = _put("card","on","box")
  _:step = _move("card","under","basket")
 step.label = word
 var answer = _chunks(step,true)
 answer[1] = label
 var bank = _bank(answer,[step])
 # One row for the two longer labels and two short rows for action tiles.
 if step.verb != "give":bank.resize(7)
 var printed = {label.to_lower():word}
 if other != "":
  var distractor = book.words[other][book.EN]
  var tile = "the “%s” card"%distractor
  printed[tile.to_lower()] = distractor
  bank.append(tile)
 var term = book.words[id][book.CLUE].get_slice(" · ",1)
 if term.is_empty():term = word
 var task = {
  "id":"card-%s-%d"%[id,design], "ids":[id], "room":room, "steps":[step],
  "answer":answer, "bank":bank, "card_tiles":printed,
  "clue":_clue([step]).replace(" card"," “%s” card"%term),
  "target":" ".join(answer)+"."
 }
 _shuffle(task,turn)
 return task

# Reserve up to three slots for cards from this level or review. Prefer
# full 3D objects when available, then fill with actions from this room.
func build(book,room,ids:Array,seed_index:int=0,priority:Array=[]):
 if room not in ROOMS:return []
 var local = []
 var other = []
 var supported = {}
 for task in catalog(book):
  for id in task.ids:supported[id] = true
  if task.room == room:local.append(task)
  else:other.append(task)
 var wanted = []
 var available = []
 for id in ids:
  if not id is String or not book.words.has(id) or id in available:continue
  available.append(id)
  if id in priority:wanted.append(id)
 for id in available:
  if supported.has(id) and id not in wanted:wanted.append(id)
 for id in available:
  if id not in wanted:wanted.append(id)
 var seed_value = posmod(hash([room,available]),1009) if not available.is_empty() else 0
 var candidates = _rotate(local,seed_index)+_rotate(other,seed_index)
 var selected = []
 var cup_intro = not wanted.is_empty() and seed_index == 0 and room == "kitchen" and WORDS.cup[0] == wanted[0]
 if cup_intro:
  selected = local.slice(0,2)
 if seed_index>0 and wanted.size()>3:
  var start = posmod(seed_index*3,wanted.size())
  wanted = wanted.slice(start)+wanted.slice(0,start)
 for id in wanted:
  if selected.size()>=3:break
  if selected.any(func(t):return id in t.ids):continue
  if supported.has(id):
   for task in candidates:
    if id in task.ids:
     selected.append(task)
     break
  else:
   var distractor = ""
   var word = book.words[id][book.EN].to_lower()
   for alt in available:
    var label = book.words[alt][book.EN].to_lower()
    if label != word and label.length()<=20:
     distractor = alt
     break
   var design = posmod(seed_value + selected.size()*2 + seed_index,5)
   selected.append(_card_task(book,room,id,distractor,design,seed_index))
 # Rotate the extra props independently of the player's current cards.
 if not selected.is_empty() and not cup_intro:
  var offset = posmod(seed_value+seed_index*5,local.size())
  candidates = local.slice(offset)+local.slice(0,offset)+other
 for task in candidates:
  if selected.size()==5:break
  if task not in selected:selected.append(task)
 for task in selected:
  task.room = room
  _shuffle(task,seed_index)
 return selected

func _result(code,bad,steps=[]):
 return {"ok":code == "ok","code":code,"bad":bad,"steps":steps}

func _normal(tile):
 if tile in ALT.values():return ALT.find_key(tile)
 return VERBS.get(tile,tile)

func _first_difference(task,words):
 for i in mini(task.answer.size(),words.size()):
  if _normal(task.answer[i].to_lower()) != _normal(words[i]):return i
 return mini(words.size(),task.answer.size())

# Parse closed, typed tile slots only. A valid but different instruction still
# returns its own animation. Invalid syntax cannot reach the scene at all.
func _parse(tiles,offset,expected):
 var verb = VERBS.get(tiles[0],"")
 if verb == "":return _result("verb",offset)
 if verb == "give":
  var indirect = tiles.size() == 3 and tiles[1] == "mia"
  if not indirect and (tiles.size() != 4 or tiles[2] != "to" or tiles[3] != "mia"):
   return _result("grammar",offset+1)
  var index = 2 if indirect else 1
  if tiles[index] != "the "+expected.item:return _result("object",offset+index)
  return _result("ok",-1,[_give(expected.item)])
 if tiles.size() != 4 and tiles.size() != 5:return _result("grammar",offset+1)
 var count = 1
 var item
 if tiles.size() == 5:
  if not NUMBERS.has(tiles[1]):return _result("number",offset+1)
  count = NUMBERS[tiles[1]]
  item = expected.item
  if tiles[2] != item+("s" if count == 2 else ""):return _result("number",offset+2)
 else:
  if not tiles[1].begins_with("the "):return _result("grammar",offset+1)
  item = tiles[1].trim_prefix("the ")
  if (not WORDS.has(item) and item!="card") or item in ["box","basket"]:return _result("object",offset+1)
 var prep = _normal(tiles[-2])
 if not ALT.has(prep):return _result("grammar",offset+tiles.size()-2)
 if tiles[-1] not in ["the box","the basket"]:return _result("grammar",offset+tiles.size()-1)
 var step = _put(item,prep,tiles[-1].trim_prefix("the "),count)
 step.verb = verb
 return _result("ok",-1,[step])

func _same_meaning(a,b):
 # Put, place and move all result in the same final position here.
 return a.item == b.item and a.count == b.count and a.prep == b.prep and a.place == b.place

func judge(task,chunks:Array):
 var words = []
 var remaining = []
 for tile in task.bank:remaining.append(tile.to_lower())
 for tile in chunks:
  if not tile is String or tile.to_lower() not in remaining:return _result("grammar",words.size())
  remaining.erase(tile.to_lower())
  words.append(tile.to_lower())
 var steps = task.steps
 var split = words.find("then")
 if steps.size() == 2 and (words.size() != 9 or split != 4):
  return _result("grammar",_first_difference(task,words))
 if words.size() < 3:return _result("grammar",_first_difference(task,words))
 var actual = []
 for i in steps.size():
  var offset = i*5
  var tiles = words.slice(offset,offset+4) if split >= 0 else words
  var label = ""
  var at = 1
  if task.has("card_tiles"):
   if tiles.size()==3 and tiles[1]=="mia":at = 2
   label = task.card_tiles.get(tiles[at],"")
   if label.is_empty():return _result("object",offset+at)
   tiles = tiles.duplicate()
   tiles[at] = "the card"
  var parsed = _parse(tiles,offset,steps[i])
  if not parsed.ok:return parsed
  var action = parsed.steps[0]
  if label!="":
   action.label = label
   if label!=steps[i].label:return _result("object",offset+at,[action])
  actual.append(action)
 if steps.size() == 2 and _same_meaning(actual[0],steps[1]) and _same_meaning(actual[1],steps[0]):
  return _result("order",0,actual)
 for i in steps.size():
  var offset = i*5
  var a = actual[i]
  var b = steps[i]
  if (a.verb == "give") != (b.verb == "give"):return _result("verb",offset,actual)
  if a.item != b.item:return _result("object",offset+1,actual)
  if a.count != b.count:return _result("number",offset+1,actual)
  if a.prep != b.prep:return _result("prep",offset+(3 if a.count == 2 else 2),actual)
  if a.place != b.place:return _result("object",offset+3,actual)
 return _result("ok",-1,actual)

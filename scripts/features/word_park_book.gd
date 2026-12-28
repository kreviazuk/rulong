extends RefCounted

# The save only holds permanent word IDs. A level pays its bonus on the
# transition from one unlearned word to none, including in mistake review.
const KEY="word_park"
const PATH="res://data/word_park.json"
const COURSES={"e":60,"i":100}
const IPA=4
const POS=5
const BOX=6
const WORD_REWARD=1
const BONUS=5
const LIMIT=10
const ID=0
const SOURCE=1
const EN=2
const CLUE=3
var course=""
var glosses={}
var areas=[]
var levels=[]
var words={}
var owner={}
var progress={}
var studied=0
var cleared=0
var missed_count=0

func _init(code=""):
 course=code

func save_key():
 return KEY if course=="" else "viu_"+course

func clue(language,word):
 if course=="":return language.clue(word)
 return glosses.get(word[ID],word[CLUE]) if language.chinese else word[CLUE]

func label(word):
 if course!="" and word[POS]!="":return word[EN]+"  ("+word[POS]+")"
 return word[EN]

func unit_title(language,index):
 return glosses["unit"+str(index+1)] if language.chinese else areas[index].title

static func valid(record):
 if not record is Dictionary or not record.get("last","") is String:return false
 for name in ["known","missed"]:
  var entries=record.get(name,{})
  if not entries is Dictionary:return false
  for id in entries:
   if not id is String or not entries[id] is bool or not entries[id]:return false
 return true

func load_catalog():
 if not areas.is_empty():return true
 if course!="" and not COURSES.has(course):return false
 var path=PATH if course=="" else "res://data/viu_"+course+".json"
 if not FileAccess.file_exists(path):return false
 var data=JSON.parse_string(FileAccess.get_file_as_string(path))
 if not data is Array or data.size()!=COURSES.get(course,13):return false
 if course!="":
  var zh="res://data/zh/viu_"+course+".json"
  if not FileAccess.file_exists(zh):return false
  var labels=JSON.parse_string(FileAccess.get_file_as_string(zh))
  if not labels is Dictionary:return false
  glosses=labels
 var index={}
 var lookup={}
 var ordered=[]
 for a in data.size():
  var area=data[a]
  if not area is Dictionary or not area.get("title") is String or not area.get("icon") is String:return false
  if not area.get("levels") is Array or area.levels.is_empty():return false
  if course!="":
   if not glosses.get("unit"+str(a+1)) is String:return false
   if not area.get("answers") is Array or area.answers.is_empty():return false
   for piece in area.answers:
    if not piece is Array or piece.size()!=3 or piece[2]<=piece[1]:return false
  area.total=0
  area.start=ordered.size()
  for level in area.levels:
   if not level is Dictionary or not level.get("title") is String or not level.get("words") is Array:return false
   if level.words.size()<5 or level.words.size()>LIMIT:return false
   level.zone=a
   level.number=ordered.size()
   ordered.append(level)
   for card in level.words:
    if not card is Array or card.size()!=(4 if course=="" else 7) or not card[ID] is String or index.has(card[ID]):return false
    if not (card[SOURCE] is int or card[SOURCE] is float):return false
    if not card[EN] is String or not card[CLUE] is String or card[EN].is_empty() or card[CLUE].is_empty():return false
    if course!="":
     if not card[ID].begins_with("viu-"+course+"-") or not glosses.get(card[ID]) is String:return false
     if not card[IPA] is String or not card[POS] is String or not card[BOX] is Array or card[BOX].size() not in [0,4,5]:return false
    index[card[ID]]=card
    lookup[card[ID]]=level.number
    area.total+=1
 words=index
 owner=lookup
 areas=data
 levels=ordered
 return true

func sync(sim):
 progress=sim.extension_state(save_key())
 progress.get_or_add("known",{})
 progress.get_or_add("missed",{})
 studied=0
 cleared=0
 missed_count=0
 for id in progress.missed:
  if words.has(id):missed_count+=1
 for area in areas:
  area.done=0
  for level in area.levels:
   level.done=0
   for word in level.words:
    if progress.known.has(word[ID]):level.done+=1
   area.done+=level.done
   if level.done==level.words.size():cleared+=1
  studied+=area.done

func resume_index():
 return next_open(owner.get(progress.get("last",""),0))

func next_open(start):
 for step in levels.size():
  var i=(start+step)%levels.size()
  if levels[i].done<levels[i].words.size():return i
 return start%levels.size()

func review_list():
 var result=[]
 for id in progress.missed:
  if words.has(id):result.append(words[id])
  if result.size()>=LIMIT:break
 return result

func submit(sim,word,correct):
 var id=word[ID]
 if not correct:
  if not progress.missed.has(id):
   progress.missed[id]=true
   missed_count+=1
   sim.save()
  return 0
 var reviewed=progress.missed.erase(id)
 if reviewed:missed_count-=1
 if progress.known.has(id):
  if reviewed:sim.save()
  return 0
 progress.known[id]=true
 var reward=WORD_REWARD
 var level=levels[owner[id]]
 level.done+=1
 areas[level.zone].done+=1
 studied+=1
 if level.done==level.words.size():
  cleared+=1
  reward+=BONUS
 sim.s.cash+=reward
 sim.s.pay+=reward
 sim.save()
 return reward

# Prefer related distractors. Never show identical options or two senses
# of the same English expression in one question.
func choices(word):
 var result=[word]
 var list=levels[owner[word[ID]]].words.duplicate()
 list.shuffle()
 for w in list:
  _offer(result,w)
  if result.size()==4:break
 if result.size()<4:
  for other in areas[levels[owner[word[ID]]].zone].levels:
   for w in other.words:
    _offer(result,w)
    if result.size()==4:break
   if result.size()==4:break
 result.shuffle()
 return result

func _offer(list,word):
 for w in list:
  if w[EN].nocasecmp_to(word[EN])==0 or w[CLUE]==word[CLUE]:return
  if course!="" and glosses[w[ID]]==glosses[word[ID]]:return
 list.append(word)

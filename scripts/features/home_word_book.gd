extends RefCounted

const Layout=preload("res://scripts/features/coast_home_layout.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const Lines=preload("res://scripts/features/home_word_lines.gd")
const KEY="home_words"
const LISTEN=1
const RIDDLE=2
const REVIEW=4
const ROUND=5

static func read(s):return s.get("extensions",{}).get(KEY,{})

# Missing entries are new words. Remember both independent wins even when a
# subsequent miss puts the same object back in the review queue.
static func valid(s):
 if not s.get("extensions",{}).has(KEY):return true
 var data=read(s)
 if not data is Dictionary or not Layout.Path.is_solo(s):return false
 for id in data:
  if not id is String or id not in Lines.LINES or not Learning.integer(data[id],1,7):return false
  if id==Layout.FOX and not Layout.owned(s,id):return false
 return true

static func pool(items,all_items,pages=Layout.PAGES):
 var ids=[]
 for page in pages:
  for id in page:
   if all_items or id in items:ids.append(id)
 return ids

static func deck(pool_ids,record,skill,review_only=false):
 var missed=[]
 var fresh=[]
 var familiar=[]
 for id in pool_ids:
  var flags=int(record.get(id,0))
  if flags&REVIEW:missed.append(id)
  elif not review_only:
   if flags&skill:familiar.append(id)
   else:fresh.append(id)
 for group in [missed,fresh,familiar]:group.shuffle()
 return (missed+fresh+familiar).slice(0,ROUND)

static func count_for(record,flag):
 var count=0
 for value in record.values():
  if int(value)&flag:count+=1
 return count

static func record_result(sim,id,skill,clean,practice):
 if not sim.is_solo() or id not in Lines.LINES or skill not in [LISTEN,RIDDLE]:return
 if id==Layout.FOX and not Layout.owned(sim.s,id):return
 var temporary=practice!=null
 if not temporary and (not sim.housed() or sim.source=="blocked"):return
 var data=practice if temporary else sim.extension_state(KEY)
 var before=int(data.get(id,0))
 var after=((before|skill)&~REVIEW) if clean else (before|REVIEW)
 if before==after:return
 data[id]=after
 if temporary:return
 if clean:
  var line=Lines.LINES[id]
  Learning.lock_in(sim,"room-word-"+id,line[0],line[1])
 sim.dirty=true
 sim.save()

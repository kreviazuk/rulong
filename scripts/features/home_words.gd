extends RefCounted

const Book=preload("res://scripts/features/home_word_book.gd")
const Layout=Book.Layout
const LINES=Book.Lines.LINES
const UI=preload("res://scripts/features/home_words_ui.gd")
const C="screen/coast/word:"
var mode="browse"
var all_items=false
var total=0
var ids=[]
var current=""
var translated=false
var practice=null
var skill=0
var questions=[]
var index=0
var options=[]
var wrong=[]
var misses=[]
var revealed=false
var finger=-1
var start=Vector2.ZERO
var pressed=""
var hint=""

func record(g):
 return practice if practice!=null else Book.read(g.s)

func area(g):
 return Rect2(g.margin,67,g.view.x-2*g.margin-348,g.view.y-137)

func open(g,h):
 if not g.sim.is_solo() or h.mode!="roam" or h.stage.furniture==null:return
 var near=h.nearby()
 practice={} if h.editor.trial else null
 total=h.stage.furniture.pieces.size()
 h.cancel(g)
 h.stage.layout_camera(g,area(g))
 h.stage.daylight(0,false)
 browse(h,h.editor.items.is_empty(),near)
 h.show(g,"words")

func browse(h,everything,id):
 mode="browse"
 all_items=everything or h.editor.items.is_empty()
 ids=Book.pool(h.editor.items,all_items,h.editor.pages)
 current=id if id in ids else ids[0]
 finger=-1
 hint=""
 translated=false

func back(g,h):
 finger=-1
 if mode!="browse":
  browse(h,all_items,current)
  h.show(g,"words")
  return
 h.sync(g)
 h.cancel(g)

func word():
 return Layout.english(current)

func prompt():
 return word() if skill==Book.LISTEN else LINES[current][2]

func begin(g,kind,review=false):
 if kind not in [Book.LISTEN,Book.RIDDLE] or ids.size()<3:return
 var pending=Book.deck(ids,record(g),kind,review)
 if pending.is_empty():return
 skill=kind
 index=0
 questions=pending
 misses.clear()
 ask(g)

func ask(g):
 current=questions[index]
 var others=ids.duplicate()
 others.erase(current)
 others.shuffle()
 options=[current,others[0],others[1]]
 options.shuffle()
 wrong.clear()
 revealed=false
 translated=false
 hint=""
 mode="ask"
 if skill==Book.LISTEN:g.speak(word())

func mark_review(g):
 if current in misses:return
 misses.append(current)
 Book.record_result(g.sim,current,skill,false,practice)

func select(g,id):
 if id not in ids:return
 if mode=="browse":
  current=id
  translated=false
  g.speak(word())
 elif mode=="ask":
  if id not in options:
   hint="Choose one of the three pictures."
  elif id!=current:
   if not id in wrong:wrong.append(id)
   hint=Layout.english(id)+"  ·  Try again"
   mark_review(g)
  else:
   if current not in misses:Book.record_result(g.sim,current,skill,true,practice)
   mode="answer"
   translated=false
   hint=""

func command(g,h,op):
 if h.mode!="words" or not g.sim.is_solo():return
 if op in ["back","word:back","word:explore"]:
  back(g,h)
  return
 if op=="listen" or op=="word:sound":
  if mode!="score":g.speak(prompt() if mode=="ask" else word())
  return
 if not op.begins_with("word:"):return
 op=op.trim_prefix("word:")
 if op.begins_with("item:"):
  select(g,op.trim_prefix("item:"))
 elif op.begins_with("pin:") and mode=="ask" and op.trim_prefix("pin:") in options:
  select(g,op.trim_prefix("pin:"))
 elif op=="example" and mode in ["browse","answer"]:g.speak(LINES[current][0])
 elif op=="meaning" and mode in ["browse","answer"]:translated=not translated
 elif mode=="browse":
  match op:
   "prev","next":
    current=ids[posmod(ids.find(current)+(1 if op=="next" else -1),ids.size())]
    translated=false
   "all","room":browse(h,op=="all",current)
   "review":
    if Book.count_for(record(g),Book.REVIEW)>0:
     browse(h,true,current)
     begin(g,Book.RIDDLE,true)
   "hear":begin(g,Book.LISTEN)
   "guess":begin(g,Book.RIDDLE)
 elif mode=="ask" and op=="reveal":
  revealed=true
  mark_review(g)
 elif mode=="answer" and op=="advance":
  index+=1
  if index<questions.size():ask(g)
  else:mode="score"
 elif mode=="score":
  if op=="repeat":begin(g,skill)
  elif op=="review":begin(g,skill,true)
  elif op.begins_with("card:"):
   var id=op.trim_prefix("card:")
   if id in questions:browse(h,all_items,id)
 g.focus=-1
 g.hitboxes.clear()
 g.ui.queue_redraw()

# Use the real 3D pieces, including moved and rotated furniture. The atlas
# choices stay available for covered rugs, small objects and stored items.
func pick(g,h,p):
 if not area(g).has_point(p):return ""
 var stage=h.stage
 return stage.furniture.pick_item(stage.cam,p*Vector2(stage.viewport.size)/g.view)

func press(g,h,id,p,down):
 if down:
  if finger>=0 or g.tap_id>=0:return
  if mode in ["browse","ask"] and g.get_hit(p)=="" and area(g).has_point(p):
   finger=id
   start=p
   pressed=pick(g,h,p)
   return
 elif finger==id:
  finger=-1
  if pressed!="" and p.distance_to(start)<18 and pressed==pick(g,h,p):
   command(g,h,"word:item:"+pressed)
  return
 g.handle_press(id,p,down)

func draw(g,h):
 UI.draw(g,h,self)

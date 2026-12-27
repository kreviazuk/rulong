extends RefCounted

const Book=preload("res://scripts/features/word_park_book.gd")
const PAGE="screen/word_park"
const PER_PAGE=12
const ILLUSTRATIONS="res://data/word_park_pictures.json"
var ui=preload("res://scripts/features/word_park_ui.gd").new()
var book=Book.new()
var mode="home"
var zone=0
var sheet=0
var level=0
var review=false
var cards=[]
var queue=[]
var options=[]
var right=-1
var picked=-1
var reverse=false
var round_size=0
var payout=0
var earned=0
var errors=0
var bonuses=0
var serial=0
var spoken=-1
var regions=null
var pictures={}
var grid=false

func register(v):
 v.word_park=self
 v.add_screen("word_park",paint,back,command)

func open(g):
 if not book.load_catalog():
  g.notice("Word list unavailable. Check game files.")
  return
 book.sync(g.sim)
 home(g)

func home(g):
 review=false
 level=book.resume_index()
 show(g,"home")

func show(g,state):
 if state!="preview" and state!="picture":pictures.clear()
 mode=state
 g.display(PAGE)

func paint(g):ui.draw(g,self)

func back(g):
 match mode:
  "home":g.display("")
  "quiz":preview(g,level,review)
  "picture":show(g,"preview")
  "preview","result":
   if review:home(g)
   else:show(g,"levels")
  _:home(g)

func select_zone(g,idx):
 zone=idx
 var area=book.areas[zone]
 sheet=0
 for item in area.levels:
  if item.done<item.words.size():
   sheet=(item.number-area.start)/PER_PAGE
   break
 show(g,"levels")

func preview(g,idx,mistakes=false):
 review=mistakes
 spoken=-1
 if review:
  cards=book.review_list()
  if cards.is_empty():
   home(g)
   return
 else:
  level=idx
  var data=book.levels[level]
  zone=data.zone
  sheet=(level-book.areas[zone].start)/PER_PAGE
  cards=data.words
 load_pictures(g)
 show(g,"preview")

# Look up each meaning by its stable ID, including in mixed mistake reviews.
# A local PDF is only needed to prepare assets, never to open a lesson.
func load_pictures(g):
 pictures.clear()
 if regions==null:
  regions=JSON.parse_string(FileAccess.get_file_as_string(ILLUSTRATIONS)) if FileAccess.file_exists(ILLUSTRATIONS) else {}
  if not regions is Dictionary:regions={}
 var fits=true
 for i in cards.size():
  var word=cards[i]
  var part=regions.get(word[Book.ID])
  if not part is Array or part.size()<3 or part[0]!=word[Book.EN]:continue
  var image=visual(part)
  if image==null:continue
  pictures[i]=image
  if g.FONT.get_string_size(word[Book.EN],HORIZONTAL_ALIGNMENT_LEFT,-1,13).x>156:fits=false
 grid=fits and pictures.size()==cards.size()

func visual(part):
 # Native glyph cards stay legible even at the smallest phone resolution.
 if part[1] in ["number","symbol"]:return part[2]
 if part[1]=="art":
  if part.size()<4 or part[3]<0 or part[3]>=16:return null
  var sheet="res://assets/word_cards/%d.png"%int(part[2])
  if not ResourceLoader.exists(sheet):return null
  var frame=AtlasTexture.new()
  frame.atlas=load(sheet)
  if frame.atlas==null:return null
  var size=frame.atlas.get_size()/4.0
  var i=int(part[3])
  var span=int(part[4]) if part.size()>4 else 1
  if span<1 or i%4+span>4:return null
  frame.region=Rect2(Vector2(i%4,i/4)*size,size*Vector2(span,1)).grow(-1)
  frame.filter_clip=true
  return frame
 if part.size()<7:return null
 var file="res://assets/word_park/%03d_%d_%d_%d_%d.jpg"%part.slice(2,7)
 return load(file) if ResourceLoader.exists(file) else null

func picture(g,index):
 if not pictures.has(index):return
 spoken=index
 speak(g,cards[index])
 show(g,"picture")

func start(g):
 queue=[]
 earned=0
 errors=0
 bonuses=0
 for word in cards:
  if review or not book.progress.known.has(word[Book.ID]):queue.append(word)
 # Replaying a completed level practices all words with no second payout.
 if queue.is_empty():queue=cards.duplicate()
 elif not review:
  book.progress.last=cards[0][Book.ID]
  g.sim.save()
 round_size=queue.size()
 queue.shuffle()
 ask(g)

func ask(g):
 if queue.is_empty():
  show(g,"result")
  return
 serial+=1
 picked=-1
 payout=0
 reverse=(round_size-queue.size()+errors)%2==1
 options=book.choices(queue[0])
 right=options.find(queue[0])
 show(g,"quiz")

func answer(g,i):
 if picked!=-1:return
 picked=i
 payout=book.submit(g.sim,queue[0],picked==right)
 earned+=payout
 if payout>Book.WORD_REWARD:bonuses+=1
 if picked!=right:errors+=1
 show(g,"quiz")

func advance(g):
 var word=queue.pop_front()
 if picked!=right:queue.append(word)
 ask(g)

func speak(g,word):
 g.speak(word[Book.EN].replace(" / ",", "))

func command(g,op):
 if op=="exit":
  pictures.clear()
  g.display("")
  return
 var parts=op.split(":")
 var index=-1
 if parts.size()==2 and parts[1].is_valid_int():index=int(parts[1])
 match mode:
  "home":
   if op=="resume":preview(g,book.resume_index())
   elif op=="review":preview(g,level,true)
   elif parts[0]=="zone" and index>=0 and index<book.areas.size():select_zone(g,index)
  "levels":
   var area=book.areas[zone]
   var first=area.start+sheet*PER_PAGE
   if op=="prev" and sheet>0:
    sheet-=1
    show(g,mode)
   elif op=="more" and first+PER_PAGE<area.start+area.levels.size():
    sheet+=1
    show(g,mode)
   elif parts[0]=="level" and index>=first and index<mini(first+PER_PAGE,area.start+area.levels.size()):
    preview(g,index)
  "preview":
   if op=="wordhunt:open":g.quest.start_hunt(g)
   elif op=="start":start(g)
   elif parts[0]=="picture":picture(g,index)
   elif parts[0]=="speak" and index>=0 and index<cards.size():
    spoken=index
    speak(g,cards[index])
   elif op=="listen":speak(g,cards[maxi(0,spoken)])
  "picture":
   if op=="listen":speak(g,cards[spoken])
   elif op=="before" or op=="after":
    var images=pictures.keys()
    var step=1 if op=="after" else -1
    picture(g,images[posmod(images.find(spoken)+step,images.size())])
  "quiz":
   if op=="listen" and (not reverse or picked!=-1):speak(g,queue[0])
   elif op=="next:"+str(serial) and picked!=-1:advance(g)
   elif parts[0]=="pick"+str(serial) and index>=0 and index<options.size():answer(g,index)
  "result":
   if op=="home":home(g)
   elif op=="again":preview(g,level,review)
   elif op=="next" and not review:preview(g,book.next_open(level+1))

extends RefCounted

const Book=preload("res://scripts/features/word_park_book.gd")
const PAGE="screen/word_park"
const PER_PAGE=12
const ILLUSTRATIONS="res://data/word_park_pictures.json"
var ui=preload("res://scripts/features/word_park_ui.gd").new()
var opd=Book.new()
var book=opd
var reader=preload("res://scripts/features/viu_reader.gd").new()
var unit_sheet=0
var pages_available=false
var someone=RegEx.create_from_string("\\bsb\\b")
var something=RegEx.create_from_string("\\bsth\\b")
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
var mistakes_before=0
var serial=0
var spoken=-1
var regions=null
var pictures={}
var grid=false

func register(v):
 v.word_park=self
 v.add_screen("word_park",paint,back,command)

func open(g):
 # Also used by the street hunt, which always starts with OPD.
 book=opd
 reader.close()
 if not book.load_catalog():
  g.notice("Word list unavailable. Check game files.")
  return
 book.sync(g.sim)
 home(g)

func open_course(g,code):
 var target=Book.new(code)
 if not target.load_catalog():
  g.notice("Word list unavailable. Check game files.")
  return
 book=target
 book.sync(g.sim)
 zone=book.levels[book.resume_index()].zone
 unit_sheet=zone/PER_PAGE
 home(g)

func home(g):
 review=false
 level=book.resume_index()
 show(g,"home" if book.course=="" else "units")

func show(g,state):
 if state!="reader":reader.close()
 if state!="preview" and state!="picture":pictures.clear()
 mode=state
 g.display(PAGE)

func paint(g):ui.draw(g,self)

func capture_input(g,event):
 return g.page==PAGE and mode=="reader" and reader.capture(g,event)

func back(g):
 match mode:
  "home":command(g,"exit")
  "units":open(g)
  "reader":show(g,"preview")
  "quiz":preview(g,level,review)
  "picture":show(g,"preview")
  "preview","result":
   if review or book.course!="":home(g)
   else:show(g,"levels")
  _:home(g)

func select_zone(g,idx):
 zone=idx
 var area=book.areas[zone]
 if book.course!="":
  var target=area.start
  for item in area.levels:
   if item.done<item.words.size():
    target=item.number
    break
  preview(g,target)
  return
 sheet=0
 for item in area.levels:
  if item.done<item.words.size():
   sheet=(item.number-area.start)/PER_PAGE
   break
 show(g,"levels")

func preview(g,idx,mistakes=false):
 review=mistakes
 pages_available=book.course!="" and FileAccess.file_exists("res://assets/viu_"+book.course+".zip")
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
 if book.course=="":
  load_pictures(g)
 else:
  if not review:unit_sheet=zone/PER_PAGE
  pictures.clear()
  grid=false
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
 mistakes_before=book.missed_count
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
  if g.venues.passport!=null:
   g.venues.passport.on_word_park_finished(g,review,maxi(0,mistakes_before-book.missed_count))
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

func speak(g,word,source=null):
 var text=word[Book.EN]
 if (book if source==null else source).course!="":
  # Spoken forms omit explanatory sense labels and expand dictionary shortcuts.
  text=text.get_slice("[",0).strip_edges().replace("sb/sth","somebody or something")
  text=someone.sub(text,"somebody",true)
  text=something.sub(text,"something",true).trim_suffix("…").replace(" (-ies)","")
  text=text.replace("(","").replace(")","").replace("/",", ")
 g.speak(text.replace(" / ",", "))

func command(g,op):
 if op=="passport" and g.venues.passport!=null:
  g.venues.passport.open_hub(g)
  return
 if op=="exit":
  if g.venues.passport!=null:g.venues.passport.clear_pending()
  reader.close()
  pictures.clear()
  g.display("")
  return
 var parts=op.split(":")
 var index=-1
 if parts.size()==2 and parts[1].is_valid_int():index=int(parts[1])
 match mode:
  "home","units":
   if mode=="home" and parts[0]=="course" and parts.size()==2 and Book.COURSES.has(parts[1]):
    open_course(g,parts[1])
   elif mode=="units" and op=="prev" and unit_sheet>0:
    unit_sheet-=1
    show(g,"units")
   elif mode=="units" and op=="more" and (unit_sheet+1)*PER_PAGE<book.areas.size():
    unit_sheet+=1
    show(g,"units")
   elif op=="resume":preview(g,book.resume_index())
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
   if op=="wordhunt:open" and book.course=="":
    g.quest.start_hunt(g)
   elif op=="sentences:open":g.experiences.indoor.open(g,"sentences")
   elif op=="read" and book.course!="" and pages_available:
    if reader.open(book,cards[maxi(spoken,0)],spoken>=0):show(g,"reader")
    else:g.notice("Page unavailable. You can keep using the cards.")
   elif op in ["prior_set","next_set"] and book.course!="" and not review:
    var idx=level+(-1 if op=="prior_set" else 1)
    if idx>=0 and idx<book.levels.size() and book.levels[idx].zone==zone:preview(g,idx)
   elif op=="start":start(g)
   elif parts[0]=="picture":picture(g,index)
   elif parts[0]=="speak" and index>=0 and index<cards.size():
    spoken=index
    speak(g,cards[index])
   elif op=="listen":speak(g,cards[maxi(0,spoken)])
  "reader":
   if op=="listen":speak(g,cards[maxi(0,spoken)])
   else:reader.command(g,op)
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
   if op=="passport_go" and g.venues.passport!=null:g.venues.passport.resume_unlocked_gate(g)
   elif op=="home":home(g)
   elif op=="again":preview(g,level,review)
   elif op=="next" and not review:preview(g,book.next_open(level+1))

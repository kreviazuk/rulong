extends "res://scripts/features/lights/outing_panel.gd"

const Memory=preload("res://scripts/features/lights/town_memory.gd")
const Walk=preload("res://scripts/features/lights/walk_book.gd")
const News=preload("res://scripts/features/lights/gazette_book.gd")
const TABS=["Messages","Bay feed","Delivery","Photo album"]
const SUBJECT=["bakery","gallery","harbor","garden"]
const PLACE=[4,13,14,15]
const FIRST=["I'm trying a new recipe. What should I bake?","The gallery wants a view of the bay. Any ideas?","I'm collecting little sounds of the harbor.","I'm planting a window box. Any suggestions?"]
const GOOD=["How about some cinnamon rolls?","What about the old ferry at sunrise?","Could you record the gulls?","Why don't you try mint?"]
const BAD=["How about bake cinnamon rolls?","What about to paint the ferry?","Could you recording the gulls?","Why don't you trying mint?"]
const TIP=["Use a noun or an -ing form after 'how about'.","Try 'what about' + a noun or an -ing form.","Use the base verb after 'could'.","Use the base verb after 'why don't you'."]
const ANSWER=["Perfect. I'll set aside the very first one for you.","I know just the spot. I'll bring my sketchbook!","I'll head out before the boats leave. Thanks!","Fresh mint for tea all summer. I like it."]
const LATER=["Those rolls disappeared before the trays cooled.","I framed our ferry sketch. It catches the morning light.","I caught a gull trying to sing along with the foghorn.","The mint has taken over the whole window box!"]
const GOODS=[["Country loaf","bread",9],["Maple coffee","coffee",12],["Garden bouquet","flowers",19]]
const CAP=10
var tab=0
var who=1
var page=0
var tip=false
var select=0
var view
var camera
var street=""
var remember=false
var sharing=false
var subject=0
var _game:WeakRef

static func read(s):return s.get("extensions",{}).get("lights",{}).get("phone",{})
static func incoming(s):
 var ids=[]
 for id in Walk.IDS:
  if s.get("friends",{}).get(str(id),0)>0:ids.append(id)
 return 1 if ids.is_empty() else ids[(int(s.day)-1)%ids.size()]

static func recall(s,id):
 var line=read(s).get("chat",{}).get(str(id),[])
 if line.is_empty():return ""
 return LATER[int(line[1])] if line[0]<s.day else ANSWER[int(line[1])]

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.has("shared"):
  if not d.shared is Dictionary:return false
  for k in d.shared:
   if not k is String or not k.is_valid_int() or str(int(k))!=k or int(k) not in Walk.IDS:return false
   var entry=d.shared[k]
   if not entry is Array or entry.size()!=2 or not Num.integer(entry[0],1,s.day) or not Num.integer(entry[1],0,Memory.LINES.size()-1):return false
 if d.size()!=(6 if d.has("shared") else 5) or not d.get("chat") is Dictionary or not d.get("order") is Array or not d.get("album") is Array:return false
 if not Num.integer(d.get("post"),0,s.day) or not Num.integer(d.get("topic"),0,3):return false
 for k in d.chat:
  if not k is String or not k.is_valid_int() or str(int(k))!=k or int(k) not in Walk.IDS:return false
  var r=d.chat[k]
  if not r is Array or r.size()!=2 or not Num.integer(r[0],1,s.day) or not Num.integer(r[1],0,3):return false
 var o=d.order
 if o and (o.size()!=3 or not Num.integer(o[0],0,2) or not Num.integer(o[1],1,s.day) or not Num.integer(o[2],30,1469)):return false
 if d.album.size()>CAP:return false
 var day=int(s.day)
 for a in d.album:
  if not a is Array or a.size()!=6 or not Num.integer(a[0],1,day) or not Num.integer(a[1],0,1439):return false
  if not Num.integer(a[2],18,100) or not a[3] is String or a[3].length()>24 or not a[4] is String or a[4].length()>48:return false
  if not Walk.photo_ok(a[5]):return false
  day=int(a[0])
 return true

func start(h):
 if h.data.is_empty():h.data.merge({"chat":{},"post":0,"topic":0,"order":[],"album":[]})
 who=incoming(h.s)
 page=Walk.IDS.find(who)/5

func mount(h,g):
 if is_same(h.data,read(g.s)) and g.venues.social33!=null:_game=weakref(g)
 var c=g.venues.coast
 if c.mode=="home":
  camera=c.home.stage.viewport
  street="Home"
 else:
  camera=c.stage.viewport
  street=c.stage.district.name_at(c.point)

func back(_h):
 hot.clear()
 if sharing:
  sharing=false
  return true
 if remember:
  remember=false
  return true
 if tip:
  tip=false
  return true
 if tab:
  tab=0
  return true
 return false

func load_photo(h):
 view=null
 if h.data.album.is_empty():return
 var img=Image.new()
 if img.load_jpg_from_buffer(Marshalls.base64_to_raw(h.data.album[select][5]))==OK:view=ImageTexture.create_from_image(img)

func take(h):
 if DisplayServer.get_name()=="headless" or not is_instance_valid(camera):return h.toast("Open the album in the 3D world")
 if not ready(h,0):return
 var img=camera.get_texture().get_image()
 if img==null or img.is_empty():return h.toast("Please wait for the view")
 img.resize(420,roundi(420.*img.get_height()/img.get_width()),Image.INTERPOLATE_BILINEAR)
 var jpg=Marshalls.raw_to_base64(img.save_jpg_to_buffer(.8))
 if not Walk.photo_ok(jpg):return h.toast("Try a different angle")
 var row=[int(h.s.day),int(h.s.time),Daily.age(h.s),Daily.name_of(h.s),street,jpg]
 if _game and _game.get_ref():
  if not _game.get_ref().venues.social33.keep_photo(h,row):return h.toast("Could not save. Please try again.")
 else:
  h.data.album.push_front(row)
  if h.data.album.size()>CAP:h.data.album.pop_back()
  h.save()
 remember=false
 select=0
 load_photo(h)
 h.toast("Added to your family album")

func arrived(h):
 var o=h.data.order
 return not o.is_empty() and (h.s.day-o[1])*1440+h.s.time>=o[2]

func topic(h):return (int(h.s.day)+who+2)%4

func act(h,op,v):
 if op in ["tab","who","page"]:sharing=false
 match op:
  "share":
   sharing=not sharing
   subject=0
  "subject":
   subject+=1
  "send":
   if not sharing or v not in Memory.topics(h.s):return
   if h.data.get("shared",{}).get(str(who),[0])[0]==h.s.day or not ready(h,5):return
   h.data.get_or_add("shared",{})[str(who)]=[int(h.s.day),v]
   h.sim.advance(5)
   sharing=false
   h.save()
  "tab":
   tab=v
   tip=false
   remember=false
   if tab==3:load_photo(h)
  "page":
   page=posmod(page+v,4)
   who=Walk.IDS[page*5]
   tip=false
  "who":
   who=v
   tip=false
  "reply":
   if h.data.chat.get(str(who),[0])[0]==h.s.day:return
   if v!=1:
    tip=true
    return
   if not ready(h,5):return
   var t=topic(h)
   h.data.chat[str(who)]=[int(h.s.day),t]
   h.sim.advance(5)
   h.sim.reward(who)
   h.sim.event("A message about the "+SUBJECT[t]+" from "+h.sim.PEOPLE[who]+".")
   tip=false
   h.save()
  "post":
   if h.data.post==h.s.day or not ready(h,5):return
   h.data.post=int(h.s.day)
   h.data.topic=v
   h.sim.advance(5)
   Daily.benefit(h.sim,{"social":6})
   h.sim.event("I shared a note about the "+SUBJECT[v]+".")
   h.save()
  "buy":
   if h.data.order:return
   var price=GOODS[v][2]
   if not ready(h,1,price) or not h.sim.pay(price):return
   h.data.order=[v,int(h.s.day),ceili(h.s.time)+30]
   h.sim.advance(1)
   h.save()
  "claim":
   if not arrived(h) or not ready(h,0):return
   var item=GOODS[int(h.data.order[0])]
   h.s[item[1]]+=1
   h.data.order=[]
   h.sim.event(item[0]+" delivered.")
   h.toast(item[0]+" received")
   h.save()
  "journal":
   if _game and _game.get_ref() and tab==3 and ready(h,0):h.action.call("journal",select)
  "guide":h.action.call("guide",v)
  "news":h.action.call("city_page","gazette")
  "photo":
   if h.data.album.size()==CAP and not remember:remember=true
   else:take(h)
  "flip":
   remember=false
   select=posmod(select+v,h.data.album.size())
   load_photo(h)

func draw(h):
 hot=[]
 h.box(0,0,1000,450,"c3dfd9",22)
 for i in 4:
  button(h,15+246*i,10,232,48,TABS[i],"tab",i,TEAL if tab==i else MILK,20)
 h.box(15,70,970,365,"fffaf0",20)
 match tab:
  0:messages(h)
  1:feed(h)
  2:shop(h)
  3:album(h)

func messages(h):
 h.box(26,80,250,345,"e1efe9",16)
 for i in 5:
  if i+page*5>=Walk.IDS.size():break
  var id=Walk.IDS[i+page*5]
  var y=89+55*i
  button(h,36,y,230,48,h.sim.PEOPLE[id],"who",id,MINT if who==id else MILK)
  h.face(id,64,y+24,46)
  if id==incoming(h.s) and h.data.chat.get(str(id),[0])[0]!=h.s.day:h.dot(243,y+23,6,"dc6752")
 for i in 2:button(h,36+i*122,370,108,45,"Previous" if i==0 else "Next","page",i*2-1)
 var t=topic(h)
 var r=h.data.chat.get(str(who),[])
 var answered=r and r[0]==h.s.day
 h.face(who,337,124,75)
 h.text(h.sim.PEOPLE[who]+"   /   Bond %d"%h.sim.greet(who),542,117,23,INK,300)
 var events=Memory.topics(h.s)
 var shared=Memory.answer(h.s,who)
 if events or shared:
  button(h,710,94,244,47,"Messages" if sharing else "My news","share",null,MINT)
 else:h.text("From your contacts" if who!=incoming(h.s) else "Today's message",830,117,17,TEAL,246)
 if sharing:
  var row=h.data.get("shared",{}).get(str(who),[])
  if row:
   h.text(Memory.LINES[int(row[1])][0],626,173,18,INK,622)
   h.box(300,196,653,55,MINT,15)
   h.text(shared,626,224,18,INK,622)
   if row[0]==h.s.day:
    h.text("Sent today   ·   Catch up in person tomorrow",626,309,18,TEAL,620)
    h.text("Ask: Do you remember my news?",626,364,20,INK,620)
    return
  if events:
   var id=events[posmod(subject,events.size())]
   h.text("Share a moment   ·   %d / %d"%[posmod(subject,events.size())+1,events.size()],626,279,18,TEAL)
   h.text(Memory.LINES[id][0],626,319,21,INK,630)
   if events.size()>1:button(h,320,354,256,54,"Next story","subject")
   button(h,597,354,338,54,"Send   ·   5 min","send",id,GOLD)
  return
 var last=recall(h.s,who)
 if last!="":
  h.box(300,170,653,55,MINT,18)
  h.text(last,626,197,19,INK,623)
 h.text(GOOD[int(r[1])] if answered else FIRST[t],626,252,21,INK,634)
 if answered:
  h.text("Sent today   ·   See what happens tomorrow",626,308,18,TEAL)
  button(h,398,355,452,54,"Walk to the "+SUBJECT[int(r[1])],"guide",PLACE[int(r[1])])
 else:
  h.text(TIP[t] if tip else "Choose a natural reply   ·   5 minutes",627,295,17,"a74736" if tip else TEAL)
  for i in 2:
   var n=(i+who+int(h.s.day))%2
   button(h,304,319+i*54,645,47,GOOD[t] if n else BAD[t],"reply",n,MINT if tip and n else PAPER)

func feed(h):
 h.text("Around the bay",253,116,27,INK)
 var logbook=News.read(h.s).get("log",[])
 var lines=[]
 for row in logbook.slice(0,3):lines.append("Day %d   ·   "%row[0]+row[1])
 if lines.is_empty():lines.append("Today's edition is ready at Bay Gazette.")
 for i in lines.size():
  h.box(40,159+i*58,426,50,MINT,14)
  h.text(lines[i],253,184+i*58,17,INK,406)
 button(h,48,357,412,52,"Open Bay Gazette","news",null,TEAL)
 h.text("Share a favorite spot",727,116,25,INK)
 if h.data.post==h.s.day:
  var id=incoming(h.s)
  h.face(id,726,194,89)
  h.text("You posted about the "+SUBJECT[int(h.data.topic)]+".",727,275,20,INK,440)
  h.text(h.sim.PEOPLE[id]+"   /   "+ANSWER[int(h.data.topic)],727,319,18,TEAL,446)
  button(h,548,357,366,52,"Walk there","guide",PLACE[int(h.data.topic)])
 else:
  for i in 4:button(h,507,154+64*i,442,52,"A note about the "+SUBJECT[i],"post",i,PAPER)

func shop(h):
 var o=h.data.order
 for i in 3:
  var x=42+312*i
  h.box(x,97,286,245,["fde2a7","c3e4df","f8cabb"][i],18)
  h.dot(x+143,187,67,MILK)
  var icon=[preload("res://assets/grocery.svg"),preload("res://assets/cup.png"),preload("res://assets/envelope.svg")][i]
  h.ui.draw_texture_rect(icon,Rect2(x+90,131,106,106),false)
  h.text(GOODS[i][0],x+143,284,23,INK)
  if o.is_empty():button(h,x,359,286,52,"Order  ·  $%d"%GOODS[i][2],"buy",i,TEAL)
 if o:
  var goods=GOODS[int(o[0])][0]
  if arrived(h):button(h,278,359,444,52,"Collect  ·  "+goods,"claim")
  else:h.text("%s will arrive in %d min. Come back later."%[goods,ceili(o[2]-h.s.time)],500,385,21,INK)
 else:h.text("Delivered in 30 minutes",500,81,15,TEAL)

func album(h):
 var photos=h.data.album
 h.box(32,87,618,331,INK,18)
 if photos:
  var row=photos[select]
  if view:
   var size=view.get_size()
   size*=minf(594./size.x,269./size.y)
   h.ui.draw_texture_rect(view,Rect2(Vector2(341,235)-size*.5,size),false)
  else:h.text("This photo could not be opened.",341,232,19,MILK)
  h.text("Day %d    %02d:%02d     %s, age %d    /    %s"%[row[0],int(row[1])/60,int(row[1])%60,row[3],row[2],row[4]],341,394,18,MILK,588)
  if photos.size()>1:
   for i in 2:button(h,672+i*151,236,139,48,"Newer" if i==0 else "Older","flip",i*2-1,MINT)
 else:
  h.text("Your first photo",341,209,28,MILK)
  h.text("Frame the view outside, then save it here.",341,262,19,MINT,563)
 h.text("Family album",817,124,25,INK,280)
 h.text("%d / %d   ·   %s"%[select+1 if photos else 0,photos.size(),street],817,169,18,TEAL,282)
 if _game and _game.get_ref() and not remember:
  button(h,672,294,290,46,"Travel journal","journal",null,MINT)
 else:h.text("Keeps the last ten photos.",817,314,16,INK,278)
 button(h,672,351,290,53,"Replace oldest photo?" if remember else "Save current view","photo",null,CORAL if remember else GOLD)

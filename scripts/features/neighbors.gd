extends RefCounted
const Night=preload("res://scripts/features/coast_night.gd")
const Clock=preload("res://scripts/features/neighborhood_clock.gd")
const Social=preload("res://scripts/features/social_chat.gd")
const PAGE="screen/neighbors"
const CMD=PAGE+"/"
const WHEN=["Morning","Afternoon","Evening"]
const MINUTES=10
# These conversations mention Ruby, sometimes in the following day's reply.
const FAMILY_TOPICS={1:"foam",2:"garden",7:"show",8:"paint",10:"clue",13:"route",15:"time",19:"beat"}
static var deliveries=JSON.parse_string(FileAccess.get_file_as_string("res://data/deliveries.json"))
static var sales=JSON.parse_string(FileAccess.get_file_as_string("res://data/stall_orders.json"))
static var catalog=JSON.parse_string(FileAccess.get_file_as_string("res://data/neighbors.json"))
var indoor=preload("res://scripts/features/story_stage.gd").new()
var stage=indoor
var origin=""
var who=-1
var mode=""
var walking=-1
var topic=""
var path=""
var fresh=false
var hidden=false
var cn=true
var audio=false
var blocked_at=Vector2.ZERO
var blocked_until=0.
var street_near=Callable()

func register(v):
 v.add_screen("neighbors",draw,close,command)
 v.occurred.connect(entered)

static func _day(n):
 return (n is int or n is float) and is_finite(n) and n>0 and n==int(n)
static func valid(data,today=INF):
 if not data is Dictionary:return false
 for id in data:
  var r=data[id]
  if not catalog.has(id) or not r is Dictionary:return false
  if not (today is int or today is float) or not _day(r.get("day")) or r.day>today:return false
  if not _day(r.get("visits")) or r.visits>r.day:return false
  if not catalog[id].events.has(r.get("topic")) or r.get("path") not in ["a","b"]:return false
  if not r.get("saved") is Dictionary:return false
  for key in r.saved:
   if not _day(r.saved[key]) or r.saved[key]>r.day:return false
   if not key is String or key.count(".")!=1 or not catalog[id].events.has(key.get_slice(".",0)) or key.get_slice(".",1) not in ["a","b"]:return false
  if not r.saved.has(r.topic+"."+r.path) or r.saved.size()>r.visits:return false
 return true

func slot(g):return 0 if g.s.time<720 else (1 if g.s.time<1080 else 2)
func offset(g):return 3 if (g.s.day-1)%7>=5 else 0
func agenda(g,id):
 if g.venues.coast!=null and g.sim.is_solo():
  var i=Night.current(g.s.time)
  if i>=0 and Night.Lines.ROWS[i].who==id:
   var scene=Night.Lines.ROWS[i]
   return [g.Life.KEY[scene.place],scene.activity]
  var extra=Clock.at(g,id)
  if not extra.is_empty():return extra
 var entry=catalog.get(str(id))
 return entry.agenda[slot(g)+offset(g)] if entry else ["",""]
func place(g,person_id):return agenda(g,person_id)[0]
func activity(g,person_id):return agenda(g,person_id)[1]
func previous(g,id):return g.s.extensions.get("neighbors",{}).get(str(id),{})
func memory_kind(g,id):
 if not catalog.has(str(id)) or previous(g,id).get("day",0)==g.s.day:return ""
 if yesterday_plan(g,id):return "outing"
 if previous(g,id).get("day",-1)==g.s.day-1:return "chat"
 if yesterday_order(g,id)!="":return "order"
 if not Social.picnic_memory(g.s,id).is_empty():return "picnic"
 return ""
func has_memory(g,id):return memory_kind(g,id)!=""
func yesterday_plan(g,id):
 return g.Life.FriendBook.record(g.s,id).get("day",-1)==g.s.day-1
func yesterday_order(g,person_id):
 var records=g.s.extensions.get("deliveries",{}).get("record",{})
 for id in records:
  if records[id].day==g.s.day-1 and deliveries.has(id) and deliveries[id].who==person_id:return id
 return ""
func connections(g):
 var num=0
 for key in ["stall","deliveries"]:
  var items=g.s.extensions.get(key,{}).get("record",{})
  var lookup=sales if key=="stall" else deliveries
  for k in items:
   if lookup.has(k) and lookup[k].who==who:num+=int(items[k].visits)
 return num
func finished(g):return previous(g,who).get("day",0)>=g.s.day
func name(g):return g.Life.PEOPLE[who]
func home(g):return g.Life.KEY.find(place(g,who))
func event():return catalog[str(who)].events[topic]
func echo(g):
 match memory_kind(g,who):
  "outing":return Social.outing_memory(who,g.Life.FriendBook.record(g.s,who))
  "chat":
   var memory=previous(g,who)
   return catalog[str(who)].events[memory.topic][memory.path].after
  "order":return deliveries[yesterday_order(g,who)].thanks
  "picnic":return Social.picnic_memory(g.s,who)
 return catalog[str(who)].like
func show(g,next):
 mode=next
 blocked_at=g.pressed_at
 blocked_until=g.time+.26
 # A conversation that spans noon still ends where it started.
 var backdrop=stage.stage_place if mode=="result" else place(g,who)
 stage.compose(g,backdrop,who,"",mode=="result")
 g.display(PAGE)
func capture_input(g,e):
 if g.page!=PAGE or g.time>=blocked_until:return false
 if e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT):
  return e.pressed and e.position.distance_to(blocked_at)<44
 return false
func tick(g,dt):
 if walking>=0 and g.auto_id!=walking:walking=-1
 if g.page==PAGE:stage.tick(g,dt)
func profile(g,person_id,near_check=Callable(),portrait=null):
 if not catalog.has(str(person_id)):return
 if g.page!=PAGE:
  origin=g.page
  street_near=near_check
  stage=portrait if portrait else indoor
 who=int(person_id)
 cn=g.s.cn
 audio=false
 walking=-1
 show(g,"profile")
func close(g):
 if mode!="profile":
  audio=false
  show(g,"profile")
 else:
  stage.release()
  stage=indoor
  mode=""
  street_near=Callable()
  g.display(origin)
func entered(g,_where,kind,_data):
 if walking<0 or kind!="entered":return
 var destination=walking
 walking=-1
 if destination!=g.room:return
 origin="site"
 if home(g)==destination and not finished(g) and int(g.s.time)+MINUTES<=1439:ask(g)
 else:profile(g,who)
func present(g):
 if g.room>=0:return g.room==home(g)
 return street_near.is_valid() and street_near.call(g,who)
func visit(g):
 if finished(g) or int(g.s.time)+MINUTES>1439:return
 if present(g):
  ask(g)
 elif street_near.is_null():
  stage.release()
  walking=home(g)
  g.navigate(walking)
func ask(g):
 var keys=catalog[str(who)].events.keys()
 if not g.sim.has_child():keys.erase(FAMILY_TOPICS.get(who,""))
 if keys.is_empty():return
 var previous_key=previous(g,who).get("topic","")
 topic=keys[posmod(keys.find(previous_key)+1,keys.size())]
 path=""
 hidden=g.s.recall
 show(g,"ask")
 g.speak(event().ask[0])
func answer(g,choice):
 if mode!="ask" or hidden or choice not in ["a","b"]:return
 if not present(g) or finished(g) or int(g.s.time)+MINUTES>1439:
  profile(g,who)
  return
 var venue=home(g)
 path=choice
 var row=previous(g,who)
 var saved=row.get("saved",{}).duplicate()
 var key=topic+"."+path
 fresh=not saved.has(key)
 if fresh:saved[key]=g.s.day
 var id=str(who)
 if memory_kind(g,who)=="picnic":Social.Picnic.recall(g.sim,who)
 g.sim.extension_state("neighbors")[id]={"day":g.s.day,"topic":topic,"path":path,"visits":int(row.get("visits",0))+1,"saved":saved}
 if fresh:
  g.s.xp+=5
  g.sim.reward(who,3)
 g.sim.advance(MINUTES)
 var where=" at "+g.Life.EN[venue] if g.room>=0 else " on a walk"
 g.sim.event("I chatted with "+name(g)+where+".")
 g.venues.emit_event(g,"neighbor_chat",{"who":who,"topic":topic,"path":path,"first":fresh},venue)
 g.sim.save()
 if audio:cn=false
 audio=false
 show(g,"result")
 g.speak(event()[path].reply[0])
func replay(g):
 var r=previous(g,who)
 if r.is_empty():return
 topic=r.topic
 path=r.path
 show(g,"replay")
func prompt(g):
 if mode=="profile":return echo(g)
 if mode in ["result","replay"]:return event()[path].reply
 return event().ask
func command(g,op):
 if op=="listen":g.speak(prompt(g)[0])
 elif op=="cn":
  cn=audio or not cn
  audio=false
 elif mode=="profile":
  if op=="date" and g.venues.first_date!=null:
   g.venues.first_date.open(g,who)
  elif op=="story" and g.venues.friend_stories!=null:
   g.venues.friend_stories.open(g,who)
  elif op=="plans" and g.venues.friend_plans!=null and g.sim.is_solo():
   stage.release()
   g.venues.friend_plans.open(g,who)
  elif op=="casual" and who in range(1,16) and g.sim.is_solo():
   g.venues.learning.socialize(g,who-1)
  elif op=="go":visit(g)
  elif op=="replay":replay(g)
  elif op=="like":g.speak(catalog[str(who)].like[0])
  elif op=="close":close(g)
 elif mode=="ask":
  if op=="audio":
   audio=not audio
   if audio:g.speak(event().ask[0])
  elif op=="show" and hidden:
   hidden=false
   show(g,"ask")
  elif op in ["choose:0","choose:1"]:answer(g,"a" if op=="choose:0" else "b")
  elif op in ["hear:0","hear:1"] and not hidden:g.speak(event()["a" if op=="hear:0" else "b"].say[0])
 elif mode in ["result","replay"]:
  if op=="mine":g.speak(event()[path].say[0])
  elif op=="question":g.speak(event().ask[0])
  elif op=="finish":close(g)


func sentence(g,text,x,y,w,size,color):
 if g.FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=w:
  g.txt(text,x,y,size,color,0,w)
  return
 var cut=0
 for i in text.length():
  if text[i]==" " and abs(i-text.length()/2)<abs(cut-text.length()/2):cut=i
 if cut==0:g.txt(text,x,y,size,color,0,w)
 else:
  g.txt(text.left(cut),x,y-12,size,color,0,w)
  g.txt(text.substr(cut+1),x,y+12,size,color,0,w)
func speech(g,lines,y,h,op,mine=false):
 g.card(g.rect(383,y,524,h),g.PAPER if mine else g.NAVY,15,2)
 if audio:
  g.txt("Listen to "+name(g)+" first.",401,y+h/2.,19,g.MINT)
 else:
  sentence(g,lines[0],400,y+h/2.-(15 if cn else 0),423,19,g.INK if mine else g.WHITE)
  if cn:g.txt(lines[1],400,y+h-19,16,g.SLATE if mine else g.MINT,0,419)
 g.button(841,y+(h-49)*.5,50,49,"",CMD+op,g.MINT if mine else g.GOLD,"sound")

func draw(g):
 var bio=catalog[str(who)]
 var plans=mode=="profile" and g.venues.friend_plans!=null and g.sim.is_solo()
 g.panel(926,466,"","chat")
 g.txt(name(g)+"    ·    "+bio.trait,69,34,24,g.INK,0,293 if plans else 480)
 if plans:
  g.button(373,12,137,46,g.venues.friend_plans.label(g,who),CMD+"plans",g.GOLD,"planner",16)
 var hearts=g.sim.greet(who)
 if mode=="ask":g.button(580,12,139,46,"Show text" if audio else "Audio only",CMD+"audio",g.PAPER,"",16)
 else:
  g.txt("Bond  %d"%hearts,619,33,17,g.TEAL,2,133)
  g.bar(633,30,84,hearts/100.,g.CORAL)
 g.button(735,12,108,46,"Hints "+("On" if cn and not audio else "Off"),CMD+"cn",g.MINT,"",16)
 g.card(g.rect(18,70,350,377),g.PAPER,16,2)
 stage.draw(g,25,77,336,323)
 var seen=connections(g)
 var times=previous(g,who).get("visits",0)
 var note="Chats %d"%times
 if seen>0:note+="    ·    Shop visits %d"%seen
 elif g.s.extensions.get("social",{}).get("visits",{}).has(name(g)):note+="    ·    Met up"
 elif times==0:note="Meet "+name(g)+" · Story"
 if plans and g.Life.FriendStory.phase(g.s,who)!="locked":
  var unread=g.Life.FriendStory.unread(g.s,who)
  if g.Life.FriendStory.phase(g.s,who)=="kept":
   g.button(25,400,170,46,"Friends' Stories",CMD+"story",g.MINT,"envelope",16)
   g.button(205,400,156,46,g.venues.first_date.label(g,who),CMD+"date",g.GOLD,"",17)
  else:g.button(25,400,336,46,("New mail" if unread else "Friends' Stories")+"   ·   "+g.Life.FriendStory.Lines.get_story(who).title,CMD+"story",g.GOLD if unread else g.MINT,"envelope",17)
 else:g.txt(note,193,424,17,g.INK,1,320)
 if mode=="profile":draw_profile(g,bio)
 elif mode=="ask":draw_choices(g)
 else:draw_result(g)

func draw_profile(g,bio):
 var memory=previous(g,who)
 var done=finished(g)
 var at=slot(g)
 var current=home(g)
 var status="My favorites"
 match memory_kind(g,who):
  "outing","chat":status="Remember yesterday?"
  "order":status="Yesterday's delivery  ·  Replay message"
  "picnic":status="Birthday picnic  ·  Thanks for the gift!"
 g.txt(status,385,83,17,g.TEAL,0,291)
 g.txt("Day %d  %s    %s"%[g.s.day,g.Life.DAYS[(g.s.day-1)%7],g.sim.time_label()],905,83,16,g.SLATE,2,227)
 speech(g,prompt(g),104,97,"listen")
 var plan=bio.agenda
 for i in 3:
  var x=383+178*i
  var now=i==at
  var appointment=plan[offset(g)+i]
  g.card(g.rect(x,213,168,108),g.MINT if now else g.PAPER,14,2,g.TEAL if now else null,2)
  g.txt(WHEN[i]+("  ·  Now" if now else ""),x+84,234,15,g.TEAL if now else g.SLATE,1)
  g.txt(g.Life.ZH[g.Life.KEY.find(appointment[0])],x+84,265,18,g.INK,1,144)
  g.txt(appointment[1],x+84,295,16,g.TEAL if now else g.SLATE,1,140)
 var late=int(g.s.time)+MINUTES>1439
 var message="Chat for 10 min. Come back tomorrow for more."
 if done:message="You talked today. Come back tomorrow for more."
 elif late:message="It's late. Catch up tomorrow."
 elif not present(g):message="Meet "+name(g)+" at "+g.Life.ZH[current]+"    ·    Chat 10 min"
 g.txt(message,645,355,17,g.TEAL,1,509)
 var split=not memory.is_empty()
 var x=383
 if who in range(1,16) and g.sim.is_solo():
  g.button(x,387,151,60,"Small Talk",CMD+"casual",g.MINT,"chat",17)
  x+=161
 if split:
  g.button(x,387,144,60,"Replay chat",CMD+"replay",g.PAPER,"book",16)
  x+=154
 if done or late:
  g.button(x,387,907-x,60,"See you tomorrow",CMD+"close",g.MINT,"sun")
 else:
  var here=present(g)
  var go="Chat with "+name(g) if here else "Go to "+g.Life.ZH[current]
  g.button(x,387,907-x,60,go,CMD+"go",g.GOLD,"chat" if here else "compass")

func draw_choices(g):
 var r=event()
 speech(g,r.ask,70,104,"listen")
 if hidden:
  g.txt("What would you say?",645,252,24,g.INK,1)
  g.txt("Say it yourself first, then see two suggestions.",645,305,18,g.TEAL,1)
  g.button(383,387,524,60,"Show both replies",CMD+"show",g.GOLD,"chat")
  return
 g.txt("Listen and pick a reply. They'll remember your idea.",387,200,17,g.TEAL,0,516)
 for i in 2:
  var key="a" if i==0 else "b"
  var lines=r[key].say
  var y=222+i*117
  var known=previous(g,who).get("saved",{}).has(topic+"."+key)
  g.button(383,y,450,107,"",CMD+"choose:"+str(i),g.PAPER)
  sentence(g,lines[0],401,y+(37 if cn and not audio else 53),410,19,g.INK)
  if cn and not audio:g.txt(lines[1],401,y+80,16,g.SLATE,0,403)
  g.button(843,y+7,64,57,"",CMD+"hear:"+str(i),g.MINT,"sound")
  g.txt("Said before" if known else "New reply",875,y+86,15,g.SLATE if known else g.TEAL,1,64)

func draw_result(g):
 var r=event()
 speech(g,r.ask,70,95,"question")
 speech(g,r[path].say,174,95,"mine",true)
 speech(g,r[path].reply,278,95,"listen")
 var text="Replays take no time."
 if mode=="result":text="New reply    Bond +3    XP +5" if fresh else "You've discussed this. More stories tomorrow."
 g.txt(text,389,416,17,g.TEAL,0,306)
 g.button(702,389,205,58,"Back to profile",CMD+"finish",g.GOLD,"book",17)

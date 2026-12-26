extends RefCounted

const Book=preload("res://scripts/features/stars_book.gd")
const Patterns=preload("res://scripts/features/stars_patterns.gd")
const Scenery=preload("res://scripts/features/stars_scenery.gd")
const UI=preload("res://scripts/features/stars_ui.gd")
const PAGE="screen/stars"
const STAR=PAGE+"/star:"
var sky=Scenery.new()
var stage=preload("res://scripts/features/stars_stage.gd").new()
var mode=""
var trip={}
var cards=[]
var total=0
var panorama=17
var people={}
var record={}
var id=-1
var points=[]
var tones=[]
var progress=0
var translated=false
var hint=false
var message=""
var missed=-1
var finger=-1
var start=Vector2.ZERO
var cursor=Vector2.ZERO
var dragging=false
var last=-1
var from_friends=false

func register(v):
 v.stars=self
 v.add_screen(Book.KEY,draw,back,command)

func open(g):
 var camp=g.venues.camp
 if g.page!=camp.PAGE or camp.mode!="stars":return
 stage.mount(g)
 translated=false
 atlas(g)

func show(g,next):
 mode=next
 finger=-1
 dragging=false
 message=""
 hint=false
 missed=-1
 g.display(PAGE)

func atlas(g):
 trip=Book.Camp.today(g.s)
 cards.clear()
 for i in Patterns.NAMES.size():cards.append(Book.first(g.s,i))
 total=Book.count(g.s)
 people.clear()
 for item in Book.friends(g.s):people[item.who]=item
 show(g,"atlas")

func back(g):
 if g.page!=PAGE:return
 if mode=="atlas":
  stage.release()
  mode=""
  g.venues.camp.show(g,"album")
 elif mode=="story" and from_friends:show(g,"friends")
 else:atlas(g)

func here(g):
 return not trip.is_empty() and g.venues.camp.here(g.venues.coast,trip.site)

func travel(g):
 if trip.is_empty() or here(g):return
 stage.release()
 mode=""
 var c=g.venues.coast
 g.venues.camp.leave(g)
 c.guide.start(g,c,trip.site)

func begin(g,index):
 if not here(g) or Book.site(index)!=trip.site or not Book.night(g.s):return
 message=Book.blocked(g.sim,index)
 if message!="":return
 id=index
 points=Patterns.PATHS[id]
 tones=Patterns.palette(id)
 progress=0
 translated=false
 show(g,"trace")

func story(g,row):
 if row.is_empty():return
 from_friends=mode=="friends"
 record=row
 id=row.id
 points=Patterns.PATHS[id]
 progress=points.size()
 translated=false
 show(g,"story")

func line():
 if mode=="story":return Patterns.TALES[record.who]
 return Patterns.clue(id,progress,tones)

func touch_star(g,index):
 if not here(g) or trip!=Book.Camp.today(g.s):return
 if index<progress or index>=tones.size():return
 if index!=progress:
  missed=index
  message="Try again. Start at the gold star." if progress==0 else "Check direction and color. Your lines are safe."
  return
 missed=-1
 message=""
 hint=false
 if progress+1<points.size():
  progress+=1
  return
 message=Book.finish(g.sim,id)
 if message=="":story(g,{"id":id,"who":trip.who,"day":Book.date(g.s,trip.who,id)})

func command(g,op):
 if g.page!=PAGE or not g.sim.is_solo() or mode=="":return
 if op=="back":
  back(g)
  return
 if op=="atlas" and mode in ["story","friends"]:
  atlas(g)
  return
 if mode=="shower":
  if op=="switch":panorama=Book.Camp.LIGHT if panorama==Book.Camp.PARK else Book.Camp.PARK
  elif op=="wish":g.say_english("Make a wish!")
  return
 var key=op.get_slice(":",0)
 var arg=op.get_slice(":",1)
 var index=int(arg) if op.count(":")==1 and arg.is_valid_int() and arg.length()<=2 else -1
 if mode=="atlas":
  match op:
   "friends":show(g,"friends")
   "go":travel(g)
   "shower":
    if total==Patterns.NAMES.size():
     panorama=trip.get("site",Book.Camp.PARK)
     show(g,"shower")
   "wait":
    if here(g) and Book.wait_minutes(g.s)>0:
     message=Book.wait_for_night(g.sim)
     if message=="":atlas(g)
   _:
    if key=="start":begin(g,index)
    elif key=="card" and index>=0 and index<cards.size():story(g,cards[index])
  return
 if mode=="friends":
  if key=="friend" and people.has(index):story(g,people[index])
  return
 if op=="translate":translated=not translated
 elif op=="listen":g.say_english(line()[0])
 elif op=="shape" and mode=="story":g.say_english(Patterns.sentence(id))
 elif mode=="trace":
  if key=="star":touch_star(g,index)
  elif op=="hint":hint=not hint
  elif op=="undo":
   progress=maxi(0,progress-1)
   hint=false
   missed=-1
   message=""

# A drag can begin on the next star or continue from a connected one. Only
# accept a new point when the finger actually enters its visible target.
func _index(g,pos):
 var hit=g.get_hit(pos)
 return int(hit.trim_prefix(STAR)) if hit.begins_with(STAR) else -1

func _press(g,pointer,pos,down,canceled):
 if down:
  if finger>=0:return true
  if g.tap_id>=0:return false
  last=_index(g,pos)
  if last<0:return false
  finger=pointer
  start=pos
  cursor=pos
  dragging=false
 elif pointer==finger:
  if not canceled:
   if dragging:_move(g,pointer,pos)
   elif _index(g,pos)==last:touch_star(g,last)
  finger=-1
  dragging=false
 else:return false
 return true

func _move(g,pointer,pos):
 if pointer!=finger:return false
 cursor=pos
 if not dragging:
  if start.distance_to(pos)<14.:return true
  dragging=true
  touch_star(g,last)
  if mode!="trace":return true
 var index=_index(g,pos)
 if index>=0 and index!=last:touch_star(g,index)
 last=index
 return true

func capture_input(g,e):
 if g.page!=PAGE or mode!="trace":return false
 if e is InputEventScreenTouch:return _press(g,e.index,e.position,e.pressed,e.canceled)
 if e is InputEventScreenDrag:return _move(g,e.index,e.position)
 if e is InputEventMouseButton and e.device!=-1 and e.button_index==MOUSE_BUTTON_LEFT:
  return _press(g,99,e.position,e.pressed,e.canceled)
 if e is InputEventMouseMotion and e.device!=-1:return _move(g,99,e.position)
 return false

func draw(g):
 g.origin=((g.view-Vector2(1000,500))*.5).round()
 var day=record.day if mode=="story" else g.s.day
 var site=Book.site(id) if mode=="story" else trip.get("site",Book.Camp.PARK)
 if mode=="shower":site=panorama
 sky.draw(g,site,Book.Camp.Climate.season(day),g.time)
 if stage.host:stage.show(g,self)
 if mode=="shower":UI.shower(g,self)
 elif mode=="atlas":UI.atlas(g,self)
 elif mode=="friends":UI.friends(g,self)
 else:UI.scene(g,self)

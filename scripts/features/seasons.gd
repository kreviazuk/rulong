extends RefCounted

const Book=preload("res://scripts/features/season_book.gd")
const Climate=preload("res://scripts/features/climate.gd")
const PAGE="screen/season"
const C=PAGE+"/"
var visit=preload("res://scripts/features/season_visit.gd").new()
var art=preload("res://scripts/features/season_ui.gd").new()
var mode=""
var origin="phone"
var selected=1
var id=""
var walking=""
var walk_day=0
var hidden=false
var replay=false
var cn=true
var result={}
var branch=0
var shelf=0
var prior_view=[]
var bouquet

func register(v):
 v.seasons=self
 v.add_screen("season",paint,back,command)
 v.occurred.connect(observe)
 for place in v.keys:
  v.add_action(place,"season","Seasons with Ruby",open_here,eligible.bind(place))
func eligible(g,place):
 return g.sim.has_child() and Book.entries[Book.today(g.s,g.s.day)].place==place
func open_here(g):
 if g.room>=0:open(g)
func open(g,day=0):
 origin=g.page
 cn=g.s.cn
 result={}
 select_day(g,clampi(day,g.s.day,g.s.day+6))
func select_day(g,day):
 selected=day
 id=Book.today(g.s,day)
 show(g,"plan")
func show(g,next):
 mode=next
 g.display(PAGE)
func paint(g):art.paint(g,self)
func entry():return Book.entries[id]
func target(g):return g.Life.KEY.find(entry().place)
func stop_preview(g):
 if not g.sky.preview:return
 g.sky.preview=false
 hidden=false
 g.orbit=prior_view[0]
 g.desired_zoom=prior_view[1]
 g.desired_pitch=prior_view[2]
 prior_view=[]
 g.camera_move(1.,true)
 g.lighting()
func back(g):
 match mode:
  "preview":
   if hidden:
    hidden=false
    show(g,"preview")
    return
   stop_preview(g)
   show(g,"plan")
  "album":select_day(g,g.s.day)
  "memory":show(g,"album")
  "find","choose","done":
   visit.dispose(g)
   mode=""
   g.display("site")
  _:
   mode=""
   g.display(origin)
func preview(g):
 if g.room>=0:
  g.notice("Go outside to preview the street.")
  return
 prior_view=[g.orbit,g.desired_zoom,g.desired_pitch]
 g.sky.preview=true
 g.sky.which=Climate.season(selected)
 g.sky.wet=Climate.forecast(selected) in ["Light rain","Light snow"]
 g.sky.period=3 if Climate.weekend(selected) else 0
 g.sky.holiday=Climate.weekend(selected)
 hidden=false
 g.lighting()
 show(g,"preview")
func go(g):
 if not g.sim.has_child():return
 if mode=="plan" and selected!=g.s.day:return
 replay=mode=="memory" or Book.finished(g.s)
 if not Book.can_play(g.s,id,replay):
  g.notice("Too late tonight. Try tomorrow.")
  return
 if g.room==target(g):
  start(g)
  return
 walking=id
 walk_day=g.s.day
 mode=""
 g.navigate(target(g))
func start(g):
 if not g.sim.has_child():return
 if g.room!=target(g):return
 if not Book.can_play(g.s,id,replay):
  g.notice("It's late. Try tomorrow.")
  return
 walking=""
 hidden=g.s.recall
 var resume=Book.choosing(g.s,id,replay)
 visit.open(g,entry().items,resume)
 show(g,"choose" if resume else "find")
 g.speak(line()[0])
# Forecast practice lives on the same postcards but never starts a family event.
const FORECAST={
 "Clear":["sunny","It looks sunny. I'll take a walk by the bay.","Looks · sunny · bay"],
 "Breezy":["breezy","It's a bit breezy. I'll bring a jacket.","Bit · breezy · jacket"],
 "Light rain":["light rain","There's rain in the forecast. I'll take an umbrella.","There's · rain · umbrella"],
 "Light snow":["light snow","It might snow. I'll wear my warm boots.","Might · snow · boots"],
 "Cloudy":["cloudy","It looks cloudy. I might stop by the library.","Looks · cloudy · library"]}
func forecast():return FORECAST[Climate.forecast(selected)]
func line():
 match mode:
  "find","plan":return entry().ask
  "choose":return entry().question
  "done","memory":return entry().choices[branch].reply
 return []
func observe(g,place,event,_details):
 if event=="left":
  bouquet=null
  return
 if event!="entered":return
 if place=="cafe":flowers(g)
 if walking=="":return
 var expected=walking
 walking=""
 if expected==id and walk_day==g.s.day and target(g)==g.room:start(g)
# The café remembers where the family put their first bouquet.
func flowers(g):
 if is_instance_valid(bouquet):
  bouquet.visible=false
  bouquet.queue_free()
  bouquet=null
 var photo=Book.album(g.s).get("window_blooms",{})
 if photo.is_empty() or g.room!=0:return
 var spot=Vector3(-3.96,1.154,-3.62) if photo.last==0 else Vector3(-4.02,.849,2.53)
 bouquet=g.model("prop_flowers",g.scene_room,spot,1.02)
func tick(g,dt):
 if walking!="" and (g.auto_id!=target(g) or g.page!=""):walking=""
 if g.page!=PAGE:return
 if mode in ["find","choose","done"]:visit.tick(g,dt)
func choose_item(g,n):
 if n<0 or n>=visit.order.size():return
 if visit.order[n]!=entry().items[0]:
  visit.wrong=n
  visit.until=g.time+1.3
  g.speak(visit.NAMES[visit.order[n]][0])
  return
 visit.take(g,n)
 Book.remember_item(g.sim,id,replay)
 show(g,"choose")
 g.speak(line()[0])
func answer(g,n):
 if hidden or n not in [0,1] or visit.handoff<.92:return
 result=Book.finish(g.sim,id,n,replay)
 if result.is_empty():return
 branch=n
 if id=="window_blooms":flowers(g)
 show(g,"done")
 g.venues.emit_event(g,"season_completed",result.duplicate())
 g.speak(line()[0])
func command(g,op):
 var args=op.split(":")
 var key=args[0]
 var n=int(args[1]) if args.size()==2 and args[1].is_valid_int() else -1
 if key=="listen":
  if mode=="plan" and not g.sim.has_child():g.speak(forecast()[1])
  elif mode=="memory":g.speak(entry().question[0])
  elif not line().is_empty():g.speak(line()[0])
  return
 if key=="cn":cn=not cn;return
 if mode=="preview":
  if key=="hide" or key=="restore":
   hidden=not hidden
   show(g,mode)
  elif key=="season" and n in range(4):g.sky.which=n
  elif key=="hour":g.sky.period=(g.sky.period+1)%4
  elif key=="weather":g.sky.wet=not g.sky.wet
  elif key=="fest":g.sky.holiday=not g.sky.holiday
  g.lighting()
  return
 if mode=="plan":
  if key=="day" and n in range(7):select_day(g,g.s.day+n)
  elif key=="preview":preview(g)
  elif key=="album" and g.sim.has_child():
   shelf=Climate.season(selected)
   show(g,"album")
  elif key=="go":go(g)
 elif mode=="album":
  if key=="season" and n in range(4):shelf=n
  elif key=="read" and args.size()==2 and args[1] in Book.events(shelf) and Book.album(g.s).has(args[1]):
   id=args[1]
   branch=int(Book.album(g.s)[id].last)
   show(g,"memory")
 elif mode=="find" and key=="pick":choose_item(g,n)
 elif mode=="choose":
  if key=="reveal":hidden=false
  elif key=="answer":answer(g,n)
 elif mode in ["memory","done"]:
  if key=="voice":g.speak(entry().choices[branch].en)
  elif key=="reply":g.speak(entry().choices[branch].reply[0])
  elif key=="journal":g.speak(entry().choices[branch].diary)
  elif key=="go" and mode=="memory":go(g)
  elif key=="again" and mode=="done":
   replay=true
   visit.dispose(g)
   start(g)
  elif key=="turn" and mode=="memory" and Book.album(g.s)[id].paths==3:branch=1-branch

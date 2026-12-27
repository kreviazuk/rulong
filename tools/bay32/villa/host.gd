extends "res://scripts/features/lights/lights.gd"

# In-memory equivalent of the two toolbar links. The actual game still owns
# the street, room, gesture dispatcher, Back action and language preference.
const Villa=preload("res://scripts/features/bay32/villa/main.gd")
const Labels=preload("res://scripts/features/bay32/villa/zh.json")
var paused=false

func inject(g):
 var registry=g.venues
 var old=registry.lights
 for list in [registry.modules,registry.tickers,registry.inputs]:
  list[list.find(old)]=self
 registry.screens.erase("lights")
 register(registry)

func can_visit():
 if finger>=0:return false
 if desk.key=="build":
  return not desk.game.painting and not desk.game.workshop and desk.game.prompt==""
 return desk.key=="hearth" and desk.game.mode in ["home","welcome"]

func enter(g):
 if not opened or g.page!=PAGE or not can_visit():return
 suspend()
 trail.append(desk)
 # Desk.open creates a persistence key. This activity has no such key.
 desk=Desk.new()
 desk.sim=g.sim
 desk.s=g.s
 desk.key="villa"
 var from=trail.back()
 if from.key=="build" and from.data.is_empty():desk.data.preview=from.game.plan.duplicate(true)
 desk.game=Villa.new()
 desk.game.start(desk)
 desk.game.mount(desk,g)
 paused=false
 g.display(PAGE)

func command(g,op):
 if op=="villa":return enter(g)
 if desk.key=="villa":
  if op=="back":back(g)
  elif op=="villa_language":g.toggle_language()
  return
 super.command(g,op)

func back(g):
 if desk.key!="villa":return super.back(g)
 close_page()
 paused=false
 desk=trail.pop_back()
 desk.data=g.s.extensions.lights[desk.key]
 if desk.key=="hearth":desk.game.resume(desk)
 elif not desk.data.is_empty():
  desk.game.start(desk)
  desk.game.edits.clear()
 g.display(PAGE)

func suspend(what=0):
 super.suspend(what)
 if desk.key=="villa":
  paused=true
  desk.game.pause(true)

func resume_villa():
 if desk.key=="villa":
  paused=false
  desk.game.pause(false)

func tick(g,dt):
 if desk.key=="villa" and g.page==PAGE:
  if paused:
   if not g.get_window().has_focus():return
   resume_villa()
  if desk.game.leaving:return back(g)
 super.tick(g,dt)

func origin(g):
 if desk.key=="villa":return Vector2(round((g.view.x-1000)*.5),0)
 return super.origin(g)

func touch(g,pointer,kind,pos):
 # Claim the full courtyard below the toolbar. The original dispatcher
 # still handles the active finger, dragging outside and cancellation.
 if desk.key=="villa" and finger<0:
  var p=pos-origin(g)-Vector2(0,50)
  if g.tap_id>=0 or kind!="down" or not desk.game.field.has_point(p):return false
  finger=pointer
 return super.touch(g,pointer,kind,pos)

func capture_input(g,e):
 if desk.key=="villa":
  if paused:return true
  if e is InputEventKey and e.keycode in [KEY_A,KEY_W,KEY_D,KEY_S,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:return true
 return super.capture_input(g,e)

func yard_name(g):
 return Labels.data.get("Courtyard","Garden") if g.language.chinese else "Courtyard"

func draw(g):
 if desk.key!="villa":
  super.draw(g)
  if can_visit():
   var title=g.language.display("Build a Home" if desk.key=="build" else "Home Life")
   g.button(132,2,202,44,title+"   ›   "+yard_name(g),C+"villa",Color("ffcf73"),"",16,true)
  return
 var o=origin(g)
 g.origin=o
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("153849"))
 desk.ui=g.ui
 g.ui.draw_set_transform(o+Vector2(0,50))
 desk.game.draw(desk)
 g.ui.draw_set_transform(o)
 desk.box(-o.x,0,g.view.x,50,"153849")
 desk.btn(12,2,112,44,"Back","fff3d5","234553",17)
 g.hit(g.rect(12,2,112,44),C+"back")
 desk.text(yard_name(g),222,24,21,"ffdf99",180)
 var status=g.sim.day_label()+"    "+g.sim.time_label()+"      $%d"%g.s.cash
 desk.text(desk.message if desk.time<desk.until else status,587,24,18,"fff5d8",508)
 desk.btn(860,2,128,44,g.language.next_label(),"c9eee0","173f48",16)
 g.hit(g.rect(860,2,128,44),C+"villa_language")
 g.ui.draw_set_transform(Vector2.ZERO)
 desk.ui=null

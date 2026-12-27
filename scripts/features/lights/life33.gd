extends RefCounted

# These two full-screen activities borrow an existing Desk. They never claim
# a new site, overwrite the previous Desk's data, or start a second clock.
const Desk=preload("res://scripts/features/lights/desk.gd")
const Interior=preload("res://scripts/features/bay33/interior/main.gd")
const Trails=preload("res://scripts/features/bay33/trails/main.gd")
const FULL=["interior","trails"]

class InteriorDesk extends Desk:
 func save_interior()->bool:
  if sim.choosing or sim.source=="blocked" or not is_same(s,sim.s):return false
  if not sim.valid(s) or not sim.valid(JSON.parse_string(JSON.stringify(s))):return false
  if not sim.local:return true
  sim.dirty=true
  sim.save()
  return sim.saved

static func open(l,g,key,room_desk=InteriorDesk):
 if not l.opened or l.finger>=0:return
 var old=l.desk
 if key=="trails":
  if old.key!="ranch" or old.game.mode!="paddock":return
 elif key!="interior" or not l._can_enter_yard():return
 l.suspend()
 l.trail.append(old)
 var h=room_desk.new() if key=="interior" else Desk.new()
 l.desk=h
 h.sim=g.sim
 h.s=g.s
 h.key=key
 if key=="interior":
  if old.key=="build" and old.data.is_empty():h.data.preview=old.game.plan.duplicate(true)
  h.game=Interior.new()
 else:
  var view=old.game.stage.view
  if is_instance_valid(view):view.render_target_update_mode=SubViewport.UPDATE_DISABLED
  h.game=Trails.new()
 h.game.start(h)
 h.game.mount(h,g)
 g.display(l.PAGE)

static func back(l,g)->bool:
 var h=l.desk
 if h.key not in FULL:return false
 l._cancel_touch()
 if not h.game.leaving and h.game.back(h):return true
 var yard=h.key=="interior" and h.game.destination=="yard"
 l.close_page()
 l.desk=l.trail.pop_back()
 h=l.desk
 if h.key in ["hearth","build"]:
  h.data=g.s.extensions.lights[h.key]
  if h.key=="hearth":h.game.resume(h)
  elif not h.data.is_empty():
   h.game.start(h)
   h.game.edits.clear()
 g.display(l.PAGE)
 if yard:l._enter_yard(g)
 return true

static func tick(l,g,dt)->bool:
 var h=l.desk
 if h.key not in FULL:return false
 if h.key=="interior" and h.game.paused:
  if not g.get_window().has_focus():return true
  h.game.resume()
 if not h.game.leaving:h.step(dt)
 if h.game.leaving:back(l,g)
 return true

static func draw(l,g)->bool:
 var h=l.desk
 if h.key not in FULL:return false
 g.origin=Vector2.ZERO if h.key=="interior" else l.origin(g)
 h.ui=g.ui
 g.ui.draw_set_transform(g.origin)
 h.game.draw(h)
 g.ui.draw_set_transform(Vector2.ZERO)
 h.ui=null
 return true

static func home_buttons(l,g):
 l.desk.btn(132,2,96,44,l._yard_title(g),"ffcf73","173f48",16)
 l.desk.btn(234,2,100,44,Interior.Hud.title(g.language.chinese),"fff0ca","173f48",16)
 g.hit(g.rect(132,2,96,44),l.C+"villa")
 g.hit(g.rect(234,2,100,44),l.C+"interior")

static func ranch_button(l,g,label):
 l.desk.btn(338,3,166,42,Trails.entrance(g.language.chinese),"ffcf73","173f48",17)
 g.hit(g.rect(338,3,166,42),l.C+"trails")
 l.desk.text(label,753,24,18,"ffdb8d",463)

static func touch(l,g,pointer,kind,pos)->bool:
 if l.finger<0:
  if kind!="down" or g.tap_id>=0:return true
  l.finger=pointer
 elif pointer!=l.finger:return true
 if kind in ["up","cancel"]:l.finger=-1
 l.desk.event(kind,pos)
 return true

static func capture(l,g,e)->bool:
 var h=l.desk
 if h.key=="hearth" and h.game.has_method("capture_input"):return h.game.capture_input(g,e)
 if h.key=="trails":
  h.game.capture_input(g,g.venues.coast,e)
  return true
 if h.key!="interior":return false
 if h.game.paused:return true
 if e is InputEventKey:
  if h.game.key(h,e):return true
  if e.keycode in [KEY_ESCAPE,KEY_B] and e.pressed and not e.echo:l.back(g)
  return true
 return e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT

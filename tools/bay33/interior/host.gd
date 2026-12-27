extends "res://scripts/features/lights/lights.gd"

# The release registry does not know the new activity or its finish data.
# This adapter exists only in the isolated desktop demo.
const Interior=preload("res://scripts/features/bay33/interior/main.gd")
const Labels=preload("res://scripts/features/bay33/interior/feedback/panel.gd")

class PreviewDesk extends Desk:
 const Draft=preload("res://scripts/features/bay33/interior/rules/draft.gd")
 const FINISH="bay33_interior"
 var fail_save=false
 var writes=0
 var saved_json=""

 static func valid(life,record):
  if not record is Dictionary:return false
  var legacy=record.duplicate(true)
  var lights=legacy.extensions.get("lights",{})
  if not Draft.valid(lights.get(FINISH,{}),record):return false
  lights.erase(FINISH)
  return life.valid(legacy)

 func save_interior():
  if sim.local or sim.choosing or sim.source=="blocked" or not is_same(s,sim.s):return false
  if not valid(sim,s):return false
  var encoded=JSON.stringify(s)
  var decoded=JSON.parse_string(encoded)
  if fail_save or not decoded is Dictionary or not valid(sim,decoded):return false
  saved_json=encoded
  writes+=1
  return true

func inject(g):
 assert(g.testing and not g.sim.local and g.slots==null)
 var v=g.venues
 var old=v.lights
 for list in [v.modules,v.tickers,v.inputs]:
  list[list.find(old)]=self
 v.screens.erase("lights")
 register(v)

func command(g,op):
 if op!="interior":
  if desk.key!="interior" or op=="back":super.command(g,op)
  return
 if not opened or g.page!=PAGE or not _can_enter_yard() or g.sim.local:return
 suspend()
 var old=desk
 trail.append(old)
 # Do not call Desk.open with an unregistered key. Use the real build plan.
 desk=PreviewDesk.new()
 desk.sim=g.sim
 desk.s=g.s
 desk.key="interior"
 if old.key=="build" and old.data.is_empty():desk.data.preview=old.game.plan.duplicate(true)
 desk.game=Interior.new()
 desk.game.start(desk)
 desk.game.mount(desk,g)
 g.display(PAGE)

func suspend():
 super.suspend()
 if desk.key=="interior":desk.game.suspend()

func back(g):
 if desk.key!="interior":return super.back(g)
 _cancel_touch()
 if not desk.game.leaving and desk.game.back(desk):return
 _return_room(g)

func _return_room(g):
 var yard=desk.game.destination=="yard"
 close_page()
 desk=trail.pop_back()
 desk.data=g.s.extensions.lights[desk.key]
 if desk.key=="hearth":desk.game.resume(desk)
 elif not desk.data.is_empty():
  desk.game.start(desk)
  desk.game.edits.clear()
 g.display(PAGE)
 if yard:_enter_yard(g)

func tick(g,dt):
 if desk.key=="interior" and g.page==PAGE:
  if desk.game.leaving:return _return_room(g)
  if desk.game.paused:
   if not g.get_window().has_focus():return
   desk.game.resume()
 super.tick(g,dt)

func touch(g,pointer,kind,pos):
 if desk.key!="interior":return super.touch(g,pointer,kind,pos)
 if finger<0:
  if kind!="down" or g.tap_id>=0:return true
  finger=pointer
 elif pointer!=finger:return true
 if kind in ["up","cancel"]:finger=-1
 desk.event(kind,pos)
 return true

func capture_input(g,e):
 if g.page==PAGE and desk.key=="interior":
  if desk.game.paused:return true
  if e is InputEventKey:
   if desk.game.key(desk,e):return true
   if e.keycode in [KEY_ESCAPE,KEY_B] and e.pressed and not e.echo:back(g)
   return true
  if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return true
 return super.capture_input(g,e)

func draw(g):
 if desk.key=="interior":
  g.origin=Vector2.ZERO
  desk.ui=g.ui
  desk.game.draw(desk)
  desk.ui=null
  return
 super.draw(g)
 if not _can_enter_yard():return
 # Share the established courtyard slot. Keep the rest of the toolbar,
 # especially Home Life, household, and the active walk, usable.
 for j in range(g.hitboxes.size()-1,-1,-1):
  if g.hitboxes[j][1]==C+"villa":g.hitboxes.remove_at(j)
 g.ui.draw_set_transform(g.origin)
 desk.ui=g.ui
 desk.box(128,0,210,50,"153849")
 desk.btn(132,2,96,44,_yard_title(g),"ffcf73","173f48",16)
 desk.btn(234,2,100,44,Labels.title(g.language.chinese),"fff0ca","173f48",16)
 g.hit(g.rect(132,2,96,44),C+"villa")
 g.hit(g.rect(234,2,100,44),C+"interior")
 desk.ui=null
 g.ui.draw_set_transform(Vector2.ZERO)

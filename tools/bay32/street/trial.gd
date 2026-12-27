extends "res://scripts/features/coast.gd"

# Standalone wiring for a smoke-mode game. Keep the actual Coast, its guide,
# neighbors, viewport, control bindings and action dispatch.
const Street=preload("res://scripts/features/bay32/street/main.gd")
const TOUR=["chat","walk","chess","sketch","rain"]
const VIEWS={
 "chat":Vector2(-3.32,-.52),
 "walk":Vector2(1.,2.65),
 "chess":Vector2(.74,2.65),
 "sketch":Vector2(.78,2.14),
 "rain":Vector2(-1.95,-1.12)
}
var street=Street.new()
var sleeping=false
var interactive=false
var greeted=0
var listener

class PauseListener extends Node:
 func _notification(what):
  if not is_inside_tree():return
  if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_IN] and not get_parent().venues.coast.interactive:return
  if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
   get_parent().venues.coast.sleep_street(get_parent())
  elif what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_WM_WINDOW_FOCUS_IN]:
   get_parent().venues.coast.sleeping=false

func mount(g):
 var v=g.venues
 assert(g.testing and not g.sim.local and v.coast.active)
 # Only replace the trial game's Coast registration, before touching the
 # borrowed pool. Reinstall all callbacks using the same page and commands.
 var old=v.coast
 old.close(g)
 for group in [v.modules,v.tickers,v.inputs]:group.erase(old)
 v.screens.erase("coast")
 v.actions.home.erase("furnish")
 v.install(self)
 listener=PauseListener.new()
 g.add_child(listener)
 open(g)

func rebuild(g):
 super.rebuild(g)
 street.attach(g,self)

func release():
 street.release()
 super.release()

func sleep_street(g):
 sleeping=true
 g.clear_inputs()
 next_point=null
 street.cancel()

func tick(g,dt):
 if sleeping:return
 super.tick(g,dt)
 if active and is_instance_valid(stage):
  street.tick(g,self,dt)

func candidate(g):
 if sleeping:return {}
 return street.nearby(g,self)

func draw(g):
 super.draw(g)
 var item=candidate(g)
 if not item.is_empty():g.quiet.action_button(g,item.label,CMD+item.id,"chat")

func command(g,op):
 if op.begins_with("street"):
  if not sleeping and street.activate(g,self,op):greeted+=1
  return
 super.command(g,op)

func capture_input(g,e):
 if sleeping:return true
 if active and g.page==PAGE and mode=="walk":
  var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else 0
  if interactive:
   if key>=KEY_1 and key<=KEY_5:
    visit(g,TOUR[key-KEY_1])
    return true
   if key==KEY_L:
    g.toggle_language()
    return true
   if key==KEY_F:
    approach(g)
    return true
   if key==KEY_ESCAPE:
    close(g)
    g.get_tree().quit()
    return true
  if key in [KEY_ENTER,KEY_SPACE] or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_A):
   var item=candidate(g)
   if not item.is_empty():
    command(g,item.id)
    return true
 return super.capture_input(g,e)

# A viewpoint shortcut, not an event trigger. Only the live module can
# select an available site and lend characters to a routine.
func visit(g,kind):
 for place in street.sites(self):
  if place.kind!=kind:continue
  street.cancel()
  guide.clear()
  show(g,"walk")
  preview=2 if kind=="rain" else 0
  g.s.time=1210. if kind=="rain" else 720.
  sync_light(g)
  var delta=VIEWS[kind]
  var target=place.center
  var pos=target+delta
  look(g,pos,target)
  return place
 return {}

func look(g,at,focus,turn=0.):
 point=at
 heading=atan2(at.x-focus.x,at.y-focus.y)
 stage.orbit=heading+turn
 stage.elevation=.30
 stage.zoom=3.85 if turn!=0. and g.view.aspect()<1.55 else 3.25
 refresh_view(g)

func refresh_view(g):
 stage.update(0.,point,heading,false,true)
 town.update(g,self,0.)
 neighbors.update(g,self,0.)
 street.tick(g,self,0.)

# Find a clear side of a conversation. For free roaming the player can
# simply use the original stick. The shortcut never bypasses nearby().
func approach(g):
 if street.event.is_empty() or street.event.phase!="live":return {}
 if guide.destination>=0 or stage.travel!="walk" or stroll.active() or commons.on_site:return {}
 var old_point=point
 var old_heading=heading
 var lens=Vector3(stage.orbit,stage.elevation,stage.zoom)
 var poses=street.event.actors
 for pose in poses:
  if street.event.is_empty():break
  for i in 12:
   var offset=Vector2(0,1.86).rotated(i*PI/6.)
   var at=pose.pos+offset
   if absf(at.x)<6.75 or not stage.can_stand(at,atan2(offset.x,offset.y)):continue
   if poses.any(func(p):return at.distance_to(p.pos)<1.3):continue
   look(g,at,pose.pos,.37 if g.view.aspect()<1.55 else .46)
   if street.event.is_empty():break
   var item=candidate(g)
   if not item.is_empty():
    next_point=null
    return item
 point=old_point
 heading=old_heading
 stage.orbit=lens.x
 stage.elevation=lens.y
 stage.zoom=lens.z
 refresh_view(g)
 return {}

extends RefCounted

const Directory=preload("directory.gd")
const Rules=Directory.Rules
const Route=preload("route.gd")
const Porches=preload("art/porches.gd")
const UI=preload("directory_ui.gd")
const Bell=preload("feedback/bell.gd")
const REACH=1.55
var directory=Directory.new()
var intercom=preload("intercom.gd").new()
var porches
var container:Node3D
var doors=[]
var panel=""
var who=1
var routing=-1
var intent=-1
var later=false
var reminders={}
var _next_check=0.
var answer={}
var _target_unit=""
var _arrived=-1
var _door={}
var _street:WeakRef
var _host:WeakRef

func attach(g,f):
 release()
 if not g.sim.is_solo() or not is_instance_valid(f.stage):return
 _street=weakref(f)
 _host=weakref(g)
 container=Node3D.new()
 container.name="AddressPorches"
 f.stage.add_child(container)
 directory.survey(f.stage)
 _sync(g,f)

func _mounted(f):
 return is_instance_valid(container) and container.get_parent()==f.stage

func _remove_porches():
 if porches:
  porches.release()
  porches=null
 if is_instance_valid(container):
  for child in container.get_children():child.free()

func release():
 intercom.cancel()
 var f=_street.get_ref() if _street else null
 var g=_host.get_ref() if _host else null
 if f and _mounted(f):
  _stop(f)
  if g and panel!="" and f.mode=="address":
   f.mode="walk"
   g.clear_inputs()
 _remove_porches()
 if is_instance_valid(container):container.free()
 container=null
 _street=null
 _host=null
 directory=Directory.new()
 doors=[]
 reminders.clear()
 _next_check=0.
 who=1
 routing=-1
 _arrived=-1
 _target_unit=""
 _reset()

func _sync(g,f):
 if not directory.refresh(g):return
 if panel in ["bell","units"]:_close(g,f)
 _remove_porches()
 doors=directory.doors
 porches=Porches.new()
 porches.mount(g,f,container,doors)
 _arrived=-1
 if routing>0 and directory.rows.get(routing,{}).get("unit")!=_target_unit:
  _stop(f)
  g.notice(UI.tr_text(g,"Address changed. Check your contacts."))

func address(g,id)->Dictionary:
 return directory.lookup(g,id)

func _available(g,f):
 return _mounted(f) and f.active and g.page==f.PAGE and g.room<0 and g.sim.is_solo() and not f.stroll.active() and not f.commons.on_site and not g.venues.lights.opened

func _stop(f):
 if f.guide.story.begins_with(Route.PREFIX):f.guide.clear()
 routing=-1
 _target_unit=""

func _advance(g,f):
 if routing<0:return
 var row=directory.rows.get(routing,{})
 if row.is_empty() or row.unit!=_target_unit:
  _stop(f)
  return
 if f.guide.story!=Route.PREFIX+str(routing):
  if f.mode=="walk" and f.guide.destination<0 and row.target.distance_to(f.point)<.32:
   _arrived=routing
   Route.frame(f,row,false)
   f._travel(g)
  routing=-1
  _target_unit=""
 elif f.mode=="walk" and f.guide.crossing and f.point.x>0.:
  # The crosswalk has delivered the player safely to the east sidewalk.
  if not Route.start(g,f,row):_stop(f)

# A promise made at the door is local to this walk. Check availability
# again after an outing, never create a competing appointment or timer.
func _remind(g,dt):
 if reminders.is_empty():return
 _next_check-=dt
 if _next_check>0.:return
 _next_check=.5
 for id in reminders:
  var ready=Rules.eligibility(g,id).ok
  if not ready:reminders[id]=false
  elif not reminders[id] and g.time>=g.expires:
   g.notice(g.sim.PEOPLE[id]+" · "+UI.tr_text(g,"Ready for a visit"))
   reminders[id]=true
   break

func tick(g,f,dt):
 if dt<=0. or not _mounted(f) or not f.active or g.page!=f.PAGE or g.get_tree().paused:return
 if panel!="" and f.mode!="address":_reset()
 if f.mode not in ["walk","cross","wait","address"]:return
 _sync(g,f)
 _advance(g,f)
 if f.mode=="walk":_remind(g,dt)
 if _arrived>0 and not _within(f,directory.rows.get(_arrived,{})):_arrived=-1
 if panel=="bell":
  if not _at_door(g,f,who):
   _close(g,f)
   return
  var now=Rules.eligibility(g,who)
  if now!=answer:_answer(g,now)
  if answer.ok:
   # The regular walkers are posed again by Coast before each street tick.
   # Only one incarnation may be visible during the doorstep exchange.
   if who==1:f.stage.mia.body.visible=false
   if f.neighbors.actors.has(who):f.neighbors.actors[who].body.visible=false
 porches.tick(g,f,dt)

func contacts(g,f):
 if not _available(g,f) or f.mode not in ["walk","menu","address"]:return false
 _sync(g,f)
 _stop(f)
 _reset()
 if not directory.rows.has(who):who=1
 panel="contacts"
 f.show(g,"address")
 return true

func navigate(g,f,id)->bool:
 if not _available(g,f) or f.mode not in ["walk","menu","address"]:return false
 if f.mode=="address" and panel!="contacts":return false
 _sync(g,f)
 var row=address(g,id)
 if row.is_empty() or row.with_player:return false
 if not Route.start(g,f,row):
  if panel=="contacts":_close(g,f)
  g.notice(UI.tr_text(g,"Walk toward the intersection first."))
  return false
 _reset()
 _arrived=-1
 who=row.id
 routing=who
 _target_unit=row.unit
 return true

func _within(f,row):
 if not row.has("target") or f.point.distance_to(row.target)>REACH:return false
 return (f.point.y-row.pos.z)*row.normal.z>0.

func _near_door(f):
 for door in doors:
  if _within(f,door):return door
 return {}

func nearby(g,f)->Dictionary:
 if f.mode!="walk" or not _available(g,f) or f.guide.destination>=0:return {}
 var door=_near_door(f)
 if door.is_empty():return {}
 # Keep travel, venue doors, companions and story actions. A passer-by
 # or an ambient greeting yields to the bell when standing on the mat.
 var action=f.primary(g)
 if action!="" and not action.get_slice(":",0) in ["passer","neighbor","meet"]:return {}
 var row={}
 for person in door.people:
  if door.people.size()==1 or person.id==_arrived:row=person
 var label=UI.tr_text(g,"Doorbells")+"  "+door.key
 if not row.is_empty():label=UI.tr_text(g,"Ring")+"  "+row.name+" · "+row.unit
 var token="address:bell:"+door.key+":"+str(row.get("id",0))
 return {"id":token,"label":label,"distance":f.point.distance_to(door.target)}

func capture_input(g,f,event)->bool:
 if not _mounted(f) or g.page!=f.PAGE or f.mode!="walk":
  intercom.cancel()
  return false
 return intercom.capture(g,f,self,event)

func bell_position(g,f,id)->Vector2:
 var pixel=intercom.position(f,porches,id)
 return pixel*g.view/Vector2(f.stage.viewport.size) if pixel.is_finite() else Vector2.INF

func ring_unit(g,f,unit):
 if not _available(g,f):return false
 _sync(g,f)
 if nearby(g,f).is_empty():return false
 var door=_near_door(f)
 var members=[]
 for row in door.people:
  if row.unit==unit:members.append(row)
 if members.is_empty():return false
 _door=door.duplicate()
 _door.people=members
 _arrived=-1
 panel="units"
 f.show(g,"address")
 return members.size()>1 or _ring(g,f,members.front().id)

func activate(g,f,id)->bool:
 if not id is String or not id.begins_with("address:bell:") or not _available(g,f):return false
 _sync(g,f)
 if nearby(g,f).get("id")!=id:return false
 _door=_near_door(f)
 var person=int(id.get_slice(":",3))
 f.show(g,"address")
 panel="units"
 _arrived=-1
 if person>0:return _ring(g,f,person)
 return true

func _at_door(g,f,id):
 if not _available(g,f) or f.mode!="address" or not _within(f,_door):return false
 var row=address(g,id)
 return row.get("key")==_door.get("key") and row.get("unit")==directory.rows.get(id,{}).get("unit")

func _answer(g,result):
 intent=-1
 later=false
 answer=result
 porches.ring(g,who,answer.ok)

func _ring(g,f,id):
 if panel!="units" or not _at_door(g,f,id):return false
 if not _door.people.any(func(row):return row.id==id):return false
 who=id
 panel="bell"
 _answer(g,Rules.eligibility(g,who))
 Route.frame(f,_door,answer.ok)
 f._travel(g)
 g.display(f.PAGE)
 return true

func _reset():
 if panel=="bell" and porches and _host and _host.get_ref():porches.ring(_host.get_ref(),-1,false)
 panel=""
 _door={}
 intent=-1
 later=false
 answer={}

func _close(g,f):
 var at_bell=panel=="bell"
 var door=_door
 _reset()
 if at_bell:Route.frame(f,door,false)
 f.show(g,"walk")

func suspend(g,_f):
 intercom.cancel()
 g.clear_inputs()
 g.pressed_on=""

func back(g,f)->bool:
 if g.page!=f.PAGE:return false
 if panel!="" and f.mode=="address":
  _close(g,f)
  return true
 if routing>0 and f.mode=="walk":
  _stop(f)
  return true
 return false

func _enter(g,f)->bool:
 if not answer.ok or later or intent<0 or not _at_door(g,f,who):return false
 var current=Rules.eligibility(g,who)
 if current!=answer:
  _answer(g,current)
  return false
 if not current.free:
  # Visit.interact owns all rewards, elapsed time, the two-hour record and
  # the disk write. Restore the same dictionary object on a failed write.
  var before=g.s.duplicate(true)
  var dirty=g.sim.dirty
  Rules.Visit.interact(g.sim,who,"visit")
  if Rules.Calls.active(g.s)!=who or (g.sim.local and not g.sim.saved):
   g.s.clear()
   g.s.merge(before)
   g.sim.dirty=dirty
   _close(g,f)
   g.notice(UI.tr_text(g,"Could not start this visit."))
   return false
 reminders.erase(who)
 _close(g,f)
 # Use the existing 3D House Visit and its street return path. Back keeps
 # the open invitation, while Leave / Head home explicitly ends it.
 var lights=g.venues.lights
 f.stage.set_rendering(false)
 lights.opened=true
 lights.from_event=true
 lights.push_page(g,"calls",who)
 return true

func choose(g,f,command:String)->bool:
 if not _available(g,f):return false
 if command.begins_with("address:bell:"):return activate(g,f,command)
 if command=="address:stop" and routing>0:return back(g,f)
 if f.mode!="address" or panel=="":return false
 _sync(g,f)
 if command=="address:close":return back(g,f)
 if command=="address:language":
  g.toggle_language()
  return true
 var parts=command.split(":")
 if parts.size()==3 and parts[0]=="address" and parts[2].is_valid_int():
  var id=int(parts[2])
  if panel=="contacts" and directory.rows.has(id):
   if parts[1]=="select":
    who=id
    return true
   if parts[1]=="go" and id==who:return navigate(g,f,id)
  if parts[1]=="ring":return _ring(g,f,id)
  if parts[1]=="intent" and panel=="bell" and answer.ok and not later and id in [0,1] and _at_door(g,f,who):
   intent=id
   return true
 if panel=="bell" and not later and _at_door(g,f,who):
  if command=="address:enter":return _enter(g,f)
  if command=="address:later":
   later=true
   reminders[who]=answer.ok
   _next_check=0.
   return true
 return false

func draw(g,f)->bool:
 if not _mounted(f) or g.page!=f.PAGE:return false
 var custom=panel!="" and f.mode=="address"
 var route=routing>0 and f.mode=="walk" and f.guide.story==Route.PREFIX+str(routing)
 var near={} if custom or route else nearby(g,f)
 if not custom and not route and near.is_empty():return false
 g.origin=Vector2.ZERO
 g.hitboxes.clear()
 g.ui.draw_texture_rect(f.stage.viewport.get_texture(),Rect2(Vector2.ZERO,g.view),false)
 if f.preview<0 and (f.stage.rain or f.stage.front==2):g.air.draw(g,true)
 if custom:
  if panel=="contacts":UI.draw_contacts(g,directory.rows,who,reminders)
  elif panel=="units":UI.draw_units(g,_door)
  else:
   var row=directory.rows[who].duplicate()
   row.street=UI.tr_text(g,row.street)
   row.reminded=reminders.has(who)
   Bell.draw(g,row,answer,intent,later)
  g.origin=Vector2.ZERO
  if g.focus>=0 and g.focus<g.hitboxes.size():g.ui.draw_rect(g.hitboxes[g.focus][0].grow(1),g.GOLD,false,3,true)
 else:
  g.quiet.clock_button(g,f.CMD+"menu")
  g.quiet.stick(g)
  if route:
   var row=directory.rows[routing]
   g.quiet.action_button(g,UI.tr_text(g,"Stop")+" · "+row.name+" "+row.unit,"address:stop","compass")
  else:g.quiet.action_button(g,near.label,near.id,"house")
  if g.expires>g.time or not g.sim.saved:
   var y=g.view.y-131
   g.card(g.rect(g.view.x*.5-207,y,414,45),g.NAVY,20,4)
   g.txt(g.message if g.sim.saved else "Save failed. Check free space on your device.",g.view.x*.5,y+22,17,g.WHITE,1,380)
 return true

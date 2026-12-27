extends RefCounted

# One per Coast. The existing Pastimes sampler remains the only owner of
# mileage, bond and diary entries. Street actions use Coast's normal router.
const Sheet=preload("pets/menu.gd")
var address=preload("address/main.gd").new()
var pets=preload("pets/main.gd").new()
var lens=preload("pets/lens.gd").new()
var paused=false
var aiming=false
var pointer=-1
var pressed=""
var start=Vector2.ZERO

func attach(g,f):
 if not g.sim.is_solo():return
 address.attach(g,f)
 pets.attach(g,f)

func release():
 address.release()
 pets.release()
 _clear_pointer()
 lens.portrait=false

func _clear_pointer():
 aiming=false
 pointer=-1
 pressed=""

func suspend(g,f):
 # Indoor hosts own their own pause and resume gestures.
 paused=g.page==f.PAGE and is_instance_valid(f.stage)
 _clear_pointer()
 pets.cancel()
 address.suspend(g,f)

func resume():
 paused=false

func tick(g,f,dt):
 if paused or not g.sim.is_solo() or not is_instance_valid(f.stage) or g.get_tree().paused:return
 address.tick(g,f,dt)
 pets.tick(g,f,dt)
 if f.mode!="walk" or g.page!=f.PAGE:_clear_pointer()
 elif aiming and not pets._can(g,f,"fetch"):aiming=false
 if f.mode not in ["menu","bay32"]:lens.frame(g,f,pets)

func nearby(g,f)->Dictionary:
 if paused or not g.sim.is_solo() or aiming:return {}
 var bell=address.nearby(g,f)
 return bell if not bell.is_empty() else pets.nearby(g,f)

func route_label(g,f)->String:
 if address.routing<0 or f.guide.story!=address.Route.PREFIX+str(address.routing):return ""
 var row=address.directory.rows.get(address.routing,{})
 return "" if row.is_empty() else address.UI.tr_text(g,"Stop")+" · "+row.name+" "+row.unit

func open(g,f,key)->bool:
 if paused or not g.sim.is_solo() or not f.active or not is_instance_valid(f.stage):return false
 if g.page!=f.PAGE or f.mode not in ["bay32","menu","walk"] or key not in ["address","pets"]:return false
 if f.stroll.active() or f.commons.on_site or g.venues.lights.opened:
  g.notice(Sheet.tr_text(g,"Finish your outing first."))
  return false
 _clear_pointer()
 f.show(g,"walk")
 if key=="address":
  lens.portrait=false
  return address.contacts(g,f)
 pets.tick(g,f,0.)
 f.show(g,"pets")
 return true

func back(g,f)->bool:
 if g.page!=f.PAGE:return false
 if f.mode=="pets":
  f.show(g,"walk")
  return true
 if f.mode=="walk" and aiming:
  _clear_pointer()
  return true
 if address.back(g,f):return true
 if f.mode=="walk" and lens.portrait:
  lens.portrait=false
  return true
 return false

func activate(g,f,id)->bool:
 if paused or g.page!=f.PAGE or not g.sim.is_solo() or not id is String:return false
 if id.begins_with("address:"):return address.choose(g,f,id)
 if not id.begins_with("pets:"):return false
 if f.mode=="walk":
  if f.action(g)!=id:return false
  return pets.activate(g,f,id)
 if f.mode!="pets":return false
 if id=="pets:close":return back(g,f)
 if id=="pets:book":
  var lights=g.venues.lights
  if lights.opened:return false
  lens.portrait=false
  pets.cancel()
  f.show(g,"walk")
  f.stage.set_rendering(false)
  lights.opened=true
  lights.from_event=true
  lights.push_page(g,"pets")
  return true
 if id=="pets:lens" and pets.snapshot().visible:
  lens.toggle(f,pets.snapshot())
  return back(g,f)
 var option="pets:fetch" if id=="pets:aim" else id
 if not pets.options(g,f).any(func(item):return item.id==option):return false
 f.show(g,"walk")
 if id=="pets:aim":
  aiming=true
  lens.portrait=false
  return true
 var accepted=pets.activate(g,f,id)
 if not accepted and id in ["pets:fetch","pets:wand"]:g.notice(Sheet.tr_text(g,"Try a clearer spot."))
 return accepted

func draw(g,f)->bool:
 if g.page!=f.PAGE or not is_instance_valid(f.stage):return false
 if f.mode=="address" and address.draw(g,f):
  for pair in g.hitboxes:
   if pair[1].begins_with("address:"):pair[1]=f.CMD+pair[1]
  return true
 if f.mode!="pets" and not (aiming and f.mode=="walk"):return false
 g.origin=Vector2.ZERO
 g.hitboxes.clear()
 g.ui.draw_texture_rect(f.stage.viewport.get_texture(),Rect2(Vector2.ZERO,g.view),false)
 if f.preview<0 and (f.stage.rain or f.stage.front==2):g.air.draw(g,true)
 if f.mode=="pets":Sheet.draw(g,f,pets,lens.portrait)
 else:
  Sheet.cue(g,f,Sheet.tr_text(g,"Tap the ground to throw"))
  g.quiet.action_button(g,Sheet.tr_text(g,"Cancel"),f.CMD+"back")
 return true

func overlay(g,f):
 if f.mode!="walk" or g.page!=f.PAGE or not g.sim.is_solo() or not is_instance_valid(pets.actor):return
 if not pets.actor.visible or not pets.group.visible:return
 var previous=g.origin
 g.origin=Vector2.ZERO
 Sheet.cue(g,f,pets.play.hint(g.language.chinese))
 g.origin=previous

func capture_input(g,f,e)->bool:
 if paused:return true
 if g.page!=f.PAGE or not g.sim.is_solo() or not is_instance_valid(f.stage):return false
 if e is InputEventScreenTouch and e.canceled and f.mode in ["walk","bay32","address","pets"]:
  _clear_pointer()
  address.suspend(g,f)
  pets.cancel()
  return true
 if f.mode!="walk":return false
 if aiming:
  if e is InputEventKey and e.pressed and not e.echo:
   if e.keycode in [KEY_ESCAPE,KEY_B]:back(g,f)
   return true
  if e is InputEventJoypadButton and e.pressed:
   if e.button_index==JOY_BUTTON_B:back(g,f)
   return true
 elif pointer<0 and address.capture_input(g,f,e):return true
 var mouse=e is InputEventMouseButton or e is InputEventMouseMotion
 if mouse and e.device==-1:return false
 if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return false
 if not mouse and not (e is InputEventScreenTouch or e is InputEventScreenDrag):return false
 var index=99 if mouse else e.index
 if e is InputEventScreenDrag or e is InputEventMouseMotion:
  if pointer!=index:return false
  if e.position.distance_to(start)>20.:pressed=""
  return true
 var p=e.position
 if e.pressed:
  if pointer>=0:return true
  if g.tap_id>=0 or g.joystick_id>=0 or g.get_hit(p)!="":return false
  var cmd="pets:aim" if aiming else pets.pick(g,f,p)
  if cmd=="" or (not aiming and cmd!=f.action(g)):return false
  pointer=index
  pressed=cmd
  start=p
  return true
 if pointer!=index:return false
 var cmd=pressed
 pointer=-1
 pressed=""
 if p.distance_to(start)>20. or cmd=="" or g.get_hit(p)!="":return true
 if aiming and cmd=="pets:aim":
  aiming=false
  var ground=f.stage.pick_ground(p*Vector2(f.stage.viewport.size)/g.view,f.point)
  if ground==null or not pets.throw_to(g,f,Vector2(ground.x,ground.z)):
   g.notice(Sheet.tr_text(g,"Try a clearer spot."))
 elif pets.pick(g,f,p)==cmd:activate(g,f,cmd)
 return true

extends RefCounted

# One instance per game, attached after Coast.rebuild and ticked after Coast
# and Pastimes. No new save fields, timers in game time or secondary awards.
const Pets=preload("res://scripts/features/lights/pets_book.gd")
const StreetWalk=preload("res://scripts/features/bay32/pets/street_walk.gd")
const Walk=preload("res://scripts/features/bay32/pets/rules/walk.gd")
const Art=preload("res://scripts/features/bay32/pets/art/companion.gd")
const Play=preload("res://scripts/features/bay32/pets/feedback/play.gd")
const Handler=preload("res://scripts/features/bay32/pets/handler.gd")
const PARKS=["Maple Park","Flower Island Park"]
const PREFIX="pets:"
var route=Walk.new()
var art=Art.new()
var play=Play.new()
var handler=Handler.new()
var stage
var group:Node3D
var actor:Node3D
var pastime
var street
var language
var old_parts=[]
var profile={}
var motion={}
var hand:=Vector3.ZERO
var session:=0
var guest:=""
var guest_key:=""
var rest:=false
var dog_out:=false
var last_owner:=Vector2.INF
var playing_from:=Vector2.INF
var riding:=false

func _dog(s):
 return Pets.H.dog(s)

func _profile(s,id:String)->Dictionary:
 match id:
  "dog":
   var dog=_dog(s)
   if not dog.is_empty():
    return {"id":id,"key":"dog%d/%d"%[dog.id,dog.day],"name":Pets.parent(s,2),
     "species":"dog","young":false,"bond":int(dog.bond)}
  "cat":
   var home=Pets.home(s)
   if home.get("cat",false):
    return {"id":id,"key":"cat","name":Pets.parent(s,1),
     "species":"cat","young":false,"bond":int(home.bond)}
  "young":
   var p=Pets.litter(s)
   # Only the current named litter lives here. An album row belongs to
   # another household, even if the new arrival eventually has the same name.
   if not p.is_empty() and p.id>=0 and Pets.age(s,p)>=0:
    var growth=mini(3,Pets.age(s,p))
    return {"id":id,"key":"nest%d/%d/%d/%d"%[p.start,p.kind,p.mate,p.id],
     "name":Pets.name_of(p),"species":"cat" if p.kind==1 else "dog",
     "growth":growth,"young":growth<3,"bond":int(p.bond),"trait":int(p.mate),"coat":Pets.coat(p)}
 return {}

func _chosen(s)->Dictionary:
 var follow:bool=_dog(s).get("follow",false)
 if dog_out!=follow:
  dog_out=follow
  rest=false
  if follow:guest=""
 if guest!="":
  var other=_profile(s,guest)
  if other.get("key","")==guest_key:return other
  guest=""
 return _profile(s,"dog") if dog_out and not rest else {}

func attach(g,f):
 if is_instance_valid(stage) and stage==f.stage and is_instance_valid(group):return
 release()
 if not g.sim.is_solo() or not f.active or not is_instance_valid(f.stage):return
 if session!=g.sim.get_instance_id():
  session=g.sim.get_instance_id()
  guest=""
  rest=false
  dog_out=false
 language=g.language
 stage=f.stage
 group=Node3D.new()
 group.name="PetWalk"
 stage.add_child(group)
 pastime=g.venues.pastimes
 street=StreetWalk.new(pastime.walk,stage)
 pastime.walk=street
 _sync(g,f)
 tick(g,f,0.)

func _sync(g,f):
 var next=_chosen(g.s)
 if next.get("key","")==profile.get("key","") and next.get("growth",3)==profile.get("growth",3):
  if not next.is_empty() and next.bond!=profile.bond:
   profile.bond=next.bond
   route.trust=profile.bond*.01
   art.bond=route.trust
  return
 _unmount()
 if next.is_empty():return
 profile=next
 street.selected=profile.id=="dog"
 if street.selected:
  # Keep the actual WalkingPuppy node and its normal distance sampler.
  # Restore the original parts on detach so room visits still use Pastimes.
  var walk=street.original
  if not is_instance_valid(walk.pup) or walk.pup.get_parent()!=stage:
   walk.build(stage,int(_dog(g.s).id))
  actor=walk.pup
  for part in actor.get_children():
   if part is Node3D and part.visible:
    old_parts.append(part)
    part.visible=false
 else:
  actor=Node3D.new()
  actor.name="WalkingCompanion"
  group.add_child(actor)
 actor.visible=false
 route.reset(g,f,profile)
 actor.position=_feet(route.pos)
 art.mount(actor,profile,f.quality)
 play.mount(group,profile,f.quality)
 last_owner=f.point

func _feet(p:Vector2)->Vector3:
 return Vector3(p.x,stage.ground_height(p),p.y)

func _unmount():
 cancel()
 if not profile.is_empty():
  play.release()
  art.release()
 if is_instance_valid(actor):
  if street.selected:
   actor.visible=false
   for part in old_parts:
    if is_instance_valid(part):part.visible=true
  else:actor.free()
 old_parts.clear()
 if street and street.selected:
  street.selected=false
  street.original.last=Vector2.INF
 actor=null
 motion={}
 profile={}
 riding=false
 last_owner=Vector2.INF

func release():
 _unmount()
 if street and pastime.walk==street:pastime.walk=street.original
 if is_instance_valid(group):group.free()
 art.cache.clear()
 group=null
 stage=null
 language=null
 pastime=null
 street=null

func cancel():
 handler.clear()
 if not profile.is_empty():play.cancel()
 playing_from=Vector2.INF

func _attached(g,f)->bool:
 return is_instance_valid(stage) and stage==f.stage and f.active and g.sim.is_solo() and g.page==f.PAGE and g.room<0

func _vehicle(g,f)->bool:
 return f.mode=="motor" or f.motor.driving or stage.travel=="bike" or g.cycling() or stage.swim.wet(f.point) or stage.district.forest.riding

func tick(g,f,dt):
 if not _attached(g,f):
  if is_instance_valid(actor):actor.visible=false
  if is_instance_valid(group):group.visible=false
  cancel()
  return
 if g.get_tree().paused:return
 _sync(g,f)
 if profile.is_empty():return
 # A player can open the clock specifically to recall a running pet.
 # Pause this action until the menu returns to the street.
 if f.mode in ["menu","bay32"] and not _vehicle(g,f):
  group.visible=false
  actor.visible=false
  return
 # Keep the pet visible with the owner while the command sheet is open.
 # Freeze its animation clock and the route until an option is selected.
 if f.mode=="pets" and not _vehicle(g,f):
  if actor.visible:_pose(f,0.)
  return
 if _vehicle(g,f) or f.mode not in ["walk","wait","cross"]:
  group.visible=false
  actor.visible=false
  if not riding:cancel()
  riding=true
  street.original.last=Vector2.INF
  return
 if not is_finite(dt) or dt<0.:return
 dt=minf(dt,.14)
 if riding or f.point.distance_to(last_owner)>1.1:
  cancel()
  route.reset(g,f,profile)
  riding=false
 if f.mode!="walk" or f.guide.destination>=0 or f.stroll.active():
  if play.action!="follow":cancel()
 if playing_from.is_finite() and f.point.distance_to(playing_from)>.55:cancel()
 last_owner=f.point
 motion=route.step(g,f,dt,play.command,play.target)
 if motion.heel or motion.recovered or not motion.visible:cancel()
 group.visible=motion.visible
 actor.visible=motion.visible
 if not motion.visible:return
 actor.position=_feet(motion.pos)
 actor.rotation.y=motion.yaw
 if street.selected:street.original.pos=motion.pos
 play.advance(dt,motion)
 if play.action=="follow":playing_from=Vector2.INF
 _pose(f,dt)

func _pose(f,dt):
 hand=handler.pose(f,dt,play,actor.position,art.crown(),profile.young)
 var grip=handler.other_hand if play.action=="pet" else hand
 art.pose(dt,motion.speed,"wait" if motion.waiting else play.action,grip,play.leashed)
 play.present(stage,hand,art.mouth(),art.crown())

func _available(g,f,sheet=false)->bool:
 return _attached(g,f) and not g.get_tree().paused and (f.mode=="walk" or (sheet and f.mode=="pets")) and not _vehicle(g,f) and f.guide.destination<0 and not f.stroll.active()

func _can(g,f,op:String,sheet=false)->bool:
 if not _available(g,f,sheet):return false
 if op in ["dog","cat","young"]:
  return op!=profile.get("id","") and not _profile(g.s,op).is_empty()
 if profile.is_empty() or _chosen(g.s).get("key","")!=profile.key:return false
 if op=="end":return true
 if not is_instance_valid(actor) or not actor.visible or motion.get("waiting",false):return false
 var gap=f.point.distance_to(motion.pos)
 if op=="come":return gap<=5.65 and play.action!="come" and play.action!="pet"
 if op=="follow":return play.action=="stay"
 if play.busy or gap>1.62:return false
 match op:
  "stay":return play.action!="stay"
  "pet":return true
  "fetch","wand":
   return (op=="fetch")==(profile.species=="dog") and stage.district.name_at(f.point) in PARKS
 return false

func _option(g,op):
 var label=play.label(op,g.language.chinese) if op not in ["dog","cat","young"] else (
  play.label("walk",g.language.chinese)+" · "+_profile(g.s,op).name)
 return {"id":PREFIX+op,"label":label}

func options(g,f)->Array[Dictionary]:
 var result:Array[Dictionary]=[]
 for op in ["dog","cat","young","stay","come","pet","fetch","wand","follow","end"]:
  if _can(g,f,op,true):result.append(_option(g,op))
 return result

func nearby(g,f)->Dictionary:
 if not _available(g,f) or profile.is_empty() or play.busy:return {}
 if f.stage.family.pace>.12 or f.primary(g)!="":return {}
 var distance=f.point.distance_to(motion.get("pos",Vector2.INF))
 var op="come" if play.action=="stay" or distance>1.32 else "pet"
 if not _can(g,f,op):return {}
 var item=_option(g,op)
 item.distance=distance
 return item

# Screen-space input is in the host's logical coordinates, as in Coast.press.
# The UI and all original street interactions are offered the gesture first.
func pick(g,f,point:Vector2)->String:
 if not point.is_finite() or not is_instance_valid(actor) or not actor.visible:return ""
 var item=nearby(g,f)
 if item.is_empty():return ""
 var cam=stage.cam
 var pixel=point*Vector2(stage.viewport.size)/g.view
 var head=art.crown().lerp(art.mouth(),.47)
 var middle=actor.position+Vector3.UP*.285*art.radius
 for at in [head,middle]:
  if not cam.is_position_in_frustum(at):continue
  var screen=cam.unproject_position(at)
  var edge=cam.unproject_position(at+cam.global_basis.x*.27*art.radius)
  if pixel.distance_to(screen)<=screen.distance_to(edge):return item.id
 return ""

func _switch(g,f,op)->bool:
 # Only a deliberate change of the My Puppy preference uses its save path.
 # Do not disturb a guest, mounted rig or active toy on a failed write.
 var dog=_dog(g.s)
 if (op=="dog" and not dog.follow) or (op=="end" and profile.id=="dog" and dog.follow):
  if g.sim.local and (g.sim.choosing or g.sim.source=="blocked"):return false
  var old_follow=dog.follow
  var old_note=pastime.note
  var dirty=g.sim.dirty
  pastime.pet(g,"follow")
  if g.sim.local and not g.sim.saved:
   dog.follow=old_follow
   pastime.note=old_note
   g.sim.dirty=dirty
   return false
 guest=op if op in ["cat","young"] else ""
 guest_key=_profile(g.s,guest).get("key","")
 rest=op=="end"
 _sync(g,f)
 tick(g,f,0.)
 return true

func _throw(g,f,op,aim):
 if not _can(g,f,op) or not aim.is_finite():return false
 var goal=route.safe_throw(g,f,f.point,aim)
 if goal==f.point:return false
 f.next_point=null
 playing_from=f.point
 play.start(op,f.point,goal)
 return true

func throw_to(g,f,aim:Vector2)->bool:
 return _throw(g,f,"fetch",aim)

func activate(g,f,id)->bool:
 if not id is String or not id.begins_with(PREFIX):return false
 var op=id.trim_prefix(PREFIX)
 if not _can(g,f,op):return false
 if op in ["dog","cat","young","end"]:
  return _switch(g,f,op)
 elif op in ["fetch","wand"]:
  var reach=4.3 if op=="fetch" else (1.23 if profile.young else 1.47)
  return _throw(g,f,op,f.point-Vector2(sin(f.heading),cos(f.heading))*reach)
 else:
  if op=="pet":f.next_point=null
  playing_from=f.point if op=="pet" else Vector2.INF
  play.start(op,f.point,f.point)
 return true

func snapshot()->Dictionary:
 var shown=is_instance_valid(actor) and actor.visible and group.visible
 var waiting=shown and motion.get("waiting",false)
 return {"id":profile.get("id",""),"name":profile.get("name",""),"species":profile.get("species",""),
  "young":profile.get("young",false),"growth":profile.get("growth",3),"visible":shown,"pos":motion.get("pos",Vector2.ZERO),
  "yaw":motion.get("yaw",0.),"speed":motion.get("speed",0.),"waiting":waiting,
  "action":"wait" if waiting else play.action,"leashed":shown and play.leashed,
  "hint":play.hint(language.chinese) if shown else "","ball":shown and play.ball_visible,
  "mouth":art.mouth() if shown else Vector3.ZERO,"crown":art.crown() if shown else Vector3.ZERO,
  "hand":hand,"age":play.age,"target":play.target}

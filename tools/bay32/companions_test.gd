extends "res://tools/coast_test.gd"

# Launch through main.tscn, including the real Coast, clock and Lights router.
# This uses an in-memory solo life and never touches a player's slot.
const Calls=preload("res://scripts/features/lights/call_book.gd")
const Family=preload("res://scripts/features/lights/pets_book.gd")
const LAWN=Vector2(88.84,-27.65)
var friends
var pets
var lights

class Errors extends Logger:
 var found=false
 func _log_error(_fn:String,_file:String,_line:int,_code:String,_reason:String,_notify:bool,kind:int,_trace:Array[ScriptBacktrace])->void:
  if kind in [ERROR_TYPE_SCRIPT,ERROR_TYPE_SHADER]:found=true

func run():
 var args=OS.get_cmdline_user_args()
 visual="--visual" in args
 if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name()=="headless"):
  quit(2)
  return
 var errors=Errors.new()
 OS.add_logger(errors)
 seed(320910)
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 g.sim.extension_state("seasons").seed=3209
 g.sim.s.pace=false
 g.sim.reward(1,12)
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 f.town.rng.seed=32010
 friends=f.companions.address
 pets=f.companions.pets
 lights=g.venues.lights
 check(g.testing and not g.sim.local and g.slots==null and g.language.path=="","isolated life and locale")
 check(f.integrated and f.active and g.page==f.PAGE,"production Coast active")
 check(_one("AddressPorches") and _one("PetWalk"),"one set of porches and toys")
 await frame()
 var before=g.s.duplicate(true)
 await _open("pets")
 check(pets.options(g,f).is_empty() and g.s==before,"viewing a petless life creates no pet")
 await tap(C+"pets:book")
 check(lights.opened and lights.desk.key=="pets","existing Pet Families")
 if lights.opened:
  await _indoor("adopt",2)
  await tap(lights.C+"back")
 _step(8)
 check(Family.current(g.s)==2 and pets.snapshot().visible and _one("WalkingPuppy"),"one adopted dog on the real street")
 check(g.venues.pastimes.walk==pets.street and pets.actor==pets.street.pup,"one original sampler and actor")
 var ok=await _visit()
 check(ok==true,"doorstep visit and free re-entry")
 if ok:await _games()
 if lights.opened:lights.release(g)
 check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"valid save after both activities")
 var porch=friends.container
 var dog=pets.actor
 var group=pets.group
 var original=pets.street.original
 f.close(g)
 await process_frame
 check(not is_instance_valid(porch) and not is_instance_valid(group) and not is_instance_valid(dog),"stage and all actors gone")
 check(g.venues.pastimes.walk==original,"original mileage sampler restored")
 g.queue_free()
 for i in 4:await process_frame
 if errors.found:
  failed+=1
  printerr("FAIL script or shader errors")
 OS.remove_logger(errors)
 print("Bay32 companions: ",checks," checks, failures=",failed)
 quit(mini(1,failed))

func _one(name_):
 return f.stage.find_children(name_+"*","Node3D",true,false).size()==1

func _step(count):
 for i in count:g._process(.04)

func _open(which):
 await tap(C+"menu")
 await tap(C+"bay32")
 await tap(C+which)
 check(f.mode==which,"clock opens "+which)

func _indoor(op,value):
 await frame()
 for item in lights.desk.game.hot:
  if item[1]!=op or item[2]!=value:continue
  var p=lights.origin(g)+Vector2(0,50)+item[0].get_center()
  check(Rect2(Vector2.ZERO,g.view).has_point(p),"indoor action "+op)
  touch(2,p,true)
  touch(2,p,false)
  return
 check(false,"missing indoor action "+op)

func _cancel(cmd):
 await frame()
 for pair in g.hitboxes:
  if pair[1]!=cmd:continue
  var point=pair[0].get_center()
  touch(3,point,true)
  var e=InputEventScreenTouch.new()
  e.index=3
  e.position=point
  e.canceled=true
  g._input(e)
  touch(3,point,false)
  check(g.tap_id<0 and g.pressed_on=="","cleared canceled "+cmd)
  return
 check(false,"missing "+cmd+" to cancel")

func _photo(label):
 if not visual:return
 for i in 3:await frame()
 var image=root.get_texture().get_image()
 var size=DisplayServer.window_get_size()
 var path=OS.get_environment("HOME").path_join("%dx%d-%s.jpg"%[size.x,size.y,label])
 check(image!=null and image.save_jpg(path,.96)==OK,"render "+label)

func _visit():
 var time=g.s.time
 await _open("address")
 if f.mode!="address":return false
 await tap(C+"address:language")
 await tap(C+"address:select:20")
 await tap(C+"address:select:1")
 check(friends.directory.rows.size()==19 and not friends.directory.rows.has(16) and friends.who==1,"all adult contacts")
 await _photo("contacts")
 await _cancel(C+"address:go:1")
 check(f.mode=="address" and f.guide.destination<0,"canceled route")
 await tap(C+"address:go:1")
 check(friends.routing==1 and "Mia" in f.companions.route_label(g,f) and not f.guide.enter_on_arrival,"route to Mia")
 var target=friends.address(g,1).target
 var dog=Family.H.dog(g.s)
 var total=dog.meters
 var bond=dog.bond
 var single=true
 # Pastimes samples just before Coast moves each frame.
 for i in 1300:
  if friends.routing<0:break
  var before=f.point
  g._process(.065)
  if absf(dog.meters-minf(50.,total))>.002:single=false
  total+=before.distance_to(f.point)
 _step(14)
 check(single and total>1. and absf(dog.meters-minf(50.,total))<.002,"one mileage update for each step to Mia")
 var reward=1 if total>=50. else 0
 check(dog.bond==bond+4*reward and g.s.today.count("I took my dog for a walk.")==reward,"no duplicate reward")
 await frame()
 var cmd=f.action(g)
 check(f.point.distance_to(target)<.35 and cmd.begins_with("address:bell:"),"true door, bell wins over pet")
 check(g.hitboxes.size()==2 and g.s.time==time,"one action and clock")
 if not cmd.begins_with("address:bell:"):return false
 var door=f.point
 await tap(C+cmd)
 _step(25)
 check(friends.answer.get("ok",false) and friends.porches.responding and not pets.snapshot().visible,"one host at the door")
 await _photo("bell")
 await tap(C+"address:intent:0")
 await _cancel(C+"address:enter")
 check(g.s.time==time and not lights.opened,"canceled visit spends nothing")
 await tap(C+"address:enter")
 check(lights.opened and lights.desk.key=="calls" and Calls.active(g.s)==1 and g.s.time==time+30,"original House Visit charged once")
 if not lights.opened:return false
 var until=Calls.read(g.s).until
 await tap(lights.C+"back")
 _step(5)
 check(f.point==door and pets.snapshot().visible and _one("WalkingPuppy"),"same doorstep and pet after return")
 await tap(C+f.action(g))
 if friends.panel=="units":await tap(C+"address:ring:1")
 await tap(C+"address:intent:1")
 await tap(C+"address:enter")
 check(lights.opened and Calls.read(g.s).until==until and g.s.time==time+30,"two-hour visit window reused")
 if not lights.opened:return false
 await tap(lights.C+"back")
 return f.point==door

func _games():
 # Fixture only moves the player. All actions go through the stock UI.
 var cmd=""
 for p in [Vector2(-54,9),Vector2(-15,10),Vector2(8.8,-46),Vector2(8.1,-12)]:
  f.point=p
  f.heading=0.
  f.stage.orbit=.33
  f.stage.elevation=.32
  f.stage.zoom=4.
  f.stage.update(0.,p,f.heading,false,true)
  _step(12)
  await frame()
  cmd=f.action(g)
  if cmd.begins_with("pets:"):break
 check(cmd.begins_with("pets:") and g.hitboxes.size()==2 and f.primary(g)=="","single pet action on a quiet street")
 if cmd.begins_with("pets:"):
  var d=pets.snapshot()
  var screen=f.stage.cam.unproject_position(d.mouth.lerp(d.crown,.53))*g.view/Vector2(f.stage.viewport.size)
  touch(5,screen,true)
  drag(5,screen+Vector2(75,5))
  touch(5,screen,false)
  check(not pets.play.busy and f.next_point==null,"drag off the dog cancels the press")
  touch(5,screen,true)
  touch(5,screen,false)
  check(pets.play.busy and f.next_point==null,"tap model to pet it without also walking")
  _step(95)
 f.point=LAWN
 f.heading=0.
 f.stage.orbit=.33
 f.stage.elevation=.32
 f.stage.zoom=4.
 f.stage.update(0.,f.point,f.heading,false,true)
 _step(12)
 var distance=Family.H.dog(g.s).meters
 await _open("pets")
 await _photo("pet-menu")
 await _cancel(C+"pets:fetch")
 check(f.mode=="pets" and not pets.snapshot().ball,"cancel throw before release")
 await tap(C+"pets:stay")
 _step(6)
 await _open("pets")
 var held=pets.snapshot()
 _step(20)
 check(held.visible and held.action=="stay" and held.age==pets.snapshot().age and held.pos==pets.snapshot().pos,"clock and sheet preserve Stay")
 await tap(C+"pets:follow")
 _step(10)
 await _open("pets")
 await tap(C+"pets:aim")
 await tap(C+"back")
 check(not f.companions.aiming and not pets.snapshot().ball,"cancel aim")
 await _open("pets")
 await tap(C+"pets:aim")
 _step(8)
 await frame()
 var target=LAWN+Vector2(0.,-2.75)
 var pixel=f.stage.cam.unproject_position(Vector3(target.x,.15,target.y))*g.view/Vector2(f.stage.viewport.size)
 touch(4,pixel,true)
 touch(4,pixel,false)
 check(not f.companions.aiming and pets.snapshot().ball and pets.snapshot().target.distance_to(target)<.1,"throw to chosen lawn spot")
 var carried=false
 for i in 200:
  _step(1)
  if not carried and pets.snapshot().action=="return":
   carried=true
   await _photo("fetch")
 check(carried and not pets.snapshot().ball and pets.snapshot().leashed,"retrieved and leashed")
 check(Family.H.dog(g.s).meters==distance,"no mileage while waiting for a ball")
 await _open("pets")
 await tap(C+"pets:lens")
 _step(3)
 check(f.companions.lens.portrait,"close-up lens")
 g.back()
 check(not f.companions.lens.portrait and f.mode=="walk","return to normal lens")
 await _open("pets")
 await tap(C+"pets:fetch")
 _step(8)
 check(pets.snapshot().ball,"second throw")
 g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 var paused=pets.snapshot()
 _step(6)
 check(not paused.ball and paused.age==pets.snapshot().age and f.companions.paused,"suspend and clear toy")
 g.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 await _open("pets")
 await tap(C+"pets:end")
 check(not pets.snapshot().visible and not Family.H.dog(g.s).follow,"end through My Puppy")
 await _open("pets")
 await tap(C+"pets:dog")
 _step(3)
 check(pets.snapshot().visible and Family.H.dog(g.s).follow and _one("WalkingPuppy"),"restart one existing dog")
 var old=pets.actor
 f.quality=0
 f.rebuild(g)
 _step(4)
 await process_frame
 check(not is_instance_valid(old) and _one("WalkingPuppy") and _one("AddressPorches") and pets.snapshot().visible,"graphics rebuild remounts once")

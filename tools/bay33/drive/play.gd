extends "res://tools/coast_stories_test.gd"

# Guest session. The inherited helper traverses the actual clock, Lights
# directory and Coast Motors buttons using ScreenTouch events.
const Module=preload("res://scripts/features/bay33/drive/main.gd")
const Roads=preload("res://scripts/features/coast_motor_roads.gd")
const BAY=Vector2(4.65,-57.5)
const DT=.05
var drive
var m
var flags=OS.get_cmdline_user_args()

class Lifecycle extends Node:
 var module
 func _notification(what):
  if module==null:return
  if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:module.suspend()
  if what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_WM_WINDOW_FOCUS_IN]:module.resume()

func launch():
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 if "--zh" in flags:g.toggle_language()
 drive=Module.new()
 drive.attach(g,g.venues.coast)
 m=g.venues.coast.motor
 var lifecycle=Lifecycle.new()
 lifecycle.module=drive
 g.add_child(lifecycle)

func boot():
 if "--smoke" not in flags or "--coast" not in flags:
  printerr("Use -- --smoke --coast for an isolated drive.")
  quit(2)
  return false
 if DisplayServer.get_name()=="headless":
  root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 seed(3313)
 await setup()
 if not check(g.testing and not g.slots and not g.sim.local and g.sim.is_solo() and g.language.path=="","isolated solo session"):
  quit(1)
  return false
 return true

func take_car(tune=false):
 if not await enter() or not await tap(C+"explore") or not await tap(C+"city") or not await tap(C+"drive"):return false
 if tune:
  if not await press("paint",2) or not await press("tune","eng") or not await press("tune","grip"):return false
 var before=[g.s.cash,g.s.time]
 if not await press("street"):return false
 await frame()
 check(before==[g.s.cash,g.s.time],"free pickup")
 return check(coast.mode=="motor" and m.driving and coast.stage.motor==m and not coast.stage.family.show_pair,"Drive in town")

func key(code,down=true):
 var e=InputEventKey.new()
 e.keycode=code
 e.pressed=down
 g._input(e)

func stroke(code):
 key(code)
 key(code,false)

func touch(op,index,pressed,canceled=false):
 var e=InputEventScreenTouch.new()
 e.index=index
 e.pressed=pressed
 e.canceled=canceled
 e.position=m.buttons(g)[op].get_center()
 g._input(e)

func button(op):
 touch(op,5,true)
 touch(op,5,false)

func advance(count):
 for i in count:g._process(DT)

func shot(_label):
 pass

# Only the original event path moves the car. Steer right across the spare
# lane after the crossing, unwind before the bollards and stop beyond the bay.
func route():
 var crossed=[]
 var start=coast.point
 var held={}
 var next_view=true
 for i in 620:
  var z=coast.point.y
  var v=m.speed
  var aim=atan2(BAY.x-coast.point.x,3.7) if z< -32. else 0.
  var error=coast.heading+clampf(aim,-.34,.34)
  var turn=error-.13*m.steer*absf(m.steer)
  var stop=z+62. < v*v/20.+.12
  var controls={KEY_W:v<(7.5 if z> -25. else 4.) and not stop,KEY_S:stop,KEY_D:turn>.018,KEY_A:turn<-.018}
  for k in controls:
   if controls[k]!=held.get(k,false):key(k,controls[k])
  held=controls
  advance(1)
  for row in [-18.,-48.]:
   if z>row and coast.point.y<=row:crossed.append(row)
  if next_view and z< -41.:
   next_view=false
   await shot("avenue")
  if stop and m.speed==0.:break
 for k in held:
  if held[k]:key(k,false)
 print("Drive route ",start," -> ",coast.point," yaw=",coast.heading," crossings=",crossed," metres=",m.metres," hint=",m.hint)
 if not check(crossed==[-18.,-48.] and absf(coast.point.x-BAY.x)<.27 and coast.point.y< -61. and m.speed==0. and not m.rules.docked,"two junctions, no credit for forward entry"):return false
 button("shift")
 if not check(m.rules.gear==-1,"reverse selected"):return false
 touch("go",7,true)
 for i in 100:
  advance(1)
  if coast.point.y>=BAY.y-.30:break
  if i==16:await shot("reverse")
 touch("go",7,false)
 key(KEY_S)
 advance(10)
 key(KEY_S,false)
 print("Drive bay ",coast.point," yaw=",coast.heading," metres=",m.metres," progress=",m.rules.progress)
 return check(m.rules.docked and m.rules.inside(coast.point,coast.heading) and m.speed==0.,"backed fully into the bay")

func service():
 var cash=g.s.cash
 for op in ["fuel","wash"]:
  button(op)
  if not check(m.service==op,"start "+op):return false
  advance(12 if op=="fuel" else 39)
  await shot(op)
  advance(72)
  cash-=12 if op=="fuel" else 8
  check(g.s.cash==cash and m.service=="","finish "+op+" once")
  check(m.rules.fuel==100 if op=="fuel" else m.rules.dirt==0.,"visible result of "+op)
 return check(m.rules.progress==7,"both services completed")

func leave_and_return():
 var parked_at=coast.point
 var coupe=m.car
 button("park")
 await frame()
 var spot=coast.point
 print("Drive walk ",spot)
 if not check(coast.mode=="walk" and not m.driving and coast.stage.family.show_pair and coast.stage.can_stand(spot,coast.heading) and not Roads.road(spot) and m.near(coast) and spot.x>6.39,"safe pavement by service station"):return false
 check(g.hitboxes.size()<=2,"one nearby action at most")
 await shot("walk")
 # A passer-by can claim the single action slot on the next tick. Use
 # the rendered action now, or fall back to the unchanged garage route.
 var nearby=g.hitboxes.filter(func(b):return b[1]==H+"drive")
 if not nearby.is_empty():
  var p=nearby[0][0].get_center()
  touch_at(p,true)
  touch_at(p,false)
 elif not await take_car():return false
 await frame()
 var cars=coast.stage.find_children("CoastCoupe*","Node3D",true,false)
 check(coast.mode=="motor" and m.driving and cars.size()==1 and cars[0]==coupe and m.car==coupe and parked_at.distance_to(coast.point)<.01,"same car in the same bay on re-entry")
 stroke(KEY_ESCAPE)
 await frame()
 return check(coast.mode=="walk" and not m.driving and coast.stage.can_stand(coast.point,coast.heading),"return on Esc")

func finish(label):
 drive.release()
 await unload()
 m=null
 drive=null
 coast=null
 host=null
 print(label," checks=",checks," failures=",failures)
 quit(mini(failures,1))

func run():
 if not await boot():return
 if not await take_car():
  await finish("Drive pickup")
  return
 if "--auto" in flags:
  check(await route() and await service() and await leave_and_return(),"complete round trip")
  await finish("Drive auto")
  return
 g.set_process(true)
 g.set_process_input(true)
 print("Drive | W accelerate, S brake, A/D steer, R shift, C view, F fuel, H wash, G bay assist, T recover, P walk")
 print("Head north past two junctions. Stop just beyond the service bay and reverse in.")

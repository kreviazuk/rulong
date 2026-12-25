extends "res://tools/coast_test.gd"

# An isolated player buys one bicycle. Only the initial street position is
# staged. All trips, venue actions and mode changes go through touch input.
const WEST=Vector2(44.,-13.8)
const EAST=Vector2(56.,-15.9)
const OUT="res://output/coast_0214/"

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 slot="user://qa-coast-travel-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):
   quit(2)
   return
 await launch(false)
 var cash=g.s.cash
 await tour_street()
 check(g.sim.valid(g.s) and g.s.bike and g.s.cash==cash-180,"valid life with one bike")
 g.sim.local=true
 g.sim.save()
 g.sim.local=false
 check(g.sim.saved and g.sim.path==slot,"save this test only")
 await unload()
 await launch(true)
 check(g.sim.source=="primary" and g.s.bike and g.s.cash==cash-180,"owned bicycle after reload")
 check_style("bike")
 await choose("walk")
 await choose("bike")
 check(g.s.cash==cash-180,"no purchase on remount")
 await unload()
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):DirAccess.open("user://").remove(slot+suffix)
 print("Coast travel tests: ",checks," checks, failures=",failed)
 quit(mini(1,failed))

func launch(resume):
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(resume,slot)
 g.sim.local=false
 if not resume:g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 f=g.venues.coast
 f.open(g)
 await frame()
 check(g.sim.is_solo() and g.testing and g.sim.path==slot,"isolated life")

func unload():
 if f.active:f.close(g)
 g.queue_free()
 for i in 3:await process_frame

func snap(label):
 if not visual:return
 await frame()
 check(root.get_texture().get_image().save_png(OUT+label+".png")==OK,"capture "+label)

func check_style(style):
 var rig=f.stage.family
 var riding=style=="bike"
 check(f.mode=="walk" and f.stage.travel==style and rig.travel_style==style,"travel mode "+style)
 check(g.cycling()==riding and (rig.cycle!=null and rig.cycle.visible)==riding,"bike visibility "+style)
 var ids=g.hitboxes.map(func(b):return b[1])
 check(ids.size()<=2 and C+"menu" in ids and C+"bike" not in ids,"uncluttered "+style+" HUD")

func choose(style):
 await tap(C+"menu")
 await tap(C+style)
 await frame()
 check_style(style)

func travel_to(target,speed):
 var stage=f.stage
 var origin=g.joy_origin()
 touch(2,origin,true)
 var clear=g.joystick_id==2
 var start=f.point
 var dt_total=0.
 for step in 120:
  var diff=target-f.point
  if diff.length()<.001:break
  var dt=minf(.05,diff.length()/speed)
  drag(2,origin+diff.normalized().rotated(stage.angle)*43.)
  g._process(dt)
  dt_total+=dt
  if f.stage!=stage or not stage.can_stand(f.point,f.heading) or not stage.cam.position.is_finite():
   clear=false
   break
 touch(2,origin,false)
 check(clear and f.point.distance_to(target)<.01,"uninterrupted joystick to "+str(target))
 var measured=start.distance_to(f.point)/maxf(.001,dt_total)
 check(absf(measured-speed)<.01,"speed expected %.2f actual %.3f"%[speed,measured])

func tour_street():
 f.point=WEST
 f.heading=-PI*.5
 f.stage.orbit=f.heading
 f.stage.elevation=.26
 f.stage.zoom=6.
 f.stage.update(0.,f.point,f.heading,false,true)
 await frame()
 check(not g.s.bike and not g.cycling(),"no bike on day one")
 check_style("walk")
 travel_to(EAST,2.68)
 await choose("run")
 travel_to(WEST,4.5)
 travel_to(EAST,4.5)
 var door=f.stage.district.door(7)
 travel_to(door,4.5)
 check(f.primary(g)=="door:7","garage on foot")
 await tap(C+"door:7")
 check(g.page=="site" and g.room==7 and not f.active,"enter garage")
 if g.room!=7:return
 var cash=g.s.cash
 await tap("site_more")
 await tap("buy:3")
 check(g.page=="result" and g.s.bike and not g.cycling() and g.s.cash==cash-180,"buy exactly once, never ride indoors")
 await tap("resultback")
 await tap("leave")
 check(f.active and f.point.distance_to(door)<.2,"same garage doorstep")
 if not f.active:return
 await frame()
 check_style("bike")
 travel_to(EAST,6.7)
 travel_to(WEST,6.7)
 await snap("ride_west")
 await choose("walk")
 check(g.s.bike and not g.s.ride_on,"park without losing bike")
 await choose("bike")
 travel_to(EAST,6.7)
 await tap(C+"menu")
 await snap("travel_menu")
 await tap(C+"settings")
 for level in [0,2,1]:
  await tap(C+"level:"+str(level))
  var rig=f.stage.family
  check(f.stage.quality==level and rig.travel_style=="bike" and rig.cycle.visible and f.point.distance_to(EAST)<.01,"rebuild while riding "+str(level))
 await tap(C+"back")
 await frame()
 check_style("bike")
 travel_to(door,6.7)
 await tap(C+"door:7")
 check(g.room==7 and not g.cycling() and g.s.ride_on,"dismount on entry, keep preference")
 if g.room!=7:return
 await tap("site_more")
 await frame()
 var ids=g.hitboxes.map(func(b):return b[1])
 check("buy:3" not in ids and "status" in ids,"owned bike replaces purchase")
 await tap("site_more")
 await tap("leave")
 await frame()
 check(f.active and f.point.distance_to(door)<.2 and g.s.cash==cash-180,"resume at garage with unchanged cash")
 if f.active:check_style("bike")

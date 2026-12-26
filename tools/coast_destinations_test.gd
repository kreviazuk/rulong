extends "res://tools/coast_stories_test.gd"

func walk_to(op,id=null):
 if not await press(op,id):return false
 var scene=host.desk.game.world
 for n in 210:
  if scene.trail.is_empty():break
  g._process(.05)
 for n in 14:g._process(.05)
 return check(scene.trail.is_empty() and scene.free_point(scene.point),"arrival "+str(id))

func journey(dst):
 var t=g.s.time
 for b in [["go",dst],["bag",1],["bag",2],["sec",0],["seat",dst],["fly",0]]:
  if not await press(b[0],b[1]):return false
 var h=host.desk
 var w=h.game.world
 if not check(w and w.viewport.own_world_3d and w.hero.actor.body.visible,"private scene"):return false
 var pad=host.origin(g)+Vector2(87,404)
 var origin=w.point
 touch_at(pad+Vector2(49,0),true)
 for i in 5:g._process(.05)
 touch_at(pad,false)
 if not check(w.point.x>origin.x and not w.stick,"free joystick"):return false
 var first=[0,0,1][dst]
 if not await walk_to("lead",first):return false
 await capture(["springs","farm","snow"][dst])
 if not await press("s1",first):return false
 for j in 3:
  if not await walk_to("follow"):return false
  if not await press("stop",j):return false
  if not check(h.data.step==j+1,"step"):return false
  if j==0 and dst==1:
   if not await tap(C+"back") or not await tap(C+"back"):return false
   if not await tap(C+"trips"):return false
   h=host.desk
   if not check(h.data.step==1 and h.game.strolling,"resume trail"):return false
  if j==1:await capture(["yuzu","lamb","ski"][dst])
 if not await walk_to("lead",3+dst):return false
 await capture(["milk","hay","snowman"][dst])
 if not await press("s2",dst):return false
 if not check(h.game.world==null and h.data.sp[dst]==1 and g.s.time==t+50,"release and stamp"):return false
 return await press("home",0)

func island():
 if not await press("buy") or not await press("walk"):return false
 var h=host.desk
 var w=h.game.world
 if not check(w and w.nearest()==12,"reception"):return false
 if not await press("arrive",12) or not await press("guest",0):return false
 if not check(w.escort==0,"escort"):return false
 if not await press("route") or not await walk_to("map",1):return false
 await capture("guest")
 if not await press("arrive",1) or not await press("check"):return false
 if not check(h.data.sales.size()==1 and w.escort<0,"guest checked in"):return false
 if not await press("cancel"):return false
 for plot in [[0,2],[6,7],[7,8],[8,5],[9,6],[10,1]]:
  var i=plot[0]
  if not await press("route") or not await walk_to("map",i):return false
  var mesh=w.scenery[i].mesh
  if not await press("arrive",i) or not await press("plan",plot[1]) or not await press("confirm"):return false
  if not check(w.scenery[i].mesh!=mesh and h.data.lots[i]==10+plot[1],"rebuilt site"):return false
 if not await press("angle"):return false
 for n in 25:g._process(.05)
 await capture("island")
 if not await press("angle") or not await press("route") or not await walk_to("map",2):return false
 var time=g.s.time
 if not await press("visit") or not await press("visit"):return false
 if not check(g.s.time==time+10,"one tea break"):return false
 await capture("teahouse")
 if not await press("desk"):return false
 if not check(w.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"hidden view off"):return false
 var token=weakref(w.viewport)
 if not await tap(C+"back"):return false
 await frame()
 return check(not is_instance_valid(token.get_ref()),"released viewport")

func exercise():
 await setup()
 g.s.cash=5000
 if not await enter() or not await tap(C+"explore") or not await tap(C+"city") or not await tap(C+"trips"):return false
 for i in 3:
  if not await journey(i):return false
 if not await tap(C+"back") or not await tap(C+"city") or not await tap(C+"islet"):return false
 if not await island():return false
 g.sim.save()
 host.release(g)
 coast=null
 host=null
 await unload()
 await setup()
 return check(g.sim.source=="primary" and g.sim.valid(g.s) and g.s.extensions.lights.trips.tr==3 and g.s.extensions.lights.islet.use[0]==1,"cold restart")

func run():
 var flags=OS.get_cmdline_user_args()
 if not ("--smoke" in flags and "--coast" in flags):
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 out="user://destinations_tablet/" if "--tablet" in flags else "user://destinations/"
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 visual="--visual" in flags
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
 check(await exercise(),"destinations")
 coast=null
 host=null
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast destinations: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

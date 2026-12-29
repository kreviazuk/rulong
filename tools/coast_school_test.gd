extends "res://tools/coast_hearth_test.gd"
const S=preload("res://scripts/features/lights/school_book.gd")

func select_bag(key,idx=0):
 await frame()
 for b in host.desk.game.hot:
  if b[1]==key and b[2]==idx:
   var p=b[0].get_center()
   click(p.x,p.y)
   return true
 return check(false,"missing "+str([key,idx]))

func school_setup():
 if not await enter() or not await tap(C+"explore") or not await tap(C+"childhood"):return false
 return await select_bag("school")

func walk_school():
 if not family_setup() or not await school_setup():return false
 await capture("bag")
 var s=coast.stroll
 var k=S.child(g.s,"Sky")
 var tag=S.lesson(g.s,k)
 if not await select_bag("pack",tag):return false
 var before=coast.point
 if not await select_bag("depart"):return false
 check(s.school and s.site==6 and coast.guide.destination==6 and coast.point==before,"on foot")
 for i in 95:g._process(.066)
 if not check(s.school and s.pupil.child and s.pupil.child.body.visible and s.pupil.adult==null,"child only"):return false
 check(coast.point.distance_to(before)>5.,"actual route")
 await capture("walking")
 if not await tap(H+"stop"):return false
 if not check(coast.primary(g)=="walk_resume","take over with stick"):return false
 if not await tap(H+"lead:1") or not await tap(H+"walk_resume"):return false
 for i in 22:g._process(.066)
 check(coast.stage.family.walk_leader==s.pupil.child,"child leads")
 await capture("leading")
 if not await tap(H+"menu"):return false
 check(not s.active() and not s.pupil.child and not coast.stage.family.walk_leader,"pause releases rig")
 g.back()
 g.sim.save()
 await unload()
 await setup()
 if not await school_setup():return false
 coast.point=Vector2(-21.5,-77.)
 if not await select_bag("depart"):return false
 s=coast.stroll
 check(not s.school and not coast.stage.family.walk_leader and coast.guide.story=="coast:school:Sky","child waits on shore")
 for i in 550:
  if s.school:break
  g._process(.062)
 if not check(s.school and not coast.stage.swim.wet(coast.point) and s.leader==1,"leader saved and joins on dry land"):return false
 for i in 3900:
  if coast.mode=="stroll":break
  if coast.mode=="walk" and coast.guide.destination<0:break
  g._process(.066)
 if not check(coast.mode=="stroll" and s.school and s.near(coast) and s.site==6,"school gate "+str(coast.point)):return false
 await capture("gate")
 check(s.pupil.child.body.visible and coast.stage.cam.is_position_in_frustum(s.pupil.child.body.position+Vector3.UP),"child at gate")
 var progress=S.today(g.s,"Sky")
 check(progress[2]==12 and progress[3]==12,"both completed relay "+str(progress))
 var t=g.s.time
 if not await tap(H+"walk_a"):return false
 g.activate(H+"walk_b")
 check(g.s.time==t+10 and S.profile(g.s,"Sky").log.size()==1,"one reward")
 await capture("goodbye")
 if not await tap(H+"walk_close"):return false
 check(not s.active() and g.sim.valid(g.s),"back on street")
 g.sim.sleep_at(3)
 if not await school_setup():return false
 await capture("reply")
 return true

func exercise():
 out="res://output/school_tablet/" if "--tablet" in OS.get_cmdline_user_args() else "res://output/school/"
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
 await setup()
 if not await kitchen_session():return false
 return await walk_school()

func cooking_tap(game,n):
 await frame()
 for btn in game.kitchen.hot:
  if btn[1]==n:
   var p=btn[0].get_center()
   click(p.x,p.y)
   return true
 return check(false,"missing cooking action "+str(n))

func cooked(game,part):
 for i in 390:
  g._process(.042)
  if game.mode!="kitchen":return check(false,"left kitchen")
  var pan=game.kitchen
  if part==4 and pan.served:return true
  if part<4 and not pan.until and pan.action==part and game.world.visual.me.pose=="work":return true
 return check(false,"stage "+str(part))

func meal(op):
 var game=host.desk.game
 if not await aim(6) or not await press("cook",op):return false
 if not check(game.mode=="kitchen","hands-on cooking"):return false
 for part in 4:
  if not cooked(game,part):return false
  var station=game.stage.kitchens.get(6)
  if not check(station and station.node.visible and not game.stage.furniture[6].visible,"3D worktop"):return false
  var grip=station.grip
  for i in 6:g._process(.04)
  check(grip.distance_to(station.grip)>.0001,"hand motion")
  if part==2:game.kitchen.clock=0.
  if op=="3" or part==2:await capture(("cake_" if op=="bake" else "")+["prep","stir","heat","garnish"][part])
  if part==2:game.kitchen.clock=0.
  if not await cooking_tap(game,0):return false
  if part==1:
   if not await cooking_tap(game,1) or not await cooking_tap(game,2):return false
 if not cooked(game,4):return false
 await capture("cake" if op=="bake" else "soup")
 check(game.stage.kitchens[6].tools.finished.visible,"finished food visible")
 return await cooking_tap(game,-1)

func kitchen_session():
 if not await hub() or not await press("buy") or not await press("speed",0):return false
 g.s.meals=3
 if not await meal("3") or not await meal("bake"):return false
 if not check(g.s.meals==1 and g.sim.valid(g.s),"settled two dishes"):return false
 if not await tap(C+"back") or not await tap(C+"back"):return false
 g.back()
 return true

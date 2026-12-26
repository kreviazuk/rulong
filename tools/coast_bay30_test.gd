extends "res://tools/coast_bay29_test.gd"

func arcades():
 if not await enter() or not await tap(C+"explore") or not await tap(C+"lanes"):return false
 var games=host.desk.game
 for i in 3:
  click(156+i*322,177)
  await frame()
  if i==0:
   click(267,95)
   click(822,404)
  if i==2:click(590,311)
  var play=games.cabinet
  for n in 11:g._process(.04)
  await capture(["bowling","hoops","moles"][i])
  if not check(is_instance_valid(games.stage.camera) and games.stage.room.get_child_count()>4,"3D cabinet "+str(i)):return false
  if i==0:
   if not check(games.stage.players.size()==2,"two players on the lane"):return false
   for attempt in 2:
    host.desk.event("down",play.BALL)
    host.desk.event("up",play.BALL+Vector2(0,-177))
    for n in 120:
     g._process(.04)
     if play.phase in ["aim","watch"]:break
    if play.turn:break
   if not check(play.phase=="watch","guest steps up"):return false
   for n in 7:g._process(.04)
   await capture("guest_bowls")
   for n in 14:g._process(.04)
   await frame()
   if not check(play.phase=="flight" and games.stage.nodes.guest.position.z< -1.,"companion ball follows simulation"):return false
   await capture("rolling")
  if i==1:
   host.desk.event("down",play.START)
   host.desk.event("move",play.START+Vector2(178,-175))
   await capture("aim")
   host.desk.event("up",play.START+Vector2(178,-175))
   for n in 6:g._process(.04)
   await frame()
   if not check(games.stage.nodes.orange.position.x> -6.,"shot moves in scene"):return false
  if i==2:
   var id=play.holes.keys()[0]
   click(play.center(id).x,play.center(id).y)
   if not check(play.hits>0,"hit a visible mole"):return false
  var old=games.stage.view
  host.suspend()
  click(359,308)
  await frame()
  await frame()
  if not check(games.mode=="lobby" and not is_instance_valid(old),"release cabinet"):return false
 return await tap(C+"back") and await tap(C+"city")

func outdoors():
 if not await tap(C+"ranch"):return false
 if not await press("brush"):return false
 for i in 3:
  if i==1:await capture("groom")
  if not await press("spot",i):return false
 if not await press("race"):return false
 var r=host.desk.game
 for n in 140:
  if r.distance>507:break
  g._process(.05)
 if not await press("jump"):return false
 for n in 9:g._process(.05)
 await capture("jump")
 if not check(r.cleared>0 and r.stage.nodes[2].position.y>1.1,"cleared the fence in 3D"):return false
 host.suspend()
 if not await press("home") or not await directory():return false
 if not await tap(C+"marina") or not await press("cast"):return false
 var sea=host.desk.game
 for n in 60:
  if sea.st.m=="bite":break
  g._process(.05)
 await capture("bite")
 if not await press("hook"):return false
 await capture("reel")
 if not check(sea.stage.nodes[int(sea.st.id)].visible,"fish on the line"):return false
 if not await press("cancel"):return false
 return await directory()

func exercise():
 await setup()
 g.s.cash=12000
 if not await arcades() or not await outdoors():return false
 if not await sports() or not await explore_more():return false
 return check(g.sim.valid(g.s),"combined save")
func run():
 var flags=OS.get_cmdline_user_args()
 if not ("--smoke" in flags and "--coast" in flags):
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 out="res://output/bay30_tablet/" if "--tablet" in flags else "res://output/bay30/"
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 visual="--visual" in flags
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
 check(await exercise(),"around town")
 coast=null
 host=null
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast 0.30: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

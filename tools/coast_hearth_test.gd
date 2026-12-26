extends "res://tools/coast_walk_test.gd"

const F="screen/festival/"
const B=preload("res://scripts/features/lights/hearth_book.gd")

func press(op,v=null):
 await frame()
 var game=host.desk.game
 for b in game.panel.hot:
  if b[1]!=op or b[2]!=v:continue
  var p=b[0].get_center()
  if not check(Rect2(0,0,1000,450).encloses(b[0]),"inside "+str(op)):return false
  click(p.x,p.y)
  return true
 return check(false,str(op)+" "+str(v)+" not found in "+game.mode)

func aim(i):
 await frame()
 var stage=host.desk.game.stage
 var hit=stage.project(i)
 for dy in [-9,-18,-3,1,-25,5]:
  for dx in [0,10,-10,16,-16]:
   var p=hit+Vector2(dx,dy)
   if stage.furniture_at(p)==i and stage.actor_at(p)=="":
    click(p.x,p.y+43)
    return true
 return check(false,"could not reach furniture "+str(i))

func hub():
 if not await enter():return false
 await capture("directory")
 if not await tap(C+"hearth"):return false
 return check(host.desk.key=="hearth","3D home opens")

func check_auction():
 if not await tap(C+"clubs"):return false
 click(326,243)
 click(602,386)
 var f=g.venues.festival
 if not check(f.id=="auction","open auction"):return false
 click(805,399)
 if not check(f.stage.done and f.stage.data.cash==535,"withdraw keeps ticket help"):return false
 if not await tap(F+"lobby"):return false
 var old=g.s.cash
 click(780,383)
 if not check(g.s.cash==old and not host.desk.game.ready(host.desk),"no participation bonus for withdrawing"):return false
 return await tap(C+"back")

func tour_family():
 if not await tap(C+"kids"):return false
 click(620,369)
 await capture("school")
 click(875,121)
 if not await tap(C+"back"):return false
 if not await tap(C+"business"):return false
 click(100,191)
 click(620,275)
 await capture("bake")
 click(80,34)
 click(245,102)
 click(311,194)
 click(620,275)
 await capture("studio")
 click(80,34)
 click(565,102)
 click(311,194)
 click(620,275)
 await capture("race")
 click(569,35)
 await capture("rentals")
 return await tap(C+"back")

func exercise():
 await setup()
 if not await hub():return false
 var game=host.desk.game
 if not check(game.mode=="welcome" and game.world.members.size()==1,"no fake family"):return false
 await capture("preview")
 if not await press("buy"):return false
 if not check(game.world.plan.owned and g.s.cash==320 and g.sim.valid(g.s),"one purchase"):return false
 if not await press("speed",0):return false
 await capture("home")
 if not await aim(7):return false
 if not await press("queue","supply"):return false
 if not await aim(6):return false
 if not await press("queue","3"):return false
 await capture("queue")
 if not check(game.current(host.desk).queue.size()==2,"touch queue"):return false
 var now=g.s.time
 for t in 24:g._process(.05)
 if not check(now==g.s.time,"clock pause"):return false
 if not await press("speed",2):return false
 for t in 37:g._process(.05)
 if not await press("speed",0):return false
 if not check(game.current(host.desk).queue.size()>0,"pending queue"):return false
 if not await tap(C+"back") or not await tap(C+"back"):return false
 if not check(host.desk.key=="" and game.stage.viewport==null,"release on exit"):return false
 if not await check_auction():return false
 g.sim.save()
 await unload()
 await setup()
 if not await tap(H+"menu"):return false
 await capture("shortcut")
 if not await tap(H+"hearth_fast"):return false
 if not check(host.desk.key=="hearth","fast way to resume"):return false
 game=host.desk.game
 if not check(g.sim.source=="primary" and game.current(host.desk).queue.size()>0 and host.desk.data.speed==0,"restore interrupted cooking"):return false
 if not await press("speed",4):return false
 for t in 160:g._process(.05)
 if not check(g.s.meals==2 and game.current(host.desk).queue.is_empty() and g.s.cash==308,"groceries and dinner once"):return false
 if not await press("speed",0) or not await press("go","pet") or not await press("adopt",true):return false
 await capture("cat")
 if not await press("back") or not await press("go","edit") or not await press("theme") or not await press("go","paint"):return false
 if not await press("page",3) or not await press("brush",25):return false
 await capture("decor")
 var cell=game.stage.project(47)
 click(cell.x,cell.y+43)
 if not check(game.world.plan.cells[47][1]==25,"install toy box "+host.desk.message):return false
 if not await press("turn") or not await press("upgrade"):return false
 await capture("upgrade")
 if not await press("plan"):return false
 if not check(host.desk.key=="build" and host.desk.game.plan.cells[47][1]==25 and game.suspended,"shared blueprint"):return false
 if not await tap(C+"back"):return false
 if not check(host.desk.game==game and not game.suspended,"back from blueprint"):return false
 if not await press("visit",-1):return false
 await capture("door")
 if not check(host.desk.key=="visits","visits"):return false
 click(220,41)
 click(93,104)
 await capture("social")
 click(644,376)
 if not check(g.page==g.venues.festival.PAGE and g.venues.festival.stage.game.friend==1,"Mia pairs up"):return false
 await capture("ghost")
 if not await tap(F+"pause") or not await tap(F+"lobby"):return false
 if not await tap(C+"back"):return false
 if not check(host.desk.key=="hearth" and not game.suspended,"resume after a visit"):return false
 if not await tap(C+"back") or not await tap(C+"back"):return false
 if not await tap("back"):return false
 if not family_setup():return false
 if not await hub():return false
 game=host.desk.game
 if not check(game.world.members.size()==3,"whole household"):return false
 # Invite Alex to join the others in the garden.
 if not await press("speed",1):return false
 var spot=game.stage.project(49)
 click(spot.x,spot.y+43)
 for j in 57:g._process(.05)
 if not await press("speed",0):return false
 if not check(game.current(host.desk).cell==49,"walk over to family by touching empty ground"):return false
 if not await press("select","cSky"):return false
 if not await press("focus"):return false
 for j in 18:g._process(.05)
 await capture("family")
 if not await press("go","profile"):return false
 await capture("profile")
 if not await press("go","trait"):return false
 await capture("traits")
 if not await press("trait",6) or not await press("back"):return false
 if not await press("focus"):return false
 if not await press("select","me") or not await press("go","family"):return false
 if not await press("mate","cSky"):return false
 await capture("hug")
 if not await press("pairs","cSky"):return false
 var pairs=game.pairs
 var start_at=g.s.time
 var first=pairs.deck[0]
 var miss=0
 for i in 12:
  if pairs.deck[i]!=first:
   miss=i
   break
 for i in [0,miss]:
  var pt=pairs.rect(i).get_center()
  click(pt.x,pt.y)
 await capture("pairs")
 var other_turn=false
 for j in 1700:
  if pairs.done:break
  if pairs.turn==0 and pairs.exposed.is_empty():
   var open=pairs.claimed.find(-1)
   var twin=pairs.deck.find(pairs.deck[open],open+1)
   for i in [open,twin]:
    var pt=pairs.rect(i).get_center()
    click(pt.x,pt.y)
  if pairs.turn==1:other_turn=true
  g._process(.05)
 if not check(other_turn and pairs.done and pairs.points[0]+pairs.points[1]==6 and g.s.time==start_at+20,"family memory game"):return false
 await capture("result")
 click(817,381)
 if not await press("go","family") or not await press("mate","cSky"):return false
 var before=B.Kids.bond(g.s,"Sky")
 if not await press("friend","hug") or not await press("speed",2):return false
 for t in 100:g._process(.05)
 if not check(B.Kids.bond(g.s,"Sky")>before,"child affection"):return false
 await capture("together")
 if not await press("back") or not await press("floor",1):return false
 await capture("upstairs")
 if not await press("floor",2):return false
 await capture("cellar")
 if not await press("floor",0) or not await press("speed",0):return false
 g.sim.advance(1185-int(g.s.time))
 await capture("night")
 if not await press("go","sleep") or not await press("sleep"):return false
 if not await tap(C+"back") or not await tour_family():return false
 if not await tap(C+"back"):return false
 g.back()
 if not check(coast.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"street resumed"):return false
 return check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"valid household")

func run():
 out="res://output/hearth/"
 var flags=OS.get_cmdline_user_args()
 if not ("--smoke" in flags and "--coast" in flags):
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 visual="--visual" in flags
 if "--tablet" in flags:out="res://output/hearth_tablet/"
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
 check(await exercise(),"home session")
 coast=null
 host=null
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast hearth: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

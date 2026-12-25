extends "res://tools/visit_test.gd"

const K=preload("res://scripts/features/bay_game_book.gd")
const C="screen/bay_games/"
const DEST="res://output/bay_games/"
var games
var seat

func photo(label):
 if not visual:return
 for i in 2:await frame()
 var im=root.get_texture().get_image()
 check(im!=null and im.save_png(DEST+label+".png")==OK,"capture "+label)

func taps(ids):
 for id in ids:
  if not await tap(id):return false
 return true

func start_town():
 launch()
 games=g.venues.bay_games
 g.s.pace=false
 await frame()

func route():
 if not await tap(H+"menu"):return false
 await photo("menu")
 games.open(g)
 if not check(g.page==g.venues.coast.PAGE and games.mode=="","no game in the time menu"):return false
 g.back()
 var inn=Life.KEY.find("inn")
 if not await walk_to_door(inn,"door:"+str(inn)):return false
 var v=g.venues.visit
 if not check(g.visit_free() and g.room==inn,"enter the existing lobby"):return false
 for step in 16:g._process(.06)
 await photo("lobby")
 if not await tap("visit_map"):return false
 await photo("guide")
 var i=v.floor_plan.stops.find_custom(func(row):return row.get("activity")=="bay_games")
 g.activate(v.C+"games")
 if not check(i>=0 and g.page==v.PAGE and v.focus<0,"cannot sit from the guide"):return false
 if not await tap(v.C+"go:"+str(i)) or not inspect_stop(v,i):return false
 seat=g.pos
 await photo("lounge")
 if not await tap(v.C+"games"):return false
 await photo("hub")
 return check(games.mode=="hub" and g.room==inn and v.at_game_table(g),"games at the inn table")

func board_game(kind):
 var before=g.s.duplicate(true)
 if not await tap(C+kind):return false
 var five=kind=="gomoku"
 if not await taps([C+"hard",C+"white",C+"tip"]):return false
 await photo(kind+"_setup")
 if not await tap(C+"start"):return false
 var b=games.board
 if not check(b.turn==1 and games.player==2,"ask opponent to start"):return false
 for i in 14:g._process(.06)
 check(b.turn==2 and b.last>=0,"AI moves")
 var ai=b.snapshot()
 if not await taps([C+"help",C+"back",C+"hint",C+"place"]):return false
 for i in 13:g._process(.06)
 if not await tap(C+"undo"):return false
 check(ai==b.snapshot(),"undo the full turn")
 if five:
  if not await tap("back"):return false
 elif not await taps([C+"help",C+"pause"]):return false
 var frozen=b.snapshot()
 for i in 10:g._process(.06)
 check(frozen==b.snapshot() and games.mode=="pause","pause freezes match")
 if not await tap(C+"abandon"):return false
 check(g.s==before,"abandon does not settle")
 if not await taps([C+kind,C+"black",C+"easy",C+"start"]):return false
 var first=112 if five else 19
 if not await tap(C+"cell:"+str(first)):return false
 check(b.last==-1 and games.selected==first,"preview only")
 if not await tap(C+"cell:"+str(first)):return false
 g.activate(C+"cell:"+str(first))
 check(b.last==first and b.turn==2,"no extra turn")
 if not five:check(b.flips==[27],"one disk changes color")
 var photographed=false
 for step in 480:
  if games.mode=="result":break
  if b.turn==games.player:
   g.activate(C+"hint")
   if not photographed and b.cells.count(1)+b.cells.count(2)>=(6 if five else 18):
    games.tick(g,.3)
    await photo(kind)
    photographed=true
   g.activate(C+"place")
  else:games.tick(g,1.)
 if not check(games.mode=="result" and b.winner>=0 and games.outcome!="","legal match to completion"):return false
 check(K.read(g.s,kind).played==1 and g.s.cash==before.cash and g.s.time==before.time+K.MINUTES[games.index],"one game charged in time only")
 check(g.sim.valid(g.s) and Life.LearningBook.has(g.s,"park-game-"+kind),"English and score recorded")
 var settled=g.s.duplicate(true)
 for op in ["undo","place","hint","cell:20","start"]:g.activate(C+op)
 check(settled==g.s,"no repeated settlement")
 await photo(kind+"_result")
 if not await tap(C+"review"):return false
 check(games.anim==0. and games.selected==-1,"review shows the final colors and no pending move")
 await photo(kind+"_review")
 if not await taps([C+"back",C+"again","back",C+"abandon"]):return false
 return check(g.s==settled and games.mode=="hub","rematch and quit")

func mahjong():
 seed(241228)
 if not await taps([C+"mahjong",C+"start",C+"mj:speed",C+"mj:hint"]):return false
 var m=games.mj
 check(m.selected>=0 and m.fast,"hint and fast mode")
 await photo("mahjong")
 if not await taps([C+"mj:discard",C+"help"]):return false
 var delay=m.delay
 for i in 8:g._process(.06)
 check(m.delay==delay,"pauses all other players")
 if not await tap(C+"back"):return false
 var photographed=false
 for i in 510:
  if m.outcome()!="":break
  if m.phase=="play" and m.turn==0:
   if m.can_win:g.activate(C+"mj:win")
   else:
    g.activate(C+"mj:hint")
    g.activate(C+"mj:discard")
  elif m.phase=="claim":
   if not photographed:
    await photo("claim")
    photographed=true
   g.activate(C+("mj:win" if m.options[0].kind=="win" else "mj:claim:0"))
  else:games.tick(g,1.)
 if not check(games.mode=="result" and games.outcome==m.outcome() and K.read(g.s,"mahjong").played==1,"four seats, one result"):return false
 if not await tap(C+"review"):return false
 await photo("mahjong_review")
 if not await taps([C+"back",C+"back"]):return false
 await photo("records")
 return true

func saves():
 var now=g.s.time
 var r=Life.new(true,slot,true)
 check(r.source=="primary" and r.valid(r.s) and r.s.time==now,"load actual save")
 for kind in K.KINDS:
  var record=K.read(r.s,kind)
  check(record.get("played")==1 and r.s.today.has("I played %s at the Harbor Inn."%K.NAMES[K.KINDS.find(kind)]),"separate ledger "+kind)
  for patch in [{"day":0},{"day":r.s.day+1},{"played":"1"},{"played":0},{"wins":2},{"draws":-1},{"won":-1}]:
   var broken=r.s.duplicate(true)
   broken.extensions[K.KEY][kind].merge(patch,true)
   check(not r.valid(broken),"invalid record "+str(patch))
 var family=Life.new(false)
 family.choose_start("family")
 check(K.valid(family.s) and K.finish(family,"gomoku","win").is_empty(),"family untouched")
 var solo=Life.new(false)
 solo.choose_start("solo")
 check(K.finish(solo,"not-a-game","win").is_empty() and K.finish(solo,"gomoku","pending").is_empty() and not solo.s.extensions.has(K.KEY),"old save unchanged")
 var xp=solo.s.xp
 for i in 2:K.finish(solo,"gomoku","win")
 check(solo.s.xp==xp+5 and K.read(solo.s,"gomoku").wins==2,"first win only")
 solo.s.time=1430
 var old=solo.s.duplicate(true)
 check(K.finish(solo,"gomoku","loss").is_empty() and old==solo.s,"avoid midnight truncation")
 check(solo.sleep_at(3),"next day")
 K.finish(solo,"gomoku","win")
 check(solo.s.xp==xp+10 and solo.valid(solo.s),"daily reward resets")
 if not await tap(C+"back"):return false
 if not check(g.visit_free() and g.pos==seat and g.hero.node.visible,"leave the table inside the inn"):return false
 if not await taps(["visit_use",g.venues.visit.C+"games",C+"mahjong"]):return false
 g.s.time=1420.
 if not await tap(C+"start"):return false
 check(games.mode=="setup","too late for mahjong")
 if not await taps([C+"back",C+"back"]):return false
 return await leave_store(Life.KEY.find("inn"))

func run():
 var args=OS.get_cmdline_user_args()
 if "--coast" not in args or "--smoke" not in args:
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 visual="--visual" in args
 if DisplayServer.get_name()=="headless":
  root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 print("Board game viewport: ",root.get_visible_rect().size)
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DEST))
 await start_town()
 if check(await route(),"arrive") and check(await board_game("gomoku"),"five") and check(await board_game("reversi"),"disks") and check(await mahjong(),"tiles"):
  check(await saves(),"progress and close")
 await unload()
 if visual:RenderingServer.force_draw(false)
 clean()
 print("Bay table: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)

extends "res://tools/visit_test.gd"

# --headless --audio-driver Dummy -s tools/coast_game_table_test.gd -- --coast --smoke
func lounge():
 var coast=g.venues.coast
 coast.point=coast.guide.goal(coast.stage.district,coast.guide.PARK)
 check(not coast.stage.has_node("BayGames") and coast.primary(g)!="games","no table or game prompt in the park")
 if not await tap(H+"menu"):return false
 await frame()
 check(not g.hitboxes.any(func(b):return b[1]==H+"games"),"no street menu shortcut")
 g.activate(H+"games")
 if not check(g.page==coast.PAGE and coast.mode=="menu","old shortcut is inert"):return false
 g.back()

 var inn=Life.KEY.find("inn")
 g.enter(inn)
 var v=g.venues.visit
 if not check(g.visit_free() and v.selected_room==inn,"inn lobby"):return false
 var plan=v.floor_plan
 var i=plan.stops.find_custom(func(row):return row.get("activity")=="bay_games")
 if not check(i==5 and plan.stops[i].zh=="Game lounge","lounge after the five original stops"):return false
 check(plan.blocked(plan.anchors[i]) and not plan.blocked(plan.targets[i]),"solid table and accessible seat")
 await frame()
 check(not g.hitboxes.any(func(b):return b[1]==v.C+"games"),"no lobby shortcut")
 var board=g.at(plan.anchors[i],.94)
 var pixel=g.cam.unproject_position(board)
 if not check(g.cam.is_position_in_frustum(board),"board in the initial view "+str(pixel)+" / "+str(g.view)):return false
 if not check(g.get_hit(pixel)=="","board clear of "+g.get_hit(pixel)):return false
 if not check(plan.picked(g.cam,pixel)==i,"board tap picked "+str(plan.picked(g.cam,pixel))+" at "+str(pixel)):return false
 touch_at(pixel,true)
 touch_at(pixel,false)
 if not check(v.dest==i and g.visit_free() and not v.from_guide,"tap the actual table to walk there"):return false
 if not inspect_stop(v,i):return false
 var seat=g.pos
 var time=g.s.time
 if not await tap(v.C+"games"):return false
 var games=g.venues.bay_games
 if not check(g.page==games.PAGE and games.mode=="hub" and v.active(),"play inside the inn"):return false
 g.back()
 await frame()
 if not check(g.visit_free() and g.hero.node.visible and g.pos.is_equal_approx(seat) and g.room==inn and g.s.time==time,"stand up at the same spot"):return false
 if not (await tap("visit_use")) or not inspect_stop(v,i):return false
 if not await tap(v.C+"resume"):return false
 v.walk(g,0)
 if not inspect_stop(v,0):return false
 await frame()
 check(not g.hitboxes.any(func(b):return b[1]==v.C+"games"),"no games at reception")
 g.activate(v.C+"games")
 if not check(g.page==v.PAGE and v.focus==0,"stale seat command rejected at the desk"):return false
 if not await tap(v.C+"resume"):return false
 return await leave_store(inn)

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 # macOS headless uses a square display even with --resolution 1000x500.
 if DisplayServer.get_name()=="headless" and "--square" not in args:
  root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 print("Lounge test viewport: ",root.get_visible_rect().size)
 g=load("res://main.tscn").instantiate()
 g.sim=Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 check(await lounge(),"inn lounge round trip")
 await unload()
 print("Bay game table: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

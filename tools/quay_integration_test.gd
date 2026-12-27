extends "res://tools/quay_hall_test.gd"

# Run with -- --smoke --coast [--visual] [--tablet]. Use the host suite's
# walker, touch input and cabinet rounds, with the actual bay and game loaders.
const CENTER=Vector2(500,225)
const MOVES={"Step left":"left","Step right":"right","Turn left":"turn_left",
 "Turn right":"turn_right","Zoom in":"zoom_in","Zoom out":"zoom_out"}

func run():
 await run_tour("quay_integration",false)

func quay_tour():
 if "--zh" in OS.get_cmdline_user_args():
  await tap(C+"menu")
  await tap(C+"language")
  check(g.language.chinese,"Chinese interface")
  await tap(C+"back")
 check(f.stage.district.bay.quay.get_script().resource_path=="res://scripts/features/coast_quay.gd","real island")
 check(lights.quay_directory=="res://scripts/features/quay/","real game directory")
 await test_stop()
 for id in [27,26,25,18,28,29,30,31,32]:
  await walk_to(id)
  if id==18:continue
  var at=f.point
  var pose=[f.heading,f.stage.orbit,f.stage.zoom,f.stage.elevation]
  await snap("door_"+str(id))
  enter_stop(id)
  if not lights.opened:return false
  var host=lights.desk.game
  if id in [28,29,30]:
   await test_lanes(id,host)
  elif id==32:
   if not await visit_hall(host):return false
  elif not await exercise(host,Passport.STOPS[id]):return false
  check(not lights.opened and lights.quay_id<0 and g.page==f.PAGE and f.point==at and f.mode=="walk","same doorstep "+str(id))
  check(pose==[f.heading,f.stage.orbit,f.stage.zoom,f.stage.elevation] and f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"street camera restored")
  await frame()
  check(views()==street_views and lights.finger<0 and lights.desk.game==null,"viewports and touch released")
  var station=Passport.station(g.s,id)
  check(station.best>0 and station.stamps==station.total and station.plays==station.total,"completed once "+str(id))
  print("Quay station ",id," ",station)
 check(crossed.size()==2,"cross both island bridges")
 var records=g.s.extensions.lights.quay.duplicate(true)
 check(records.size()==8 and g.sim.valid(g.s),"eight new records and a valid life")
 var day=g.s.day
 g.sim.sleep_at(3)
 check(g.s.day==day+1 and g.s.extensions.lights.quay==records,"keep stamps overnight")
 g.s.time=1200
 await frame()
 enter_stop(32)
 await snap("hall_night")
 g.back()
 await tap(C+"menu")
 await tap(C+"guide")
 await tap(C+"quay_map")
 await snap("passport")
 g.back()
 g.back()
 await walk_to(0)
 check(f.at_cafe() and g.room<0 and views()==street_views,"return across the signal to the cafe")
 return true

func visit_hall(hall):
 check(hall.mode=="lobby" and hall.choices==Passport.HALL,"all four exhibits available")
 await frame()
 await snap("hall")
 var foyer_views=views()
 for i in Passport.HALL.size():
  click(hall.card(i).get_center())
  if not await exercise(hall,Passport.HALL[i]):return false
  await frame()
  check(hall.mode=="lobby" and hall.game==null and views()==foyer_views,"return to gallery "+str(i))
  check(Passport.station(g.s,32).stamps==i+1,"independent exhibit stamps")
 await snap("hall_stamps")
 g.back()
 return true

func exercise(hall,code):
 var game=hall.game
 if not game:
  check(false,"missing "+code)
  return false
 check(hall.mode=="play" and hall.code==code and game.get_script().resource_path==lights.quay_directory+code+".gd","loaded "+code)
 await frame()
 await frame()
 await snap(code+"_ready")
 var mounted=views()
 check(mounted>street_views,"3D scene mounted "+code)
 var at=f.point
 var time=g.s.time
 touch(3,pixel(CENTER),true)
 g.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
 var frozen=lights.desk.time
 advance(.4)
 touch(3,pixel(CENTER),false)
 check(hall.mode=="paused" and lights.desk.time==frozen and lights.finger<0,"interrupt "+code)
 if code=="dash":await snap("paused")
 click(Hall.RETRY.get_center())
 check(hall.mode=="play" and hall.game==game and not game.done and game.score==0 and not lights.desk.data.has(code),"restart without stamp "+code)
 g.back()
 check(hall.mode=="paused","pause on back "+code)
 click(Hall.REPLAY.get_center())
 check(hall.mode=="play","resume "+code)
 match code:
  "rings":await play_rings(game)
  "stars":await play_stars(game)
  "dash":await play_dash(game)
  "wheel":await play_wheel(game)
  "aquarium":await play_aquarium(game)
  "glass":await play_glass(game)
  "radio":await play_radio(game)
  "photos":await play_photos(game)
 advance(.35)
 check(f.point==at and g.s.time==time,"street position and clock frozen "+code)
 check(game.done and hall.mode=="result" and hall.first and hall.recorded and game.score>0,"complete and stamp "+code)
 if hall.mode!="result":return false
 var expected={"best":game.score,"plays":1}
 check(lights.desk.data.get(code,{})==expected,"one settlement "+code)
 await snap(code+"_result")
 click(Hall.REPLAY.get_center())
 await frame()
 check(hall.game==game and hall.mode=="play" and not game.done and game.score==0 and views()==mounted,"play again "+code)
 g.back()
 click(Hall.LEAVE.get_center())
 await frame()
 check(hall.game==null and lights.finger<0 and g.s.extensions.lights.quay[code]==expected,"abandon replay "+code)
 return true

# Advance only the live main scene. Complete each game using screen events,
# without setting the score, calling game methods to finish or writing records.
func advance(seconds):
 var steps=maxi(1,ceili(seconds/.05))
 for i in steps:g._process(seconds/steps)

func play_rings(game):
 var start=game.Rules.screen(game.Rules.START)
 for i in game.Rules.COUNT:
  var goal=game.spot(i)
  for step in 6:goal=game.Rules.spot(i,game.clock+game.Rules.travel(goal))
  swipe(start,start+(game.Rules.screen(game.Rules.contact(goal))-start)/game.GAIN)
  advance(.24)
  if i==2:await snap("rings_play")
  advance(1.8)

func play_stars(game):
 click(game.Controls.START.get_center())
 advance(3.)
 for drop in game.plan:
  if drop.kind!="moon":click(Vector2(drop.x,320))
  advance(maxf(.01,drop.hit-game.elapsed+.04))
  if drop==game.plan[6]:await snap("stars_play")
 advance(2.)

func play_dash(game):
 click(game.UI.START.get_center())
 for step in 310:
  if game.done:break
  var side=game.UI.cue(game.race)
  var p=pixel(Vector2(500+350*side,300))
  if side:
   if game.held:drag(4,p)
   else:touch(4,p,true)
  elif game.held:touch(4,p,false)
  advance(.2)
  if step==36:await snap("dash_play")
 if lights.finger==4:touch(4,pixel(CENTER),false)

func play_wheel(game):
 click(game.Ui.BUTTONS.hunt.get_center())
 advance(1.3)
 for i in 16:
  var p=game.Rules.project(game.art.camera,1)
  if absf(p.x-500)<49 and game.Rules.FRAME.has_point(p):break
  click(game.Ui.BUTTONS["left" if p.x<500 else "right"].get_center())
  advance(.22)
 await frame()
 click(game.Ui.BUTTONS.snap.get_center())
 advance(19.)
 await snap("wheel_play")
 advance(27.)

func play_aquarium(game):
 click(game.UI.START.get_center())
 for i in 3:
  if game.rules.evaluate(game.camera,game.target).reason=="tank":click(game.UI.TANK.get_center())
  for j in 160:
   var result=game.rules.evaluate(game.camera,game.target)
   var delta=CENTER-result.box.get_center()
   if result.box.has_area() and delta.length()>4.:
    swipe(CENTER,CENTER+delta.clamp(Vector2(-290,-155),Vector2(290,155)))
   if game.rules.evaluate(game.camera,game.target).ok:break
   advance(.1)
  click(game.UI.SNAP.get_center())
  check(game.phase=="photo","aquarium exposure "+str(i))
  click(game.UI.NEXT.get_center())
 await snap("aquarium_best")
 click(game.UI.NEXT.get_center())

func play_glass(game):
 var next=Vector2(870,383)
 click(next)
 for phase in ["heat","blow","shape"]:
  var p=Vector2(780 if phase=="shape" else 870,353)
  var end=p+Vector2(180*game.rules.target,0) if phase=="shape" else p
  touch(4,pixel(p),true)
  advance(game.rules.ideal_seconds())
  if phase=="shape":drag(4,pixel(end))
  touch(4,pixel(end),false)
  check(game.review and game.phase==phase,"glass "+phase)
  click(next)
 click(Vector2(810+112*(game.want_color%2),110+74*int(game.want_color/2)))
 click(Vector2(810+112*game.want_base,275))
 click(next)
 advance(.7)
 await snap("glass_lit")
 click(next)

func play_radio(game):
 click(game.UI.BOTTOM.get_center())
 for i in 3:
  for j in 3:
   var item=game.report.items[j]
   if item.mark==game.report.mark and item.place==game.report.place:
    click(Vector2(game.UI.CENTERS[j],270))
    break
  click(game.UI.ASK.get_center())
  if i==0:await snap("radio_play")
  click(game.UI.RETURN.get_center())
  click(game.UI.TOP.get_center())
  check(game.phase=="thanks","return lost item "+str(i))
  click(game.UI.BOTTOM.get_center())

func play_photos(game):
 for i in 3:
  if game.index!=i:click(game.UI.ALBUM["pick%d"%i].get_center())
  click(game.UI.ALBUM.start.get_center())
  for step in 3:click(game.UI.AIM.hint.get_center())
  for step in 50:
   if game.review.score==1000 or not MOVES.has(game.hint_text):break
   click(game.UI.AIM[MOVES[game.hint_text]].get_center())
  check(game.review.score==1000,"follow gallery hints "+str(i))
  click(game.UI.AIM.snap.get_center())
  if i==1:await snap("photos_match")
  click(game.UI.COMPARE.keep.get_center())

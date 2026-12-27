extends "res://tools/bay34/florist/play.gd"

const Friends=preload("res://scripts/features/friend_book.gd")
const DateGame=preload("res://scripts/features/friend_game.gd")
const SHOTS="res://docs/screenshots/bay34/florist/"

func run():
 suite=true
 await super.run()

func photo(label):
 if "--visual" not in args:return
 # Let the cut, seating, folds and wrap settle in the actual SubViewport.
 for i in 24:host._process(1./30.)
 for i in 3:await frame()
 var img=root.get_texture().get_image()
 if not check(img!=null and img.get_size()==root.size,"full capture "+label):return
 var folder=SHOTS+"%dx%d/"%[img.get_width(),img.get_height()]
 var path=folder+label+("-zh" if g.language.chinese else "-en")+".jpg"
 if not check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))==OK,"screenshot directory"):return
 if check(img.save_jpg(path,.95)==OK,"capture "+path):shots+=1
 var view=m.stage.viewport
 var visible=Viewport.RENDER_INFO_TYPE_VISIBLE
 print("FLORIST_VIEW ",path," quality=",f.quality," pixels=",view.size,
  " visible_calls=",view.get_render_info(visible,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
  " shadow_calls=",view.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
  " primitives=",view.get_render_info(visible,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
  " frame_calls=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

func shutdown():
 # Only after comparing the complete life before and after the workshop,
 # spend money in this temporary life through the pre-existing shop paths.
 if g!=null and g.room==10 and g.page=="site":old_shop()
 await super.shutdown()

func old_shop():
 var sim=g.sim
 var cash=sim.s.cash
 var time=sim.s.time
 var flowers=sim.s.flowers
 var bond=sim.greet(11)
 g.activate("buy:4")
 check(sim.s.cash==cash-8 and sim.s.time==time+6 and sim.s.flowers==flowers+1,"original bouquet $8 / 6 minutes")
 g.display("site")
 g.activate("gift")
 check(sim.s.flowers==flowers and sim.s.cash==cash-8 and sim.greet(11)==bond+8,"original gift consumes one, bond +8")
 check(Friends.plan(sim,1,1,sim.s.day),"make a date with original planner")
 var original=DateGame.new(1,0)
 original.command("pick:0:1")
 original.command("pick:1:0")
 check(original.command("submit"),"original daisies with blue ribbon")
 cash=sim.s.cash
 time=sim.s.time
 var receipt=Friends.finish(sim,1,1,10,true)
 check(receipt.get("cost")==6 and sim.s.cash==cash-6 and sim.s.time==time+45,"original flower date $6 / 45 minutes")
 check(not g.s.extensions.get("lights",{}).has(Book.KEY),"no new key in active life")

func sample(order,ids):
 var w=Book.blank(order)
 var offsets=[Vector2.ZERO,Vector2(-.7,0),Vector2(.7,0),Vector2(0,-.68),Vector2(0,.72)]
 for i in ids.size():
  var stem={"id":ids[i],"length":[90,70,72,77,65][i],"x":offsets[i].x,"z":offsets[i].y}
  check(Book.insert(w,stem),"sample insertion "+str(i))
 return w

func rules():
 var cases=[[1,2,5,6],[3,2,2],[6,2,2,4,1],[0,2,7,2],[5,2,6,3,2],[4,5,6]]
 var d=Book.empty_data()
 check(Book.valid({},g.s) and Book.valid(d,g.s),"legacy absent and empty record")
 for i in cases.size():
  var w=sample(i,cases[i])
  check(Book.judge(w).ok,"achievable commission "+str(i))
  check(not Book.record(d,w),"no unwrapped publication")
  w.wrap=3
  check(Book.record(d,w) and Book.valid(JSON.parse_string(JSON.stringify(d)),g.s),"album JSON "+str(i))
 var invalid=[[1,1,1,1],[0,2,2,5],[1,2,2,3],[7,2,2,4],[1,2,5]]
 for i in invalid.size():
  var reason=["budget","color","avoid","ban","count"][i]
  var w=sample(0,invalid[i])
  w.wrap=3
  var snapshot=d.duplicate(true)
  check(reason in Book.judge(w).issues and not Book.record(d,w) and d==snapshot,"reject "+reason)
 var spire=sample(5,[4,5,6])
 spire.stems[0].length=80
 spire.stems[1].length=94
 spire.stems[2].length=60
 for i in 3:
  spire.stems.push_back(spire.stems.pop_front())
  check("spire" in Book.judge(spire).issues,"spire summit must dominate an earlier, taller rim")
 var work=sample(0,[1,2,5,6])
 var folded=Book.empty_data()
 folded.draft=work.duplicate(true)
 folded.draft.wrap=1
 check(Book.valid(folded,g.s),"allow a valid first fold")
 folded.draft.stems.pop_back()
 check(not Book.valid(folded,g.s),"reject an underfilled wrapped draft")
 folded.draft=Book.blank(-1)
 folded.draft.asked=1
 check(not Book.valid(folded,g.s),"free design cannot contain customer answers")
 for pair in [[0,70,"dome"],[0,98,"long"],[3,38,"short"]]:
  var w=work.duplicate(true)
  w.stems[pair[0]].length=pair[1]
  check(pair[2] in Book.judge(w).issues,"shape or length "+str(pair[2]))
 for s in work.stems:s.length=66
 check("layers" in Book.judge(work).issues,"flat arrangement")
 check(not Book.insert(work,work.stems[0]) and not Book.insert(work,{"id":1,"length":85,"x":.88,"z":.88}),"crowding and mouth boundary")
 check(Book.trim(work.stems[0],45) and not Book.trim(work.stems[0],46),"cuts cannot be undone by stretching")
 check(Book.remove(work,0).id==1 and Book.cost(work)==12,"return material credited")
 for i in 6:
  var free=sample(-1,[i])
  free.wrap=3
  check(Book.record(d,free),"archive free arrangement")
 check(d.album.size()==8 and d.album[0].stems[0].id==5 and d.album.back().order==4,"newest eight only")
 var bad=d.duplicate(true)
 bad.album.append(d.album[0])
 check(not Book.valid(bad,g.s),"album overflow")
 for key in ["id","x","z","length"]:
  bad=d.duplicate(true)
  bad.album[0].stems[0][key]=101
  check(not Book.valid(bad,g.s),"reject corrupt "+key)
 bad=d.duplicate(true)
 bad.album[0].raw_image=[1,2,3]
 check(not Book.valid(bad,g.s),"reject image data")
 var saved=host.saved
 host.saved=JSON.stringify(bad)
 g.activate(host.ENTRY)
 check(g.page=="site" and host.desk==null and host.saved==JSON.stringify(bad),"do not open or overwrite malformed copy")
 host.saved=saved

func key(code):
 for pressed in [true,false]:
  var e=InputEventKey.new()
  e.pressed=pressed
  e.keycode=code
  g._input(e)

func mouse(p):
 for pressed in [true,false]:
  var e=InputEventMouseButton.new()
  e.device=0
  e.button_index=MOUSE_BUTTON_LEFT
  e.pressed=pressed
  e.position=p
  g._input(e)

func cancel_and_pause():
 var point=length_point(m.preview)
 var saved=host.saved
 var original=m.preview
 touch(point,"down")
 touch(length_point(42),"move")
 touch(m.hot.cut.get_center(),"down",8)
 touch(m.hot.cut.get_center(),"up",8)
 check(m.phase=="trim" and m.preview==42,"only first finger owns scissors")
 touch(point,"cancel")
 touch(point,"up")
 check(m.preview==original and host.saved==saved,"cancel reverts preview")
 touch(point,"down")
 touch(length_point(34),"move")
 g.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 var clock=m.stage.clock
 var vp=m.stage.viewport
 for i in 6:host.desk.step(.05)
 click(m.hot.cut.get_center())
 check(m.paused and m.stage.clock==clock and vp.render_target_update_mode==SubViewport.UPDATE_DISABLED,"background freezes animation and view")
 g.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 touch(point,"up")
 return check(not m.paused and m.preview==original and m.phase=="trim" and vp.render_target_update_mode==SubViewport.UPDATE_ALWAYS and host.saved==saved,"resume cancels unfinished gesture")

func pick(index):
 for i in 8:host.desk.step(.05)
 await frame()
 var point=m.bloom(index)
 if not check(point.is_finite() and m.field.has_point(point),"project flower "+str(index)):return false
 click(point)
 return check(m.selected==index,"pick flower "+str(index)+" at "+str(point))

func redo():
 if not await taps(["order0","begin","flower1"]):return false
 await frame()
 if not cancel_and_pause() or not await trim_to(32):return false
 if not await taps(["cut","insert","pack"]):return false
 if not check(m.phase=="bench" and m.message=="short","short cut cannot be packed"):return false
 if not await pick(0) or not await taps(["recut","longer"]):return false
 check(m.preview==32,"recutting cannot lengthen a stem")
 if not await tap("return") or not await pick(0) or not await tap("remove"):return false
 check(m.w.stems.is_empty() and Book.cost(m.w)==0,"return unusable material")
 if not await taps(["flower3","cut","insert","pack"]):return false
 if not check(m.phase=="bench" and m.message=="avoid","avoid yellow on birthday request"):return false
 if not await pick(0) or not await tap("remove"):return false
 for i in 4:
  if not await taps(["flower1","cut","insert"]):return false
 if not await tap("pack"):return false
 check(m.message=="budget" and Book.cost(m.w)==24 and m.data.album.is_empty(),"budget warning and no delivery")
 # An accidental request change, or a failed save, must keep the draft.
 var saved=host.saved
 if not await taps(["home","order3","cancel"]):return false
 check(saved==host.saved and m.phase=="home","decline replacement")
 return true

func aligns(piece,stem,aim):
 # Compare the 2D plan to actual world coordinates after the wheel rotates.
 var top=piece.top.global_position-m.stage.stand.global_position
 var lip=piece.stick.global_position-m.stage.stand.global_position
 var radial=Vector2(top.x,top.z)/m.stage.room.FLARE
 return m.rotate_point(stem).distance_to(aim)<.001 and radial.distance_to(aim)<.001 and Vector2(lip.x,lip.z).normalized().dot(aim.normalized())>.999

func place_again():
 var before=m.data.duplicate(true)
 var saved=host.saved
 var writes=host.writes
 if not await taps(["recut","shorter","cut","left","left","left"]):return false
 await frame()
 if not check(is_equal_approx(m.angle,90.) and m.plan.has_area(),"quarter turn and mouth plan"):return false
 var center=m.plan.get_center()
 var aim=Vector2(-.64,.38)
 var point=center+aim*(m.plan.size.x*.5)
 click(point)
 check(aligns(m.stage.loose_piece,m.loose,aim),"preview aligns with rotated opening")
 await photo("placement")
 click(center)
 if not await tap("insert"):return false
 if not check(m.phase=="place" and m.message=="occupied" and m.w.stems.size()==3 and m.loose.length==73 and host.saved==saved,"occupied center keeps the recut stem"):return false
 touch(center,"down")
 touch(point,"move")
 check(m.rotate_point(m.loose).distance_to(aim)<.001,"plan drag tracks finger")
 touch(point,"cancel")
 check(m.rotate_point(m.loose).length()<.001 and m.data==before,"canceled plan drag reverts to center")
 click(point)
 var preview=m.loose.duplicate()
 host.fail_save=true
 var attempted=await tap("insert")
 host.fail_save=false
 if not attempted or not check(m.phase=="place" and m.message=="save" and m.loose==preview and m.data==before and host.saved==saved and host.writes==writes,"failed recut save keeps original and preview"):return false
 if not await tap("insert"):return false
 for i in 8:host.desk.step(.05)
 return check(m.phase=="bench" and host.writes==writes+1 and m.w.stems.size()==4 and aligns(m.stage.pieces.back(),m.w.stems.back(),aim),"one successful retry seats the branch at the chosen point")

func backup():
 if not await taps(["review","begin"]):return false
 # The fourth flower starts behind the center. Turn from +30 to +180.
 if not await taps(["right","right","right","right","right"]):return false
 if not check(is_equal_approx(m.angle,180.) and m.rotate_point(m.w.stems[3]).y>0.5,"rear branch now in front"):return false
 if not await pick(3):return false
 await photo("rotate")
 if not await place_again():return false
 check(m.w.stems.back().length==73,"recut and reseat rear stem")
 if not await taps(["pack","fold1"]):return false
 await photo("first-fold")
 var checkpoint=JSON.parse_string(host.saved).draft
 if not await leave() or not await enter(1) or not await tap("continue"):return false
 if not check(m.phase=="wrap" and m.w.wrap==1 and m.w==checkpoint,"resume at the second fold after JSON reload"):return false
 if not await taps(["fold2","tie"]):return false
 var old=host.saved
 var writes=host.writes
 host.fail_save=true
 if not await tap("deliver"):return false
 host.fail_save=false
 if not check(m.phase=="wrap" and m.message=="save" and m.data.album.is_empty() and host.saved==old and host.writes==writes,"failed delivery rolls back"):return false
 var button=m.hot.deliver.get_center()
 if not await deliver(1):return false
 click(button)
 check(m.phase=="done" and not m.act("deliver") and host.writes==writes+1,"double delivery ignored")
 await photo("gift")
 return await leave()

func free_design():
 if not await tap("free"):return false
 await frame()
 key(KEY_5)
 if not check(m.phase=="trim" and m.loose.id==4,"keyboard pick"):return false
 await frame()
 mouse(m.hot.cut.get_center())
 if not check(m.phase=="place","mouse cut"):return false
 await frame()
 var start=m.rotate_point(m.loose)
 key(KEY_D)
 check(m.rotate_point(m.loose).x>start.x and g.held.is_empty(),"keyboard places, player stays still")
 if not await tap("insert"):return false
 for i in [6,0,3,7,1,2,5,7]:
  if not await taps(["flower"+str(i),"cut","insert"]):return false
 await photo("full-low")
 check(m.w.stems.size()==9 and not m.act("flower0") and m.w.stems.size()==9,"full vase rejects tenth stem")
 if not await tap("pack"):return false
 var c=g.view*.5
 var dx=Vector2.RIGHT*g.view.y*.17
 var dy=Vector2.DOWN*g.view.y*.17
 for gesture in [[c-dx,c+dx],[c+dx,c-dx],[c+dy,c-dy]]:
  await frame()
  drag(gesture[0],gesture[1])
 if not check(m.w.wrap==3,"two paper strokes and ribbon stroke"):return false
 if not await deliver(3):return false
 return await leave()

func automatic():
 rules()
 if not await enter(2):return false
 await photo("studio")
 if not await redo():return false
 # The user is asked before replacing the rejected work.
 if not await arrange() or not await backup():return false
 if not await enter(0):return false
 if not check(m.data.album.size()==1 and m.data.draft.is_empty(),"finished delivery survives re-entry"):return false
 if not await tap("language"):return false
 await frame()
 if not check(m.ui.zh==g.language.chinese,"global language switch"):return false
 if not await arrange(true) or not await pack() or not await deliver(2):return false
 if not await taps(["home","album","next"]):return false
 if not check(m.w.vase==0 and m.w.stems[0].id==1 and m.data.album[0].vase==1,"album reconstructs two materials and vessels"):return false
 if not await tap("prev"):return false
 await photo("portfolio-low")
 if not await tap("home"):return false
 if not await free_design():return false
 for quality in [1,2]:
  if not await enter(quality) or not await leave():return false
 return check(Book.valid(JSON.parse_string(host.saved),g.s),"all checkpoints valid")

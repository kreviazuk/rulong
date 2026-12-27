extends "res://tools/bay34/grooming/play.gd"

# All care and all menu transitions use SceneTree input, including when
# --headless. In graphical runs the same passes capture the moving tools.
var shots=0
var output=""

func run():
 if not await start_game(true):return
 if visual:
  var size=DisplayServer.window_get_size()
  output="res://docs/screenshots/bay34/grooming/%dx%d"%[size.x,size.y]
  check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))==OK,"screenshot directory")
 var done=await suite()
 check(done==true and checks>180 and (not visual or shots==13),"complete route with all expected captures")
 print("GROOMING screenshots=",shots," ",output)
 await finish("test")

func shoot(label):
 if not visual:return
 await frames(3)
 var image=root.get_texture().get_image()
 var ok=image!=null and image.get_size()==DisplayServer.window_get_size()
 if check(ok and image.save_jpg(output+"/"+label+".jpg",.96)==OK,"screenshot "+label):shots+=1
 if a==null:
  check(f.mode=="pets" and bridge.activity==null and g.get_hit(bridge.entry_rect.get_center())==bridge.OPEN,"street workshop door visible")
  return
 var draws=a.vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
 var prims=a.vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
 var total=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
 check(draws>0 and prims>0,"rendered workshop geometry "+label)
 print("GROOMING visual ",label," quality=",f.quality," viewport=",a.vp.size," draws=",draws," primitives=",prims," total_draws=",total," nodes/views=",counts())

func suite():
 # Start empty, actually switch the display guest, then complete the demo.
 if not await pet_menu():return false
 var p=bridge.entry_rect.get_center()
 touch(p,true)
 touch(p,false,3,true)
 await frames()
 check(bridge.activity==null and g.get_hit(p)==bridge.OPEN,"canceled entry")
 if not await enter():return false
 var first=a.state.profile
 check(first.demo and first.species=="cat","shop cat")
 if not await press("switch"):return false
 check(a.state.profile.demo and a.state.profile.species=="dog","shop dog")
 if not await visit("demo") or not await leave():return false
 if not await street("pets:close"):return false
 check(Family.current(g.s)==0 and Family.litter(g.s).is_empty(),"demo never adopted")
 await household()
 if not await pet_menu():return false
 await shoot("pets-menu-en")
 var nest=Family.litter(g.s).duplicate(true)
 check(nest.groom==g.s.day and Family.act(g.sim,"groom")=="","existing care already claimed today")
 # Change only the quality read by the new activity on mount. Do not
 # rebuild Coast or disturb its companion while comparing visits.
 f.quality=2
 if not await enter():return false
 check(a.state.profile.name=="Cream" and a.state.count==3 and a.quality==2,"following dog first")
 if not await controls():return false
 if not await visit("dog") or not await leave():return false
 if not await canceled_visit():return false
 if not await stay_visit():return false
 if not await street("pets:cat"):return false
 await frames(6)
 check(f.companions.pets.snapshot().id=="cat" and Family.H.dog(g.s).follow,"walking with a guest while Cream still has follow set")
 f.quality=0
 if not await enter():return false
 check(a.state.profile.name=="Froth" and a.quality==0,"following cat on low")
 var before=a.state.profile.duplicate()
 g.toggle_language()
 await frames()
 check(g.language.chinese and a.state.profile==before,"live English to Chinese")
 await shoot("cat-welcome-zh-low")
 if not await visit("cat") or not await leave():return false
 if not await enter():return false
 for i in 2:
  if a.state.profile.id=="young":break
  if not await press("switch"):return false
 var kitten=a.state.profile
 check(kitten.young and kitten.name=="Miso" and kitten.coat==Family.coat(nest) and kitten.growth==0,"real kitten with inherited coat")
 if not await visit("kitten"):return false
 if not await press("again"):return false
 check(a.state.phase=="welcome" and a.state.profile==kitten and a.state.scarf=="","new visit, same kitten")
 if not await leave():return false
 check(Family.litter(g.s)==nest and Family.act(g.sim,"groom")=="","no duplicate daily reward")
 g.toggle_language()
 check(not g.language.chinese,"English restored")
 await frames()
 if not await street("pets:close"):return false
 if not await pet_menu() or not await street("pets:book"):return false
 var lights=g.venues.lights
 if not check(lights.opened and lights.desk.key=="pets","original Pet Families still opens"):return false
 g.back()
 await frames(4)
 if not check(not lights.opened and f.mode=="walk","return from Pet Families"):return false
 return await occupied()

func mouse_button(p,pressed):
 var e=InputEventMouseButton.new()
 e.position=p
 e.pressed=pressed
 e.button_index=MOUSE_BUTTON_LEFT
 root.push_input(e,true)

func controls():
 if not await press("help"):return false
 check(a.state.help,"appointment translation")
 await shoot("dog-card-bilingual-high")
 if not await press("help"):return false
 var p=g.view*.5
 mouse_button(p,true)
 var drag=InputEventMouseMotion.new()
 drag.position=p+Vector2(110,0)
 drag.relative=drag.position-p
 drag.button_mask=MOUSE_BUTTON_MASK_LEFT
 root.push_input(drag,true)
 mouse_button(drag.position,false)
 await frames()
 check(absf(a.yaw)>.25 and not a.state.help,"mouse orbit")
 if not await press("home"):return false
 check(is_zero_approx(a.yaw),"front angle")
 key(KEY_W,true)
 await frames(3)
 check(g.held.is_empty() and f.point==old.point,"street keyboard movement suppressed")
 key(KEY_W,false)
 var exit=a.ui.center("exit")
 touch(exit,true)
 touch(exit,false,3,true)
 check(bridge.activity==a and not a.exit_requested,"cancel exit button")
 return true

func pass_all(tool,photo):
 # A dog dislikes the slow setting and a comb against the grain. An
 # explicit calm action after release must restore control in both cases.
 if photo!="" and tool=="dryer":
  var zones=a.state.zones.duplicate(true)
  var relax=a.state.relax
  if not await press("calm"):return false
  check(g.s==old.life and a.state.zones==zones and not a.state.tense and a.state.relax<=relax,"repeated reassurance gives no reward or extra time")
  if not await press("direction"):return false
  for i in 30:
   if a.state.tense:break
   if not await swipe("back"):return false
  check(a.state.tense and a.state.zones.back.wet==1.,"wrong air direction provokes tension without drying")
  if not await press("calm") or not await press("direction"):return false
 if photo!="" and tool=="brush":
  if not await swipe("back",true):return false
  check(a.state.zones.back.brush==0. and a.state.hint=="grain","against the grain")
 return await super.pass_all(tool,photo)

func canceled_visit():
 # Force a failure opening a disposable slot whose parent doesn't exist.
 # A read-only visit must leave even a failed save and its flags unchanged.
 var path=g.sim.path
 var local=g.sim.local
 var dirty=g.sim.dirty
 var saved=g.sim.saved
 g.sim.path="user://grooming-missing-%d/life.json"%Time.get_ticks_usec()
 g.sim.local=true
 g.sim.save()
 check(not g.sim.saved and g.sim.dirty and not FileAccess.file_exists(g.sim.path),"failed scratch write")
 if not await enter() or not await press("next") or not await press("next"):return false
 var path_on_back=strip("back")
 if not check(not path_on_back.is_empty(),"back reachable"):return false
 var p=path_on_back[0]
 var q=path_on_back[1]
 touch(p,true)
 motion(q,q-p)
 var z=a.state.zones.back
 check(a.state.dragging and z.dirt<1. and z.foam>0.,"direct drag on back")
 var soap=z.foam
 touch(a.ui.center("rinse"),true,7)
 touch(a.ui.center("rinse"),false,7)
 check(a.state.dragging and a.state.tool=="soap","second pointer cannot steal tool")
 touch(q,false,3,true)
 motion(p,p-q)
 check(not a.state.dragging and z.foam==soap,"canceled pointer cannot continue")
 var partial=z.duplicate()
 if not await press("rinse") or not await swipe("back"):return false
 check(partial.dirt>0. and a.state.tool=="rinse" and z==partial and a.state.hint=="soap","shower cannot clear a partially lathered back")
 if not await press("soap"):return false
 touch(a.art.point("back"),true)
 check(a.state.dragging,"live contact before backgrounding")
 bridge.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 var frozen=a.state.duplicate(true)
 tap(a.ui.center("exit"))
 await frames(4)
 check(a.paused and not a.state.dragging and a.vp.render_target_update_mode==SubViewport.UPDATE_DISABLED,"pause cancels touch and freezes viewport")
 check(a.state==frozen and bridge.activity==a,"background state and input frozen")
 bridge.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 await frames()
 motion(q,q-p)
 touch(q,false)
 check(not a.paused and a.state.elapsed>frozen.elapsed and z.foam==soap and a.vp.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"resume without stale drag")
 g.ui.hide()
 var hidden=a.state.duplicate(true)
 await frames(4)
 check(a.paused and a.vp.render_target_update_mode==SubViewport.UPDATE_DISABLED and a.state==hidden,"hidden UI freezes simulation and rendering")
 g.ui.show()
 await frames(3)
 check(not a.paused and a.vp.render_target_update_mode==SubViewport.UPDATE_ALWAYS and a.state.elapsed>hidden.elapsed,"visible UI restarts workshop")
 if not await leave():return false
 check(g.sim.dirty and not g.sim.saved and not FileAccess.file_exists(g.sim.path),"canceled care keeps failed slot untouched")
 g.sim.local=local
 g.sim.path=path
 g.sim.dirty=dirty
 g.sim.saved=saved
 if not await enter():return false
 check(a.state.zones.back.foam==0. and a.state.zones.back.dirt==1.,"cancel discards foam")
 return await leave()

func stay_visit():
 if not await street("pets:stay") or not await pet_menu():return false
 var pets=f.companions.pets
 var waiting=pets.snapshot()
 if not check(waiting.action=="stay" and waiting.id=="dog","Cream waiting on the street"):return false
 var selected=false
 for i in g.hitboxes.size()+1:
  key(KEY_DOWN,true)
  key(KEY_DOWN,false)
  await frames(1)
  if g.focus>=0 and g.focus<g.hitboxes.size() and g.hitboxes[g.focus][1]==bridge.OPEN:
   selected=true
   break
 if not check(selected and f.mode=="pets","arrow keys focus the workshop door"):return false
 var life=g.s.duplicate(true)
 key(KEY_ENTER,true)
 key(KEY_ENTER,false)
 await frames(3)
 a=bridge.activity
 if not check(a!=null and a.state.phase=="welcome","Enter opens focused workshop"):return false
 # Deliver both notifications. The original companion handler clears
 # Stay on pause, so a bridge-only pause would miss this regression.
 g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 bridge.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 check(a.paused and pets.play.action=="follow","stock pause really canceled Stay")
 await frames()
 g.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 bridge.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 await frames()
 check(not a.paused and not f.companions.paused,"both hosts resumed")
 if not await press("exit"):return false
 await frames(3)
 a=null
 var restored=pets.snapshot()
 if not check(bridge.activity==null and f.mode=="pets" and restored.action=="stay" and pets.play.command=="stay","restore Stay after app pause"):return false
 check(restored.id==waiting.id and restored.pos==waiting.pos and g.s==life,"waiting dog and life unchanged")
 if not await street("pets:follow"):return false
 if not check(f.mode=="walk" and pets.snapshot().action=="follow","resume following at the player's request"):return false
 return await pet_menu()

func occupied():
 var walk=f.stroll.Book
 if not check(walk.begin(g.sim,1,15,""),"book walk"):return false
 f.stroll.start(g,f)
 var route=walk.route(g.s).duplicate(true)
 var destination=f.guide.destination
 check(f.stroll.active() and destination==15,"ongoing outing")
 check(not f.companions.open(g,f,"pets") and not bridge.open(g),"occupied companion menu")
 check(f.stroll.active() and f.guide.destination==destination and walk.route(g.s)==route,"outing never interrupted")
 f.stroll.pause()
 f.guide.clear()
 walk.cancel(g.sim)
 if not await pet_menu():return false
 # Occupation may change after the sheet was drawn. Recheck at release.
 var p=bridge.entry_rect.get_center()
 touch(p,true)
 f.guide.destination=15
 touch(p,false)
 check(bridge.activity==null and f.guide.destination==15,"stale entry cannot stop navigation")
 f.guide.clear()
 if not await enter():return false
 key(KEY_ESCAPE,true)
 key(KEY_ESCAPE,false)
 await frames(4)
 check(bridge.activity==null and f.mode=="pets" and counts()==old.counts,"keyboard exit and clean re-entry")
 a=null
 if not await street("pets:close"):return false
 var origin=f.point
 key(KEY_W,true)
 await frames(6)
 key(KEY_W,false)
 return check(f.mode=="walk" and f.point.distance_to(origin)>.001 and g.sim.valid(g.s),"street movement restored")

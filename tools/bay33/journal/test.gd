extends "res://tools/bay33/journal/play.gd"

# -- --smoke --coast [--visual]. Only the no-display run fakes the JPEG.
const Exposure=preload("res://scripts/features/bay33/journal/exposure.gd")
var output=""
var shots=0
var old_pose=[]
var saved_note="Mia and I waved to the camera."
var saved_pic=""

func run():
 automatic=true
 if not start():return
 if "--visual" in OS.get_cmdline_user_args():
  var size=DisplayServer.window_get_size()
  output="res://docs/screenshots/bay33/journal/%dx%d/"%[size.x,size.y]
  check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))==OK,"screenshot directory")
 await frames(4)
 var before=[g.s.cash,g.s.time,g.s.energy,g.s.day]
 check(Phone.read(g.s).is_empty() and Book.valid({},g.s),"pre-journal save")
 var complete=await tour()
 check(complete==true,"all scenarios completed")
 check(before==[g.s.cash,g.s.time,g.s.energy,g.s.day],"no passive cost or time advance")
 check(not g.s.extensions.get("lights",{}).has(KEY) and g.sim.valid(g.s),"baseline save still valid")
 check(headless or mock_count==0,"graphical runs never use mock images")
 await finish("Bay 33 journal (%d screenshots)"%shots)

func snap(label):
 if output=="":return
 await frames(3)
 # This is a QA screenshot of the whole window. The feature reads only
 # stage.viewport at exposure time. Neither image is used for the other.
 var image=root.get_texture().get_image()
 check(image.get_size()==DisplayServer.window_get_size(),"native resolution")
 check(image.save_jpg(output+label+".jpg",.92)==OK,"capture "+label)
 var draws=f.stage.viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
 var total=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
 print("VIEW ",label," quality=",f.quality," street_draws=",draws," all_draws=",total," nodes=",get_node_count()," views=",views())
 if j.page=="camera":check(draws>0,"rendered street "+label)
 shots+=1

func views():
 return root.find_children("*","SubViewport",true,false).size()

func pose():
 var s=f.stage
 var hero=s.family.family[0]
 var out=[f.point,f.heading,s.orbit,s.elevation,s.zoom,s.cam.transform,s.cam.fov,hero.body.transform,hero.body.visible,hero.phase]
 if s.lens_filter:out.append_array([s.lens_filter.get_shader_parameter("portrait"),s.lens_filter.get_shader_parameter("focus_m"),s.mirror.transform])
 for id in hero.bone:
  out.append(hero.rig.get_bone_pose_rotation(id))
  out.append(hero.rig.get_bone_pose_position(id))
 return out

func open_book(page):
 old_pose=pose()
 super.open_book(page)

func exit_camera():
 if not await press("back"):return false
 check(j.page=="" and g.ui.visible and f.mode=="walk" and g.is_processing_input(),"street owns input again")
 check(pose()==old_pose,"camera, reflection, focus, player transform and skeleton restored exactly")
 check(j.textures.is_empty() and j.pending.is_empty(),"drop draft and thumbnail cache")
 return j.page==""

func photo(mode):
 var row=j.album[0]
 check(Phone.valid(Phone.read(g.s),g.s) and row.size()==6 and Phone.Walk.photo_ok(row[5]),"unchanged phone shape")
 var image=Image.new()
 check(image.load_jpg_from_buffer(Marshalls.base64_to_raw(row[5]))==OK and image.get_width()==420 and row[5].length()<=65536,"420px JPEG within cap")
 var item=Book.entry(j.data,j.album,0)
 check(item.get("mode")==mode and item.get("place")==row[4],"photo matches "+mode+" and its location")
 check(not JSON.stringify(j.data).contains(row[5]),"no duplicate image in journal")
 check(j.page=="album" and j.index==0,"newest photo selected")

func composition():
 var rig=j.rig
 var stage=f.stage
 var camera=stage.cam
 var eye=camera.position
 check(stage.district.contains(Vector2(eye.x,eye.z)),"camera remains inside map")
 if stage.lens_filter:
  var distance=stage.lens_filter.get_shader_parameter("focus_m")
  check(stage.lens_filter.get_shader_parameter("portrait")==1. and distance>1.3 and distance<3.2,"portrait focus depth")
 for actor in ([rig.hero,rig.friend] if j.mode=="pair" else [rig.hero]):
  var face=actor.body.position+Vector3.UP*rig.EYES
  var point=camera.unproject_position(face)/Vector2(stage.viewport.size)
  check(not camera.is_position_behind(face) and Rect2(.06,.08,.88,.78).has_point(point),"face inside frame")
  check(rig._clear(eye,face),"clear line from lens to eyes")
 if j.mode=="pair":
  var gap=rig.hero.body.position.distance_to(rig.friend.body.position)
  check(gap>.78 and gap<1.24,"two distinct people side by side")

func drag(id,point):
 var event=InputEventScreenDrag.new()
 event.index=id
 event.position=point
 root.push_input(event,true)

func type_line(line):
 j.editor.grab_focus()
 j.editor.select_all()
 for ch in line:
  var event=InputEventKey.new()
  event.unicode=ch.unicode_at(0)
  event.keycode=ch.to_upper().unicode_at(0)
  event.pressed=true
  root.push_input(event,true)
  event.pressed=false
  root.push_input(event,true)
 check(j.editor.text==line,"typed English reaches TextEdit without street shortcuts")

func controls():
 if not await press("album"):return false
 check(j.page=="album" and j.album.is_empty() and j.textures.is_empty(),"empty album, no texture")
 if not await press("back"):return false
 check(j.page=="camera" and j.readbacks==0 and not disk,"empty album returns without writing")
 var s=f.stage
 var center=g.view*.5
 var before=s.cam.transform
 var reads=j.readbacks
 var zoom=j.rig.zoom
 touch(center,true,3)
 drag(3,center+Vector2(87,23))
 touch(center+Vector2(87,23),false,3)
 check(s.cam.transform!=before and f.point==old_pose[0],"one-finger orbit without walking")
 touch(center,true,2)
 touch(center+Vector2(110,0),true,5)
 drag(5,center+Vector2(152,0))
 touch(center,false,2,true)
 touch(center+Vector2(152,0),false,5)
 check(j.rig.zoom>zoom and g.pinch_id<0 and g.tap_id<0,"pinch then cancel")
 var wheel=InputEventMouseButton.new()
 wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN
 wheel.pressed=true
 wheel.position=center
 zoom=j.rig.zoom
 root.push_input(wheel,true)
 check(j.rig.zoom<zoom,"mouse wheel changes the lens")
 key(KEY_G)
 key(KEY_G)
 if not await press("selfie"):return false
 composition()
 await snap("selfie-en")
 var trigger=j.hot["journal:shutter"].get_center()
 touch(trigger,true)
 touch(trigger,false,4,true)
 check(j.readbacks==reads and j.page=="camera","cancel touch before exposure")
 if not await press("timer") or not await press("shutter"):return false
 check(j.timer==3 and j.countdown>0,"timed shutter")
 key(KEY_ESCAPE)
 check(j.page=="camera" and j.countdown<0 and j.readbacks==reads,"cancel timer")
 if not await press("shutter"):return false
 relay.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
 j.tick(g,f,5.)
 check(j.readbacks==reads and j.countdown<0 and s.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"background cancels countdown and freezes view")
 relay.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
 check(s.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"resume view")
 if j.timer and not await press("timer"):return false
 if not await shutter():return false
 if not await press("retake"):return false
 check(j.pending.is_empty() and Phone.read(g.s).is_empty() and j.readbacks==reads+1,"retake discards draft")
 if not await shutter():return false
 reject=true
 await press("keep")
 check(j.page=="review" and not disk and Phone.read(g.s).is_empty(),"save failure leaves first album uninitialised")
 reject=false
 if not await press("keep"):return false
 j.action("journal:keep")
 check(writes==1 and j.album.size()==1,"double keep commits once")
 photo("selfie")
 return true

func portrait():
 if not await press("back") or not await press("pair"):return false
 if j.mode!="pair":return false
 composition()
 var id=j.rig.who
 var walker=f.stage.welcome if id==1 and not f.neighbors.paths.has(1) else f.neighbors.paths[id]
 var point=walker.pos
 var reads=j.readbacks
 if not await press("timer") or not await press("shutter"):return false
 walker.pos+=Vector2(7,0)
 j.tick(g,f,.1)
 check(j.mode!="pair" and j.countdown<0 and j.readbacks==reads,"neighbor leaving cancels shot")
 walker.pos=point
 if not await press("pair") or j.mode!="pair":return false
 var partner=j.rig.friend.body.transform
 if not j.timer and not await press("timer"):return false
 if not await press("shutter"):return false
 for i in 32:j.tick(g,f,.05)
 await snap("together-en")
 for i in 36:
  if j.countdown<=0:break
  j.tick(g,f,.05)
 await frames(5)
 check(j.page=="review" and j.readbacks==reads+1 and j.rig.friend.body.transform==partner,"one timed shot without moving the neighbor")
 if not await press("keep"):return false
 photo("pair")
 saved_pic=j.album[0][5]
 var person=g.Life.PEOPLE[id]
 saved_note=person+" and I waved to the camera."
 check(Book.entry(j.data,j.album,0).who==id and walker.pos==point,"linked real resident")
 if not await press("edit"):return false
 await frames()
 var first=j.editor.text
 check(person in first and Book.line_ok(first),"English caption contains the real companion")
 if not await press("suggest"):return false
 check(j.editor.text!=first,"new English suggestion")
 if not await press("hint"):return false
 await snap("edit-en")
 type_line(saved_note)
 reject=true
 var before=unpack(disk)
 await press("save")
 reject=false
 check(j.page=="edit" and unpack(disk)==before and j.editor.text==saved_note,"failed edit retains typed text and original disk")
 if not await press("save"):return false
 check(j.page=="album" and j.note==saved_note,"custom text saved")
 if not await press("edit"):return false
 j.editor.text="I did not save this line."
 if not await press("back"):return false
 check(j.note==saved_note,"discard edit")
 if not await press("back"):return false
 return await exit_camera()

func rules(row):
 # Identical six-field rows from one minute still have independent captions.
 var album=[row]
 var state=g.s.duplicate(true)
 state.extensions.lights.marina={"caught":1}
 var d=Book.record({},album,state,"scene",-1,row[4],"Breezy")
 d=Book.write(d,album,0,"My first view.")
 check("fishing" in Book.suggest(d,album,0,0) and "breeze" in Book.suggest(d,album,0,0),"earned memory and captured weather")
 album.push_front(row.duplicate())
 d=Book.record(d,album,state,"selfie",-1,row[4],"Clear")
 d=Book.write(d,album,0,"My second view.")
 var copy=JSON.parse_string(JSON.stringify([d,album]))
 check(Book.valid(copy[0],state) and Book.entry(copy[0],copy[1],1).text=="My first view.","same-minute JSON round trip")
 check(Book.entry(d,album,0).text=="My second view.","identical pixels get separate captions")
 var removed=Book.remove(d,album,0)
 album.pop_front()
 check(Book.entry(removed,album,0).text=="My first view." and Book.clean(d,album).is_empty(),"remove identified duplicate or retire ambiguous external change")
 var legacy=Book.write({},album,0,"A keepsake from the coast.")
 check(Book.entry(legacy,album,0).mode=="legacy" and not Book.suggest({},album,0,0).is_empty(),"old photos need no model")
 for bad in ["","A".repeat(161),"123","A\nB",null]:
  check(Book.write(legacy,album,0,bad)==legacy,"invalid caption rejected")
 for bad in [null,[],{"bad":[]},{"a".repeat(64):[{}]},{"b".repeat(64):[{"text":"not enough"}]}]:
  check(not Book.valid(bad,state),"bad journal rejected")

func restart():
 var state=unpack(disk)
 if state.is_empty():return false
 # The existing phone opens the same picture with its original loader.
 var desk=preload("res://scripts/features/lights/desk.gd").new()
 desk.open(g.sim,"phone",Phone)
 desk.game.mount(desk,g)
 desk.game.act(desk,"tab",3)
 check(desk.game.view!=null and desk.game.view.get_width()==420 and desk.data.album[0][5]==saved_pic,"original phone opens the journal picture")
 desk.game.act(desk,"flip",1)
 check(desk.game.select==1 and desk.game.view!=null,"original album can flip past it")
 check(Book.valid(state.data,state.state) and g.sim.valid(state.state),"validated JSON readback")
 j.release()
 j=Journal.new()
 j.attach(g,f)
 g.s.extensions.lights.phone=state.state.extensions.lights.phone
 key(KEY_J)
 await frames(3)
 check(j.page=="album" and j.note==saved_note and j.album[0][5]==saved_pic,"read back exact caption and pixels into new instance")
 if not await press("enlarge"):return false
 check(j.page=="large" and j.index==0,"view journal photo")
 if not await press("back"):return false
 await frames()
 # Swipe left from the unbuttoned paper beside the photograph.
 var origin=g.view*Vector2(.71,.43)
 touch(origin,true,7)
 drag(7,origin-Vector2(126,4))
 touch(origin-Vector2(126,4),false,7)
 check(j.index==1 and j.album[1][5]!=saved_pic and j.note!=saved_note,"older selfie owns a different page")
 if not await press("prev"):return false
 check(j.index==0 and j.note==saved_note,"return to companion page")
 if not await press("lang"):return false
 check(g.language.chinese and j.note==saved_note,"Chinese UI preserves the note")
 await snap("journal-zh")
 if not await press("back"):return false
 return await exit_camera()

func south():
 key(KEY_F2)
 await frames()
 check(f.point==Vector2(-63.,52.) and f.stage.can_stand(f.point,f.heading),"reachable second location")
 key(KEY_H)
 await frames(3)
 check(j.mode=="scene" and j.page=="camera" and j.readbacks==0,"H opens a landscape at the quay without reading pixels")
 if f.stage.lens_filter:check(f.stage.lens_filter.get_shader_parameter("portrait")==0.,"landscape lens focuses at distance")
 await snap("quay-zh")
 if not await shutter():return false
 if not await press("keep"):return false
 photo("scene")
 check(j.album[0][4]!=j.album[1][4],"two different real locations")
 check(j.album[1][5]==saved_pic and Book.entry(j.data,j.album,1).text==saved_note,"insert preserves older journal")
 if not await press("back"):return false
 return await exit_camera()

func capacity():
 var phone=Phone.read(g.s)
 while phone.album.size()<Phone.CAP:
  var row=phone.album[0].duplicate()
  row[1]-=phone.album.size()
  phone.album.append(row)
 # Give the confirmation screen two visibly different real photos.
 var oldest=phone.album[2].duplicate()
 oldest[1]=phone.album[-1][1]
 phone.album[-1]=oldest
 var data=Book.write(unpack(disk).data,phone.album,9,"The oldest day.")
 check(persist(phone,data),"ten-photo fixture without changing the old schema")
 var before=phone.album.duplicate(true)
 var original=unpack(disk)
 key(KEY_H)
 await frames(3)
 if not await shutter() or not await press("keep"):return false
 check(j.page=="full" and phone.album==before,"explicit replacement required")
 await snap("full-zh")
 if not await press("back") or not await press("retake"):return false
 check(j.page=="camera" and Phone.read(g.s).album==before and original==unpack(disk),"cancel preserves all ten originals and journal")
 if not await shutter() or not await press("keep"):return false
 reject=true
 await press("replace")
 check(j.page=="full" and Phone.read(g.s).album==before and original==unpack(disk),"failed replacement leaves all originals")
 reject=false
 if not await press("replace"):return false
 j.action("journal:replace")
 check(j.album.size()==Phone.CAP and j.album.slice(1)==before.slice(0,9),"replace only oldest once")
 check(not JSON.stringify(j.data).contains("The oldest day.") and Book.entry(j.data,j.album,2).text==saved_note,"evict only oldest metadata")
 await frames()
 check(j.textures.size()>0 and j.textures.size()<Phone.CAP,"decode only visible photos")
 for i in 2:
  if not await press("next"):return false
 check(j.note==saved_note,"selected photo after replacement")
 if not await press("delete") or not await press("delete_cancel"):return false
 check(j.album.size()==10 and j.note==saved_note,"delete cancellation")
 if not await press("delete") or not await press("confirm"):return false
 check(j.album.size()==9 and not JSON.stringify(j.data).contains(saved_note),"delete photo and journal together")
 if not await press("back"):return false
 return await exit_camera()

func damaged():
 var phone=Phone.read(g.s)
 var row=phone.album[0]
 var bytes=PackedByteArray([255,216,255])
 bytes.resize(128)
 bytes.append_array(PackedByteArray([255,217]))
 var good=row[5]
 row[5]=Marshalls.raw_to_base64(bytes)
 check(Phone.valid(phone,g.s) and Exposure.decode(row)==null,"damaged image with legacy JPEG markers")
 var checkpoint=writes
 key(KEY_J)
 await frames(3)
 check(j.page=="album" and not j.textures.get(0),"placeholder instead of stale texture")
 if not await press("next"):return false
 await frames()
 check(j.index==1 and j.textures.get(1)!=null,"other photos still accessible")
 if not await press("back") or not await exit_camera():return false
 row[5]="not a JPEG"
 check(not j.open(g,f,{"persist":persist}) and row[5]=="not a JPEG","malformed phone stays untouched")
 row[5]=good
 check(not j.open(g,f,{"data":{"bad":[]},"persist":persist}) and writes==checkpoint,"refuse malformed journal without saving")
 return true

func evening():
 # Preview the original sunset/rain presets without changing the life clock.
 var original=f.preview
 var stored=unpack(disk)
 var commits=writes
 for light in [2,1]:
  key(KEY_F2 if light==2 else KEY_F1)
  f.preview=light
  f.sync_light(g)
  await frames(2)
  key(KEY_H)
  await frames(3)
  if j.grid and not await press("grid"):return false
  if light==1 and (not await press("pair") or j.mode!="pair"):return false
  await snap("quay-night" if light==2 else "together-sunset")
  if not await shutter():return false
  if light==1:await snap("proof-zh")
  if not await press("back"):return false
  check(j.page=="" and pose()==old_pose and g.ui.visible,"cancel review restores street")
  check(unpack(disk)==stored and writes==commits,"abandoned exposure never saved")
 f.preview=original
 f.sync_light(g)
 return true

func recycle():
 # Stop unrelated walking simulation during the leak measurement: a passing
 # pedestrian may otherwise lazily add a permanent skinned mesh to the coast.
 g.set_process(false)
 await frames(3)
 var nodes=get_node_count()
 var count=views()
 var used=Performance.get_monitor(Performance.MEMORY_STATIC)
 var rendered=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)
 for i in 12:
  key(KEY_J)
  await frames(3)
  check(j.page=="album" and j.readbacks==0 and views()==count,"reuse original street viewport")
  var weak=[]
  for tex in j.textures.values():
   if tex:weak.append(weakref(tex))
  key(KEY_ESCAPE)
  await frames()
  key(KEY_ESCAPE)
  await frames(3)
  for ref in weak:check(ref.get_ref()==null,"release thumbnail")
  check(j.page=="" and j.textures.is_empty() and views()==count and nodes==get_node_count(),"release cycle "+str(i))
 print("RELEASE cycles=12 nodes=",nodes,"->",get_node_count()," views=",count,"->",views()," static=",used,"->",Performance.get_monitor(Performance.MEMORY_STATIC)," texture_bytes=",rendered,"->",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED))
 g.set_process(true)
 return true

func rebuild():
 for level in [0,2]:
  key(KEY_H)
  await frames(3)
  check(j.page=="camera","active camera before rebuild")
  f.quality=level
  f.rebuild(g)
  await frames(4)
  check(j.page=="" and g.ui.visible and g.is_processing() and g.is_processing_input(),"retire obsolete camera at quality "+str(level))
  key(KEY_F1)
  key(KEY_H)
  await frames(3)
  if not await press("selfie"):return false
  composition()
  await snap("portrait-"+("low" if level==0 else "high"))
  if not await shutter() or not await press("retake") or not await exit_camera():return false
 return true

func tour():
 if not await enter_clock() or not await controls():return false
 if not await portrait():return false
 rules(Phone.read(g.s).album[0])
 if not await restart() or not await south():return false
 if not await capacity() or not await damaged():return false
 if not await evening():return false
 if not await recycle() or not await rebuild():return false
 return true

extends "res://tools/bay32/pets/play.gd"

# Play and acceptance use the same host, input layer, camera, adoption
# methods and ticking order. All image files stay beneath the QA HOME.
const Pelt=preload("res://scripts/features/bay32/pets/art/pelt.gd")
var output=""
var shots=0

func run():
 if not flags_ok():return
 start_game()
 if visual:
  var size=DisplayServer.window_get_size()
  output=OS.get_environment("HOME").path_join("pets/%dx%d"%[size.x,size.y])
  check(DirAccess.make_dir_recursive_absolute(output)==OK,"capture directory")
 await ownership()
 await bridges()
 check_nearby()
 crossing()
 await transitions()
 await games()
 await nursery()
 await graphics()
 shutdown()
 await process_frame
 start_game(1,true)
 await cats()
 multi_pet()
 check(checks>200 and (not visual or shots>=7),"complete pet route")
 print("Pet walk images=",shots," directory=",output)
 await finish()

func together(label,angle,distance=3.19,height=.92,include_ball=false):
 if not visual:return
 var d=pets.snapshot()
 var focus=d.pos
 if include_ball:
  var b=f.stage.get_node("PetWalk/ParkToys/FetchBall").position
  var ball=Vector2(b.x,b.z)
  if ball.distance_to(f.point)>d.pos.distance_to(f.point):focus=ball
 var mid=f.point.lerp(focus,.5)
 var at=Vector3(mid.x,f.stage.ground_height(mid)+height,mid.y)
 var safe=maxf(distance,(focus.distance_to(f.point)+1.14)*1.36*g.view.y/g.view.x)
 await capture(label,angle,safe,at)

func capture(label,angle=null,distance=1.72,center=null):
 if not visual:return
 var cam=f.stage.cam
 var lens=f.stage.lens_filter
 var original=cam.transform
 var focus=lens.get_shader_parameter("focus_m") if lens else 0.
 if panel:panel_camera()
 elif center!=null:compose(center,angle,distance,.17,true)
 elif angle!=null:portrait(angle,distance)
 g.ui.queue_redraw()
 for i in 3:
  await process_frame
  RenderingServer.force_draw(false)
 var im=root.get_texture().get_image()
 var path=output.path_join(label+".jpg")
 check(im!=null and im.save_jpg(path,.96)==OK,"capture "+label)
 shots+=1
 cam.transform=original
 if lens:lens.set_shader_parameter("focus_m",focus)
 var v=f.stage.viewport
 var draws=v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
 var triangles=v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
 check(draws>0 and triangles>0,label+" street viewport rendered")
 print("PETS VIEW ",label," quality=",f.quality," draws=",draws," primitives=",triangles," camera=",v.size)

func round_trip(label):
 var data=JSON.parse_string(JSON.stringify(g.s))
 check(g.sim.valid(data) and not data.extensions.get("lights",{}).has("bay32_pets"),"valid JSON and no new key / "+label)
 return data

func ids():
 return pets.options(g,f).map(func(i):return i.id)

func reject(op):
 var before=g.s.duplicate(true)
 check(not command(op) and g.s==before,"reject "+op+" without changing save")

func ownership():
 var before=g.s.duplicate(true)
 check(not pets.snapshot().visible and ids().is_empty() and pets.nearby(g,f).is_empty(),"old life without pets")
 for op in ["dog","cat","young","pet","come","wand","fetch","end","unknown"]:reject(op)
 check(g.s==before,"no implicit adoption")
 var p=g.venues.pastimes
 p.mode="pet"
 p.pet(g,"switch")
 p.pet(g,"adopt")
 p.mode="hub"
 step_many(10)
 var legacy=p.walk.pup
 var dog=Family.H.dog(g.s)
 check(dog.id==1 and dog.follow and pets.snapshot().id=="dog","legacy Cream dog")
 check(is_instance_valid(legacy) and f.stage.find_children("WalkingPuppy*","Node3D",true,false).size()==1,"single WalkingPuppy")
 check(pets.snapshot().visible and pets.snapshot().leashed,"adult dog on lead")
 reject("cat")
 reject("young")
 # Trigger the real Life.save error path without ever opening a player slot.
 var scratch=g.Life.new(false,"user://pet-walk-missing-%d/test.json"%Time.get_ticks_usec())
 scratch.s=g.s
 scratch.local=true
 var sim=g.sim
 g.sim=scratch
 var note=p.note
 var state=g.s.duplicate(true)
 check(not command("end") and not scratch.saved,"failed follow save rejected")
 check(g.s==state and p.note==note and not scratch.dirty and pets.snapshot().visible,"preference, note, dirty bit and walk restored")
 g.sim=sim
 check(command("end") and not dog.follow,"end through My Puppy")
 step_many(3)
 check(not pets.snapshot().visible and not legacy.visible,"resting dog hidden")
 reject("end")
 check(command("dog") and dog.follow,"restart My Puppy")
 step_many(8)
 check(legacy==p.walk.pup and pets.snapshot().visible,"reuse existing dog")
 var old=round_trip("legacy")
 g.s.extensions=old.extensions
 step_many(4)
 check(pets.snapshot().name=="Cream","restore dog from JSON")
 inspect_rig()
 await capture("park")

func inspect_rig():
 var rigs=f.stage.find_children("Companion","Skeleton3D",true,false)
 check(rigs.size()==1,"one animated pet skeleton")
 if rigs.size()!=1:return
 var model=rigs[0]
 var skin=model.get_child(0)
 check(model.get_bone_count()==Pelt.JOINTS and skin.skin and skin.mesh.get_surface_count()==1,"single skinned surface")
 var anchor=model.get_bone_pose(Pelt.LEAD).origin
 var grip=model.get_bone_pose(Pelt.CLIP-1).origin
 var middle=model.get_bone_pose(Pelt.LEAD+7).origin
 check(anchor.distance_to(model.get_bone_pose(Pelt.BODY)*Pelt.RING)<.001,"lead clipped to harness ring")
 check(anchor.distance_to(grip)>.28 and middle.y<anchor.lerp(grip,7./15.).y,"held lead sags under gravity")
 for i in 4:
  var paw=model.to_global(model.get_bone_pose(Pelt.LEGS+3*i+2).origin)
  var gap=paw.y-f.stage.ground_height(Vector2(paw.x,paw.z))
  check(gap>.015 and gap<.08,"paw rests on pavement")
 var tip=model.get_bone_pose(Pelt.TIP).origin
 var ears=model.get_bone_pose(Pelt.LEFT)
 step_many(7)
 check(model.get_bone_pose(Pelt.TIP).origin.distance_to(tip)>.001 and model.get_bone_pose(Pelt.LEFT)!=ears,"breathing, ears and tail")
 print("PETS MESH ",pets.snapshot().id," tier=",f.quality," joints=",model.get_bone_count()," triangles=",skin.mesh.surface_get_array_index_len(0)/3)


func bridges():
 var dog=Family.H.dog(g.s)
 var bond=dog.bond
 var walked=0.
 # extensions.gd installs Pastimes before Coast. Each real mileage sample
 # sees the position at the start of the frame, prior to that frame's step.
 check(g.venues.tickers.find(g.venues.pastimes)<g.venues.tickers.find(f),"legacy ticker order")
 # Most of the first 50 m happen on the bridges, including two reversals.
 for span in f.stage.district.bay.quay.SPANS:
  for reverse in [false,true]:
   var a=span[int(reverse)]
   var b=span[1-int(reverse)]
   var dir=a.direction_to(b)
   place(a,atan2(-dir.x,-dir.y))
   step_many(14)
   var n=ceili(a.distance_to(b)/.14)
   var dt=a.distance_to(b)/n/2.68
   for i in n:
    var old=f.point
    g.finger_axis=dir.rotated(f.stage.angle)
    advance(dt)
    var d=pets.snapshot()
    check(d.visible and d.leashed and d.pos.is_finite() and not f.stage._blocked(d.pos),str(span[2])+" clear paws "+str(i))
    check(absf((d.pos-a).dot(dir.orthogonal()))<2.3 and d.pos.distance_to(f.point)<2.73,"inside rails and within reach")
    check(absf(dog.meters-minf(50.,walked))<.002,"exactly one distance update")
    walked+=f.point.distance_to(old)
    if i==n/2 and not reverse and span==f.stage.district.bay.quay.SPANS[0]:
     await capture("bridge")
   g.clear_inputs()
   check(f.point.distance_to(b)<.006,"traverse "+str(span[2]))
   step_many(12)
   check(absf(dog.meters-minf(50.,walked))<.002,"last step counted at rest")
 check(walked>50. and dog.meters==50. and dog.bond==bond+4 and dog.walk==g.s.day,"50 m paid once")
 check(g.s.today.count("I took my dog for a walk.")==1,"one walk journal event")
 print("PETS DISTANCE walked=",walked," credited=",dog.meters," bond delta=",dog.bond-bond)

func check_nearby():
 # The host asks for an action only after checking the existing street.
 # Move out of reach between presenting a command and dispatching it.
 var item={}
 for at in [Vector2(-54,9),Vector2(-15,10),Vector2(8.8,-46),Vector2(8.1,-12)]:
  place(at)
  step_many(9)
  item=pets.nearby(g,f)
  if not item.is_empty():break
 check(not item.is_empty() and item.id.begins_with("pets:") and item.label!="" and item.distance<1.4,"one nearby pet action")
 if item.is_empty():return
 var before=g.s.duplicate(true)
 var owner=f.point
 f.point+=Vector2(9.,0.)
 check(not pets.activate(g,f,item.id) and g.s==before,"reject stale nearby command out of reach")
 f.point=owner
 var d=pets.snapshot()
 var pixel=f.stage.cam.unproject_position(d.mouth.lerp(d.crown,.53))*g.view/Vector2(f.stage.viewport.size)
 check(pets.pick(g,f,Vector2.ZERO)=="" and pets.pick(g,f,pixel)==item.id,"direct tap on the visible animal")
 check(pets.activate(g,f,item.id),"activate nearby command at valid distance")
 step_many(3)
 pets.cancel()
 step_many(8)

func crossing():
 f.jump(g,1)
 var j=f.stage.traffic.junction
 j.phase=j.GREEN
 j.elapsed=0.
 step_many(8)
 check(f.town.command(g,f,"cross"),"request real signal")
 var waited=false
 var crossed=false
 for i in 680:
  advance(.05)
  var d=pets.snapshot()
  if f.mode=="wait":
   waited=true
   check(d.waiting and d.visible and d.pos.x>6.65,"wait on pavement")
  elif f.mode=="cross":
   crossed=true
   check(d.visible and absf(d.pos.y-f.town.STRIPES)<1.5 and not f.stage.traffic.blocks(d.pos),"inside the assisted crossing")
  elif f.mode=="walk":break
 check(waited and crossed and f.mode=="walk" and f.point.x< -6.6,"crossing completed")
 step_many(14)
 check(pets.snapshot().pos.x< -6.6,"pet reaches opposite pavement")

func transitions():
 var p=g.venues.pastimes
 var dog=Family.H.dog(g.s)
 var bond=dog.bond
 f.menu(g)
 f.command(g,"bike")
 step_many(3)
 check(f.stage.travel=="bike" and not pets.snapshot().visible and not p.walk.pup.visible,"bicycle stows dog")
 reject("come")
 f.menu(g)
 f.command(g,"walk")
 step_many(4)
 check(pets.snapshot().visible,"return after cycling")
 place(Vector2(8.30,-21.9))
 advance(.04)
 check(f.motor.start(g,f),"enter car")
 step_many(8)
 check(f.motor.driving and not pets.snapshot().visible and not p.walk.pup.visible,"dog stowed in car")
 reject("pet")
 f.motor.park(g,f)
 step_many(9)
 check(f.mode=="walk" and pets.snapshot().visible,"dog resumes walking after parking")
 g.s.rent=g.s.day
 var stage=f.stage
 detach()
 f.enter_home(g)
 step_many(6)
 await process_frame
 check(not is_instance_valid(stage) and f.mode=="home","outdoor stage released at home")
 check(p.walk.pup.visible and p.walk.pup.get_parent()==f.home.stage,"one original indoor puppy")
 var indoor=p.walk.pup
 f.leave_home(g)
 step_many(10)
 await process_frame
 check(not is_instance_valid(indoor) and pets.snapshot().visible and p.walk.pup.get_parent()==f.stage,"walk resumes on home exit")
 check(dog.bond==bond and g.s.today.count("I took my dog for a walk.")==1,"no second walk reward")
 round_trip("transport and home")

func games():
 park()
 step_many(12)
 check(command("stay"),"stay")
 step_many(15)
 var start=pets.snapshot().pos
 g.finger_axis=Vector2.UP.rotated(f.stage.angle)
 step_many(6)
 g.clear_inputs()
 var held=pets.snapshot()
 check(held.action=="stay" and held.pos.distance_to(start)<.09,"wait in place while owner moves")
 check(command("come"),"recall")
 step_many(8)
 await together("recall",2.64,3.33)
 await together("recall-side",-1.51)
 step_many(22)
 check(pets.snapshot().pos.distance_to(f.point)<1.1 and pets.snapshot().pos.distance_to(start)>.25,"comes to heel")
 check(not pets.throw_to(g,f,Vector2.INF),"invalid aim rejected")
 check(not pets.throw_to(g,f,f.point+Vector2(.1,0.)),"do not throw at own feet")
 for i in 48:
  if pets.snapshot().action=="follow":break
  advance(.04)
 check(pets.snapshot().action=="follow","recall completes and unlocks commands")
 check(command("stay"),"stay again")
 step_many(4)
 check(command("follow"),"release stay explicitly")
 step_many(8)
 park()
 step_many(16)
 var before=Family.H.dog(g.s).duplicate(true)
 check(command("fetch"),"throw a ball in Maple Park")
 step_many(6)
 reject("fetch")
 check(pets.snapshot().ball,"ball in flight")
 # A paused app clears the same pending action and touch as the real relay.
 var relay_test=Relay.new()
 relay_test.host=self
 relay_test._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 g._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 check(suspended and not pets.snapshot().ball,"background cancels the throw")
 var on_pause=pets.snapshot()
 step_many(80)
 check(pets.snapshot()==on_pause,"no motion while suspended")
 relay_test._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 relay_test.free()
 step_many(10)
 check(command("fetch"),"throw after resume")
 var phases=[]
 var high=0.
 var ball=f.stage.get_node("PetWalk/ParkToys/FetchBall")
 for i in 250:
  advance(.04)
  var d=pets.snapshot()
  high=maxf(high,d.pos.distance_to(f.point))
  if d.action not in phases:phases.append(d.action)
  if d.action=="fetch" and d.age>.65 and d.age<.75:
   check(ball.visible and ball.position.y>f.stage.ground_height(f.point)+.6,"ball follows a lifted arc")
  if d.action=="fetch" and d.age>=.68 and d.age<.72:
   await together("throw",1.84,3.53,1.01,true)
   await together("throw-side",-1.89,3.67,1.02,true)
  if d.action=="return":
   check(ball.visible and ball.position.distance_to(d.mouth)<.002,"return tracks actual muzzle")
  if d.action=="deliver" and d.age>.62:
   check(ball.position.distance_to(d.hand)<.002,"release at actual palm")
  if d.action=="return" and d.pos.distance_to(f.point)>1.55 and d.speed>1.5 and "shot" not in phases:
   phases.append("shot")
   check(d.ball and d.mouth.is_finite(),"carry at muzzle")
   await capture("retrieve",face_angle(),2.05)
   await capture("retrieve-front",-.39,1.82)
  if d.action=="return" and d.pos.distance_to(f.point)<2.41 and "close" not in phases:
   phases.append("close")
   await capture("retrieve-near",.56,1.88)
   await together("retrieve-pair",1.59,3.64,.97,true)
 check(high>2. and "fetch" in phases and "return" in phases and "shot" in phases and not pets.snapshot().ball,"chase, pick up, carry and release "+str(phases))
 check(pets.snapshot().leashed and not ball.visible,"clip lead back on")
 check(command("pet"),"pet adult")
 for i in 50:
  advance(.04)
  if pets.snapshot().action=="pet":break
 step_many(21)
 check(pets.snapshot().action=="pet" and pets.snapshot().hint!="","silent petting feedback")
 var pat=pets.snapshot()
 check(pat.hand.distance_to(pat.crown)<.115,"palm reaches the crown")
 await together("pat",PI-.17,2.78,.82)
 await together("pat-side",.14,2.79,.82)
 await capture("pat-close",2.8,1.99)
 step_many(85)
 check(Family.H.dog(g.s)==before,"no duplicated care, bond or daily walk")
 place(f.STOPS[0][1])
 step_many(5)
 reject("fetch")
 check(not pets.throw_to(g,f,f.point+Vector2(1,0)),"no free aim off site")
 check(f.primary(g)!="" and pets.nearby(g,f).is_empty(),"door takes priority")
 # This line through the eastern tulips is passable to Alex. The pet must
 # find a clear throw instead of running through the low decorative posts.
 place(Vector2(91.45,-25.2))
 step_many(12)
 var aim=f.point+Vector2(0.,-4.3)
 check(pets.throw_to(g,f,aim) and pets.snapshot().target.distance_to(aim)>.4,"detour the tulip border")
 var clear=true
 var returned=false
 for i in 165:
  advance(.04)
  var pet=pets.snapshot()
  clear=clear and pet.visible and not pets.route.in_bed(pet.pos)
  returned=returned or pet.action=="return"
 check(clear and returned and not pets.snapshot().ball,"clear return from east lawn")
 park()
 step_many(15)
 round_trip("games")

func nursery():
 check(Family.act(g.sim,"pair",1)!="","start litter")
 step_many(4)
 reject("young")
 check(g.sim.sleep_at(3) and g.sim.sleep_at(3),"birth")
 reject("young")
 check(Family.act(g.sim,"name",3)!="","name young pet")
 step_many(4)
 check(command("young"),"select new puppy")
 step_many(10)
 var young=pets.snapshot()
 check(young.young and young.species=="dog" and young.name=="Poppy","young profile")
 var adult=Family.H.dog(g.s).duplicate(true)
 g.finger_axis=Vector2.UP.rotated(f.stage.angle)
 step_many(8)
 g.clear_inputs()
 check(Family.H.dog(g.s)==adult and f.point.distance_to(LAWN)>.6,"puppy walk never logs adult distance")
 await rebuild_guest("young")
 park()
 step_many(16)
 check(command("fetch"),"short puppy game")
 var far=0.
 for i in 200:
  advance(.04)
  far=maxf(far,pets.snapshot().pos.distance_to(f.point))
 check(far>1. and far<3.2 and not pets.snapshot().ball,"short play radius "+str(far))
 await capture("puppy",face_angle(),1.35)
 for op in Family.CARE:check(Family.act(g.sim,op)!="","care "+op)
 var scale_before=pets.art.radius
 var coat=pets.profile.coat
 for day in 3:
  check(g.sim.sleep_at(3),"grow puppy")
  step_many(6)
  var d=pets.snapshot()
  check(d.id=="young" and d.growth==day+1 and d.young==(day<2),"same named pet grows at home and outside")
  check(pets.art.radius>scale_before and pets.profile.coat==coat,"growing size and stable coat")
  scale_before=pets.art.radius
 check(command("fetch"),"grown pet still plays")
 check(Family.ready(g.s,Family.litter(g.s)),"ready for a new family")
 var other=Family.homes(g.s)[0]
 check(Family.act(g.sim,"place",other)!="","adopted by friend")
 reject("fetch")
 step_many(12)
 check(not pets.snapshot().ball and pets.snapshot().id=="dog" and "pets:young" not in ids(),"adopted-away pet gone, original stays")
 reject("young")
 var copy=round_trip("adoption")
 check(copy.extensions.lights.pets.album.size()==1,"album preserved")

func rebuild_guest(id):
 if visual:RenderingServer.force_draw(false)
 var prior=f.stage
 detach()
 f.rebuild(g)
 step_many(15)
 await process_frame
 check(not is_instance_valid(prior) and pets.snapshot().visible and pets.snapshot().id==id,"keep selected "+id+" on stage rebuild")
 check(f.stage.find_children("Companion","Skeleton3D",true,false).size()==1,"one guest after rebuild")

func graphics():
 if visual:RenderingServer.force_draw(false)
 for level in [0,2,1]:
  var prior=f.stage
  detach()
  f.quality=level
  f.rebuild(g)
  step_many(16)
  await process_frame
  check(not is_instance_valid(prior) and f.stage.quality==level,"rebuilt quality "+str(level))
  check(pets.snapshot().visible and f.stage.find_children("WalkingPuppy*","Node3D",true,false).size()==1,"one dog after rebuild")
  inspect_rig()
  if level==0:
   g.toggle_language()
   check(g.language.chinese and f.stage.reflection==null,"Chinese and no low-tier reflection")
   panel=true
   await capture("menu-zh-low")
   panel=false
   check(command("stay"),"low-tier voice cue")
   step_many(6)
   var zh=pets.snapshot().hint
   await capture("stay-zh-low",face_angle(),1.88)
   g.toggle_language()
   var en=pets.snapshot().hint
   check("Stay!" in zh and "Stay!" in en and zh!=en,"live translation preserves English cue")
   pets.cancel()
  if level==2:
   check(not g.language.chinese and command("stay"),"English on high")
   step_many(14)
   await capture("stay-en-high",face_angle())
   pets.cancel()
   await capture("park-high")
   detach()
   await process_frame
   await capture("released-high")
   var old=g.venues.pastimes.walk.pup
   check(f.stage.find_children("Companion","Skeleton3D",true,false).is_empty(),"release removes the pet rig")
   check(is_instance_valid(old) and not old.visible,"empty baseline after release")
   g.venues.pastimes.walk.update(f,Family.H.dog(g.s),.04)
   check(old.visible,"original walk works after release")
   await capture("legacy-high")
   sync_stage()
   step_many(3)
 f.preview=1
 f.sync_light(g)
 step_many(12)
 await together("golden-hour",2.89,3.1)
 f.preview=2
 f.sync_light(g)
 step_many(12)
 await together("night-walk",2.89,3.1)
 check(g.sim.valid(g.s),"old data still valid on all tiers")

func cats():
 var cat=pets.snapshot()
 check(cat.id=="cat" and cat.species=="cat" and cat.visible,"Froth joins")
 check(Family.H.dog(g.s).is_empty() and not is_instance_valid(g.venues.pastimes.walk.pup),"no borrowed dog in cat family")
 inspect_rig()
 await rebuild_guest("cat")
 reject("dog")
 reject("fetch")
 var initial=ids()
 g.toggle_language()
 var en=pets.options(g,f)
 g.toggle_language()
 check(initial==ids() and en!=pets.options(g,f),"same commands and translated labels")
 check(command("wand"),"wand game")
 var phases=[]
 for i in 180:
  advance(.04)
  var d=pets.snapshot()
  if d.action=="wand" and d.age>=.6 and d.age<.64:
   await together("teaser",1.77)
  if d.action in phases:continue
  phases.append(d.action)
  if d.action=="pounce":
   step_many(6)
   await together("cat-zh",1.81)
   await together("cat-side",-1.73)
   await capture("cat-close",2.60,1.57)
 check("pounce" in phases and not pets.snapshot().ball,"cat leaps for wand "+str(phases))
 check(command("young"),"choose a kitten")
 step_many(12)
 check(pets.snapshot().young and pets.snapshot().species=="cat","kitten profile")
 check(command("wand"),"kitten can follow the wand")
 step_many(15)
 await together("kitten",1.7)
 pets.cancel()
 step_many(26)
 await capture("kitten-close",face_angle(),1.49)
 check(command("end"),"stop cat walk")
 step_many(6)
 check(not pets.snapshot().visible and not pets.snapshot().ball,"clean stop")
 check(command("cat"),"rejoin")
 step_many(10)
 check(pets.snapshot().visible,"return without duplicates")
 round_trip("cats")

func multi_pet():
 # A cat household can adopt a dog through My Puppy. Do not write to
 # Hearth's selected pet or count the parent's steps while walking a guest.
 var p=g.venues.pastimes
 p.mode="pet"
 p.pet(g,"adopt")
 p.mode="hub"
 step_many(4)
 var dog=Family.H.dog(g.s)
 var home=Family.home(g.s)
 check(home.cat and dog.follow and pets.snapshot().id=="dog","legacy dog and cat in one family")
 var chosen=home.show_cat
 var old=dog.duplicate(true)
 check(command("cat") and not p.walk.pup.visible,"only cat on street")
 g.finger_axis=Vector2.RIGHT.rotated(f.stage.angle)
 step_many(8)
 g.clear_inputs()
 check(dog==old and home.show_cat==chosen,"cat walk leaves dog and household preference intact")
 check(command("young") and pets.snapshot().species=="cat","choose kitten despite active adult dog at home")
 check(command("dog") and p.walk.pup.visible,"original puppy visible again")
 step_many(5)
 check(dog==old and home.show_cat==chosen,"guest steps never credited to dog on return")
 var slot=p.walk
 pets.attach(g,f)
 check(p.walk==slot and f.stage.find_children("Companion","Skeleton3D",true,false).size()==1,"attach twice is safe")
 pets.release()
 pets.release()
 check(p.walk!=slot and not f.stage.has_node("PetWalk") and not f.stage.find_child("Companion",true,false),"release twice restores pastimes and removes toys")
 pets.attach(g,f)
 step_many(4)
 check(pets.snapshot().visible and dog==old,"attach after release")
 round_trip("both species")

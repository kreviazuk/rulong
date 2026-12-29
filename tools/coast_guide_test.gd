extends "res://tools/coast_test.gd"
const Atlas=preload("res://tools/atlas_helper.gd")

const OUT="res://output/coast_guide/"
const Places=preload("res://scripts/features/world_places.gd")
const BayFixture=preload("res://tools/quay_fixture/bay.gd")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 f=g.venues.coast
 f.open(g)
 g.activate(C+"word_park")
 check(f.at_cafe() and g.page==f.PAGE,"cannot enter Word Park from the cafe")
 g.activate(C+"door:24")
 check(f.at_cafe() and g.page==f.PAGE,"cannot enter arcade from the cafe")
 await tap(C+"menu")
 await snap("menu")
 await tap(C+"guide")
 await frame()
 var island=f.guide.quay(f.stage.district)
 check(f.guide.FIRST_QUAY==25 and f.guide.PARK==15 and f.guide.BEACH==16,"seventeen venues and eight outdoor stops")
 check(f.guide.NAMES.size()==(33 if island else 25),"only available place names")
 _overview(island!=null)
 check(f.guide.ARCADE==24 and f.guide.NAMES[24]=="Arcade","arcade appended after Word Park")
 check(f.guide.NAMES.slice(20,22)==["Cloud Peak","Sun Pyramid"],"mainland destinations follow the islands")
 check(f.guide.DONKI==22 and f.guide.NAMES[22]=="Don Quijote","new shop follows all previous destinations")
 for alias in ["Don Quijote","Donki","the convenience store"]:
  var reply=Places.answer(g,"Where is "+alias+"?",Places.locate(g),0)
  check(reply.get("target",-1)==22 and "post office" in reply.pair[0],"directions to "+alias)
 for alias in ["Word Park","the Ferris wheel","the amusement park"]:
  var reply=Places.answer(g,"Where is "+alias+"?",Places.locate(g),0)
  check(reply.get("target",-1)==23 and "North Oak Street" in reply.pair[0],"directions to "+alias)
 for alias in ["the arcade","the claw machine","the entertainment centre","the pool table","the pool hall"]:
  var reply=Places.answer(g,"Where is "+alias+"?",Places.locate(g),0)
  check(reply.get("target",-1)==24 and "east of the post office" in reply.pair[0],"directions to "+alias)
 check(not Atlas.find(g,"route:25").has_area(),"overview groups individual attractions at Lantern Quay")
 g.activate(C+"route:25")
 check(f.mode=="guide" and f.guide.destination==-1,"ignore hidden quay ID on the overview")
 await _directories()
 await snap("map")
 if island==null:
  g.activate(C+"quay_map")
  f.guide.start(g,f,25)
  check(f.mode=="guide" and not f.guide.quay_page and f.guide.destination==-1,"no island without terrain")
  check(Places.answer(g,"Where is Ring Toss?",Places.locate(g),0).get("target",-1)==-1,"no directions to a missing island")
  var original=BayFixture.install(f)
  await _island_zoom()
  BayFixture.restore(f,original)
  check(f.guide.NAMES.size()==25 and f.guide.quay(f.stage.district)==null,"restore original bay")
 else:await _island_zoom()
 await Atlas.choose(self,10)
 check(f.guide.destination==10 and f.at_cafe(),"route starts without jumping")
 await tap(C+"stop")
 check(f.guide.destination==-1,"cancel")
 await tap(C+"menu")
 await tap(C+"bike")
 check(not g.s.bike and f.guide.destination==7,"find the garage without paying")
 takeover()
 for id in [10,4,2,8,11,7,15,14,24,12,22,13,3,1,5,6,23,9,16,17,20,21,19,18,0]:
  if id==4:
   await tap(C+"menu")
   await tap(C+"run")
  if id==15:
   g.s.bike=true
   g.s.ride_on=true
  if id in [21,19]:
   await tap(C+"menu")
   await tap(C+("walk" if id==21 else "bike"))
  await tap(C+"menu")
  await tap(C+"guide")
  var start=f.point
  await Atlas.choose(self,id)
  check(f.point==start and f.guide.destination==id and not f.guide.enter_on_arrival,"guide to entrance "+str(id))
  if id==20:check(f.guide.path.has(f.stage.district.bay.highlands.WEST_BEND),"signposted western climb")
  var safe=true
  var walked=false
  for j in 2600:
   if f.guide.destination==-1:break
   var p=f.point
   g._process(.065)
   if f.point.distance_to(p)>.46 or f.stage._blocked(f.point):safe=false
   if id in [20,21,19] and not _on_ground():safe=false
   if absf(f.point.x)<6.5 and (f.mode!="cross" or f.stage.traffic.blocks(f.point)):safe=false
   if f.mode=="walk" and p!=f.point:walked=true
  var target=f.guide.goal(f.stage.district,id)
  check(safe and walked and f.guide.destination==-1 and f.point.distance_to(target)<.26,"arrive %d at %s actual %s"%[id,target,f.point])
  for j in 20:g._process(.045)
  if id in [20,21]:
   var actor=f.stage.family.family[0].body
   check(f.stage.travel==("bike" if id==20 else "walk"),"cycle up and walk down")
   check(f.stage.cam.is_position_in_frustum(actor.position+Vector3.UP),"framed above sea level "+str(id))
   var tip=f.stage.get_node("SunPyramid").position+Vector3.UP*21.25
   check(f.stage.cam.is_position_in_frustum(tip),"capstone visible from "+str(id))
  if id in [10,15,14,16,20,21,22,23,24,0]:await snap("route_"+str(id))
  if id==f.guide.DONKI:
   var here=Places.locate(g)
   check(here.here==id and "Don Quijote" in here.hint,"recognize the convenience store at its door")
   check(f.primary(g)=="door:22" and g.room<0,"ready to enter Don Quijote")
  elif id==f.guide.ARCADE:
   var here=Places.locate(g)
   check(here.here==id and "Maple Arcade" in here.hint and not here.inside,"arcade recognized on Shopping Street")
   await frame()
   check(g.nearest()==-1 and f.primary(g)=="door:24" and g.hitboxes.size()==2,"one arcade action without a legacy venue")
  elif id==f.guide.WORD_PARK:
   await check_park()
  elif id<15:
   check(g.nearest()==id and g.room<0,"at original doorway "+str(id))
   check(f.primary(g)==("cafe" if id==0 else "door:"+str(id)),"ready to enter "+str(id))
  else:check(g.nearest()==-1 and g.room<0,"outdoor destination "+str(id))
 await tap(C+"menu")
 await tap(C+"guide")
 await Atlas.choose(self,10)
 check(f.guide.destination==10 and f.stage.travel=="bike","start a route while cycling")
 takeover()
 check(g.cycling() and f.stage.travel=="bike","manual takeover keeps bicycle")
 if island!=null:await _quay_trip(island)
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Coast guide tests: ",checks," checks, passed=",checks-failed,", failures=",failed)
 quit(mini(1,failed))

func _quay_trip(island):
 # Start walking at the driver's actual drop-off. Parking changes the
 # collision field, so the next route must rebuild the guide's grid.
 var motor=f.motor
 check(motor.start(g,f),"drive from the cafe")
 if not motor.driving:return
 await tap(C+"park")
 var parked=motor.parked_box
 check(f.mode=="walk" and f.stage.travel=="walk" and f.stage.can_stand(f.point,f.heading),"park on an open sidewalk")
 check(parked.has_area() and parked in f.stage.clip_boxes and f.guide.grid==null,"invalidate route grid after parking")
 var bridges={}
 var speed="walk"
 for id in [27,18,25,28,31,29,30,32,26,0]:
  var start=f.point
  if id in [18,29]:
   speed="run" if id==18 else "bike"
   await tap(C+"menu")
   await tap(C+speed)
  await tap(C+"menu")
  await tap(C+"guide")
  await Atlas.choose(self,id)
  check(f.point==start and f.guide.destination==id and not f.guide.enter_on_arrival,"start without jumping to "+str(id))
  var target=f.guide.goal(f.stage.district,id)
  var waited=false
  var crossed=false
  var safe=true
  var paced=false
  for step in 2300:
   if f.guide.destination<0:break
   var previous=f.point
   g._process(.065)
   var distance=previous.distance_to(f.point)
   if distance>.44 or f.stage._blocked(f.point):
    if safe:printerr("Unsafe step ",previous," -> ",f.point," distance ",distance)
    safe=false
   if f.mode=="walk" and f.stage.travel==speed and distance>.1:paced=true
   if f.mode=="wait":waited=true
   if absf(f.point.x)<6.5:
    crossed=true
    if not waited or f.mode!="cross" or f.stage.traffic.blocks(f.point):
     if safe:printerr("Unsafe crossing ",f.point," mode ",f.mode," waited ",waited," traffic ",f.stage.traffic.blocks(f.point))
     safe=false
   for span in island.SPANS:
    if f.point.distance_to((span[0]+span[1])*.5)<2.5:bridges[span[2]]=true
  check(safe and paced and crossed==(start.x*target.x<0.),"%s safely to %d (safe %s, paced %s, crossed %s)"%[speed,id,safe,paced,crossed])
  check(f.guide.destination==-1 and f.point.distance_to(target)<.26 and f.mode=="walk" and g.room<0,"arrive %d at %s actual %s"%[id,target,f.point])
  if id>=25:
   await frame()
   check(g.nearest()==-1 and f.primary(g)=="quay:"+str(id) and g.hitboxes.size()==2,"one island entrance "+str(id))
 check(bridges.size()==2 and f.at_cafe(),"both bridges and return to the cafe")
 check(motor.parked_box==parked and parked in f.stage.clip_boxes,"car stays parked through the return trip")

func _overview(island):
 Atlas.check_hits(self)
 for area in ["town","shops","pier","shore","forest","peak","quay"]:
  var present=Atlas.find(g,Atlas.area_command(area),true).has_area()
  check(present==(area!="quay" or island),"available atlas region "+area)

func _directories():
 var start=f.point
 for area in ["town","shore","forest","peak"]:
  var entries=[]
  for id in 25:
   var op="route:"+str(id)
   if Atlas.area_for(op)==area:entries.append(op)
  if area=="shore":entries.append_array(["swim","rov_post"])
  if area=="forest":entries.append("woods")
  await tap(C+Atlas.area_command(area))
  await frame()
  check(f.guide.atlas.area==area and f.point==start,"focus "+area+" in place")
  await Atlas.directory(self,entries)
  await tap(C+"back")
  await frame()
  check(f.guide.atlas.area=="" and f.mode=="guide" and f.point==start,"restore atlas after "+area)

func _island_zoom():
 var d=f.stage.district
 var point=f.point
 await frame()
 _overview(true)
 await tap(C+"quay_map")
 await frame()
 check(f.guide.quay_page and f.mode=="guide" and f.point==point,"zoom to island without moving")
 await Atlas.directory(self,range(25,33).map(func(id):return "route:"+str(id)))
 for id in [-1,20,21,33]:g.activate(C+"route:"+str(id))
 check(f.guide.quay_page and f.guide.destination==-1 and f.point==point,"reject hidden and unknown routes")
 var aliases=["ring throw","catch the stars","Harbour Dash","bowling","basketball","whack-a-mole","Ferris wheel on Lantern Quay","radio station"]
 for i in 8:
  var id=25+i
  var name_en=BayFixture.Quay.NAMES[i]
  check(Places.name_en(id)==name_en and f.guide.goal(d,id)==f.guide.quay(d).GOALS[i],"fixed gate "+name_en)
  for alias in [name_en,aliases[i]]:
   var reply=Places.answer(g,"Where is "+alias+"?",Places.locate(g),0)
   check(reply.get("target",-1)==id and name_en in reply.pair[0] and "crosswalk" in reply.pair[0],"cross-town directions to "+alias)
  var at_gate=Places.locate({"room":-1,"venues":{"coast":{"stage":f.stage,"point":f.guide.goal(d,id)}}})
  check(at_gate.here==id and not at_gate.inside and name_en in at_gate.hint,"recognize outdoor stop "+name_en)
  var hours_reply=Places.answer(g,"Is this place open?",at_gate,0)
  check(hours_reply.get("target",-1)==id and "opening hours" in hours_reply.pair[0],"no invented hours at "+name_en)
  f.guide.start(g,f,id,true,"pair:1:2")
  check(f.guide.destination==-1 and f.guide.quay_page,"no legacy story at "+name_en)
 check(Places.answer(g,"Where is the Ferris wheel?",Places.locate(g),0).get("target")==23,"preserve Word Park directions")
 await snap("quay")
 await tap(C+"back")
 await frame()
 check(not f.guide.quay_page and f.mode=="guide" and f.point==point,"first back returns to the overview")
 _overview(true)

func check_park():
 var stage=f.stage
 var park=stage.district.fair
 var here=Places.locate(g)
 check(here.here==23 and "Word Park" in here.hint,"English directions know the gate")
 check(g.nearest()==-1 and g.room<0 and f.primary(g)=="word_park","one outdoor action without a legacy venue")
 var wheel=stage.get_node("WordPark/BigWheel")
 check(stage.cam.is_position_in_frustum(wheel.global_position+Vector3.UP*park.RADIUS),"entire wheel in frame")
 check(stage.cam.is_position_in_frustum(stage.family.family[0].body.position),"feet in frame")
 var pos=park.pods[0].position
 await frame()
 check(park.pods[0].position!=pos and park.pods[0].global_basis.y.is_equal_approx(Vector3.UP),"upright moving cabins")
 check(g.hitboxes.size()==2,"only clock and park action")

func _on_ground():
 var s=f.stage
 var rig=s.family
 var height=s.ground_height(f.point)
 if not s.cam.position.is_finite() or not is_finite(height):return false
 if absf(rig.family[0].body.position.y-height)>.12:return false
 return s.travel!="bike" or (rig.cycle.visible and absf(rig.cycle.position.y-height)<.12)

func takeover():
 var stick=g.joy_origin()
 touch(1,stick,true)
 drag(1,stick+Vector2(0,-41.))
 g._process(.05)
 touch(1,stick,false)
 check(f.guide.destination==-1,"manual takeover")

func snap(label):
 if not visual:return
 for i in 3:await frame()
 check(root.get_texture().get_image().save_png(OUT+label+".png")==OK,"capture "+label)

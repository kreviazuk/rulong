extends "res://tools/coast_test.gd"

const OUT="res://output/coast_guide/"
const Places=preload("res://scripts/features/world_places.gd")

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
 var routes=[]
 for hit in g.hitboxes:
  if hit[1].begins_with(C+"route:"):routes.append(hit[1].get_slice(":",1).to_int())
  if hit[1] in [C+"route:20",C+"route:21",C+"route:22",C+"route:23",C+"route:24"]:
   var clear=true
   for other in g.hitboxes:
    if other[1]!=hit[1] and hit[0].intersects(other[0]):clear=false
   check(clear,"unobstructed map target "+hit[1])
 routes.sort()
 check(f.guide.NAMES.size()==25 and f.guide.PARK==15 and f.guide.BEACH==16,"seventeen venues and eight outdoor stops")
 check(routes==range(25),"one map shows all twenty-five destinations once")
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
 g.activate(C+"route:25")
 check(f.mode=="guide" and f.guide.destination==-1,"ignore an out-of-range destination")
 await snap("map")
 await tap(C+"route:10")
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
  await tap(C+"route:"+str(id))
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
 await tap(C+"route:10")
 check(f.guide.destination==10 and f.stage.travel=="bike","start a route while cycling")
 takeover()
 check(g.cycling() and f.stage.travel=="bike","manual takeover keeps bicycle")
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Coast guide tests: ",checks," checks, failures=",failed)
 quit(mini(1,failed))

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

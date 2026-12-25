extends "res://tools/coast_test.gd"

# The first round trip uses touch controls on the live game. The full street
# survey below probes static geometry separately from moving traffic.
const OUT="res://output/coast_0214/"
const AVENUES=[9.,32.,68.,104.,140.]
const STREETS=[12.,-18.,-48.,-78.]
const FLORIST=10

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 if not g.sim.choose_start("solo"):
  quit(2)
  return
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 if g.sim.local or not g.sim.is_solo():
  quit(2)
  return
 g.s.pace=false
 f.open(g)
 await frame()
 check(f.at_cafe() and f.primary(g)=="cafe","start at the terrace")
 check(f.point==f.stage.district.door(0) and is_equal_approx(f.heading,-PI*.5),"framed on the cafe door")
 await flower_walk()
 if f.active:
  survey()
  await beach_walk()
  await entrances()
 if f.active and visual:await postcards()
 check(g.sim.valid(g.s) and g.s.flowers==1,"valid solo progress with one bouquet")
 if f.active:f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Coast exploration tests: ",checks," checks, failures=",failed)
 quit(mini(1,failed))

func snap(label):
 if not visual:return
 for i in 3:await frame()
 var image=root.get_texture().get_image()
 check(image!=null and image.save_png(OUT+label+".png")==OK,"capture "+label)

func walk_to(target):
 var start=f.stage
 var stick=g.joy_origin()
 touch(2,stick,true)
 var clear=g.joystick_id==2
 for i in 400:
  var delta=target-f.point
  if delta.length()<.10:break
  drag(2,stick+delta.limit_length().rotated(start.angle)*43.)
  var previous=f.point
  g._process(.05)
  if f.stage!=start or f.mode!="walk" or g.page!=f.PAGE or f.point.distance_to(previous)>.4:
   clear=false
   break
  if not start.cam.position.is_finite() or not start.can_stand(f.point,f.heading):
   clear=false
   break
 touch(2,stick,false)
 check(clear and f.point.distance_to(target)<.10,"joystick to %s reached %s"%[target,f.point])

func flower_walk():
 var home=f.point
 var corner=Vector2(9.,-18.)
 var door=f.stage.district.door(FLORIST)
 var turn=Vector2(door.x,corner.y)
 g.activate(C+"door:10")
 check(f.active and g.room<0,"reject a door action from across town")
 if not f.active:return
 walk_to(corner)
 await snap("market_lane")
 walk_to(turn)
 walk_to(door)
 var arrival=f.point
 check(f.primary(g)=="door:10","florist wins at the front door")
 await tap(C+"door:10")
 check(g.room==FLORIST and g.page=="site" and not f.active,"enter the flower shop")
 if g.room!=FLORIST:return
 var cash=g.s.cash
 await tap("site_more")
 await tap("buy:4")
 check(g.page=="result" and g.s.flowers==1 and g.s.cash==cash-8,"buy one bouquet")
 await tap("resultback")
 await tap("leave")
 check(f.active and f.point.distance_to(arrival)<.20 and f.primary(g)=="door:10","step back outside the florist")
 if not f.active:return
 await frame()
 walk_to(turn)
 walk_to(corner)
 walk_to(home)
 check(f.at_cafe() and f.primary(g)=="cafe" and g.s.cash==cash-8,"walk home with the bouquet")

func beach_walk():
 # Approach the crossing on foot from the terrace. Walk round the bench on
 # the western pavement before taking the beach path out across the sand.
 walk_to(Vector2(9.,-29.))
 # At the first few steps off the kerb the lens looks through the leaves
 # even when the trunk is clear of the screen centre.
 var shade=null
 for pair in f.stage.trees:
  if pair[1].distance_to(Vector2(7.28,-24.))<.01:shade=pair[0]
 var side_view=false
 await tap(C+"cross")
 var clear=true
 for i in 600:
  g._process(.05)
  if f.mode=="walk":break
  if f.mode=="cross" and f.stage.traffic.blocks(f.point):clear=false
  if f.mode=="cross" and absf(f.point.x-5.5)<.08:
   side_view=shade!=null and not shade.visible
   await snap("crossing_view")
 check(clear and f.mode=="walk" and f.point.x< -7.,"safe crossing to the boardwalk")
 check(side_view and shade.visible,"hide the near crown during the crossing and restore it on the far side")
 if f.mode!="walk" or f.point.x> -7.:return
 for target in [Vector2(-7.5,-29.),Vector2(-7.5,-33.3),Vector2(-8.35,-33.3),Vector2(-8.35,-48.),Vector2(-32.,-48.),Vector2(-8.35,-48.)]:
  walk_to(target)

func clear_path(a,b):
 var count=maxi(1,ceili(a.distance_to(b)*6.))
 for i in count+1:
  var p=a.lerp(b,float(i)/count)
  if f.stage._blocked(p):
   check(false,"path %s to %s blocked at %s"%[a,b,p])
   return
 check(true,"path %s to %s"%[a,b])

func survey():
 var district=f.stage.district
 check(district.buildings.size()==70 and district.plots.size()==52,"70 buildings with 52 registered plots")
 var signs=0
 var cottages=0
 var stocked=0
 var donki_sign=false
 for row in district.buildings:
  var model=row[1]
  if model.has_node("Porch"):cottages+=1
  if model.name=="donki":
   donki_sign=model.has_node("ShopName")
   continue
  if not model.has_node("ShopName"):continue
  var fascia=model.get_node("ShopName")
  if fascia.get_child_count()==1 and fascia.get_child(0).mesh is TextMesh:signs+=1
  for node in model.get_children():
   if node is MultiMeshInstance3D and node!=fascia and node.name!="RoofTiles" and node.multimesh.instance_count>0:
    stocked+=1
    break
 check(signs==15 and stocked==15,"each town venue has lettering and a display")
 check(donki_sign,"Don Quijote has its own shop sign")
 check(cottages==53,"residential facades without shop labels")
 var cafe=f.stage.get_node_or_null("CoffeeHouse")
 check(cafe!=null and cafe.get_child_count()>=7,"cafe side signs and pendants")
 var venues=[]
 for plot in district.plots:
  if plot.id<0:
   check(plot.model.begins_with("cottage"),"reserved frontage without misleading signage")
  else:
   var expected="donki" if plot.id==district.DONKI else ("arcade" if plot.id==district.ARCADE else g.Life.KEY[plot.id])
   check(plot.id not in venues and plot.model==expected,"unique shop "+str(plot.id))
   venues.append(plot.id)
 check(venues.size()==16 and district.DONKI in venues and district.ARCADE in venues,"all existing venues beyond the terrace")
 for x in AVENUES:clear_path(district.bay.along(Vector2(x,-78.)),district.bay.along(Vector2(x,12.)))
 for z in STREETS:
  for x in range(9,140,2):clear_path(district.bay.along(Vector2(x,z)),district.bay.along(Vector2(mini(140,x+2),z)))
 clear_path(Vector2(-8.35,-48.),Vector2(-32.,-48.))
 for z in [-18.,-48.]:clear_path(Vector2(86.,z),Vector2(86.,-33.+signf(z+33.)*2.6))
 check(f.stage._blocked(Vector2(86.,-33.)),"solid park fountain")
 var doors=[]
 for i in district.ENTRIES:
  var p=f.stage.district.door(i)
  check(p.is_finite() and p not in doors and f.stage.can_stand(p,0.),"distinct walkable door "+str(i))
  doors.append(p)
  var lane=Vector2(p.x,p.y-district.ENTRIES[i][2]*4.5)
  clear_path(lane,p)

func pose(p,orbit,tilt=.24,zoom=6.7):
 f.point=p
 f.heading=orbit
 f.stage.orbit=orbit
 f.stage.elevation=tilt
 f.stage.zoom=zoom
 f.stage.update(0.,p,orbit,false,true)

func entrances():
 for i in range(1,15):
  var p=f.stage.district.door(i)
  var bearing=0. if f.stage.district.ENTRIES[i][2]<0 else PI
  pose(p,bearing)
  await frame()
  var op="door:"+str(i)
  var ids=g.hitboxes.map(func(b):return b[1])
  check(ids.size()==2 and C+"menu" in ids and C+op in ids and f.primary(g)==op,"single nearby action "+str(i))
  var body=f.stage.family.family[0].body
  check(f.stage.cam.is_position_in_frustum(body.position+Vector3.UP),"Alex framed at door "+str(i))
  await tap(C+op)
  check(not f.active and g.page=="site" and g.room==i and g.site==i and not g.choices_for(i).is_empty(),"venue "+str(i))
  if g.room!=i:return
  await tap("leave")
  check(f.active and g.page==f.PAGE and g.room<0 and f.point.distance_to(p)<.2 and f.primary(g)==op,"same door "+str(i))
  if not f.active:return
  await frame()

func postcards():
 for row in [["florist",Vector2(23.,-18.),-.22],["park",Vector2(86.,-25.),.19],["beach",Vector2(-17.,-48.),1.31]]:
  pose(row[1],row[2],.31,7.8)
  await snap(row[0])
 for i in [1,14]:
  var p=f.stage.district.door(i)
  var lane=p.y-f.stage.district.ENTRIES[i][2]*4.5
  pose(Vector2(p.x,lane),-.18 if p.y<lane else PI-.18)
  await snap(g.Life.KEY[i])

extends "res://tools/coast_test.gd"

const OUT="res://output/coast_river/"
var events=[]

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
 g.venues.occurred.connect(_event)
 var river=f.stage.district.river
 survey(river)
 var d=f.stage.district
 for i in 3:
  check(d.name_at(river.goal(i))==f.guide.NAMES[17+i],"bridge label "+str(i))
 check(d.name_at(d.PARK)=="西公园" and d.area_at(d.PARK)=="神室町","park address")
 check(d.name_at(Vector2(26,-154))=="苍天堀大街西侧","west end")
 check(d.name_at(Vector2(139,-113))=="苍天堀侧道东侧","east end")
 check(d.name_at(Vector2(32,-86))=="招福町南侧","south approach")
 check(d.name_at(Vector2(32,-18))=="泰平大街","intersection")
 check(d.name_at(Vector2(32,-28))=="天下第一大街","inner street")
 check(f.guide.PLACES.size()==f.guide.STREET,"stable place IDs")
 await tap(C+"menu")
 await tap(C+"guide")
 await frame()
 var pins=g.hitboxes.filter(func(b):return b[1].begins_with(C+"route:"))
 check(pins.size()==24,"all destinations have pins")
 for pin in pins:
  for other in pins:
   if other[1]<=pin[1]:continue
   check(not pin[0].intersects(other[0]),"distinct hitboxes "+pin[1]+" "+other[1])
 await snap("map")
 var start=f.point
 await tap(C+"route:18")
 check(f.point==start and f.guide.destination==18,"start from café without teleporting")
 for step in 1600:
  f.tick(g,.06)
  if f.guide.destination<0:break
 check(f.point.distance_to(river.goal(1))<.26 and f.primary(g)=="","stop on the lantern bridge")
 for step in 20:f.tick(g,.04)
 check(events.count("lantern_bridge")==1,"one event while standing still")
 pose(river.goal(1),-1.16,.47,9.)
 check(not river.strings[0][1].visible and river.strings[1][1].visible,"hide only the near string of lanterns")
 pose(river.goal(1),0.,.2,8.)
 check(river.strings[0][1].visible and river.strings[1][1].visible,"restore both strings")
 check(not river.pedestrians.is_empty(),"pedestrians arrive on the bridge")
 for actor in river.pedestrians.values():
  var p=actor.body.position
  check(not f.stage._blocked(Vector2(p.x,p.z)),"walkers stand on dry ground")
 var order=["maple_bridge","lantern_bridge","tide_bridge","river_pub","river_arcade","river_pool","river_mart"]
 for i in order.size():
  var p=river.goal(i)
  check(river.nearby(p)==order[i] and not f.stage._blocked(p),"walkable trigger "+order[i])
  check(f.stage.district.entrance(p)==-1,"no phantom interior")
  f.point=p
  f.tick(g,.05)
  check(not events.is_empty() and events.back()==order[i],"event "+order[i])
  f.guide.start(g,f,17+i,true)
  check(not f.guide.enter_on_arrival,"outside only")
  f.guide.clear()
  check(g.room<0 and f.primary(g)=="","no unavailable action")
 await street_tour()
 if visual:await views(river)
 await quality_levels()
 check(g.sim.valid(g.s),"progress stays valid")
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Coast river tests: ",checks," checks, failures=",failed)
 quit(mini(failed,1))

func street_tour():
 var d=f.stage.district
 for id in range(f.guide.STREET,f.guide.NAMES.size()):
  var p=f.guide.goal(d,id)
  check(f.guide.NAMES[id]==d.name_at(p) and not f.stage._blocked(p),"street address "+str(id))
  await tap(C+"menu")
  if id==29:await snap("street_menu")
  await tap(C+"guide")
  check(not f.guide.streets,"default places")
  await tap(C+"streets")
  if id==f.guide.STREET:
   await frame()
   var pins=g.hitboxes.filter(func(b):return b[1].begins_with(C+"route:"))
   check(pins.size()==17,"street view pins")
   for pin in pins:
    for other in pins:
     if other[1]>pin[1]:check(not pin[0].intersects(other[0]),"street hitboxes "+pin[1]+" "+other[1])
   await tap(C+"places")
   check(not f.guide.streets,"return to places")
   await tap(C+"streets")
  if id==f.guide.STREET:
   for zone in [1,2]:
    await tap(C+"area"+str(zone))
    check(f.guide.zone==zone,"district map "+str(zone))
    for layer in ["places","streets"]:
     await tap(C+layer)
     await frame()
     var cards=g.hitboxes.filter(func(b):return b[1].begins_with(C+"route:"))
     var count=([15,7] if layer=="places" else [13,8])[zone-1]
     check(cards.size()==count,"regional pin count "+str(zone)+" "+layer)
     for card in cards:
      for other in cards:
       if other[1]>card[1]:check(not card[0].intersects(other[0]),"district hitboxes "+card[1]+" "+other[1])
     await snap(("city_" if zone==1 else "canal_")+layer)
   await tap(C+"area0")
  if id>=f.guide.SIDE:await tap(C+("area1" if id<f.guide.SIDE+d.SIDES.size() else "area2"))
  if id==29:await snap("streets")
  if id==33:await snap("riverside")
  var start=f.point
  await tap(C+"route:"+str(id))
  check(f.guide.destination==id and f.point==start and not f.guide.enter_on_arrival,"follow street "+str(id))
  for step in 2100:
   f.tick(g,.06)
   if f.guide.destination<0:break
  check(f.point.distance_to(p)<.26 and d.name_at(f.point)==f.guide.NAMES[id],"reach street "+str(id))
  if id==28 or id==34:
   for i in 36:f.tick(g,.04)
   await snap("entry_"+str(id))

func quality_levels():
 for level in [0,2,1]:
  var count=events.size()
  var p=f.point
  f.show(g,"options")
  f.command(g,"level:"+str(level))
  f.show(g,"walk")
  await frame()
  check(f.quality==level and f.point==p and events.size()==count,"quality change preserves position and trigger")
  var river=f.stage.district.river
  for hour in [0,2]:
   f.preview=hour
   f.sync_light(g)
   pose(Vector2(83.,-114.),-.58,.29,8.4)
   await snap("quality_"+str(level)+"_"+str(hour))
   check(f.stage.hours==hour and f.stage.rain==(hour==2),"day and rain")
  pose(river.goal(1),0.,.21,7.9)
  await frame()
  check(f.river_spot=="lantern_bridge","re-enter the bridge after leaving")

func _event(_g,place,event,details):
 if event=="river_arrived":
  check(place=="" and details.point==f.point,"outdoor event position")
  events.append(details.spot)

func survey(r):
 check(f.stage._blocked(Vector2(r.LEFT-.5,r.MID)) and f.stage._blocked(Vector2(80.,r.LIMIT-.5)),"north and west limits")
 for n in range(20,145):
  var x=n+.25
  var bridge=false
  for span in r.BRIDGES:
   if absf(x-span[0])<span[1]*.5-.5:bridge=true
  check(f.stage._blocked(Vector2(x,r.MID))!=bridge,"canal "+str(x))
 for path in f.stage.district.LANES+r.LANES:lane(path[0],path[1])
 for x in [32.,68.,104.,140.]:lane(Vector2(x,-78.),Vector2(x,-113.))
 for z in [-98.,-113.,-139.,-154.]:lane(Vector2(21.,z),Vector2(143.,z))
 for span in r.BRIDGES:lane(Vector2(span[0],-113.),Vector2(span[0],-139.))
 for x in [32.,57.5,133.]:lane(Vector2(x,-139.),Vector2(x,-154.))

func lane(a,b):
 for i in ceili(a.distance_to(b)*4.):
  var p=a.move_toward(b,i*.25)
  if f.stage._blocked(p):
   check(false,"blocked "+str(p))
   return
 check(true,"clear "+str(a)+" "+str(b))

func pose(p,yaw,tilt,zoom):
 f.point=p
 f.heading=yaw
 f.stage.orbit=yaw
 f.stage.elevation=tilt
 f.stage.zoom=zoom
 f.stage.update(0.,p,yaw,false,true)

func views(r):
 for hour in [0,2]:
  f.preview=hour
  f.sync_light(g)
  var tag="day" if hour==0 else "rain"
  pose(Vector2(86.,-121.),-.13,.18,7.8)
  await snap(tag+"_lanterns")
  pose(Vector2(32.,8.),0.,.095,7.4)
  await snap(tag+"_kamurocho")
  pose(Vector2(68.,-94.),0.,.095,7.)
  await snap(tag+"_sotenbori")
  pose(Vector2(69.,-16.),-.18,.096,6.4)
  await snap(tag+"_junction")
  pose(Vector2(33.,-115.),-.19,.116,6.2)
  await snap(tag+"_west")
  pose(Vector2(77.,-115.),-.91,.29,8.2)
  await snap(tag+"_bank")
  pose(Vector2(86.,-126.),-1.16,.47,9.)
  await snap(tag+"_river")
  pose(Vector2(50.,-62.),.4,-.045,9.)
  await snap(tag+"_theatre")
  pose(Vector2(119.,-35.),0.,.11,6.3)
  await snap(tag+"_alley")
  pose(Vector2(86.,-114.),PI,.095,6.8)
  await snap(tag+"_yokocho")
  pose(Vector2(28.,-139.),1.,.14,6.8)
  await snap(tag+"_food")
 f.preview=1
 f.sync_light(g)
 pose(Vector2(86.,-122.5),-.04,.135,7.6)
 await snap("dusk")
 for i in r.NAMES.size():
  f.preview=0 if i%2==0 else 2
  f.sync_light(g)
  if i<r.BRIDGES.size():pose(r.goal(i),r.bearing(i),.21,7.9)
  else:pose(r.goal(i),r.bearing(i),.11,9.)
  await snap("spot_"+str(i))

func snap(label):
 if not visual:return
 for i in 3:await frame()
 check(root.get_texture().get_image().save_jpg(OUT+label+".jpg",.94)==OK,"capture "+label)

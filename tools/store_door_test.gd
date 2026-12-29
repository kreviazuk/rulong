extends "res://tools/first_day_test.gd"
const Atlas=preload("res://tools/atlas_helper.gd")
# Touch the actual coast map, nearby interaction and return controls.
# --headless --script res://tools/store_door_test.gd -- --smoke --coast

const MARKET="screen/market/"
const DONKI="screen/donki/"
const CAFE="screen/cafe_menu/"

func walk_to_door(id,action):
 var coast=g.venues.coast
 if not (await tap(H+"menu")) or not (await tap(H+"guide")):return false
 var start=coast.point
 if not await Atlas.choose(self,id):return false
 if not check(coast.guide.destination==id and coast.point==start,"route "+str(id)):return false
 for step in 2600:
  if coast.guide.destination<0:break
  g._process(.065)
 var goal=coast.guide.goal(coast.stage.district,id)
 if not check(coast.guide.destination==-1 and coast.point.distance_to(goal)<.26 and g.room<0,"walk to door "+str(id)):return false
 if not check(coast.primary(g)==action,"nearby action "+action):return false
 return await tap(H+action)

func leave_store(id):
 if not (await tap("leave")):return false
 await frame()
 var coast=g.venues.coast
 if not check(coast.active and g.page==coast.PAGE and g.room<0,"return to coast "+str(id)):return false
 return check(coast.point.distance_to(coast.guide.goal(coast.stage.district,id))<.26,"return at same door "+str(id))

func market_trip():
 if not (await walk_to_door(2,"door:2")):return false
 var store=g.venues.market
 if not check(g.market_free() and store.stock.displays.size()==96,"stocked Fresh Market"):return false
 if not (await tap("market_map")) or not (await tap(MARKET+"shelf:4")):return false
 if not (await tap(MARKET+"item:almond_milk")) or not (await tap(MARKET+"rotate:1")):return false
 check(store.mode=="item" and store.selected=="almond_milk","rotate product")
 if not (await tap("back")) or not (await tap("back")):return false
 if not (await leave_store(2)):return false
 return check(not store.active(),"release market")

func cafe_trip():
 if not (await walk_to_door(0,"cafe")):return false
 if not check(g.cafe_free(),"cafe interior"):return false
 if not (await tap("cafe_menu")) or not (await tap(CAFE+"tab:2")):return false
 if not (await tap(CAFE+"choose:8")) or not (await tap(CAFE+"review")):return false
 check(g.venues.cafe.menu.review and g.venues.cafe.menu.selected==8,"review cake")
 for i in 3:
  if not (await tap("back")):return false
 return await leave_store(0)

func donki_trip():
 var coast=g.venues.coast
 var id=coast.guide.DONKI
 if not (await walk_to_door(id,"door:"+str(id))):return false
 var store=g.venues.donki
 if not check(g.donki_free() and not coast.active and store.studio.meshes.size()==64,"stocked Don Quijote"):return false
 var start=g.pos
 var stick=g.joy_origin()+Vector2(0,-40)
 g.handle_press(5,stick,true)
 for i in 4:g._process(.05)
 g.handle_press(5,stick,false)
 if not check(g.pos.y<start.y-.5 and g.joystick_id<0,"walk into the store"):return false
 if not (await tap(DONKI+"map")) or not (await tap(DONKI+"shelf:6")):return false
 if not (await tap(DONKI+"item:0")):return false
 var angle=store.studio.swivel
 if not (await tap(DONKI+"turn:1")):return false
 check(store.mode=="item" and store.studio.swivel!=angle,"rotate Don Quijote product")
 if not (await tap(DONKI+"go")):return false
 for i in 300:
  if store.mode!="walk":break
  g._process(.05)
  if not check(not store.blocked(g.pos),"clear path to toys"):return false
 check(store.mode=="shelf" and store.nearest(g.pos)==6,"arrive at toys")
 if not (await tap("back")) or not (await tap(DONKI+"exit")):return false
 await frame()
 check(not is_instance_valid(store.hall) and not is_instance_valid(store.studio.preview),"release Donki interior")
 if not check(coast.active and coast.mode=="walk" and g.page==coast.PAGE and coast.primary(g)=="door:22","return to same door"):return false
 if not (await tap(H+"door:22")):return false
 g.back()
 await frame()
 return check(coast.active and g.page==coast.PAGE and coast.point.distance_to(coast.guide.goal(coast.stage.district,id))<.26,"Android back at same door")

func run():
 var flags=OS.get_cmdline_user_args()
 if "--smoke" not in flags or "--coast" not in flags:
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 g.sim=Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 g.s.time=540
 var cash=g.s.cash
 var completed=await market_trip()
 if completed:completed=await donki_trip()
 if completed:completed=await cafe_trip()
 check(completed and g.s.cash==cash and g.sim.valid(g.s) and not g.sim.local,"complete round trip without purchase or save")
 await unload()
 print("Store door tests: ",checks," checks, failures=",failures)
 quit(mini(1,failures))

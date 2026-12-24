extends SceneTree
const Life=preload("res://scripts/life.gd")
var g
var m
var home
var visual=false
var checks=0
var errors=0
var taps=0
var leases=[]
func capture_lease(_game,place,event,details):
 if event=="lease_signed":leases.append([place,details.through])
func _init():run.call_deferred()
func check(ok,label):
 checks+=1
 if ok:return
 if errors<14:printerr("FAIL ",label," page ",g.page," room ",g.room)
 errors+=1
 if errors>=10:quit(1)
func tap(id):
 if not visual:
  g.activate(id)
  return
 g.ui.queue_redraw()
 await RenderingServer.frame_post_draw
 for hit in g.hitboxes:
  if hit[1]!=id:continue
  var point=hit[0].get_center()
  check(Rect2(Vector2.ZERO,g.view).encloses(hit[0]) and g.get_hit(point)==id,"touch "+id)
  for down in [true,false]:
   var e=InputEventScreenTouch.new()
   e.position=point
   e.index=1
   e.pressed=down
   g._input(e)
  taps+=1
  return
 check(false,"missing "+id)
func snap(label):
 if not visual:return
 for i in 3:
  g.ui.queue_redraw()
  await RenderingServer.frame_post_draw
 var image=root.get_texture().get_image()
 check(image.save_png("res://output/v04_"+label+".png")==OK,"image "+label)
func walk(place):
 for i in 750:
  if g.room==place:break
  g._process(.06)
 check(g.room==place,"walked to "+str(place))
func trip_to(place):
 var drive=m.drive
 check(g.page=="screen/drive" and drive.goal_id==place,"car entered route")
 await tap("screen/drive/navigate")
 for i in 24:
  if drive.parked_at()==place:break
  drive.tick(g,1.)
 check(drive.parked_at()==place,"can stop at "+str(place))
 await tap("screen/drive/park")
 check(g.room<0 and g.pos==g.doorstep(place) and g.s.home==[g.pos.x,g.pos.y],"Alex at destination")
 check(root.get_camera_3d()==g.cam and m.parked(g)==place,"camera and curb")
 check(is_instance_valid(m.parked_node) and m.parked_place==place,"car parked")
 await process_frame
func finance():
 var l=Life.new(false)
 var corrupt=l.s.duplicate(true)
 corrupt.extensions.motors=null
 check(l.valid(l.s) and not l.valid(corrupt),"accept legacy, reject corrupt vehicle data")
 var q=l.apartment_quote()
 check(q.price==960 and q.bank==460 and not l.buy_home(q),"no overdraft")
 l.s.cash=1200
 check(not l.buy_home(q),"stale quote")
 l.rent()
 q=l.apartment_quote()
 check(q.price==800 and q.deposit==80 and q.unused==80,"same-day credit")
 l.sleep_at(1)
 check(not l.buy_home(q) and l.apartment_quote().unused==68,"unused rent pro-rated")
 for i in 6:l.sleep_at(1)
 check(l.apartment_quote().price==880 and not l.housed(),"deposit survives expired week")
 check(l.buy_home(l.apartment_quote()) and l.s.cash==160,"expired lease to deed")
 var once=l.s.cash
 l.rent()
 check(l.s.cash==once and not l.buy_home(l.apartment_quote()),"ownership blocks repeated buy and rent")
 for i in 10:check(l.sleep_at(1) and l.housed(),"permanent lodging")
func buy_car():
 await snap("town")
 await tap("phone")
 await snap("phone")
 await tap("app/motors")
 await snap("garage")
 await tap("screen/motors/dealer")
 walk(7)
 check(g.page=="screen/showroom","auto-enter dealership")
 await snap("showroom")
 var j=m.showroom
 await tap("screen/showroom/bargain")
 await snap("offer")
 for i in 2:await tap("screen/showroom/pick:"+str(j.answer))
 var buy_area=Rect2()
 if visual:
  await RenderingServer.frame_post_draw
  for box in g.hitboxes:
   if box[1]=="screen/showroom/buy":buy_area=box[0]
 await tap("screen/showroom/buy")
 if visual:
  await snap("checkout")
  for box in g.hitboxes:
   if box[1]=="screen/showroom/confirm":check(not buy_area.intersects(box[0]),"no double tap purchase")
 await tap("screen/showroom/confirm")
 g.activate("screen/showroom/confirm")
 check(g.s.cash==230 and m.active(g)=="auto1","only single discounted charge")
 await tap("screen/showroom/done")
 await snap("car")
 await tap("back")
 await tap("close")
 await tap("phone")
 await tap("app/motors")
 await tap("screen/motors/dealer")
 await tap("screen/showroom/done")
 await tap("back")
 check(g.page=="phone","dealer honours phone return page")
 await tap("app/motors")
 await tap("screen/motors/route")
 await tap("screen/roads/to:1")
 await snap("roads")
 await tap("screen/roads/go")
 await snap("drive")
 await tap("screen/drive/exit")
 check(g.room==7 and g.page=="screen/roads" and m.parked(g)==7 and int(g.s.time)==480,"cancel does not move or charge")
 await tap("screen/roads/go")
 await trip_to(1)
 g.expires=0
 await snap("parking")
 check(g.nearest()==1 and m.nearby(g) and m.state(g).journeys==1,"drive home first")
 var time=g.s.time
 m.finish(g,2,8,m.journey)
 check(g.s.time==time and m.parked(g)==1,"stale trip ignored")
 await tap("use")
 check(g.room==1 and g.page=="site","walk inside")
 await tap("ext/home/residence")
func at_home():
 await snap("rent")
 await tap("screen/services/lease")
 check(g.sim.housed() and g.s.cash==70,"single lease payment")
 g.activate("screen/services/lease")
 check(leases==[["home",7]] and g.s.cash==70,"one event from the phone or home panel")
 g.expires=0
 await tap("screen/services/decorate")
 await snap("room")
 var d=home.decor
 await tap("screen/decor/prev")
 check(d.catalog==d.Plan.page_count()-1,"last furniture page")
 await snap("reading")
 await tap("screen/decor/more")
 check(d.catalog==0,"catalog wraps")
 await tap("screen/decor/lesson")
 await snap("challenge")
 await tap("screen/decor/hint")
 await tap("screen/decor/place")
 check("beside" in d.state.completed,"real lesson")
 await tap("screen/decor/lesson")
 await tap("screen/decor/plans")
 await tap("screen/decor/theme:ocean")
 await tap("screen/decor/save:A")
 await snap("design")
 await tap("screen/decor/exit")
 check(g.page=="screen/services","back to home panel")
 g.s.bank=750
 var prior=g.s.extensions.decor.duplicate(true)
 await tap("screen/services/buy")
 await snap("sign")
 for i in 3:
  await tap("screen/deed/pick"+str(home.choices.find(4)))
  check(home.index==i,"wrong answer must retry")
  await tap("screen/deed/pick"+str(home.choices.find(3)))
  await tap("screen/deed/next")
 await snap("contract")
 check(g.s.cash+g.s.bank==820 and not g.sim.owns_home(),"wait for confirmation")
 await tap("screen/deed/confirm")
 g.activate("screen/deed/confirm")
 check(g.sim.owns_home() and g.s.cash==0 and g.s.bank==20 and g.s.extensions.decor==prior,"signed without losing furniture")
 await tap("screen/deed/home")
 await snap("owned")
 await tap("back")
 check(g.page=="site","close to apartment")
 await tap("leave")
 g._process(.02)
 await tap("map")
 await tap("motor_map")
 check(g.page=="screen/motors","accessible through town map")
func save_reload():
 var slot="user://qa-own-"+str(Time.get_ticks_usec())+"-"+str(OS.get_process_id())+".json"
 if FileAccess.file_exists(slot):
  quit(2)
  return
 g.sim.path=slot
 g.sim.local=true
 g.sim.save()
 g.sim.local=false
 var loaded=Life.new(true,slot)
 loaded.local=false
 check(not loaded.fallback and loaded.s.cash==g.s.cash and loaded.housed() and loaded.owns_home(),"reopen owner")
 check(loaded.s.extensions.motors.active==m.active(g) and loaded.s.extensions.motors.parked==m.parked(g),"reopen parking")
 check(loaded.s.extensions.decor.theme=="ocean" and loaded.s.extensions.decor.plans.has("A"),"reopen layout")
 # Nested JSON numbers (e.g. day) reload as floats. Compare the complete on-disk representation.
 check(loaded.s.extensions.outings==JSON.parse_string(JSON.stringify(g.s.extensions.outings)),"reopen trip")
 g.sim=loaded
 g.s=loaded.s
 DirAccess.open("user://").remove(slot)
func family():
 var trip=m.outing
 var initial=g.s.xp
 await tap("screen/motors/trip")
 await snap("ruby")
 for i in (2 if visual else trip.stops.size()+1):
  var expected=trip.target
  check(trip.phase=="guess" and expected!=m.parked(g),"new clue "+str(i))
  var index=trip.options.find(expected)
  await tap("screen/outing/pick"+str((index+1)%3))
  check(trip.phase=="guess" and trip.wrong>=0,"incorrect destination")
  await tap("screen/outing/pick"+str(index))
  if i==0:
   await tap("back")
   save_reload()
   await tap("screen/motors/trip")
   check(trip.phase=="ride" and trip.target==expected,"navigate after restore")
  await tap("screen/outing/drive")
  if i==0:
   await tap("screen/drive/exit")
   check(trip.phase=="ride" and g.page=="screen/outing","interrupted")
   await tap("screen/outing/drive")
  await trip_to(expected)
  check(g.page=="screen/outing" and trip.phase=="reply","real parking unlocks response")
  if i==0:
   await snap("reply")
   save_reload()
  await tap("screen/outing/pick"+str(trip.options.find(1)))
  check(trip.phase=="done","finished outing")
  check(g.s.xp==initial+15*mini(i+1,trip.stops.size()),"no duplicate credit "+str(i))
  if i==0:await snap("memory")
  if i<(1 if visual else trip.stops.size()):await tap("screen/outing/next")
 if not visual:check(g.s.extensions.outings.completed.size()==trip.stops.size(),"all outing IDs")
 await tap("screen/outing/town")
 check(g.page=="","trip ends")
 var memories=JSON.parse_string(JSON.stringify(g.s.extensions.outings.memories))
 save_reload()
 await tap("quick:motors")
 await tap("screen/motors/album")
 check(g.page=="screen/album" and memories==g.s.extensions.outings.memories and trip.album.pages.size()==memories.size(),"album persisted")
 var last=trip.album.page
 await tap("screen/album/prev")
 check(trip.album.page==last-1,"album paging")
 await tap("screen/album/ruby")
 await tap("screen/album/alex")
 await snap("album")
 await tap("screen/album/next")
 await tap("back")
 check(trip.album.viewport==null and g.page=="screen/motors","release album")
 var record=g.s.extensions.outings
 record.id=record.last
 record.phase="guess"
 await tap("screen/motors/trip")
 check(trip.target!=m.parked(g),"existing clue at current parking place must not require a round trip")
 await tap("back")
 await tap("back")
 var place=m.parked(g)
 var away=(place+1)%15
 g.navigate(away)
 walk(away)
 g.display("")
 await tap("quick:motors")
 check(not m.nearby(g),"car stays behind")
 await tap("screen/motors/fetch")
 walk(place)
 check(g.page=="screen/motors" and m.nearby(g),"retrieved parked car")
func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 visual="--visual" in OS.get_cmdline_user_args()
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 # This route exercises the full HUD shortcuts.
 g.s.compact=false
 g.set_process_input(false)
 g.set_process(false)
 g.s.pace=false
 g._process(.016)
 m=g.venues.screens.motors.run.get_object()
 home=g.venues.screens.deed.run.get_object()
 finance()
 g.venues.occurred.connect(capture_lease)
 await buy_car()
 await at_home()
 await family()
 print("Ownership tests: ",checks," checks, ",taps," taps, failures=",errors)
 quit(mini(1,errors))

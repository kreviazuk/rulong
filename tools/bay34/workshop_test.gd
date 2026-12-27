extends "res://tools/coast_test.gd"

# Exercise the production shortcuts, the original venue buttons, real
# touch routing and cold reloads. This runner installs no preview adapters.
const Save=preload("res://scripts/features/bay34/save.gd")
const OUTPUT="res://docs/screenshots/bay34/workshop/"
var w
var out=""
var steps=0

func run():
 var args=OS.get_cmdline_user_args()
 visual="--visual" in args
 if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name()=="headless"):
  quit(2)
  return
 if visual:
  var size=DisplayServer.window_get_size()
  out=OUTPUT+"%dx%d/"%[size.x,size.y]
  if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))!=OK:
   quit(2)
   return
 seed(3427)
 slot="user://workshop-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(true,slot,true)
 if not g.sim.choose_start("solo"):
  quit(2)
  return
 g.sim.s.pace=false
 g.sim.s.time=660
 g.sim.s.bad=["0-0"]
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 w=g.workshop
 check(g.testing and g.slots==null and g.language.path=="" and w.enabled,"temporary solo life")
 if not g.language.chinese:g.toggle_language()
 await _visit_gallery()
 if not failed:await _visit_shop()
 if not failed:await _market()
 if not failed:await _garden()
 check(steps==4,"all four completed")
 if steps==4:
  var saved=g.Life.new(true,slot,true)
  check(saved.source=="primary" and saved.valid(saved.s) and saved.s.bad==["0-0"],"valid save with old review list")
  var town=saved.s.extensions.lights
  for key in [Save.Garden.KEY,Save.Flowers.KEY,Save.Fossil.KEY,Save.Receipt.KEY]:
   check(town.has(key) and town[key]==JSON.parse_string(JSON.stringify(g.s.extensions.lights[key])),"cold reload "+key)
  town[Save.Garden.KEY].trial=true
  check(not saved.valid(saved.s),"sample crops cannot become real")
 w.release(g)
 if g.venues.festival.sim:g.venues.festival.release(g)
 g.venues.friend_plans.stage.release()
 f.close(g)
 g.sim.local=false
 g.queue_free()
 for i in 4:
  await process_frame
  RenderingServer.force_draw(false)
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
 print("Workshop integration: ",checks," checks, failures=",failed)
 quit(mini(failed,1))

# Give each re-mounted viewport a first draw, including the street that
# is reconstructed after an apartment visit. In GL compatibility mode
# the sky allocates its radiance textures during these first frames.
func _render_view():
 for i in 3:await frame()

func _capture(name):
 if not visual:return
 for i in 3:await frame()
 var image=root.get_texture().get_image()
 check(image!=null and image.save_jpg(out+name+".jpg",.93)==OK,"render "+name)

func _tap_at(p):
 touch(2,p,true)
 touch(2,p,false)

func _button(game,key,offset=Vector2.ZERO):
 await frame()
 if not game.hot.has(key):
  check(false,"missing "+key+": "+str(game.hot.keys()))
  return
 var p=game.hot[key].get_center()+offset
 check(Rect2(Vector2.ZERO,g.view).has_point(p),"visible "+key)
 _tap_at(p)

func _open(key):
 for part in ["menu","bay32","bay34","holiday:"+key]:
  await tap(C+part)
  if failed:return
 await frame()

func _door(id):
 f.point=f.guide.goal(f.stage.district,id)
 f.guide.frame_stop(f,id)
 f.stage.update(0.,f.point,f.heading,false,true)

func _pause(game):
 g._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 g._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 g._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 check(game.paused and game.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"held until both resumes")
 g._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 check(not game.paused,"activity resumed")

func _visit_gallery():
 _door(13)
 await _open("fossil")
 check(g.room==13 and g.page=="screen/visit" and w.desk!=null,"arrived at original gallery")
 if failed:return
 var game=w.desk.game
 _pause(game)
 await _button(game,"kit",game.origin)
 check(game.book.phase=="dig" and g.sim.saved,"excavation kit stored")
 await _capture("fossil")
 var view=weakref(game.stage.viewport)
 g.back()
 await frame()
 await frame()
 check(not w.busy() and view.get_ref()==null and g.venues.visit.active(),"same gallery after closing")
 await tap("screen/visit/fossil:open")
 check(w.desk!=null and w.desk.game.book.phase=="dig","resume from tour")
 if failed:return
 await _render_view()
 g.back()
 g.back()
 await tap("leave")
 check(g.page==f.PAGE and g.room<0,"gallery to street")
 steps+=1

func _visit_shop():
 await _open("florist")
 check(f.guide.destination==10 and f.guide.story=="workshop:florist","real walking route")
 if failed:return
 await tap(C+"stop")
 check(f.guide.destination<0 and not w.busy(),"cancel without purchase")
 _door(10)
 await _open("florist")
 check(g.room==10 and g.site_expanded and w.desk!=null,"florist workbench")
 if failed:return
 var game=w.desk.game
 _pause(game)
 await _capture("florist")
 await _button(game,"order0")
 await _button(game,"budget")
 check(game.w.asked==1 and g.sim.saved,"budget noted in draft")
 g.back()
 g.back()
 await frame()
 var action="ext/florist/workbench"
 for i in g.site_pages(g.choices_for(10)):
  if g.hitboxes.any(func(row):return row[1]==action):break
  await tap("page_site:1")
  await frame()
 await tap(action)
 check(w.desk!=null and w.desk.game.data.draft.asked==1,"shop menu restores draft")
 if failed:return
 await _render_view()
 g.back()
 g.back()
 await tap("leave")
 check(g.page==f.PAGE and g.room<0,"shop to street")
 steps+=1

func _market():
 g.toggle_language()
 await _open("foodtruck")
 var market=g.venues.festival
 check(market.id=="night" and market.paused and w.truck!=null,"market suspended")
 if failed:return
 var game=w.truck
 var night=market.stage.game
 var clock=market.stage.time
 var cash=g.s.cash
 _pause(game)
 await _button(game,"prepare",-game.field.position)
 g.s.cash=game.prep_cost()-1
 check(not game.command(w,"open") and game.error=="budget" and game.phase=="prep" and game.shop.ledger.is_empty(),"no unaffordable opening stock")
 g.s.cash=cash
 await _button(game,"open",-game.field.position)
 g.s.cash=game.shop.cost
 var total=game.shop.cost
 check(game.available_cash()==0 and not game.command(w,"restock:0") and game.error=="funds" and game.shop.cost==total,"no restock on refundable deposits")
 g.s.cash=cash
 game.error=""
 await _capture("foodtruck")
 for id in ["stop","refund:0","refund:1"]:
  check(game.command(w,id),"close shift "+id)
 for i in 55:w.tick(g,.05)
 check(game.phase=="review" and game.shop.net==-27,"paid stock, refunded orders")
 var request=game._receipt.duplicate(true)
 var block=ProjectSettings.globalize_path(slot+".writing")
 check(DirAccess.make_dir_absolute(block)==OK,"simulate storage failure")
 check(not game.command(w,"settle") and g.s.cash==cash and not g.s.extensions.lights.has(Save.Receipt.KEY),"failed transaction leaves no receipt")
 check(DirAccess.remove_absolute(block)==OK,"restore storage")
 check(game.command(w,"settle") and g.s.cash==cash-27 and g.sim.saved,"retry exactly once")
 check(not w.settle_foodtruck(request) and g.s.cash==cash-27,"ignore paid request")
 g.back()
 check(not w.busy() and not market.paused and market.stage.game==night and market.stage.time==clock,"return to unchanged night stalls")
 await tap("screen/festival/foodtruck:open")
 check(w.truck!=null and w.truck.phase=="setup","original night entrance")
 if failed:return
 await _render_view()
 g.back()
 g.back()
 await tap("screen/festival/lobby")
 g.back()
 check(g.page==f.PAGE and f.mode=="walk","festival exit")
 steps+=1

func _garden():
 await _open("greenhouse")
 check(f.mode=="home" and w.balcony.game!=null and w.balcony.game.spec.trial,"unhoused demonstration")
 if failed:return
 await _render_view()
 g.back()
 check(not w.busy() and not g.s.extensions.lights.has(Save.Garden.KEY),"no sample data persists")
 await _render_view()
 await tap(C+"back")
 g.sign_lease()
 check(g.sim.housed(),"rented an apartment")
 for part in ["menu","lodging","home"]:await tap(C+part)
 await frame()
 check(w.balcony.entry.has_area(),"balcony control")
 var stick=g.joy_origin()+Vector2(31,0)
 var gate=w.balcony.entry.get_center()
 touch(1,stick,true)
 check(g.joystick_id==1 and g.finger_axis.x>0.,"apartment holds stick")
 touch(2,gate,true)
 touch(1,stick,false)
 check(g.joystick_id==-1 and g.finger_axis==Vector2.ZERO,"second touch cannot swallow stick release")
 touch(2,gate,false)
 var game=w.balcony.game
 check(game!=null and not game.spec.trial,"real pots")
 if failed:return
 _pause(game)
 await _button(game,"plant1")
 check(game.spec.pots[0].crop==1 and g.sim.saved,"strawberry saved")
 await _capture("greenhouse")
 g.back()
 check(f.mode=="home" and not w.busy(),"apartment restored")
 await tap(C+"back")
 await _open("greenhouse")
 check(w.balcony.game!=null and w.balcony.game.spec.pots[0].crop==1,"balcony re-entry")
 if failed:return
 await _render_view()
 var garden=weakref(w.balcony.game.stage.viewport)
 var apartment=weakref(f.home.stage.viewport)
 g.back()
 await _render_view()
 check(garden.get_ref()==null and not w.busy(),"greenhouse released before leaving home")
 await tap(C+"back")
 await _render_view()
 check(apartment.get_ref()==null and f.mode=="walk" and is_instance_valid(f.stage.viewport),"fresh street after apartment release")
 steps+=1

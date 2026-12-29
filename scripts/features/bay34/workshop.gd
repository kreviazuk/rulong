extends RefCounted

# The host keeps the original room / festival page mounted. While a bench
# owns the display, no underlying action, passive time or visitor can run.
const Desk=preload("res://scripts/features/lights/desk.gd")
const Save=preload("res://scripts/features/bay34/save.gd")
const Fossil=preload("fossil/main.gd")
const Flower=preload("florist/main.gd")
const FlowerPanel=preload("florist/feedback/panel.gd")
const Truck=preload("foodtruck/main.gd")
const Receipt=preload("foodtruck/rules/receipt.gd")
const Balcony=preload("greenhouse/bridge.gd")
const DOORS={"fossil":13,"florist":10}

var enabled=false
var balcony=Balcony.new()
var desk
var truck
var ui
var _root
var _disabled=false
var _focus=-1
var _background=false
var _unfocused=false
var _source={}
var _completed=false

func attach(g):
 # The standalone branch tests install their own local trial hosts.
 if g.testing and g.has_meta("workshop_preview"):return
 enabled=true
 _root=g
 g.venues.add_action("florist","workbench",FlowerPanel.entry(g.language.chinese),flower,_shop_open)

func _shop_open(g):
 g.venues.actions.florist.workbench.label=FlowerPanel.entry(g.language.chinese)
 return g.sim.is_solo() and g.StoreHours.closed(g,10)==""

func _street(g,f):
 return enabled and f.active and f.mode=="walk" and g.page==f.PAGE and g.sim.is_solo() \
  and not busy() and not f.stroll.active() and not f.commons.on_site and not g.venues.lights.opened

func open(g,f,key,from_pier=false):
 if not _street(g,f):return
 if key in DOORS:
  var id=DOORS[key]
  if f.point.distance_to(f.guide.goal(f.stage.district,id))<1.:arrive(g,f,key)
  else:f.guide.start(g,f,id,false,"workshop:"+key)
 elif key=="foodtruck":
  var market=g.venues.festival
  f.show(g,"menu")
  market.open(g)
  if g.page==market.PAGE:
   market.command(g,"play:night")
   market.command(g,"foodtruck:open")
   if truck and from_pier:market.source="pier"
 elif key=="greenhouse":
  f.enter_home(g)
  balcony.open()

func arrive(g,f,key):
 if not _street(g,f) or key not in DOORS:return
 var id=DOORS[key]
 if f.point.distance_to(f.guide.goal(f.stage.district,id))>1.:return
 f.guide.clear()
 f._enter(g,id)
 if g.room!=id or g.page!="site":return
 if key=="florist":
  if not _shop_open(g):return # The regular shop shows the opening hours.
  g.activate("site_more")
  g.activate("ext/florist/workbench")
 else:
  g.activate("visit_map")
  g.activate("screen/visit/fossil:open")

func busy():
 return desk!=null or truck!=null or balcony.game!=null

func _lock(g):
 _focus=g.focus
 _disabled=g.get_viewport().disable_3d
 g.get_viewport().disable_3d=true
 g.clear_inputs()
 g.pressed_on=""
 g.hitboxes.clear()
 g.focus=-1
 g.ui.queue_redraw()

func _unlock(g):
 g.get_viewport().disable_3d=_disabled
 g.focus=_focus
 g.clear_inputs()
 g.hitboxes.clear()
 g.ui.queue_redraw()

func fossil(g):
 var visit=g.venues.visit
 if not enabled or busy() or g.page!=visit.PAGE or not visit.active() or visit.focus>=0:return
 if not g.sim.is_solo() or g.room!=13 or visit.selected_room!=13:return
 _bench(g,Fossil,Fossil.Book.KEY,"fossil","save_fossil")

func flower(g):
 if not enabled or busy() or g.page!="site" or not g.site_expanded:return
 if g.room!=10 or g.site!=10 or not _shop_open(g):return
 _bench(g,Flower,Flower.Book.KEY,"florist_store","florist_save")

func _bench(g,script,key,store,write):
 _completed=false
 _lock(g)
 _source=g.s.extensions.get("lights",{}).get(key,{}).duplicate(true)
 desk=Desk.new()
 desk.sim=g.sim
 desk.s=g.s
 desk.key=key
 desk.ui=g.ui
 desk.begin(script,{store:_source.duplicate(true),write:_save_bench})
 desk.game.mount(desk,g)
 if _paused():desk.game.suspend()

func _save_bench(d):
 if desk==null or desk.sim!=_root.sim:return false
 if _source!=_root.s.extensions.get("lights",{}).get(desk.key,{}):return false
 if not Save.commit(_root,desk.key,d):return false
 # Compare committed transitions, never count an old exhibit, a draft or
 # an album page as a new delivery. This also works with a full flower album.
 if desk.key==Fossil.Book.KEY:
  var previous=_source if not _source.is_empty() else Fossil.Book.initial()
  var i=int(d.model)
  if previous.cases[i].tag==0 and d.cases[i].tag==1:_completed=true
 else:
  var draft=_source.get("draft",{})
  if draft.get("order",-1)>=0 and d.draft.is_empty() and not d.album.is_empty() and d.album[0]==draft:
   _completed=true
 _source=d.duplicate(true)
 return true

func _leave_bench(g):
 var done_key="fossil" if desk.key==Fossil.Book.KEY else "florist"
 var earned=_completed and desk.sim==g.sim
 _completed=false
 desk.game.release()
 desk=null
 _source={}
 _unlock(g)
 if earned and g.venues!=null and g.venues.passport!=null:
  g.venues.passport.settle(g,done_key)

func _check_exit(g):
 if desk!=null and desk.game.leaving:_leave_bench(g)

func can_sell(g):
 if not enabled or busy() or not g.sim.is_solo():return false
 var market=g.venues.festival
 return g.page==market.PAGE and market.id=="night" and not market.paused \
  and not market.stage.done and market.stage.game.mode=="street"

func foodtruck(g):
 if not can_sell(g):return
 g.venues.festival.suspend()
 _lock(g)
 ui=g.ui
 truck=Truck.new()
 truck.start(self)
 truck.mount(self,g)
 if _paused():truck.suspend()

func close_foodtruck(return_to_source=true):
 if truck==null:return
 truck.release()
 truck=null
 ui=null
 var market=_root.venues.festival
 market.cancel()
 market.paused=false
 _unlock(_root)
 if return_to_source and market.source=="pier" and _root.page==market.PAGE:
  market.exit_to_world(_root)

func settle_foodtruck(request):
 if not truck or truck.phase!="review" or request!=truck._receipt:return false
 var shop=truck.shop
 if not shop.done() or not shop.audit() or request.ledger!=shop.ledger:return false
 if request.income!=shop.income or request.cost!=shop.cost or request.net!=shop.income-shop.cost:return false
 if request.served!=shop.served or request.refunded!=shop.refunded or request.rush!=truck.rush:return false
 var last=_root.s.extensions.get("lights",{}).get(Receipt.KEY,{})
 if last.get("id")==request.id or _root.s.cash+request.net<0:return false
 return Save.commit(_root,Receipt.KEY,{"id":request.id},request.net+truck.market_tip())

func at_home(g):
 if not enabled or not g.sim.is_solo():return null
 var copy={}
 var town=g.s.extensions.get("lights",{})
 if town.has(Balcony.KEY):copy[Balcony.KEY]=town[Balcony.KEY].duplicate(true)
 balcony.attach(g,copy,_save_balcony)
 if _paused():balcony.suspend()
 return balcony

func _save_balcony(candidate):
 if balcony.sim!=_root.sim:return false
 if _root.s.extensions.get("lights",{}).get(Balcony.KEY,{})!=balcony.greenhouse_record():return false
 return Save.commit(_root,Balcony.KEY,candidate)

func tick(g,dt):
 if not busy():return false
 if not _paused():
  if desk:
   desk.step(dt)
   _check_exit(g)
  elif truck:truck.tick(self,minf(dt,.067))
  else:balcony.tick(dt)
 g.ui.queue_redraw()
 return true

func draw(g):
 if not busy():return false
 g.hitboxes.clear()
 if desk:
  if desk.key==Fossil.Book.KEY:g.ui.draw_set_transform(desk.game.origin)
  desk.game.draw(desk)
  g.ui.draw_set_transform(Vector2.ZERO)
 elif truck:truck.draw(self)
 else:balcony.draw()
 return true

func back(g):
 if not busy():return false
 if _paused():return true
 if desk:
  desk.game.back()
  _check_exit(g)
 elif truck:truck.command(self,"back")
 else:balcony.back()
 return true

func capture_input(g,e):
 if not enabled:return false
 var f=g.venues.coast
 if not busy():
  return not _paused() and g.page==f.PAGE and f.mode=="home" and balcony.capture_input(g,f,e)
 if _paused():return true
 if e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_B:return back(g)
 if desk:
  desk.game.capture_input(g,f,e)
  _check_exit(g)
 elif truck:truck.capture_input(g,f,e)
 else:balcony.capture_input(g,f,e)
 return true

func _paused():
 return _background or _unfocused

func suspend(what):
 if what==Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT:_unfocused=true
 else:_background=true
 if truck:truck.suspend()
 if desk:desk.game.suspend()
 balcony.suspend()

func resume(what):
 if what==0 or what==Node.NOTIFICATION_APPLICATION_RESUMED:_background=false
 if what==0 or what==Node.NOTIFICATION_WM_WINDOW_FOCUS_IN:_unfocused=false
 if _paused():return
 if truck:truck.resume()
 if desk:desk.game.resume()
 balcony.resume()

func release(g):
 if desk:_leave_bench(g)
 close_foodtruck(false)
 balcony.release()
 enabled=false
 _root=null

extends SceneTree
# --headless --script res://tools/market_test.gd -- --smoke --coast
# One in-memory trip from the front entrance through checkout to the apartment.
const Catalog=preload("res://scripts/features/market_catalog.gd")
const Kitchen=preload("res://scripts/features/market_recipes.gd")
const C="screen/market/"
var errors=0

func check(ok,label):
 if not ok:
  errors+=1
  printerr("FAIL: ",label)

func _init():run.call_deferred()

func walk(g,f):
 for i in 400:
  if g.path.is_empty():break
  g.move_player(.055,Vector2.ZERO)
  if g.blocked(g.pos):
   check(false,"walk through fixture")
   break
 f.tick(g,.016)

func visible(g,id):
 g.ui.queue_redraw()
 await process_frame
 await process_frame
 check(g.hitboxes.any(func(b):return b[1]==id),"button "+id+" on "+g.page)

func run():
 var flags=OS.get_cmdline_user_args()
 if not ("--smoke" in flags and "--coast" in flags):
  quit(2)
  return
 var g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 var f=g.venues.market
 g.s.time=480
 g.s.cash=200
 g.enter(2)
 check(g.market_free() and f.stock.displays.size()==96,"real entrance and stock")
 await visible(g,"market_map")
 for dept in Catalog.departments():
  for row in dept.items:
   var id=row.id
   check(f.stock.displays.has(id) and Catalog.picture(id).get_width()>0,id+" art")
   check(row.energy>0 or row.aisle>=10 or not Kitchen.choices(g,id).is_empty(),id+" use")
 for i in 14:
  var a=f.floor.goal(i,g.pos)
  g.walk_to(a)
  walk(g,f)
  check(f.floor.nearest(g.pos)==i,"route to "+str(i))
 g.activate("market_job")
 check(g.page=="screen/jobs","cashier interview")
 g.back()
 g.activate("market_map")
 await visible(g,C+"shelf:4")
 g.activate(C+"deals")
 await visible(g,C+"map")
 g.activate(C+"page:1")
 g.activate(C+"map")
 g.activate(C+"shelf:4")
 await visible(g,C+"item:almond_milk")
 g.activate(C+"ask")
 var lesson=g.venues.learning
 var chat=lesson.chat
 chat.send(g,"Where can I find almond milk?",lesson.voice)
 check(chat.world.get("product")=="almond_milk","product in guide")
 chat.send(g,"How much is it?",lesson.voice)
 check(chat.world.get("aisle")==4 and ("$%d"%Catalog.price(g.s,"almond_milk")) in chat.line[0],"follow-up price")
 await visible(g,"screen/learning/world")
 g.activate("screen/learning/world")
 walk(g,f)
 check(f.mode=="item" and f.selected=="almond_milk","guide opens product")
 await visible(g,C+"rotate:1")
 g.activate(C+"rotate:1")
 g.activate(C+"more")
 g.activate(C+"add")
 check(f.cart.get("almond_milk")==2 and g.s.cash==200,"basket before payment")
 for id in ["flour","milk","eggs","apple","soap"]:
  check(f.adjust(g,id,1)=="","add "+id)
 g.activate(C+"cart")
 await visible(g,C+"review")
 g.activate(C+"review")
 walk(g,f)
 check(f.mode=="cart" and f.floor.nearest(g.pos)==12,"arrive at checkout")
 g.activate(C+"recipes")
 g.activate("screen/market_pantry/dish:12")
 await visible(g,"screen/market_pantry/guide:flour")
 g.activate("screen/market_pantry/guide:flour")
 check(f.mode=="cart" and g.page==f.PAGE,"cart already has recipe ingredients")
 var cost=Catalog.total(g.s,f.cart)
 g.activate(C+"review")
 await visible(g,C+"cash")
 check(f.mode=="pay" and g.s.cash==200,"confirm before deduction")
 g.activate(C+"card")
 check(f.mode=="pay" and g.s.cash==200 and not f.note.is_empty(),"insufficient funds")
 g.activate(C+"cash")
 g.activate(C+"cash")
 check(f.mode=="receipt" and g.s.cash==200-cost and f.cart.is_empty(),"one debit")
 check(Catalog.owned(g.s,"almond_milk")==2 and Catalog.available(g.s,"almond_milk")==10,"quantity and stock")
 check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"purchased items round trip")
 await visible(g,C+"bag")
 g.activate(C+"bag")
 await visible(g,"screen/market_pantry/recipes")
 g.back()
 g.activate(C+"done")
 g.activate("market_more")
 g.activate("mission")
 check(not f.active() and g.page=="explore","original kitchen errand")
 g.display("site")
 check(g.market_free(),"resume hall")
 g.activate("leave")
 check(not f.active(),"release display")
 g.enter(2)
 check(f.cart.is_empty() and Catalog.available(g.s,"almond_milk")==10,"return during same day")
 g.s.time=1410
 check(f.adjust(g,"apple",1)!="" and f.cart.is_empty(),"closing time")
 g.activate("leave")
 g.s.time=510
 g.enter(1)
 g.s.energy=45
 g.venues.market_pantry.recipes(g)
 g.activate("screen/market_pantry/dish:12")
 await visible(g,"screen/market_pantry/cook")
 g.activate("screen/market_pantry/cook")
 check(g.s.energy==78 and Catalog.owned(g.s,"flour")==0,"cook at home")
 g.s.energy=100
 var daily=g.Life.Daily.state(g.sim)
 daily.needs.hunger=20
 Catalog.consume(g,"almond_milk")
 check(g.s.energy==100 and daily.needs.hunger>20 and Catalog.owned(g.s,"almond_milk")==1,"hungry at full energy")
 daily.needs.hunger=100
 Catalog.consume(g,"almond_milk")
 check(Catalog.owned(g.s,"almond_milk")==1,"no waste when full")
 check(g.sim.valid(g.s),"valid old and new inventory")
 g.free()
 print("Fresh Market: 96 products, 14 routes, guide, checkout, kitchen. Errors: ",errors)
 quit(1 if errors else 0)

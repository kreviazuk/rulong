extends "res://tools/coast_home_layout_test.gd"

# --headless --audio-driver Dummy -s tools/coast_home_living_test.gd -- --coast --smoke
const Daily=preload("res://scripts/features/daily_book.gd")
const People=preload("res://scripts/features/neighborhood_book.gd")

func arrive_home(id):
 if id=="kitchen":h.paths[0]=h.nav.route(h.stage.spots[0],Layout.GALLEY)
 else:
  h.approach(g,id)
  if not check(h.walking_to==id,"can approach "+id):return false
 for n in 320:
  g._process(.055)
  if h.paths[0].is_empty():break
  if not h.nav.allowed(h.stage.spots[0]):return check(false,"walk through furniture")
 if id=="kitchen":return check(h.by_fridge(),"reach fridge")
 return check(h.nearby()==id and h.paths[0].is_empty(),"nearest "+id)

func test_ledger():
 var data=g.s.duplicate(true)
 var before=data.duplicate(true)
 for override in [{"expanded":"yes"},{"expanded":false},{"floor":3},{"wall":-1},{"chilled":13},{"chilled":1.5},{"appliances":[]},{"appliances":["not real"]},{"appliances":["runner","runner"]}]:
  var bogus=data.duplicate(true)
  bogus.extensions[Layout.UPGRADES].merge(override,true)
  check(not g.sim.valid(bogus),"reject appliance or annex tamper "+str(override))
 check(g.sim.valid(data) and data==before,"validate without side effects")

func install(id,x,z):
 if not await tap(H+"piece:"+id):return false
 editor.move(h,Vector2i(x,z))
 if not check(editor.problem=="","free cell for "+id):return false
 if not await tap(H+"put"):return false
 return check(id in editor.items and editor.items[id]==[x,z,0],"installed "+id)

func play():
 g.s.pace=false
 if not await enter_home():return false
 var frozen=g.s.duplicate(true)
 for cmd in ["daily","design","fridge","use","sleep","sleep_now","build"]:g.activate(H+cmd)
 if not check(frozen==g.s and h.mode=="roam" and g.page==h.PAGE,"trial cannot claim real benefits"):return false
 if not await tap(H+"back"):return false
 if visual:await frame()
 g.sign_lease()
 g.s.cash=1300
 g.s.meals=4
 if not await enter_home():return false
 if not await tap(H+"daily"):return false
 check(g.page==g.venues.daily.PAGE,"daily entry")
 g.back()
 if not await actions(["design","wall:1","floor:1"]):return false
 if not check(Layout.upgrades(g.s).wall==1 and Layout.upgrades(g.s).floor==1,"finishes saved"):return false
 await shot("11_design")
 if not await actions(["more_room","keep","more_room"]):return false
 g.s.cash=0
 if not await tap(H+"build"):return false
 check(not editor.big and not h.nav.allowed(Layout.BACK),"no unaffordable addition")
 g.s.cash=1300
 if not await actions(["more_room","build"]):return false
 check(editor.big and h.nav.allowed(Layout.BACK) and g.s.cash==1300-Layout.PRICE,"addition opens the floor")
 var cash=g.s.cash
 check(Layout.change(g.sim,"expanded",1)!="" and g.s.cash==cash,"one construction charge")
 if not await tap(H+"tab:3"):return false
 if not await install("computer",2,26):return false
 if not await install("runner",10,26):return false
 if not await install("piano",23,26):return false
 if not await install("canvas",32,28):return false
 if not await tap(H+"tab:1"):return false
 if not await install("tv",30,21):return false
 if not await tap(H+"tab:3"):return false
 if not await actions(["piece:computer","store"]):return false
 cash=g.s.cash
 if not await install("computer",2,26):return false
 check(g.s.cash==cash,"appliance ownership shared after storage")
 for corner in [Vector2i.ZERO,Layout.EXTENDED.size]:
  check(editor.area(g).has_point(editor._pixel(g,h.stage,corner)),"full room in frame")
 await shot("12_studio")
 if not await tap(H+"finish"):return false
 Daily.state(g.sim).needs.hunger=22
 if not arrive_home("kitchen"):return false
 if not await actions(["fridge","put_food","put_food","put_food","take_food"]):return false
 check(g.s.meals==2 and h.living.chilled(g.s)==2,"deposit and retrieve")
 await shot("13_fridge")
 var start=g.s.time
 if not await tap(H+"eat_food"):return false
 check(g.s.time==start+10 and h.living.chilled(g.s)==1 and Daily.value(g.s,"hunger")>22,"quick meal")
 g.back()
 g.s.meals=0
 g.s.energy=61
 if not await tap(H+"use"):return false
 check(h.living.chilled(g.s)==0 and g.s.energy==100 and Daily.points(g.s,"cooking")>0,"cook with chilled food")
 for id in ["runner","bath","toilet","piano","computer","canvas","tv"]:
  if not arrive_home(id):return false
  var row=h.living.ACTIONS[id]
  var t=g.s.time
  if not await tap(H+"use"):return false
  check(g.s.time==t+row[1],"uses time "+id)
  if row[4]!="":check(Daily.points(g.s,row[4])>0,"trained "+id)
  if id=="bath":check(Daily.value(g.s,"hygiene")>=90,"washed")
  if id=="toilet":check(Daily.value(g.s,"bladder")==100,"bathroom")
  if id=="computer":
   h.stage.elevation=.64
   await shot("14_work")
 if not arrive_home("bed"):return false
 if not await actions(["sleep","back","sleep","sleep_now"]):return false
 check(g.s.day==2 and g.s.time==480 and g.s.energy==100 and g.s.diary.size()==1,"real overnight")
 g.s.friends["20"]=5
 if not check(People.finish(g.sim,20,"invite"),"guest invited"):return false
 await frame()
 check(h.stage.guest_id==20 and h.stage.visitors.size()==1 and h.stage.visitors[0].actor.body.visible,"guest rendered")
 h.stage.spots[0]=Layout.ENTRY
 await shot("15_guest")
 g.sim.advance(190)
 await frame()
 check(h.stage.guest_id==-1 and h.stage.visitors.is_empty(),"guest left")
 test_ledger()
 g.sim.save()
 var state=editor.items.duplicate(true)
 g.back()
 if visual:await frame()
 await unload()
 launch()
 g.s.pace=false
 if not await enter_home():return false
 check(g.sim.source=="primary" and h.stage.bigger and state==editor.items,"restart retains studio layout")
 check(h.stage.cloth[1].get_shader_parameter("wallpaper")==1,"finish restored")
 if visual:await frame()
 g.back()
 if visual:await frame()
 return check(g.sim.valid(g.s),"final state")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 visual="--visual" in args
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 launch()
 check(await play(),"home life")
 await unload()
 clean()
 slots=null
 Life=null
 for n in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Apartment living: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

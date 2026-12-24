extends SceneTree

# No disk slot. Verify the town in both layouts, then play the full kitchen loop.
const Life=preload("res://scripts/life.gd")
const Estate=preload("res://scripts/features/estate_book.gd")
var g
var checks=0
var failures=0
var visual=false

func _init():run.call_deferred()
func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label," ",g.page," / ",g.room)
func buttons():
 g._process(.033)
 await process_frame
 await process_frame
 RenderingServer.force_draw(false)
 return g.hitboxes.map(func(b):return b[1])
func point(p):
 for down in [true,false]:g.handle_press(1,p,down)
func tap(id):
 for b in g.hitboxes:
  if b[1]!=id:continue
  var p=b[0].get_center()
  check(g.get_hit(p)==id and Rect2(Vector2.ZERO,g.view).encloses(b[0]),"reachable "+id)
  point(p)
  return
 check(false,"missing "+id)
func snap(key):
 if not visual:return
 var im=root.get_texture().get_image()
 check(im!=null and im.save_png("res://output/town_0211_"+key+".png")==OK,"capture "+key)
func neutral(value):
 var words=str(value)
 return "Ruby" not in words and "露比" not in words and "亲子" not in words and "家长" not in words

func menus(compact):
 g.s.compact=compact
 var hud=await buttons()
 check(hud.size()<=2 and "phone" in hud and "use" in hud,"street")
 if compact:snap("street")
 tap("phone")
 var phone=await buttons()
 for id in ["learning","app/coast","first_day","app/jobs","settings","map"]:check(id in phone,"pinned "+id)
 if compact:snap("menu")
 point(g.quiet.sheet_rect.position+Vector2(35,31))
 check(g.page=="phone","menu header ignores tap")
 point(g.view*.5)
 check(g.page=="" and g.room<0 and g.auto_id<0,"dismiss menu without walking")
 await buttons()
 tap("phone")
 await buttons()
 var all=phone.duplicate()
 for tab in 3:
  tap("page_phone:1")
  var ids=await buttons()
  all.append_array(ids)
  for box in g.hitboxes:check(g.get_hit(box[0].get_center())==box[1] and box[0].size.y>=44,"touch "+box[1])
  if compact:snap("tab_"+str(tab))
 for item in g.venues.phone_apps(g):
  if item[2]!="app/first_day":check(item[2] in all,"access "+item[2])
 for id in ["seasons","guide","logbook","friends","app/rent","app/motors","app/stories","camera","scenic"]:check(id in all,"app "+id)
 tap("scenic")
 check(g.scenic and g.page=="","hide controls")
 g.back()
 var riding=g.s.ride_on
 g.s.bike=true
 g.orbit=.65
 for id in ["bicycle","camera"]:
  await buttons()
  tap("phone")
  await buttons()
  tap("page_phone:3")
  await buttons()
  tap(id)
  check(g.page=="","closed after "+id)
 check(g.s.ride_on!=riding and is_equal_approx(g.orbit,.29),"bike and reset camera")
 g.s.bike=false
 g.s.ride_on=riding
 g.activate("phone")
 await buttons()
 tap("page_phone:1")
 await buttons()
 for id in ["ruby","playhouse","app/stall"]:
  check(id not in all,"no "+id)
  g.activate(id)
  check(g.page=="phone","ignored "+id)
 tap("friends")
 var friends=await buttons()
 check(friends.filter(func(id):return id.begins_with("friend:")).size()==19 and "friend:16" not in friends,"19 contacts")
 for op in ["friend:16","friends_mode","friend:16"]:g.activate(op)
 check(g.page=="friends","cannot open hidden contact")
 g.back()
 await buttons()
 tap("guide")
 await buttons()
 check(g.page=="guide" and neutral(g.last_spoken),"ingredients")
 g.back()
 await buttons()
 tap("page_phone:1")
 await buttons()
 tap("diary")
 var diary=await buttons()
 check("ruby" not in diary and "playhouse" not in diary,"diary")
 g.back()
 await buttons()
 tap("seasons")
 var season=await buttons()
 check("screen/season/preview" in season and "screen/season/go" not in season and "screen/season/album" not in season,"weather postcard")
 for op in ["go","album","day:2","listen"]:g.activate("screen/season/"+op)
 check(g.venues.seasons.mode=="plan" and g.venues.seasons.forecast()[0]=="light rain","weather listening")
 g.activate("screen/season/preview")
 check(g.sky.preview,"street preview")
 g.back()
 g.back()
 g.back()
 check(g.page=="" and not g.sky.preview,"left preview")
 for i in Life.KEY.size():
  g.enter(i)
  var options=g.choices_for(i)
  check(neutral(options) and neutral(g.greeting()),"venue copy "+str(i))
  check(g.kid==null and 16 not in g.venues.people.locals(g),"adults only")
  check(options.any(func(o):return o[1]=="talk"),"regular conversation")
  var controls=await buttons()
  check(controls.size()==3 and "site_more" in controls and "leave" in controls and g.site_first() in controls,"counter")
  if compact and i==0:snap("cafe")
  tap("site_more")
  var expanded=await buttons()
  if compact and i==0:snap("cafe_more")
  check("mission" in expanded and "close" in expanded and "site_more" in expanded,"extra activities")
  var all_options=expanded.duplicate()
  for n in range(1,g.site_pages(options)):
   tap("page_site:1")
   all_options.append_array(await buttons())
  for item in options:check(item[1] in all_options,"available "+item[1])
  if i==0:
   tap("intro")
   await buttons()
   check(g.hello_until>g.time and g.site_expanded,"listen without leaving menu")
   if compact:snap("cafe_intro")
   point(g.quiet.sheet_rect.position+Vector2(35,31))
   check(g.page=="site" and g.site_expanded,"counter header ignores tap")
   point(g.view*.5)
   check(g.page=="site" and g.room==i and not g.site_expanded,"dismiss counter without starting a mission")
  else:tap("site_more")
  await buttons()
  for op in ["family","duo","playhouse","ruby","ext/"+Life.KEY[i]+"/growing","ext/"+Life.KEY[i]+"/season"]:
   check(op not in controls,"no button "+op)
   g.activate(op)
   check(g.page=="site","blocked "+op)
  if i in [2,4]:check(options.front()[1].ends_with("/first_order"),"shopping")
  if i==6:
   check("talk" in controls,"school exchange")
   g.s.route=i
   check(g.site_first()=="deliver","deliveries take priority")
   g.s.route=-1
  tap("leave")

func cook():
 var tasks=g.sim.tasks
 g.enter(2)
 g.activate("mission")
 check(g.page=="explore" and neutral(g.instructions()),"solo market")
 for food in tasks.menu()[2]:check(tasks.take(food),"buy "+food)
 g.interact_at(4)
 g.activate("pay_cash")
 check(g.page=="paid" and g.s.cash==490,"paid")
 g.activate("leave")
 g.enter(1)
 g.activate("mission")
 check(g.kid==null and g.pointers.size()==5 and neutral(g.pointers),"kitchen")
 for dish in 7:
  if dish>0:g.s.food=tasks.menu()[2].duplicate()
  var route=[0,0,1,3,3,4] if tasks.cold_dish() else [0,0,1,2,3,3,4]
  for spot in route:
   check(g.page=="explore" and g.highlight()==spot and neutral(g.instructions()),"solo cooking route")
   g.interact_at(spot)
   g._process(.03)
  check(g.page=="meal_end" and g.s.dishes==dish+1 and neutral(g.win_detail),"finished dish "+str(dish))
  check(not tasks.cook_step(g.sim,4) and g.s.dishes==dish+1,"no repeat reward")
  g.back()
  if dish<6:g.activate("mission")
 check(g.s.xp==210 and not g.s.met.has("16") and neutral(g.s.today),"solo rewards")
 g.activate("leave")

func activities():
 var stories=g.venues.apps.stories.run.get_object().book
 check(stories.stories.size()==5 and stories.routes.size()==10 and neutral(stories.stories),"five town stories")
 check(g.sim.tasks.total_jobs()==39 and neutral(g.sim.tasks.jobs),"39 errands retain IDs")
 var social=g.venues.apps.messages.run.get_object()
 for row in social.catalog.values():
  if row[0]=="Ruby":check(not social._eligible(g,row),"parent invitations")
 var neighbors=g.venues.people.neighbors
 for id in neighbors.catalog:
  var topics=neighbors.catalog[id].events.duplicate()
  topics.erase(neighbors.FAMILY_TOPICS.get(int(id),""))
  check(not topics.is_empty() and "Ruby" not in str(topics),"adult conversation "+id)
 check(Estate.unlock(g.sim,5000),"estate")
 for region in [0,1,2,3,6]:
  g.venues.estate.open(g,region)
  check(not g.venues.estate.stage.actors.any(func(a):return a.id==16),"solo estate "+str(region))
  g.venues.estate.release()
  g.display("")
 check(Estate.furnish(g.sim,0,1) and Estate.adopt(g.sim,0),"adult home")
 check(Estate.care(g.sim,Estate.needs(g.s)) and Estate.dig(g.sim,Estate.clue(g.s)[2]),"adult care and exploration")
 check(g.sim.greet(16)==0 and neutral(g.s.today),"no hidden family progress")
 check(g.sim.valid(g.s),"valid progress")

func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 visual="--visual" in OS.get_cmdline_user_args()
 g=load("res://main.tscn").instantiate()
 g.sim=Life.new(false)
 check(g.sim.choose_start("solo"),"solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 check(g.visitors.size()==4 and not g.visitors.any(func(a):return a.id==16),"street actors")
 await menus(true)
 await menus(false)
 cook()
 activities()
 await process_frame
 print("Town solo tests: ",checks," checks, failures=",failures)
 quit(mini(1,failures))

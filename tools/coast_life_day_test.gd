extends "res://tools/coast_neighborhood_test.gd"

# Godot -s tools/coast_life_day_test.gd --audio-driver Dummy -- --smoke --coast [--visual]
# Run through one household's day using the real screen input handlers. The
# inherited test harness injects a unique pair of slots and disables speech.
const PROFILE="screen/daily/"
const DRESS="screen/wardrobe/"
const PLAY="screen/pastimes/"
const OUTFIT=[3,3,1,1]
const GALLERY="user://life_day/"

func snapshot(label):
 if not visual:return
 await frame()
 var image=root.get_texture().get_image()
 check(image!=null and image.save_png(GALLERY+label+".png")==OK,"capture "+label)

func household():
 if not prepare_date():return false
 g.sim.rent()
 for milestone in ["live","ask","wed"]:
  if not check(Family.finish(g.sim,LILY,milestone),"family milestone "+milestone):return false
  if not check(g.sim.sleep_at(1),"overnight at our apartment"):return false
 return check(g.sim.valid(g.s) and Family.family(g.s).step=="married","married life")

func morning():
 if not await actions([H+"menu",H+"daily",PROFILE+"profile",PROFILE+"next",
   PROFILE+"nature:1",PROFILE+"wish:3",PROFILE+"wardrobe"]):return false
 for i in OUTFIT.size():
  if not await tap(DRESS+"choose:%d:%d"%[i,OUTFIT[i]]):return false
 if not await actions([DRESS+"save",PROFILE+"save"]):return false
 var profile=Family.Daily.read(g.s)
 check(profile.name=="Sam" and profile.nature==1 and profile.wish==3,"profile preserved through wardrobe")
 check(g.venues.wardrobe.read(g.s)==OUTFIT,"saved outfit")
 if not await actions([PROFILE+"hobbies",PLAY+"pet",PLAY+"adopt",PLAY+"feed",PLAY+"pat",PLAY+"back"]):return false
 var hobbies=g.venues.pastimes
 var dog=hobbies.read(g.s).dog
 check(dog.bond==5 and dog.follow,"fed puppy follows")
 if not await walk_to("garden"):return false
 if not await tap(PLAY+"back"):return false
 await frame()
 check(dog.walk==g.s.day and dog.meters==50 and dog.bond==9,"walked fifty metres")
 check(hobbies.walk.pup.visible and hobbies.walk.pup.get_parent()==g.venues.coast.stage,"puppy in town")
 check(g.venues.coast.stage.family.family[0].rig.get_node("Eyewear").visible,"glasses outdoors")
 await snapshot("park")
 if not await actions([H+"menu",H+"daily",PROFILE+"hobbies"]):return false
 if not await walk_to("fish"):return false
 return check(dog.bond==9,"a second walk does not award another bonus")

func walk_to(activity):
 if not await actions([PLAY+activity,PLAY+"go"]):return false
 var coast=g.venues.coast
 if not check(coast.guide.destination>=0,"route to "+activity):return false
 for n in 3500:
  g._process(.06)
  if coast.guide.destination<0:break
 if not check(g.venues.pastimes.location(g,activity),"on location "+activity):return false
 if not await tap(H+"pastime"):return false
 return check(g.venues.pastimes.mode==activity,"open "+activity)

func fishing():
 var hobbies=g.venues.pastimes
 var record=hobbies.read(g.s)
 var start=g.s.time
 # Reel early, let one escape, then catch two fish at different speeds.
 # Advance through main._process so the screen and the bite timer stay in sync.
 for delay in [-.4,1.,.08,.56]:
  if not await tap(PLAY+"cast"):return false
  var target=hobbies.bite+delay
  for n in 120:
   if hobbies.timer>=target:break
   g._process(.05)
  if delay>0.84:
   if not check(not hobbies.fishing and record.casts==2 and g.s.meals==0,"late reel times out"):return false
   continue
  if delay==.08:await snapshot("bite")
  if not await tap(PLAY+"pull"):return false
  if delay<0:check(record.casts==1 and g.s.meals==0,"too early")
  elif delay<.29:check(hobbies.last==3 and g.s.meals==1,"quick reel")
  else:check(hobbies.last in [0,1] and g.s.meals==2,"later reel")
 check(record.casts==4 and record.landed==2 and g.s.time==start+40,"one settlement per cast")
 return await tap(PLAY+"back")

func touch_at(pos):
 for down in [true,false]:
  var e=InputEventScreenTouch.new()
  e.index=1
  e.position=pos
  e.pressed=down
  g._input(e)

func approach_item(id):
 var h=g.venues.coast.home
 var room=h.stage
 # Walk back into the open aisle before aiming at the opposite end of the room.
 # Let normal collision, camera following and the final screen tap run in-game.
 if id in ["bath","bed"] or (id=="kitchen" and room.spots[0].x>1.):
  var aisle=h.editor.Layout.ENTRY if id=="kitchen" else Vector2(-1.1,2.3)
  h.paths[0]=h.nav.route(room.spots[0],aisle)
  for n in 180:
   g._process(.06)
   if h.paths[0].is_empty():break
  if not check(room.spots[0].distance_to(aisle)<.15,"walk to the aisle"):return false
 for n in 18:g._process(.06)
 await frame()
 var target=Vector3(-5.49,1.86,-2.99)
 if id!="kitchen":
  var model=room.furniture.pieces[id]
  target=model.global_transform*model.get_aabb().get_center()
 var pos=room.screen(g,target)
 await snapshot("tap_"+id)
 if not check(Rect2(Vector2.ZERO,g.view).has_point(pos) and g.get_hit(pos)=="" and pos.distance_to(g.joy_origin())>60,
   "clear tap on %s at %s in %s"%[id,pos,g.view]):return false
 touch_at(pos)
 if not check(h.walking_to==id,"picked "+id+" instead of "+h.walking_to):return false
 for n in 300:
  g._process(.06)
  if h.paths[0].is_empty():break
  if not check(h.nav.allowed(room.spots[0]),"walk around furniture"):return false
 return check(h.paths[0].is_empty() and (h.by_fridge() if id=="kitchen" else h.nearby()==id),"reached "+id)

func evening():
 # Advance to 18:40 through normal need decay. Bathing takes twenty minutes.
 g.sim.advance(1120-g.s.time)
 if not await actions([H+"menu",H+"lodging",H+"home"]):return false
 var h=g.venues.coast.home
 var room=h.stage
 await frame()
 check(room.family.family[0].rig.get_node("Eyewear").visible,"glasses indoors")
 check(room.guest_id<0 and room.visitors.is_empty(),"partner away before 19:00")
 check(g.venues.pastimes.walk.pup.visible and g.venues.pastimes.walk.pup.get_parent()==room,"puppy came home")
 if not await approach_item("kitchen"):return false
 if not await actions([H+"fridge",H+"put_food",H+"put_food",H+"take_food"]):return false
 check(h.living.chilled(g.s)==1 and g.s.meals==1,"one fish for dinner, one stored")
 await snapshot("fridge")
 if not await tap("back"):return false
 if not await approach_item("bath"):return false
 var before=Family.Daily.value(g.s,"hygiene")
 if not await tap(H+"use"):return false
 await frame()
 check(g.s.time==1140 and Family.Daily.value(g.s,"hygiene")>before,"washed at 19:00")
 if not check(room.guest_id==LILY and room.visitors.size()==1 and room.visitors[0].actor.body.visible,"partner returns while at home"):return false
 await snapshot("evening")
 if not await tap(H+"guest") or not await choose("share"):return false
 check(g.s.meals==0 and h.living.chilled(g.s)==1 and g.s.time==1175,"cooked together using the bag portion")
 if not await actions([Z+"back","back"]):return false
 if not await approach_item("bed"):return false
 return await actions([H+"sleep",H+"sleep_now"])

func tomorrow(day):
 await frame()
 check(g.s.day==day+1 and g.s.time==480 and g.s.energy==100,"next morning")
 var entry=g.s.diary[-1]
 check(entry.day==day and "I caught a fish at White Sand Beach." in entry.lines and
   "I took a warm bath." in entry.lines and "Lily and I cooked dinner together." in entry.lines,"day in diary")
 var bedside=g.venues.coast.home.stage.spots[0]
 await restart()
 var hobbies=g.venues.pastimes
 var record=hobbies.read(g.s)
 # Godot decodes JSON numbers as floats. Compare the numeric values and
 # the exact sequence of lines, independently of their on-disk types.
 var restored=g.s.diary[-1]
 check(g.s.day==day+1 and restored.lines==entry.lines,"diary survived restart")
 for field in ["day","talk","earned","cash"]:
  check(restored[field]==entry[field],"diary "+field+" survived restart")
 check(g.venues.wardrobe.read(g.s)==OUTFIT and Family.Daily.name_of(g.s)=="Sam","profile survived restart")
 check(record.landed==2 and record.dog.walk==day and record.dog.bond==9,"pastimes survived restart")
 if not check(g.venues.coast.mode=="home" and g.venues.coast.home.stage.spots[0].is_equal_approx(bedside),"wake beside the bed after restart"):return false
 var h=g.venues.coast.home
 await frame()
 check(h.stage.guest_id==LILY and h.living.chilled(g.s)==1,"family and food after restart")
 await snapshot("morning")
 if not await approach_item("kitchen"):return false
 if not await actions([H+"fridge",H+"eat_food","back"]):return false
 check(h.living.chilled(g.s)==0 and g.s.time==490,"breakfast from yesterday's catch")
 if not await actions([H+"daily",PROFILE+"hobbies",PLAY+"pet",PLAY+"feed"]):return false
 check(record.dog.feed==day+1 and record.dog.bond>9,"care available again")
 return check(g.sim.valid(g.s),"valid household after breakfast")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 visual="--visual" in args
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 if visual:
  print("Day gallery: ",ProjectSettings.globalize_path(GALLERY))
  DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(GALLERY))
 await start_game()
 var ready=check(household(),"prepare a family")
 var day=g.s.day
 if ready and check(await morning(),"morning") and check(await fishing(),"fish") and check(await evening(),"evening"):
  check(await tomorrow(day),"next day")
 g.venues.neighborhood.stage.release()
 await unload()
 if visual:RenderingServer.force_draw(false)
 clean()
 print("Coast life day: ",checks," checks, failures=",failures)
 quit(mini(1,failures))

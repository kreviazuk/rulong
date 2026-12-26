extends "res://tools/coast_test.gd"

# Reuse the family tour's touch and skeleton probes. No on-disk save is opened.
const OUT="res://output/coast_0212/game/"
const Data=preload("res://scripts/features/coast_stories.gd")
const Events=preload("res://scripts/features/coast_events.gd")
const Book=preload("res://scripts/features/learning_book.gd")

func snap(label):
 if not visual:return
 for i in 2:await frame()
 check(root.get_texture().get_image().save_png(OUT+label+".png")==OK,"capture "+label)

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
 await snap("solo")
 await menu_check()
 await walk()
 await english()
 await cross()
 await residents()
 await lodging()
 check(g.s.kid==0 and g.sim.greet(16)==0 and not g.s.extensions.has("hearth"),"no child or hearth progress")
 check(not g.s.book.keys().any(func(key):return key.begins_with("15-")),"no family lessons")
 check(g.sim.valid(g.s),"valid solo record")
 if f.active:f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Coast solo tests: ",checks," checks, failures=",failed)
 quit(mini(1,failed))

func quick(action):
 await tap(C+"menu")
 await tap(C+action)

func check_hud(expected):
 await frame()
 var ids=g.hitboxes.map(func(b):return b[1])
 var wanted=[C+"menu"]
 if expected!="":wanted.append(C+expected)
 check(g.page==f.PAGE and f.mode=="walk" and ids==wanted,"only menu and nearby action "+expected)

func menu_check():
 await check_hud("cafe")
 await tap(C+"menu")
 await snap("solo_menu")
 await frame()
 var ids=g.hitboxes.map(func(b):return b[1])
 for action in ["guide","shops","first_day","people","settings","english","order","eye","reset","lodging"]:
  check(C+action in ids,"coast menu "+action)
 check(C+"slots" not in ids and C+"town" not in ids,"no mode or street switch")
 g.activate(C+"town")
 check(f.mode=="menu" and f.active,"ignore retired action")
 await tap(C+"menu")
 await check_hud("cafe")
 await tap(C+"menu")
 await frame()
 var blank=g.view*.72
 touch(4,blank,true)
 touch(4,blank,false)
 check(f.mode=="walk" and f.next_point==null and g.tap_id<0,"tap outside dismisses without walking")
 await quick("first_day")
 check(g.page=="screen/first_day","optional first-day plan")
 g.back()
 await check_hud("cafe")
 await quick("reset")
 check(is_equal_approx(f.stage.orbit,f.heading),"reset lens")
 f.jump(g,0)
 await tap(C+"cafe")
 check(g.room==0 and g.page=="site","single contextual cafe action")
 await tap("leave")
 await check_hud("cafe")
 await quick("settings")
 await frame()
 check(not g.hitboxes.any(func(b):return b[1]==C+"town"),"settings have no map exit")
 g.activate(C+"town")
 check(f.active and f.mode=="options","stale settings action ignored")
 await tap(C+"fps")
 await tap(C+"back")
 await check_hud("cafe")
 check(f.show_fps and f.fps_label()!="0 FPS","explicit FPS overlay")
 if visual:
  for i in 64:
   if f.fps>0:break
   await frame()
  check(f.fps>0,"FPS updates after sampling")
 await snap("solo_fps")
 await quick("settings")
 await tap(C+"fps")
 await tap(C+"back")
 check(not f.show_fps,"hide FPS again")

func walk():
 var stage=f.stage
 var rig=stage.family
 check(rig.family.size()==1 and rig.family[0].body.name=="alex","Alex only")
 check(stage.traffic.offset==Vector2.ZERO and is_equal_approx(stage.focus.x,f.point.x),"single walker camera and traffic")
 var walker=rig.crowd[0].body
 stage.set_companion(true)
 stage.update(0.,f.point,f.heading,false,true)
 check(rig.family.size()==2 and grip_gap()<.002,"internal companion restores hand contact")
 stage.set_companion(false)
 stage.update(0.,f.point,f.heading,false,true)
 check(rig.family.size()==1 and rig.crowd[0].body==walker,"companion change keeps pedestrians")
 var alex=rig.family[0]
 var hand=contact(alex,rig.R_ARM,rig.RIGHT_PALM)
 check(hand.x-f.point.x<.35,"idle right arm lowered")
 var peak=0.
 var start=f.point
 var initial_heading=f.heading
 g.held={"up":1,"q":1}
 for i in 21:
  g._process(.05)
  var local=alex.body.to_local(contact(alex,rig.R_ARM,rig.RIGHT_PALM))
  peak=maxf(peak,absf(local.z))
 g.held.clear()
 check(peak>.18 and f.point.distance_to(start)>1. and absf(angle_difference(initial_heading,f.heading))>.4,"right arm swings during turn")
 check(stage.traffic.offset==Vector2.ZERO and stage.cam.position.is_finite(),"turning footprint")
 await quick("eye")
 check(not alex.body.visible,"photo hides solo actor")
 g.back()
 check(alex.body.visible and rig.family.size()==1,"photo restores solo actor")
 for op in ["ruby","child","home","act:0","drop"]:g.activate(C+op)
 check(f.mode=="walk" and not is_instance_valid(f.home.stage),"stale family controls rejected")
 check(not f.home.Book.finish(g,0),"family reward cannot be claimed alone")

func english():
 for i in f.STOPS.size():
  f.jump(g,i)
  await quick("english")
  check(f.mode=="respond" and f.deck==f.SOLO_LESSONS[i][0] and f.deck!=15,"individual practice "+str(i))
  if i==0:await snap("solo_english")
  var key="%d-%d"%[f.deck,f.row]
  var right=f.choices.find(3)
  await tap(C+"answer:"+str((right+1)%3))
  check(key in g.s.bad and not key in g.s.book,"miss records correct deck")
  await tap(C+"answer:"+str(right))
  g.activate(C+"answer:"+str(right))
  check(f.mode=="done" and g.s.book.get(key)==1 and ("b:"+key) in Book.due(g.s),"one record and review")
  g.back()

func cross():
 await quick("settings")
 await tap(C+"level:"+("2" if visual else "0"))
 await tap(C+"stop:1")
 check(f.stage.family.family.size()==1,"quality rebuild remains solo")
 check(not "together" in f.town.crossing_line(g,false),"solo crossing speech")
 for side in [-1,1]:
  await check_hud("cross")
  await tap(C+"cross")
  var clear=true
  var crossed=false
  for i in 600:
   g._process(.05)
   if f.mode=="walk":break
   if f.mode!="cross":continue
   var traffic=f.stage.traffic
   if traffic.blocks(f.point) or traffic.junction.light()!=2 or f.point.y!=f.town.STRIPES:clear=false
   if not crossed and absf(f.point.x)<1.5:
    crossed=true
    if side<0:await snap("solo_cross")
  check(clear and crossed and f.mode=="walk" and f.point.x*side>6.5,"safe solo crossing "+str(side))

func residents():
 await quick("people")
 await tap(C+"visit:0")
 f.town.offers[0]=0
 await check_hud("meet:0")
 await tap(C+"meet:0")
 check(f.town.line.answer.contains("I'll hold") and not f.town.line.zh.to_lower().contains("you two"),"single speaker")
 await snap("solo_zoe")
 await tap(C+"pick:"+str(f.town.options.find(0)))
 var reply=f.town.line
 g.back()
 await quick("people")
 await tap(C+"recall:0")
 check(f.town.line==reply and f.town.review,"replay same solo dialogue")
 g.back()
 g.back()
 for i in Data.EVENTS.size():
  var line=Data.dialogue(i,false)
  check(Data.dialogue(i,true)==Data.EVENTS[i] and not line.zh.to_lower().contains("you two"),"original and solo wording "+line.id)
  check(Events.complete(g,i)==(i!=0),"only first completion "+line.id)
  var learned=Book.row(g.s,"coast-"+line.id)
  check(learned.size()>=2 and learned[0]==line.answer and learned[1]==line.meaning,"spoken and saved reply "+line.id)
 check(Events.count(g.s)==12,"all encounter IDs retained")

func lodging():
 var cash=g.s.cash
 await quick("lodging")
 await snap("solo_lodging")
 g.back()
 check(f.active and f.mode=="walk","cancel lodging")
 for dest in [1,3]:
  await quick("lodging")
  await tap(C+("apartment" if dest==1 else "inn"))
  check(f.active and f.guide.destination==dest,"lodging follows the coast")
  for i in 2400:
   if g.room>=0:break
   g._process(.05)
  check(not f.active and g.room==dest and g.page=="site" and g.kid==null,"walk to lodging "+str(dest))
  check(g.s.cash==cash and not g.sim.housed() and g.s.day==1,"arrival does not pay or sleep")
  g.activate("leave")
  check(f.active and g.page==f.PAGE and f.stage.district.entrance(f.point)==dest,"return to lodging door")
 g.back()
 check(f.active and f.mode=="menu" and root.disable_3d,"back opens time menu")
 g.back()
 g.activate(C+"town")
 check(f.active and f.mode=="walk","back resumes walking")
 var key=InputEventKey.new()
 key.keycode=KEY_ESCAPE
 key.pressed=true
 g._input(key)
 check(f.active and f.mode=="menu","Escape stays on coast")
 g._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
 check(f.active and f.mode=="walk","Android Back dismisses menu")
 var prior=g.s.home.duplicate()
 g.enter(14)
 g.activate("ride")
 g.activate("bus:10")
 check(f.active and f.primary(g)=="door:10" and g.room<0,"bus arrives on coast")
 check(g.s.cash==cash-3 and g.s.home==prior,"one fare and unchanged save coordinates")
 g.activate(C+"door:10")
 g.activate("leave")
 check(f.active and f.primary(g)=="door:10","exit at same bus stop")
 g.navigate(3)
 check(f.active and f.guide.enter_on_arrival,"auto-entry request")
 g.activate(C+"stop")
 g._process(.05)
 check(g.auto_id<0 and not f.guide.enter_on_arrival and g.room<0,"cancel pending visit")

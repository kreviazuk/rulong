extends "res://tools/visit_test.gd"

# -s tools/coast_dive_test.gd -- --smoke --coast [--visual] [--tablet]
const Book=preload("res://scripts/features/dive_book.gd")
const P="screen/pastimes/"
const C="screen/dive/"
var shots="res://output/dive/"
var c
var p
var f

func rendering(enabled):
 var stage=c.home.stage if c.mode=="home" else c.stage
 if not is_instance_valid(stage) or not is_instance_valid(stage.viewport):return false
 for view in [stage.viewport,stage.reflection]:
  if is_instance_valid(view) and view.render_target_update_mode!=(SubViewport.UPDATE_ALWAYS if enabled else SubViewport.UPDATE_DISABLED):return false
 return true

func controls():
 var screen=Rect2(Vector2.ZERO,g.view)
 var rects=[]
 for b in g.hitboxes:
  var box=b[0]
  if not check(screen.encloses(box) and box.size.x>=44 and box.size.y>=44,"touch target "+b[1]+" "+str(box)):return false
  for other in rects:
   if box.intersects(other[0]):return check(false,"overlap "+b[1]+" / "+other[1])
  rects.append(b)
 return check(rendering(g.page!=f.PAGE),"backdrop "+g.page+" "+f.mode)

func hit(id):
 for b in g.hitboxes:
  if b[1]==id:return b[0]
 return Rect2()

# Capture the scene before the tap. Let each new subviewport draw once
# before reading its texture. Fast-forward movement without forced draws.
func prepare(label=""):
 await frame()
 if visual and label!="":
  await frame()
  var image=root.get_texture().get_image()
  check(image!=null and image.save_png(shots+label+".png")==OK,"capture "+label)
 if g.page in [p.PAGE,f.PAGE]:return controls()
 return true

func press(id,label=""):
 if not await prepare(label):return false
 var center=hit(id).get_center()
 if not check(g.get_hit(center)==id,"reachable "+id):
  printerr("Available: ",g.hitboxes.map(func(b):return b[1]))
  return false
 touch_at(center,true)
 touch_at(center,false)
 return true

func taps(ids):
 for id in ids:
  if not await press(id):return false
 return true

func begin():
 launch()
 g.s.pace=false
 c=g.venues.coast
 p=g.venues.pastimes
 f=g.venues.dive
 await frame()

func restart():
 var shore=c.point
 var count=Book.count(g.s)
 # JSON restores nested integer counters and lengths as floats.
 var catch_data=JSON.parse_string(JSON.stringify(p.read(g.s)))
 if not check(g.sim.saved and g.sim.valid(g.s),"safe to reload"):return false
 f.release()
 f=null
 c=null
 p=null
 await unload()
 if visual:RenderingServer.force_draw(false)
 await begin()
 if not check(c.point.is_equal_approx(shore) and f.here(g),"restart beside the cove"):return false
 if not check(g.sim.source=="primary" and Book.count(g.s)==count,"restore photos"):return false
 return check(p.read(g.s)==catch_data,"restore catches")

func walk_to_beach():
 if not await taps([H+"menu",H+"daily","screen/daily/hobbies"]):return false
 if not await press(P+"dive","hub"):return false
 if not check(f.mode=="album" and f.zone==-1 and not f.here(g),"browse away from shore"):return false
 var old=g.s.duplicate(true)
 for op in ["look:0","snap","zone:2","chest","card:8","relic"]:g.activate(C+op)
 if not check(f.mode=="album" and old==g.s,"no remote shutter or missing photo"):return false
 if not await press("back") or not check(g.page==p.PAGE and p.mode=="hub" and rendering(true),"back to hobbies"):return false
 if not await press(P+"dive"):return false
 if not await press(C+"go"):return false
 if not check(g.page==c.PAGE and c.guide.destination==c.guide.BEACH and rendering(true),"guide to White Sand Beach"):return false
 var start=c.point
 for i in 3500:
  if c.guide.destination<0:break
  g._process(.065)
 for i in 12:g._process(.05)
 return check(c.point!=start and c.guide.destination<0 and p.location(g,"fish") and c.primary(g)=="pastime","walk to beach")

func beach(first):
 if first:
  if not await walk_to_beach():return false
 elif not check(c.mode=="walk" and c.primary(g)=="pastime" and c.guide.destination<0,"no repeat trip after restart"):return false
 await frame()
 if not check(g.hitboxes.size()==2,"one nearby action") or not await press(H+"pastime"):return false
 if not check(p.mode=="fish" and p.outside,"beach panel"):return false
 if first:
  if not await press(P+"cast","beach") or not await prepare():return false
  g.activate(P+"dive")
  if not check(p.fishing and g.page==p.PAGE and not hit(P+"dive").has_area(),"reel in before diving"):return false
  p.tick(g,p.bite-p.timer)
  if not await press(P+"pull") or not check(p.last==3 and p.read(g.s).landed==1,"caught a fish"):return false
 if not await press(P+"dive"):return false
 return check(f.mode=="swim" and f.zone==0 and f.target==(0 if first else 1) and not rendering(true),"start or resume at shore")

func swipe(start,move):
 touch_at(start,true)
 var drag=InputEventScreenDrag.new()
 drag.index=3
 drag.position=start+move
 drag.relative=move
 g._input(drag)
 touch_at(drag.position,false)

func switch_sites():
 if not await prepare("coral"):return false
 var old=g.s.duplicate(true)
 var sea=f.water.get_center()
 if not check(f.water.has_area() and g.get_hit(sea)=="","open water between creatures"):return false
 swipe(sea,Vector2(-90,109))
 if not check(f.zone==0 and f.selected<0,"diagonal stroke stays in place"):return false
 swipe(sea,Vector2(-105,-6))
 if not check(f.zone==1 and f.target==3 and g.tap_id<0,"swipe left in water"):return false
 if not await prepare("kelp"):return false
 var turtle=hit(C+"look:3").get_center()
 if not check(f.water.has_point(turtle),"swipe starts on turtle"):return false
 touch_at(turtle,true)
 var cancel=InputEventScreenTouch.new()
 cancel.index=3
 cancel.position=turtle
 cancel.canceled=true
 g._input(cancel)
 if not check(f.zone==1 and f.selected<0 and g.tap_id<0,"cancelled touch leaves animal alone"):return false
 swipe(turtle,Vector2(105,3))
 if not check(f.zone==0 and f.selected<0 and g.tap_id<0,"swiping right does not select an animal"):return false
 if not await taps([C+"zone:1",C+"zone:2"]):return false
 if not await press(C+"chest","wreck"):return false
 if not check(f.zone==2 and f.mode=="swim" and f.message!="" and g.s==old,"locked chest"):return false
 if not await press(C+"zone:0"):return false
 for op in ["zone:3","look:6","look:99","chest","snap","next"]:g.activate(C+op)
 return check(f.zone==0 and f.target==0 and f.selected==-1 and g.s==old,"no cross-zone shortcuts")

func focus_camera():
 var old=g.s.duplicate(true)
 if not await taps([C+"translate",C+"listen",C+"look:1"]):return false
 if not check(f.translated and f.listen_line(g)==Book.ROWS[0].slice(2,4),"bilingual clue"):return false
 g.activate(C+"snap")
 if not check(f.mode=="swim" and f.selected==1 and g.s==old,"wrong subject costs nothing"):return false
 if not await press(C+"look:0"):return false
 if not await prepare("focus"):return false
 g.s.time=1435.
 if not await prepare() or not check(not hit(C+"snap").has_area(),"no shutter at midnight"):return false
 g.activate(C+"snap")
 if not check(f.mode=="swim" and f.message!="" and g.s.time==1435 and Book.count(g.s)==0,"reject photo crossing midnight"):return false
 g.s.time=old.time
 return true

func shoot(id):
 if not check(f.mode=="swim" and f.target==id and f.zone==id/3,"ready for "+str(id)):return false
 if id!=0 and not await press(C+"look:"+str(id)):return false
 var old=g.s.duplicate(true)
 if not await press(C+"snap"):return false
 if not check(f.mode=="photo" and f.stage.portrait==id and Book.count(g.s)==id+1 and Book.found(g.s,id),"portrait "+str(id)):return false
 if not check(g.s.time==old.time+5 and g.s.cash==old.cash and g.s.meals==old.meals and p.read(g.s)==p.read(old),"only photo time spent"):return false
 var paid=g.s.duplicate(true)
 g.activate(C+"snap")
 if not check(g.s==paid and f.listen_line(g)==Book.ROWS[id].slice(4),"caption and double tap"):return false
 if id==0:
  for i in 6:g._process(.05)
  if not await press(C+"listen","photo"):return false
 if not await press(C+"next"):return false
 return check(f.mode=="swim" and f.target==(id+1 if id<8 else -1) and f.selected==-1,"continue after photo "+str(id))

func surface():
 if not await press("back"):return false
 if not check(g.page==p.PAGE and p.mode=="fish" and f.stage.viewport==null and rendering(true),"return to fish and restore rendering"):return false
 if not check(p.read(g.s).landed==1 and (Book.count(g.s)!=1 or p.last==3),"catch survives diving"):return false
 if not await press("back"):return false
 await frame()
 return check(g.page==c.PAGE and c.mode=="walk" and c.primary(g)=="pastime","return to same spot")

func treasure():
 if not check(f.zone==2 and f.target<0 and not Book.claimed(g.s),"shipwreck after nine photos"):return false
 var old=g.s.duplicate(true)
 if not await press(C+"chest"):return false
 for i in 24:g._process(.05)
 if not check(f.mode=="treasure" and Book.claimed(g.s) and f.stage.reef._compass.visible,"open chest and raise brass compass"):return false
 if not check(g.s.cash==old.cash and g.s.time==old.time,"free keepsake"):return false
 var paid=g.s.duplicate(true)
 if not await press(C+"album","chest"):return false
 if not check(f.mode=="album" and f.stage.actors.size()==9,"all thumbnails"):return false
 if not await press(C+"card:4","album"):return false
 if not check(f.mode=="memory" and f.stage.portrait==4 and f.listen_line(g)==Book.ROWS[4].slice(4),"review octopus"):return false
 if not await taps([C+"translate",C+"listen"]):return false
 if not await press("back","memory") or not await press(C+"relic"):return false
 if not check(f.mode=="relic" and f.listen_line(g)==f.NOTE,"read compass note"):return false
 if not await press("back","relic") or not await press("back"):return false
 if not check(f.mode=="swim" and f.zone==2,"return to shipwreck"):return false
 if not await taps([C+"chest","back",C+"look:8","back"]):return false
 if not await press(C+"quiz"):return false
 var id=f.target
 if not check(f.practice and id in [6,7,8] and not f.translated,"listen before seeing clue"):return false
 if not await press(C+"listen","practice") or not await taps([C+"look:"+str(6+(id-5)%3),C+"translate"]):return false
 if not check(f.mode=="swim" and f.selected!=id and f.translated,"retry a missed sound clue"):return false
 if not await press(C+"look:"+str(id)) or not check(f.mode=="photo" and f.practice,"identify from sound"):return false
 if not await press(C+"quiz") or not check(f.target!=id and not f.translated,"new clue each time"):return false
 if not await press(C+"zone:2") or not check(not f.practice and f.target<0,"resume free exploration"):return false
 var restored=Life.new(true,slot,true)
 return check(f.mode=="swim" and g.s==paid and restored.source=="primary" and Book.claimed(restored.s) and Book.count(restored.s)==9,"review without duplicate rewards")

func home_album():
 g.sign_lease()
 c.at_door(1)
 c.enter_home(g)
 if not await taps([H+"daily","screen/daily/hobbies",P+"dive"]):return false
 if not check(c.mode=="home" and f.mode=="album" and not f.here(g),"open album from home"):return false
 var before=g.s.duplicate(true)
 if not await taps([C+"card:6",C+"listen","back",C+"relic","back","back"]):return false
 if not check(g.page==p.PAGE and rendering(true) and g.s==before,"restore apartment after review"):return false
 if not await taps([P+"dive",C+"go"]):return false
 if not check(g.page==c.PAGE and c.mode=="walk" and rendering(true) and c.guide.destination==c.guide.BEACH,"leave apartment for beach"):return false
 # With manual rendering, present the new outdoor cameras before teardown.
 await frame()
 for i in 3500:
  if c.guide.destination<0:break
  g._process(.065)
 for i in 12:g._process(.05)
 await frame()
 if not check(f.here(g) and c.primary(g)=="pastime","walk from apartment to beach"):return false
 if not await taps([H+"menu",H+"daily","screen/daily/hobbies",P+"dive",C+"go"]):return false
 if not check(f.mode=="swim" and f.zone==2 and f.target<0,"return to completed cove from hobbies"):return false
 if not await taps(["back","back","back"]):return false
 await frame()
 return check(g.page==c.PAGE and c.mode=="walk" and rendering(true),"return to street through hobbies")

func explore():
 if not await beach(true) or not await switch_sites() or not await focus_camera():return false
 if not await shoot(0) or not await surface() or not await restart():return false
 if not await beach(false):return false
 for id in range(1,9):
  if not await shoot(id):return false
 if not await treasure() or not await surface():return false
 return await home_album()

func run():
 var flags=OS.get_cmdline_user_args()
 if "--smoke" not in flags or "--coast" not in flags:
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 visual="--visual" in flags
 if "--tablet" in flags:shots="res://output/dive_tablet/"
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots))
 await begin()
 check(await explore(),"snorkeling and family album")
 f.release()
 f=null
 p=null
 c=null
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast dive: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

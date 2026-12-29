extends "res://tools/visit_test.gd"

# -s tools/coast_dawn_test.gd -- --smoke --coast [--visual]
const Book=preload("res://scripts/features/dawn_book.gd")
const DAWN="screen/dawn/"
const SHOTS="res://output/dawn/"
var f
var c

func photo(label):
 if not visual:return
 for i in 2:await frame()
 var im=root.get_texture().get_image()
 check(im!=null and im.save_png(SHOTS+label+".png")==OK,"photo "+label)

func actions(ids):
 for id in ids:
  if not await tap(DAWN+id):return false
 return true

func saved(step):
 var disk=Life.new(true,slot,true)
 var progress=Book.read(g.s)
 return check(progress.stage==step and disk.source=="primary" and disk.valid(disk.s) and Book.read(disk.s)==progress,"saved stage "+str(step))

func start_walk():
 launch()
 g.s.pace=false
 c=g.venues.coast
 f=g.venues.dawn
 await frame()

func travel(id,by_map):
 var start=c.point
 if by_map:
  if not await tap(H+"menu") or not await tap(H+"guide"):return false
  if id==16:
   await frame()
   if not check(f.destination(g)==id and g.hitboxes.filter(func(b):return b[1]==H+"route:16").size()>=2,"gold shortcut and normal map destination"):return false
   await photo("trail")
   if not await tap(H+"route:"+str(id)):return false
  elif not await Atlas.choose(self,id):return false
 elif not await tap(DAWN+"go"):return false
 if not check(g.page==c.PAGE and c.guide.destination==id and start==c.point,"route without teleport "+str(id)):return false
 for i in 3500:
  if c.guide.destination<0:break
  g._process(.065)
 for i in 20:g._process(.05)
 var goal=c.guide.goal(c.stage.district,id)
 if not check(c.guide.destination<0 and c.point.distance_to(goal)<.28 and c.mode=="walk","reached "+str(id)+" at "+str(c.point)):return false
 await frame()
 if id==1:return check(c.primary(g)=="door:1","apartment entrance remains available")
 if id==16:return check(c.primary(g)=="pastime","beach fishing remains available")
 return true

func talk(expected):
 if not check(is_instance_valid(f.actor) and f.actor.visible and f.actor.get_parent()==c.stage,"active witness "+expected):return false
 var pixel=c.stage.cam.unproject_position(f.actor.global_position+Vector3.UP*1.06)*g.view/Vector2(c.stage.viewport.size)
 if not check(Rect2(Vector2.ZERO,g.view).has_point(pixel),"witness visible "+expected+" at "+str(pixel)):return false
 var from=c.point
 touch_at(pixel,true)
 touch_at(pixel,false)
 for i in 55:
  g._process(.05)
  if c.next_point==null:break
 if not check(c.point!=from and c.primary(g)=="dawn" and not c.stage._blocked(c.point),"walked up to "+expected+" at "+str(c.point)):return false
 if not await tap(H+"dawn"):return false
 return check(g.page=="screen/dawn" and f.mode==expected,"conversation "+expected)

func apartment():
 await start_walk()
 var family=Life.new(false)
 family.choose_start("family")
 var old=family.s.duplicate(true)
 check(not Book.start(family) and family.s==old,"old household never starts the investigation")
 g.activate(H+"dawn")
 g.activate(DAWN+"take")
 if not check(g.page==c.PAGE and not g.s.extensions.has(Book.KEY),"no clue from the cafe"):return false
 if not await travel(1,true):return false
 if not check(f.bubble_box(g,c).has_area(),"visible pin prompt at apartment"):return false
 await photo("entry")
 if not await talk("nell"):return false
 await photo("nell")
 if not await actions(["listen","cn","ask"]):return false
 if not check(f.mode=="pin" and not g.s.extensions.has(Book.KEY),"pin offered but not taken"):return false
 await photo("pin")
 if not await tap("back"):return false
 if not check(g.page==c.PAGE and c.primary(g)=="dawn" and not g.s.extensions.has(Book.KEY),"can decline and ask later"):return false
 if not await tap(H+"dawn") or not await actions(["ask","take"]):return false
 g.activate(DAWN+"take")
 return check(f.mode=="beach_route","pin accepted once") and saved(1)

func beach():
 if not await travel(16,false):return false
 await photo("beach")
 if not await talk("gus"):return false
 if not await actions(["listen","cn"]):return false
 await photo("gus")
 if not await tap(DAWN+"sketch"):return false
 if not check(f.mode=="puzzle","found the sketch") or not saved(2):return false
 var found=Book.read(g.s)
 if not await tap("back"):return false
 f=null
 c=null
 await unload()
 if visual:RenderingServer.force_draw(false)
 await start_walk()
 if not check(g.sim.source=="primary" and Book.read(g.s)==found,"restart with pin, sketch and original flock"):return false
 if not await travel(16,true) or not await talk("puzzle"):return false
 if not await tap(DAWN+"guess:18") or not check(f.mode=="puzzle" and not f.error.is_empty() and Book.read(g.s)==found,"must read the sketch upright"):return false
 if not await actions(["turn","turn","cn"]):return false
 await photo("sketch")
 var before=g.s.duplicate(true)
 if not await tap(DAWN+"guess:19"):return false
 if not check(f.mode=="puzzle" and g.s==before,"wrong island is free"):return false
 if not await tap(DAWN+"guess:18"):return false
 return check(f.mode=="island_route","identified the tower") and saved(3)

func island():
 if not await travel(18,false):return false
 await photo("island")
 if not await talk("rowan"):return false
 await photo("rowan")
 var bag=f.actor.mesh
 if not await tap(DAWN+"return_pin"):return false
 if not check(f.mode=="dawn","returned pin") or not saved(4):return false
 if not await actions(["listen","cn"]):return false
 if not check(f.actor.mesh!=bag,"badge pinned back onto his bag"):return false
 await photo("dawn")
 if not await tap(DAWN+"watch") or not check(f.mode=="count","watch the gulls"):return false
 await photo("flock")
 var n=Book.read(g.s).birds
 var before=g.s.duplicate(true)
 if not await tap(DAWN+"count:"+str(4 if n==3 else 3)):return false
 if not check(f.mode=="count" and g.s==before,"wrong count is free"):return false
 if not await actions(["hint","count:"+str(n)]):return false
 if not check(f.mode=="choice" and Book.read(g.s).stage==4,"choose how to help"):return false
 await photo("choice")
 # The tablet route checks the alternate answer on the same controls.
 var ending=1 if g.view.aspect()<1.65 else 0
 if not await tap(DAWN+"choice:"+str(ending)):return false
 if not check(f.mode=="card" and Book.read(g.s).choice==ending,"keep the field card") or not saved(5):return false
 await photo("card")
 var complete=g.s.duplicate(true)
 g.activate(DAWN+"choice:"+str(1-ending))
 if not await actions(["watch","count:"+str(n)]):return false
 if not check(f.mode=="card" and g.s==complete,"replay keeps the same card and diary"):return false
 var pos=c.point
 if not await tap("back"):return false
 return check(g.page==c.PAGE and c.point==pos and g.s.day==1 and g.s.cash==500 and g.s.shift==0 and g.sim.valid(g.s),"back to the island without charges")

func successor():
 var before=Book.read(g.s)
 var tower=f.point
 if not check(not is_instance_valid(f.flock.viewport) and c.stage._blocked(tower),"review released, witness still present"):return false
 g.Life.Daily.state(g.sim)
 g.s.day=100
 for action in [H+"menu",H+"daily","screen/daily/legacy","screen/daily/pass","screen/daily/inherit"]:
  if not await tap(action):return false
 var history=g.Life.Daily.read(g.s).archive
 return check(history.size()==1 and history[0].memories.dawn==before and not g.s.extensions.has("dawn") and f.person==0 and not c.stage._blocked(tower) and c.stage._blocked(f.point),"live handover removes old actor and restores Nell")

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
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
 if check(await apartment(),"apartment trail") and check(await beach(),"beach trail"):
  if check(await island(),"island and replay"):check(await successor(),"new generation")
 f=null
 c=null
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast dawn: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

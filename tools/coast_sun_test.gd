extends "res://tools/visit_test.gd"

# -s tools/coast_sun_test.gd -- --smoke --coast [--visual]
const Book=preload("res://scripts/features/sun_book.gd")
const SUN="screen/sun/"
const SHOTS="res://output/sun/"
var f
var c

func photo(label):
 if not visual:return
 for i in 2:await frame()
 var im=root.get_texture().get_image()
 check(im!=null and im.save_png(SHOTS+label+".png")==OK,"photo "+label)

func actions(ids):
 for id in ids:
  if not await tap(SUN+id):return false
 return true

func saved(step):
 var disk=Life.new(true,slot,true)
 var p=Book.read(g.s)
 return check(p.stage==step and disk.source=="primary" and disk.valid(disk.s) and Book.read(disk.s)==p,"saved stage "+str(step))

func start_walk():
 launch()
 g.s.pace=false
 c=g.venues.coast
 f=g.venues.sun
 await frame()

func travel(id,by_map,label=""):
 var start=c.point
 if by_map:
  if not await tap(H+"menu") or not await tap(H+"guide"):return false
  if label!="":
   if not check(f.destination(g)==id,"postcard destination "+str(id)):return false
   await photo(label)
   if not await tap(H+"route:"+str(id)):return false
  elif not await Atlas.choose(self,id):return false
 elif c.guide.destination<0 and not await tap(SUN+"go"):return false
 if not check(g.page==c.PAGE and c.guide.destination==id and c.point==start,"route without teleport "+str(id)):return false
 for i in 5000:
  if c.guide.destination<0:break
  g._process(.065)
 for i in 20:g._process(.05)
 var goal=c.guide.goal(c.stage.district,id)
 if not check(c.guide.destination<0 and c.point.distance_to(goal)<.28 and c.mode=="walk","reached "+str(id)+" at "+str(c.point)):return false
 await frame()
 return check(c.primary(g)==("cafe" if id==0 else "sun"),"contextual action "+str(id))

func cafe_note(key):
 if not await tap("cafe_more"):return false
 var cmd="ext/cafe/"+key
 var entries=g.choices_for(0)
 var index=entries.find_custom(func(item):return item[1]==cmd)
 if not check(index>=0,"available "+key):return false
 if g.site_pages(entries)>1:
  for i in int(index/4):
   if not await tap("page_site:1"):return false
 return await tap(cmd)

func open_postcard():
 if not await tap(H+"sun"):return false
 if c.mode=="summit35":return await tap(H+"climb:postcard")
 return true

func gate_first():
 if not await tap("back") or not await tap("leave"):return false
 if not check(g.page==c.PAGE and not g.s.extensions.has(Book.KEY),"can decline at cafe"):return false
 if not await travel(21,true):return false
 await photo("court")
 if not await open_postcard():return false
 g.activate(SUN+"open")
 if not check(f.mode=="gate" and not g.s.extensions.has(Book.KEY),"door before picture"):return false
 await photo("gate")
 if not await travel(20,false):return false
 await photo("summit")
 if not await open_postcard() or not await actions(["listen","cn"]):return false
 if not check(f.mode=="clue" and f.cn and f.place==20,"bilingual flag clue"):return false
 await photo("clue")
 return await tap(SUN+"take")

func summit():
 await start_walk()
 g.activate(H+"sun")
 g.activate(SUN+"take")
 if not check(g.page==c.PAGE and not g.s.extensions.has(Book.KEY),"no remote clue"):return false
 if not await tap(H+"cafe") or not await cafe_note("tin"):return false
 if not check(f.mode=="clue" and f.place==0,"Mia's tin"):return false
 if not await actions(["listen","cn"]):return false
 await photo("tin")
 if g.view.aspect()<1.65:
  if not await tap(SUN+"take"):return false
  if not check(c.guide.destination==20 and g.room<0 and c.at_cafe(),"start at Mia's counter and walk from the cafe"):return false
  if not await travel(20,false) or not await open_postcard() or not await tap(SUN+"cn"):return false
 elif not await gate_first():return false
 var point=c.point
 if not saved(1):return false
 if not check(f.mode=="aim" and not f.aligned(g),"off-centre viewfinder"):return false
 await photo("aim")
 var before=g.s.duplicate(true)
 if not await tap(SUN+"snap"):return false
 if not check(f.mode=="aim" and f.message!="" and g.s==before,"misaligned picture can be retried"):return false
 var start=g.view*.5
 touch_at(start,true)
 var drag=InputEventScreenDrag.new()
 drag.index=3
 drag.position=start-Vector2(g.view.y*.344,0)
 g._input(drag)
 touch_at(drag.position,false)
 if not check(f.aligned(g) and f.drag_id<0 and c.point==point,"drag over the landscape without walking"):return false
 if not await tap("back") or not await open_postcard():return false
 if not check(f.mode=="aim" and not f.aligned(g) and saved(1),"retake the unfinished photograph"):return false
 if not await tap(SUN+"cn"):return false
 if not await actions(["right","right","right"]):return false
 if not check(f.aligned(g) and c.point==point,"golden tip projected into finder"):return false
 await photo("aligned")
 if not await tap(SUN+"snap") or not saved(2):return false
 if not check(f.mode=="photo" and f.progress.left==1 and f.progress.right==3,"restored photo"):return false
 for i in 10:g._process(.05)
 await photo("photo")
 return true

func dials():
 if not await travel(21,false) or not await open_postcard():return false
 if not await actions(["listen","cn"]):return false
 if not check(f.mode=="dial" and f.cn,"courtyard puzzle"):return false
 await photo("dial")
 var before=g.s.duplicate(true)
 g.activate(SUN+"open")
 if not check(f.mode=="dial" and g.s==before,"misaligned stones stay locked"):return false
 if not await tap(SUN+"turn:0") or not saved(2):return false
 var first=Book.read(g.s)
 if not check(first.left==2 and first.right==3,"one quarter-turn"):return false
 if not await tap("back"):return false
 await frame()
 f=null
 c=null
 await unload()
 if visual:RenderingServer.force_draw(false)
 await start_walk()
 if not check(g.sim.source=="primary" and Book.read(g.s)==first,"resume after one turn"):return false
 if not await travel(21,true,"route") or not await open_postcard():return false
 if not check(f.mode=="dial" and f.progress==first,"same stones on return"):return false
 if not await actions(["cn","turn:0","turn:0","turn:1"]):return false
 for i in 10:g._process(.05)
 if not check(f.progress.left==0 and f.progress.right==0,"whole sun") or not saved(2):return false
 await photo("solved")
 if not await tap(SUN+"open") or not saved(3):return false
 g.activate(SUN+"desk")
 if not check(f.mode=="room" and not f.room.opened(),"desk inaccessible while opening"):return false
 for i in 9:g._process(.05)
 await photo("opening")
 for i in 18:g._process(.05)
 if not check(f.room.opened(),"doors open"):return false
 await photo("room")
 return true

func post(choice):
 if not await tap(SUN+"desk") or not check(f.mode=="address","choose destination"):return false
 await photo("address")
 var before=g.s.duplicate(true)
 if not await tap(SUN+"choose:"+str(1-choice)):return false
 if not check(f.mode=="confirm" and f.pending==1-choice,"first choice"):return false
 if not await tap("back"):return false
 if not check(f.mode=="address" and f.pending==-1 and g.s==before,"change recipient before sending"):return false
 if not await tap(SUN+"choose:"+str(choice)):return false
 if not check(f.mode=="confirm" and f.pending==choice,"second choice"):return false
 await photo("confirm")
 if not await tap(SUN+"send") or not saved(4):return false
 var sent=Book.read(g.s)
 if not check(f.mode=="sent" and sent.choice==choice and sent.day==g.s.day,"postcard sent"):return false
 await photo("sent")
 var pos=c.point
 if not await tap("back"):return false
 if not check(c.point==pos and g.page==c.PAGE and not is_instance_valid(f.room.viewport),"release post office"):return false
 if not await open_postcard() or not await tap(SUN+"desk"):return false
 g.activate(SUN+"send")
 g.activate(SUN+"read")
 if not check(f.mode=="sent" and Book.read(g.s)==sent and not Book.ready(g.s) and not f.wall(g) and f.destination(g)<0,"no same-day reply or duplicate mail"):return false
 if not await tap("back"):return false
 return check(g.sim.sleep_at(3) and Book.ready(g.s) and g.s.day==sent.day+1,"reply next morning")

func collect(choice):
 var place=[0,20][choice]
 if not await travel(place,true,"return_route"):return false
 if choice==0:
  if not await tap(H+"cafe") or not await cafe_note("wall"):return false
 elif not await open_postcard():return false
 if not check(f.mode=="reply" and f.place==place and f.progress.choice==choice,"reply at chosen place") or not saved(5):return false
 if not await actions(["listen","cn"]):return false
 if not check(f.cn and f.line()[0].begins_with(Book.LINES[5+choice][0]),"bilingual reply"):return false
 await photo("reply")
 var complete=g.s.duplicate(true)
 if not await tap(SUN+"done"):return false
 if choice==0:
  if not await cafe_note("wall"):return false
 elif not await open_postcard():return false
 if not check(f.mode=="reply" and g.s==complete and not Book.ready(g.s) and f.destination(g)<0,"reread without another postmark"):return false
 if not await tap(SUN+"done"):return false
 # Render the new outdoor view before retiring its main and mirror cameras.
 if choice==0 and not await leave_store(0):return false
 return check(g.page==c.PAGE and g.s.cash==500 and g.s.shift==0 and g.sim.valid(g.s),"back outside without charges")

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
 if check(await summit(),"summit and photo") and check(await dials(),"dials and room"):
  var choice=1 if g.view.aspect()<1.65 else 0
  if check(await post(choice),"send and sleep"):check(await collect(choice),"reply and postmark")
 if is_instance_valid(f.room.viewport):f.room.release()
 f=null
 c=null
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast sun: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

extends "res://tools/visit_test.gd"

const Places=preload("res://scripts/features/world_places.gd")
const Book=preload("res://scripts/features/legend_book.gd")
const Matches=preload("res://scripts/features/pool_book.gd")
const LGT="screen/legend/"
const P="screen/pool/"
const A="screen/arcade/"
const SHOTS="res://output/legend/"
var f
var c
var pool
var hall
var door

func photo(label):
 if not visual:return
 await frame()
 var im=root.get_texture().get_image()
 check(im!=null and im.save_png(SHOTS+label+".png")==OK,"photo "+label)

func sequence(ids):
 for id in ids:
  if not await tap(id):return false
 return true

func walk(id):
 for i in 2200:
  if c.guide.destination<0:break
  g._process(.065)
 for i in 16:g._process(.05)
 var goal=c.guide.goal(c.stage.district,id)
 return check(c.guide.destination<0 and c.point.distance_to(goal)<.28 and c.mode=="walk","reached "+str(id))

func meet():
 f=g.venues.legend
 c=g.venues.coast
 pool=g.venues.pool
 hall=g.venues.arcade
 g.activate(H+"walter")
 g.activate(LGT+"invite")
 check(g.page==c.PAGE and not Book.stage(g.s),"cannot meet from the cafe")
 if not await sequence([H+"menu",H+"guide"]) or not await Atlas.choose(self,15):return false
 if not walk(15):return false
 await photo("park")
 await frame()
 if not check(c.primary(g)=="pastime" and g.hitboxes.size()==2,"garden at park arrival"):return false
 if not await tap(H+"pastime"):return false
 check(g.venues.pastimes.mode=="garden","garden can still open")
 g.back()
 await frame()
 var pixel=c.stage.cam.unproject_position(f.actor.global_position+Vector3.UP*1.35)*g.view/Vector2(c.stage.viewport.size)
 check(Rect2(Vector2.ZERO,g.view).has_point(pixel),"Walter in view")
 touch_at(pixel,true)
 touch_at(pixel,false)
 for i in 19:g._process(.05)
 await photo("near")
 if not check(c.primary(g)=="walter" and not c.stage._blocked(c.point),"walk over to Walter"):return false
 var pos=c.point
 if not await tap(H+"walter"):return false
 if not check(g.page==f.PAGE and f.mode=="watch","noticed replay"):return false
 check(Places.locate(g).here==15 and not Places.locate(g).inside,"outdoor conversation")
 await photo("watch")
 g.activate(LGT+"invite")
 if not await sequence([LGT+"ask","back"]):return false
 check(g.page==c.PAGE and c.point==pos and Book.stage(g.s)==0 and c.stage.family.show_pair,"no obligation")
 if not await sequence([H+"walter",LGT+"ask",LGT+"translate",LGT+"listen"]):return false
 await photo("invite")
 if not await tap(LGT+"invite"):return false
 g.activate(LGT+"invite")
 check(Book.stage(g.s)==1 and Book.Learning.has(g.s,"legend-invite"),"invite in English")
 var saved=Life.new(true,slot,true)
 check(Book.stage(saved.s)==1 and saved.source=="primary","invitation persists")
 if not await tap(LGT+"go"):return false
 if not check(c.guide.destination==24 and pos==c.point and not f.actor.visible,"walk instead of teleport"):return false
 if not walk(24):return false
 door=c.point
 return await tap(H+"door:24")

func enter_table():
 if not check(g.arcade_free() and is_instance_valid(f.actor) and f.actor.get_parent()==hall.hall,"Walter is at the arcade"):return false
 await frame()
 await photo("hall")
 var edge=hall.slide(Vector2(1.59,1.92),Vector2(.24,0))
 check(edge.x<hall.POOL_BOX.position.x,"no squeezing past Walter")
 g.activate(LGT+"play")
 g.activate(P+"walter")
 check(g.arcade_free(),"must walk to the table")
 var p=g.cam.unproject_position(hall.POOL_CENTER)
 touch_at(p,true)
 touch_at(p,false)
 for i in 40:g._process(.05)
 if not check(hall.at_pool(g),"at pool table"):return false
 if not await tap(A+"pool"):return false
 await photo("lobby")
 if not await sequence([P+"pick2","back",P+"walter"]):return false
 check(Places.locate(g).here==24 and Places.locate(g).inside,"arcade conversation")
 await photo("walter")
 return check(f.mode=="intro","invited opponent and original rivals")

func end_shot():
 for i in 132:
  if g.page==f.PAGE:break
  g._process(.055)
 return check(g.page==f.PAGE and pool.game==null,"shot finished and rack released")

func solve(index):
 if not await tap(LGT+"play"):return false
 if not check(pool.ready() and pool.game.level==index and pool.game.target==[1,3,8][index],"new layout "+str(index)):return false
 var shot=pool.game
 var box=pool.UI.cloth(g)
 if index==0:
  var p=box.position+shot.table.pos[1]*box.size/shot.table.SIZE
  touch_at(p,true)
  touch_at(p,false)
  var bar=pool.UI.gauge(g)
  p=bar.position+bar.size*Vector2(.45,.5)
  touch_at(p,true)
  touch_at(p,false)
  check(is_equal_approx(pool.power,.45),"manual power")
 else:
  var before=pool.aim
  if not await tap(P+"hint"):return false
  check(f.help==1 and pool.aim==before,"first tip does not aim")
  if not await tap(P+"hint"):return false
  check(f.help==2 and pool.aim!=before and not shot.table.moving,"second tip lines up but waits")
 await photo(["straight","cut","bank"][index])
 if not await tap(P+"shoot"):return false
 g.activate(P+"shoot")
 if not end_shot():return false
 if not check(f.mode=="won" and Book.stage(g.s)==index+2 and shot.winner==0,"clear shot "+str(index)):return false
 var record=Book.read(g.s).cleared[index]
 check(record.assisted==(index!=0) and record.shots==1,"one record per shot")
 check(Book.Learning.has(g.s,"legend-shot-"+str(index)),"phrase "+str(index))
 check(Book.stage(Life.new(true,slot,true).s)==index+2,"saved checkpoint")
 return true

func challenges():
 var start=g.s.time
 if not await sequence([LGT+"begin",LGT+"play",P+"shoot",P+"rules"]):return false
 var pos=pool.game.table.pos.duplicate()
 for i in 20:g._process(.06)
 check(pool.game.table.pos==pos,"pause pending shot")
 if not await tap(P+"leave"):return false
 check(hall.at_pool(g) and g.hero.node.visible and Book.stage(g.s)==1,"leave without credit")
 if not await sequence([A+"pool",P+"walter",LGT+"begin"]):return false
 if not await solve(0):return false
 if not await sequence(["back","back",A+"exit"]):return false
 await frame()
 if not check(c.active and c.point==door and not is_instance_valid(f.actor),"release closeup and return to street"):return false
 await unload()
 if visual:RenderingServer.force_draw(false)
 launch()
 await frame()
 f=g.venues.legend
 c=g.venues.coast
 pool=g.venues.pool
 hall=g.venues.arcade
 if not check(Book.stage(g.s)==2 and not is_instance_valid(f.actor),"restart after first shot, no second Walter in the park"):return false
 if not await walk_to_door(24,"door:24"):return false
 var p=g.cam.unproject_position(hall.POOL_CENTER)
 touch_at(p,true)
 touch_at(p,false)
 for i in 40:g._process(.05)
 if not await sequence([A+"pool",P+"walter"]):return false
 check(f.mode=="brief" and f.level==1,"resume shot two")
 if not await sequence([LGT+"play",P+"shoot"]) or not end_shot():return false
 await photo("miss")
 if not check(f.mode=="miss" and Book.stage(g.s)==2,"cannot advance on a miss"):return false
 g.activate(LGT+"next")
 if not await sequence([LGT+"retry",P+"hint",P+"hint"]):return false
 await photo("cut")
 if not await tap(P+"shoot") or not end_shot():return false
 if not check(f.mode=="won" and Book.stage(g.s)==3 and Book.read(g.s).cleared[1].shots==2 and Book.read(g.s).cleared[1].assisted,"retry counted"):return false
 if not await tap(LGT+"next") or not await solve(2):return false
 check(g.s.time==start and not g.s.extensions.has(Matches.KEY) and g.sim.valid(g.s),"no normal records or time charged")
 if not await tap(LGT+"next"):return false
 if not check(f.mode=="story" and Book.chalk(g.s) and g.s.today.has(Book.CHALK),"final and keepsake unlocked"):return false
 if not await tap(LGT+"translate"):return false
 await photo("story")
 for i in f.STORY.size():
  if not await tap(LGT+"reply"+str(i)):return false
  g.activate(LGT+"reply"+str(i))
  check(f.page==i+1,"ignore repeated replies")
 await photo("chalk")
 if not check(f.mode=="chalk","view results"):return false
 var old=g.s.duplicate(true)
 if not await sequence([LGT+"try2",LGT+"play",P+"hint",P+"hint",P+"shoot"]) or not end_shot():return false
 if not check(f.mode=="practice" and g.s==old,"free practice without duplicate rewards"):return false
 if not await sequence([LGT+"keepsake",LGT+"remember","back","back",A+"exit"]):return false
 await frame()
 var disk=Life.new(true,slot,true)
 return check(disk.source=="primary" and Book.chalk(disk.s) and disk.s.today.count(Book.CHALK)==1,"permanent memento")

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
 launch()
 g.s.pace=false
 await frame()
 if check(await meet(),"park") and check(await enter_table(),"arcade"):
  check(await challenges(),"lessons and story")
 await unload()
 f=null
 c=null
 pool=null
 hall=null
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast pool legend: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

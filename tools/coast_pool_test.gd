extends "res://tools/visit_test.gd"

const Book=preload("res://scripts/features/pool_book.gd")
const Places=preload("res://scripts/features/world_places.gd")
const C="screen/pool/"
const A="screen/arcade/"
const SHOTS="res://output/pool/"
var f
var arcade
var street

func photo(label):
 if not visual:return
 await frame()
 var img=root.get_texture().get_image()
 check(img!=null and img.save_png(SHOTS+label+".png")==OK,"capture "+label)

func sequence(ops):
 for op in ops:
  if not await tap(C+op):return false
 return true

func enter():
 f=g.venues.pool
 arcade=g.venues.arcade
 var coast=g.venues.coast
 var id=coast.guide.ARCADE
 var reply=Places.answer(g,"Where can I play pool?",Places.locate(g),0)
 check(reply.get("target",-1)==id,"pool directions")
 f.open(g)
 if not check(coast.active and f.mode=="","no shortcut"):return false
 if not await walk_to_door(id,"door:"+str(id)):return false
 street=coast.point
 await frame()
 await photo("hall")
 for corner in [arcade.Stage.Pool.FOOTPRINT.position,arcade.Stage.Pool.FOOTPRINT.end]:
  check(g.cam.is_position_in_frustum(g.at(corner,1.15)),"full table at entrance")
 g.activate(A+"pool")
 check(g.arcade_free() and not arcade.at_pool(g),"must approach table first")
 var pixel=g.cam.unproject_position(arcade.POOL_CENTER)
 check(Rect2(Vector2.ZERO,g.view).has_point(pixel) and g.get_hit(pixel)=="","table visible")
 touch_at(pixel,true)
 touch_at(pixel,false)
 if not check(not g.path.is_empty(),"walk to table"):return false
 for i in 42:
  g._process(.05)
  check(not arcade.POOL_BOX.has_point(g.pos),"no walking through the table")
 await frame()
 await photo("near")
 if not check(arcade.at_pool(g) and g.pos==arcade.POOL_SEAT and g.get_hit(g.hitboxes.back()[0].get_center())==A+"pool","one table action"):return false
 if not await tap(A+"pool"):return false
 if not check(f.mode=="lobby" and g.in_coast_hall() and Places.locate(g).here==id,"at Maple Arcade"):return false
 await photo("rivals")
 g.activate(C+"walter")
 check(f.mode=="lobby" and not is_instance_valid(g.venues.legend.actor),"Walter only appears after the park invitation")
 return true

func stroke(point,release):
 touch_at(point,true)
 var motion=InputEventScreenDrag.new()
 motion.index=3
 motion.position=release
 g._input(motion)
 touch_at(release,false)
 check(f.drag<0 and g.tap_id<0,"pointer released")

func controls():
 var before=g.s.duplicate(true)
 if not await sequence(["pick1","translate","listen"]):return false
 await photo("invite")
 if not await sequence(["translate","me"]):return false
 if not check(f.ready() and f.game.level==1 and f.game.opening,"my break"):return false
 await photo("aim")
 var box=f.UI.cloth(g)
 var mid=box.get_center()
 var bar=f.UI.gauge(g)
 touch_at(mid,true)
 g.clear_inputs()
 check(f.drag<0 and g.tap_id<0,"lost focus cancels drag")
 stroke(mid,mid+Vector2(0,69))
 check(f.aim.y>.15,"drag on cloth to aim")
 stroke(bar.position,bar.get_center())
 check(is_equal_approx(f.power,.5),"drag on gauge for power")
 var dir=f.aim
 if not await tap(C+"left"):return false
 check(f.aim.y<dir.y,"fine adjustment")
 var key=InputEventKey.new()
 key.pressed=true
 key.keycode=KEY_D
 g._input(key)
 var pad=InputEventJoypadButton.new()
 pad.pressed=true
 pad.button_index=JOY_BUTTON_DPAD_UP
 g._input(pad)
 check(is_equal_approx(f.power,.55) and dir.is_equal_approx(f.aim),"keyboard and controller")
 key.keycode=KEY_Q
 g._input(key)
 check(absf(dir.angle_to(f.aim))>.1 and g.focus<0,"coarse aim without button focus")
 key.keycode=KEY_H
 g._input(key)
 check(absf(f.aim.y)<.03 and not f.game.table.moving,"hint without shooting")
 stroke(mid,mid)
 stroke(bar.position,bar.end)
 if not await tap(C+"shoot"):return false
 for op in ["shoot","pick2","me","again"]:g.activate(C+op)
 if not check(f.game.shots==1 and f.game.table.moving,"one shot at a time"):return false
 for i in 9:g._process(.05)
 await photo("break")
 if not await tap(C+"rules"):return false
 var positions=f.game.table.pos.duplicate()
 for i in 25:g._process(.05)
 check(f.mode=="rules" and f.game.table.pos==positions,"pause freezes moving balls")
 if not await tap(C+"translate"):return false
 await photo("rules")
 if not await tap(C+"resume"):return false
 g.back()
 if not await tap(C+"leave"):return false
 if not check(g.arcade_free() and arcade.at_pool(g) and f.game==null and before==g.s,"discard without rewards"):return false
 g.pad("confirm",true)
 g.pad("confirm",false)
 if not await sequence(["pick2","you"]):return false
 if not check(f.game.turn==1 and f.game.level==2 and f.wait>0.,"let rival break"):return false
 await photo("rival_break")
 var initial=f.aim
 stroke(mid,mid)
 g.activate(C+"shoot")
 check(f.aim==initial and f.game.shots==0,"cannot take over AI")
 for i in 24:g._process(.055)
 if not check(f.game.shots==1 and f.game.table.moving,"automatic break"):return false
 g.back()
 if not await tap(C+"leave"):return false
 return check(before==g.s,"unfinished games leave no progress")

func full_game():
 if not await tap(A+"pool") or not await sequence(["pick0","you"]):return false
 var before=g.s.time
 var friend=g.sim.greet(Book.RIVALS[0])
 var human=false
 var ai=false
 var grouped=false
 var pictured=false
 for step in 12000:
  if f.mode=="result":break
  if f.ready():
   if f.game.hand:g.activate(C+"place")
   g.activate(C+"hint")
   if f.game.groups[0]!=0 and not pictured:
    await photo("midgame")
    pictured=true
   g.activate(C+"shoot")
   human=true
  elif f.game.turn==1 and f.game.table.moving:ai=true
  if f.game.groups[0]!=0:grouped=true
  f.tick(g,.06)
 if not check(f.mode=="result" and f.game.winner>=0 and human and ai and grouped,"complete two-sided match"):return false
 var r=Book.read(g.s,0)
 if not check(r.get("played")==1 and g.s.time==before+15 and g.sim.greet(Book.RIVALS[0])==friend+1,"only one settlement"):return false
 check(r.wins==int(f.game.winner==0) and g.sim.valid(g.s),"winner and valid progress")
 check(Book.Learning.has(g.s,"pool-ask") and Book.Learning.has(g.s,"pool-break-1"),"spoken choice learned")
 await photo("result")
 var saved=g.s.duplicate(true)
 for op in ["me","shoot","pick1","resume"]:g.activate(C+op)
 for i in 10:g._process(.045)
 check(g.s==saved,"no double settlement")
 var disk=Life.new(true,slot,true)
 var readback=Book.read(disk.s,0)
 # JSON numbers load as floats. Compare fields by value after decoding.
 check(disk.source=="primary" and readback.size()==r.size(),"saved match loads from disk")
 for k in r:check(r[k]==readback.get(k),"saved "+k)
 return true

func ball_in_hand():
 if not await sequence(["again","me"]):return false
 # Use the real physics to scratch on a staged final eight, then give
 # the human a free ball after the opponent scratches as well.
 var game=f.game
 var t=game.table
 game.opening=false
 game.groups=[1,2]
 t.sunk.fill(true)
 t.sunk[0]=false
 t.sunk[8]=false
 t.pos[8]=Vector2(500,123)
 t.pos[0]=Vector2(120,120)
 f.aim=Vector2(-1,-1).normalized()
 g.activate(C+"shoot")
 for i in 100:
  if not t.moving:break
  f.tick(g,.05)
 if not check(game.hand and game.turn==1 and game.reason=="scratch","AI free ball"):return false
 for i in 15:f.tick(g,.05)
 if not check(not game.hand and not t.sunk[0] and f.wait>0,"AI places cue"):return false
 t.pos[0]=Vector2(120,120)
 f.aim=Vector2(-1,-1).normalized()
 for i in 100:
  f.tick(g,.05)
  if f.ready():break
 if not check(game.hand and game.turn==0 and t.sunk[0],"human free ball"):return false
 var box=f.UI.cloth(g)
 var invalid=box.position+t.pos[8]*box.size/t.SIZE
 stroke(invalid,invalid)
 g.activate(C+"place")
 check(game.hand and not t.can_place(f.spot),"can't place on eight")
 var p=box.get_center()
 stroke(p,p)
 await photo("place")
 if not await tap(C+"place"):return false
 g.activate(C+"place")
 check(game.reason=="placed" and not t.moving,"placed cue clears foul and ignores stale confirmation")
 check(not game.hand and not t.sunk[0] and t.pos[0].is_equal_approx(Vector2(500,250)),"confirm valid placement")
 var bar=f.UI.gauge(g)
 stroke(bar.position,bar.get_center())
 stroke(invalid,invalid)
 if not await tap(C+"shoot"):return false
 for i in 100:
  f.tick(g,.05)
  if f.mode=="result":break
 if not check(f.mode=="result" and game.winner==0 and game.reason=="black","legal final eight"):return false
 var r=Book.read(g.s,0)
 check(r.played==2 and r.best==3 and not f.bond and g.sim.valid(g.s),"new personal best without second friendship reward")
 if not await tap("back"):return false
 await photo("records")
 var before=g.s.time
 g.s.time=1425
 g.activate(C+"pick2")
 check(f.mode=="lobby" and f.game==null,"no time to start a game")
 g.s.time=before
 if not await tap("back"):return false
 if not check(arcade.at_pool(g) and g.pos==arcade.POOL_SEAT,"exit at table"):return false
 if not await tap(A+"exit"):return false
 await frame()
 return check(g.venues.coast.active and g.venues.coast.point==street and not is_instance_valid(arcade.hall),"back on Shopping Street")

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
 if check(await enter(),"enter") and check(await controls(),"controls") and check(await full_game(),"match"):
  check(await ball_in_hand(),"place and finish")
 await unload()
 f=null
 arcade=null
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast eight-ball: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

extends SceneTree
# --headless -s tools/festival_town_test.gd -- --smoke --coast
# Optional --visual uses a real canvas in a temporary user:// directory.
const Stage=preload("res://scripts/features/festival/stage.gd")
const Hide=preload("res://scripts/features/festival/hide.gd")
const Gull=preload("res://scripts/features/festival/gull.gd")
const Ghost=preload("res://scripts/features/festival/ghost.gd")
var h=Stage.new()
var checks=0
var failures=0
var visual=false
var saves=0

class Picture extends Node2D:
 var host
 func _draw():
  host.ui=self
  host.game.draw(host)
  host.ui=null

func _initialize():
 _run.call_deferred()

func check(ok,title):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAILED ",title)
 return ok

func tap(x,y):
 var p=Vector2(x,y)
 h.event("down",p)
 h.event("up",p)

func frames(count):
 for i in count:h.step(.05)

func photo(name):
 if not visual:return
 var canvas=Picture.new()
 canvas.host=h
 canvas.position=(root.get_visible_rect().size-Vector2(1000,450))*.5
 root.add_child(canvas)
 await process_frame
 await process_frame
 RenderingServer.force_draw()
 var image=root.get_texture().get_image()
 check(image!=null and image.save_png("user://"+name+".png")==OK,"draw "+name)
 root.remove_child(canvas)
 canvas.free()

func archive(script,key,limit):
 check(script.valid({}),key+" accepts unplayed")
 check(script.valid({key:limit-1}),key+" accepts all items")
 for n in [-1,0.1,limit,NAN,INF,[],false,"1",null,{}]:
  check(not script.valid({key:n}),key+" rejects "+str(n))
 check(not script.valid({key:1,"bad":0}),key+" rejects extra keys")
 check(not script.valid([]),key+" rejects wrong type")

func seek():
 h.begin(Hide,{})
 var g=h.game
 frames(40)
 await photo("hide-pick")
 check(g.remaining==55. and not h.done,"no countdown before choosing role")
 tap(355,398)
 check(g.mode=="seek","start looking")
 var visitors=[]
 for a in 5:
  tap(a*200+100,410)
  check(g.area==a and g.spots[2*a]!=g.spots[2*a+1],"two separate hiding spots")
  for j in 5:
   if j in [g.spots[2*a],g.spots[2*a+1]]:continue
   var before=g.remaining
   tap(j*200+100,299)
   check(g.remaining==before-2,"empty spot costs 2 seconds")
   break
  frames(12)
  for i in 2:
   var k=a*2+i
   var x=g.spots[k]*200+100
   var id=g.guests[k]
   check(id in Hide.PEOPLE and id not in visitors,"unique resident")
   visitors.append(id)
   for _n in 2:tap(x,300)
   check(g.found.size()==k+1 and h.data.faces&(1<<Hide.PEOPLE.find(id)),"found once")
   if i==0:await photo("seek-"+str(a))
 check(h.done and h.score>1200 and saves==11,"seek finish and collection")
 var saved=JSON.parse_string(JSON.stringify(h.data))
 check(Hide.valid(saved),"seek round trip")
 h.begin(Hide,saved)
 tap(280,403)
 frames(1150)
 check(h.done and h.score==0 and h.data==saved,"seek timeout respects collection")
 h.begin(Hide,saved)
 tap(690,390)
 g=h.game
 for j in 10:
  if not check(j==g.passes and g.area==int(j/2),"new sweep %d"%j):return
  if j==0:
   tap(879,416)
   check(g.mask,"must hide before using camouflage")
   tap(g.targets[0]*200+100,289)
   tap(879,416)
   check(not g.mask and g.disguised,"camouflage active")
  else:
   for k in 5:
    if k not in g.targets:
     tap(k*200+100,274)
     break
  if j==2:await photo("hide-park")
  if j==7:await photo("hide-train")
  frames(ceili(g.round_time*20.)+1)
  check(g.hearts==3 and not g.disguised,"safe sweep")
 check(h.done and h.score==1500,"hide victory")
 h.begin(Hide,{})
 tap(700,398)
 frames(240)
 check(h.done and h.score==0 and h.game.hearts==0,"caught three times")

# Fly only through player touch coordinates. The high route clears the kites and avoids grabbing a nearer snack.
func steer(point,limit=265):
 var g=h.game
 h.event("down",(point-Vector2(g.offset,0)).clamp(Vector2(10,65),Vector2(990,340)))
 for _j in limit:
  if g.bird.distance_to(point)<6 or h.done:break
  h.event("move",(point-Vector2(g.offset,0)).clamp(Vector2(10,65),Vector2(990,340)))
  h.step(.05)
 h.event("up",point-Vector2(g.offset,0))

func fly():
 h.begin(Gull,{})
 var g=h.game
 frames(20)
 await photo("gull-start")
 check(g.left==75. and not g.running,"first flight is explicit")
 h.event("down",Vector2(140,334))
 h.event("cancel",Vector2.ZERO)
 check(not g.held,"cancel releases pointer")
 frames(28)
 for i in [0,1,2,0,1,2]:
  var table=g._table(i)
  steer(Vector2(121,82))
  steer(Vector2(table.x,82))
  steer(Vector2(table.x,305))
  if not check(g.cargo==i,"pick up food %d at %s held %d"%[i,g.bird,g.cargo]):return
  if i==1:await photo("gull-cafe")
  if i==2:await photo("gull-pier")
  steer(Vector2(table.x,82))
  steer(Vector2(121,82))
  steer(Gull.NEST)
  if not check(g.cargo==-1 and g.strikes==0,"leave the broom and return home"):return
  if h.done:break
 check(g.delivered==6 and h.done and h.score>=960,"feed the flock")
 var saved=JSON.parse_string(JSON.stringify(h.data))
 check(saved.menu==7 and Gull.valid(saved),"keep all food types")
 h.begin(Gull,saved)
 tap(129,114)
 frames(1520)
 check(h.done and h.score==0 and h.data==saved,"flight timeout keeps collection")
 h.begin(Gull,{})
 steer(Vector2(118,334))
 steer(Vector2(559,305))
 frames(35)
 check(h.game.cargo==-1 and h.game.strikes==1,"stay near table and get caught")
 g=h.game
 h.event("down",Vector2(353,202))
 for _i in 280:
  if h.done:break
  h.event("move",g._kite(h.time,0))
  h.step(.05)
 check(h.done and g.strikes==3,"third strike ends flight")

func candles_moves(value):
 for n in 32:
  var lights=value
  for j in 5:
   if n&(1<<j):
    for k in range(maxi(0,j-1),mini(5,j+2)):lights^=1<<k
  if lights==31:return n
 return -1

func candles(value):
 var plan=candles_moves(value)
 if not check(plan>0,"solvable lights"):return
 for i in 5:
  if plan&(1<<i):tap(251+123*i,197)

func rescue():
 h.begin(Ghost,{})
 var g=h.game
 tap(490,238)
 check(not h.done and g.room==0,"moon door locked")
 await photo("ghost-entry")
 tap(143,411)
 await photo("ghost-clock")
 frames(85)
 await photo("ghost-shadow")
 if not check(g.haunt>0,"a visitor appeared"):return
 tap(100,410)
 check(g.room==1,"cannot backtrack while haunted")
 tap(g.shade.x,g.shade.y)
 check(g.haunt==0. and g.courage==3,"dispel shadow")
 for _i in 220:
  if g.found[0]:break
  if g.haunt>0:tap(g.shade.x,g.shade.y)
  if absf(sin(g.angle))<.34:
   tap(500,320)
   tap(500,320)
  h.step(.05)
 if not check(g.found[0] and g.ticks==3,"three timed taps"):return
 tap(102,405)
 tap(445,404)
 await photo("ghost-candles")
 var before=g.candles
 tap(252,205)
 tap(100,400)
 tap(445,410)
 check(g.candles==(before^3),"neighbours and backtracking")
 if not g.found[1]:candles(g.candles)
 if not check(g.found[1],"light all candles"):return
 tap(73,400)
 tap(836,422)
 frames(16)
 await photo("ghost-echoes")
 tap(299,200)
 check(g.matched==0,"ignore taps during playback")
 frames(80)
 tap(299+134*((g.sequence[0]+1)%4),207)
 check(g.replay>0. and g.matched==0,"incorrect note replays sequence")
 frames(96)
 tap(500,320)
 check(g.replay>0.,"manual replay")
 frames(96)
 for n in g.sequence:tap(299+134*n,190)
 check(g.count==3 and g.found[2],"release all three spirits")
 tap(71,404)
 await photo("ghost-portal")
 tap(498,222)
 check(h.done and h.score>=1350 and h.data.medals==1,"return and open moon door")
 var saved=JSON.parse_string(JSON.stringify(h.data))
 check(Ghost.valid(saved),"medals load")
 h.begin(Ghost,saved)
 g=h.game
 tap(450,415)
 frames(135)
 check(g.courage==2 and not h.done,"failed to chase the shadow")
 tap(917,403)
 check(g.courage==3 and g.charms==0,"companion restores courage once")
 frames(680)
 check(h.done and g.courage==0 and h.data==saved,"retreat without losing earlier medals")
 for _i in 100:
  h.begin(Ghost,{})
  g=h.game
  check(candles_moves(g.candles)>0,"generated arrangement always solvable")
  check(g.sequence.size()==5,"five echoes")

func _run():
 visual="--visual" in OS.get_cmdline_user_args()
 h.persist=func():saves+=1
 archive(Hide,"faces",1<<19)
 archive(Gull,"menu",8)
 archive(Ghost,"medals",8)
 await seek()
 await fly()
 await rescue()
 print("Festival town checks=",checks," failures=",failures)
 quit(1 if failures else 0)

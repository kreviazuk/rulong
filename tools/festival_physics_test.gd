extends SceneTree

# Optional --visual captures the actual playfield in user://; run in a fresh HOME.
const Stage=preload("res://scripts/features/festival/stage.gd")
const Golf=preload("res://scripts/features/festival/golf.gd")
const Cart=preload("res://scripts/features/festival/cart.gd")
const Night=preload("res://scripts/features/festival/night.gd")
var h=Stage.new()
var checks=0
var failures=0
var visual=false

class Render extends Node2D:
 var host
 func _draw():
  host.ui=self
  host.game.draw(host)
  host.ui=null

func _initialize():
 _run.call_deferred()

func check(test,label):
 checks+=1
 if not test:
  failures+=1
  printerr(label)
 return test

func tap(p):
 h.event("down",p)
 h.event("up",p)

func step(n):
 for i in n:h.step(1./30.)

func shot(label):
 if not visual:return
 var view=Render.new()
 view.host=h
 view.position=(root.get_visible_rect().size-Vector2(1000,450))*.5
 root.add_child(view)
 await process_frame
 await process_frame
 RenderingServer.force_draw()
 var image=root.get_texture().get_image()
 check(image and image.save_png("user://"+label+".png")==OK,"render "+label)
 root.remove_child(view)
 view.free()

func golf():
 h.begin(Golf,{})
 var g=h.game
 h.event("down",Vector2(833,157))
 await shot("golf")
 h.event("cancel",Vector2.ZERO)
 check(not g.aim and g.strokes==0,"cancel aiming")
 tap(g.ball)
 check(g.strokes==0,"pull back over the ball to cancel")
 tap(Vector2(977,320))
 var projected=g.dots.back()
 step(90)
 check(g.ball.distance_to(projected)<.2,"preview and bank shot agree")
 h.begin(Golf,{})
 g=h.game
 var paths=[[[833,157]],[[488,125],[866,312]],[[225,330],[453,330],[706,119],[867,302]],
  [[233,312],[386,345],[578,126],[776,130],[859,300]],
  [[218,112],[357,109],[512,325],[769,359],[866,225]]]
 for i in paths.size():
  if not check(g.hole==i,"reach hole "+str(i)):return
  if i==2:
   var start=g.ball
   tap(Vector2(352,150))
   step(30)
   await shot("pool")
   step(60)
   check(g.ball==start and g.strokes==1,"lake restores last shot position")
  for p in paths[i]:
   tap(Vector2(p[0],p[1]))
   var count=g.strokes
   tap(Vector2(500,220))
   check(count==g.strokes,"ignore second shot in motion")
   step(90)
   if not check(g.ended or g.ball.distance_to(Vector2(p[0],p[1]))<1.,"hole %d expected %s, reached %s"%[i,p,g.ball]):return
  check(g.ended and g.wins==i+1,"complete hole "+str(i))
  tap(Vector2(837,426))
 check(h.done and h.score>0 and h.data.get("record",0)==18,"golf save and score")
 var saved=JSON.parse_string(JSON.stringify(h.data))
 check(Golf.valid(saved),"golf valid persisted")
 h.begin(Golf,saved)
 check(h.game.best==18,"reload record")
 for i in 7:
  tap(Vector2(196 if i%2==0 else 142,294))
  step(42)
 check(h.game.ended and h.game.wins==0,"seven stroke limit")
 tap(Vector2(822,418))
 check(h.game.hole==1,"continue after forfeit")

func cart(safe):
 h.begin(Cart,{})
 var g=h.game
 step(60)
 check(g.road==0,"wait for explicit start")
 if safe:await shot("cart")
 tap(Vector2(500,400))
 var seen=false
 var jumped=false
 var fell=false
 for i in 1500:
  if h.done:break
  for o in g.items:
   if o.passed:continue
   if safe:
    if o.type in ["crate","barrier"]:continue
   elif o.type not in ["crate","barrier"]:continue
   tap(Vector2(500+o.x*145,413))
   break
  h.step(1./30.)
  if not seen and g.road>=23:
   seen=true
   if safe:await shot("ride")
  if not jumped and g.jump>0.68 and g.jump<.77:
   jumped=true
   if safe:await shot("launch")
  if not fell and g.tumble>0:
   fell=true
   if not safe:await shot("crash")
 check(h.done and h.score>=0,"finite ride")
 if safe:
  check(g.road==420. and g.hearts==3,"dodge and finish")
  check(g.friends==5 and g.leaps==4 and g.cans>=11,"save every passenger and jump every ramp")
 else:check(g.hearts==0 and g.road<420,"three crashes end the ride")
 var score=h.score
 tap(Vector2(500,410))
 step(60)
 check(score==h.score and h.done,"freeze after landing")

func night():
 h.begin(Night,{})
 var g=h.game
 await shot("night")
 tap(Vector2(212,211))
 h.event("down",Vector2(420,179))
 await shot("ring")
 h.event("cancel",Vector2.ZERO)
 check(g.rings==5 and not g.holding,"cancel rings")
 for i in 5:
  for t in g.toys:
   if t.gone:continue
   var x=90.+fposmod(t.x-90.+17./30.*(72. if t.lane else -96.),820.)
   tap(Vector2(x,t.y))
   break
  step(50)
 check(g.hits==5 and g.mode=="award" and g.medals==7,"aim ahead at moving toys")
 await shot("award")
 tap(Vector2(500,340))
 tap(Vector2(200,200))
 check(g.mode=="street","prevent duplicate booth")
 tap(Vector2(500,219))
 h.event("down",Vector2(362,190))
 step(3)
 await shot("koi")
 h.event("cancel",Vector2.ZERO)
 for i in 13:
  var f=g.fish[i]
  tap(Vector2(f.x,f.y+25))
  step(5)
 check(g.hits>=8 and g.mode=="award","catch with the net until it tears")
 tap(Vector2(500,340))
 tap(Vector2(819,200))
 tap(Vector2(489,248))
 for i in 500:
  if g.mode=="award":break
  if g.rockets.size()>0 and g.rockets[0].p.y<156:tap(g.rockets[0].p)
  step(1)
  if i==157:await shot("fireworks")
 check(g.hits==12 and g.mode=="award","tap rockets in time")
 tap(Vector2(491,340))
 await shot("prizes")
 tap(Vector2(870,420))
 check(h.done and h.score>=1280 and g._total()==9,"all nine prizes")
 var saved=JSON.parse_string(JSON.stringify(h.data))
 check(Night.valid(saved),"night valid persisted")
 h.begin(Night,saved)
 check(h.game._total()==9,"prizes survive JSON")
 tap(Vector2(800,210))
 tap(Vector2(500,262))
 step(510)
 check(h.game.mode=="award" and h.game.hits==0,"misses still finish")
 tap(Vector2(500,340))
 tap(Vector2(860,415))
 check(h.done and h.score==0,"early exit from stalls")

func _run():
 visual="--visual" in OS.get_cmdline_user_args()
 for game in [Cart,Golf,Night]:
  check(game.valid({}),"default progress")
  for bad in [null,12,"bad",[],{"record":1.2},{"prizes":-1},{"prizes":512},{"record":36},{"record":[]},{"prizes":{}}]:
   check(not game.valid(bad),"reject "+str(bad))
 await golf()
 await cart(true)
 await cart(false)
 await night()
 print("Festival physics ",checks," checks, failures=",failures)
 quit(1 if failures else 0)

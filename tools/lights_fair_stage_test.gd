extends SceneTree

const Town=preload("res://scripts/features/lights/town.gd")
const Desk=preload("res://scripts/features/lights/desk.gd")
const Life=preload("res://scripts/life.gd")
var h=Desk.new()
var checked=0
var failures=0
var surface
var world
var fair

class Silent:
 var frames=0
 func draw_texture_rect(tex,r,_tile):
  if tex and r.size.x>0:frames+=1
 func draw_rect(_a,_b):pass
 func draw_style_box(_a,_b):pass
 func draw_circle(_a,_b,_c,_d,_e,_f):pass
 func draw_colored_polygon(_a,_b):pass
 func draw_line(_a,_b,_c,_d,_e):pass
 func draw_string(_a,_b,_c,_d,_e,_f,_g):pass
 func draw_texture_rect_region(_a,_b,_c):pass

class Render extends Node2D:
 var desk
 func _draw():
  var old=desk.ui
  desk.ui=self
  desk.game.draw(desk)
  desk.ui=old

func _initialize():
 run.call_deferred()

func check(ok,label):
 checked+=1
 if not ok:
  failures+=1
  printerr("FAILED ",label)
 return ok

func tap(point):
 h.event("down",point)
 h.event("up",point)

func shown(position):
 return world.rect.position+world.camera.unproject_position(position)*world.rect.size/Vector2(world.view.size)

func display(label):
 var prior=h.s.duplicate(true)
 var n=h.ui.frames
 h.game.draw(h)
 check(h.ui.frames==n+1,"one viewport "+label)
 if surface:
  for i in 3:
   surface.queue_redraw()
   await process_frame
   RenderingServer.force_draw(false)
  var shot=root.get_texture().get_image()
  check(shot and shot.save_png("res://output/fair3d/"+label+".png")==OK,"capture "+label)
 check(prior==h.s,"render doesn't mutate progress")
 check(world.view.own_world_3d and world.nodes.size()>=4,"private stage "+label)
 for obj in world.nodes.values():check(obj.transform.is_finite(),"finite "+label)

func season(n):
 h.s.day=6+n*7
 h.s.energy=95
 h.s.time=480
 tap(Vector2(410,36))
 tap(Vector2(814,358))
 fair=h.game.fair
 if not check(fair and fair.season==n and h.game.mode=="playing","season "+str(n)):return
 fair.rng.seed=8000
 var old=h.data.shells
 await display(["petals","lanterns","pumpkins","snow"][n])
 var v=world.view
 match n:
  0:
   h.event("down",Vector2(176,346))
   h.event("move",Vector2(780,328))
   h.event("cancel",Vector2.ZERO)
   h.event("move",Vector2(412,338))
   h.game.draw(h)
   check(fair.basket==780 and absf(shown(world.nodes.basket.position).x-780.)<1.,"drag and cancel")
   for i in fair.objects.size():
    var item=fair.objects[i]
    check(shown(world.nodes[i].position).distance_to(Vector2(item[0],item[1]))<1.,"falling position")
  1:
   for i in 12:
    check(shown(world.nodes[i].position).distance_to(fair.card(i).get_center())<1.,"lantern hit center")
   tap(fair.card(2).get_center())
   check(fair.first<0,"wait for study time")
   for j in 48:h.step(.05)
   h.game.draw(h)
   check(world.showing.count(true)==0,"identical backs")
   var miss=0
   while fair.deck[miss]==fair.deck[0]:miss+=1
   tap(fair.card(0).get_center())
   tap(fair.card(miss).get_center())
   await display("miss")
   check(fair.flip>0. and world.showing.count(true)==2,"wrong pair remains visible")
   for i in 12:h.step(.05)
   h.game.draw(h)
   check(world.showing.count(true)==0 and fair.score==0,"wrong pair reset")
  2:
   for i in 8:
    var p=shown(world.nodes[i].position+Vector3.UP*.578)
    check(p.distance_to(fair.crop(i))<2.,"pumpkin hit center")
   tap(fair.crop(7))
   h.game.draw(h)
   check(fair.score==10 and not world.nodes[7].visible,"ripe picked")
   tap(fair.crop(0))
   h.game.draw(h)
   check(fair.score==7 and not world.nodes[0].visible,"green penalty")
  3:
   tap(Vector2(108,109))
   h.game.draw(h)
   check(world.nodes.chip0.visible and fair.snow.is_empty(),"missed snowball burst")
 check(world.view==v,"reuses world")
 for frame in 440:
  if fair.finished:break
  h.step(.05)
  if fair.finished:break
  match n:
   0:
    for item in fair.objects:
     if item[1]>=320 and item[3]!=2:tap(Vector2(item[0],350))
   1:
    for i in 12:
     if fair.deck[i]==frame:tap(fair.card(i).get_center())
    if frame==1:await display("matches")
   2:
    for i in 8:
     if fair.crops[i]>=1.8:tap(fair.crop(i))
   3:
    if fair.drop<=0 and absf(fair.target-fair.x)<14.:
     tap(Vector2(422,282))
     if fair.snow.size()==3:await display("snowman")
  if frame%13==0:h.game.draw(h)
 check(fair.finished and fair.score>0 and h.game.mode=="result" and not world.view,"score and release")
 check(h.data.shells==old+2*(1+fair.score/25) and h.s.time==510 and h.data.best[n]==fair.score,"weekend reward")
 check(h.sim.valid(JSON.parse_string(JSON.stringify(h.s))),"valid save after season")
 var balance=h.data.shells
 tap(Vector2(791,365))
 h.game.draw(h)
 for j in 405:h.step(.05)
 check(balance==h.data.shells and h.game.gift==0 and h.s.time==510 and not world.view,"repeat without extra reward")
 await process_frame

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args:
  quit(2)
  return
 var sim=Life.new(false)
 sim.choose_start("solo")
 h.open(sim,"town",Town)
 h.game.mount(h,root)
 world=h.game.arena
 h.ui=Silent.new()
 if "--visual" in args and DisplayServer.get_name()!="headless":
  DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://output/fair3d"))
  surface=Render.new()
  surface.desk=h
  surface.position=(root.get_visible_rect().size-Vector2(1000,450))*.5
  root.add_child(surface)
 for n in 4:await season(n)
 tap(Vector2(782,361))
 h.game.draw(h)
 h.s.day+=1
 h.step(.05)
 check(not world.view and h.game.mode=="fair","drop stale play")
 tap(Vector2(782,361))
 h.game.draw(h)
 h.game.release()
 check(not world.view and not world.host and world.nodes.is_empty(),"release on exit")
 if surface:surface.free()
 await process_frame
 print("Seasonal fairs 3D: ",checked," checks, failures=",failures)
 quit(mini(failures,1))

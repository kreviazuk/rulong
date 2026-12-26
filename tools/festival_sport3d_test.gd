extends SceneTree
const Stage=preload("res://scripts/features/festival/stage.gd")
const Games=preload("res://scripts/features/festival/catalog.gd").GAMES
var h=Stage.new()
var checked=0
var failed=0
var visual=false
var canvas
var counter=0

class Silent:
 var painted=0
 func draw_string(_a,_b,_c,_d,_e,_f,_g):pass
 func draw_rect(_a,_b):pass
 func draw_style_box(_a,_b):pass
 func draw_line(_a,_b,_c,_d,_e):pass
 func draw_colored_polygon(_a,_b):pass
 func draw_circle(_a,_b,_c,_d,_e,_f):pass
 func draw_texture_rect(tex,rect,_tile):
  if tex and rect.size.x>0.:painted+=1

class Render extends Node2D:
 var h
 func _draw():
  if h.game:
   h.ui=self
   h.game.draw(h)
   h.ui=null

func _initialize():
 run.call_deferred()

func check(ok,label):
 checked+=1
 if not ok:
  failed+=1
  printerr("FAILED ",label)
 return ok

func step(n):
 for i in n:h.step(1./30.)

func tap(p):
 h.event("down",p)
 h.event("up",p)

func show_world(label):
 var old=JSON.stringify(h.data)
 var g=h.game
 if visual:
  for i in 3:
   canvas.queue_redraw()
   await process_frame
   RenderingServer.force_draw(false)
  var screen=root.get_texture().get_image()
  check(screen and screen.save_png("res://output/sport3d/"+label+".png")==OK,"capture "+label)
 else:
  h.ui=Silent.new()
  g.draw(h)
  check(h.ui.painted==1,"paints viewport "+label)
  h.ui=null
 check(g.live.room and g.live.camera and g.live.view and g.live.view.own_world_3d,"private world "+label)
 check(g.live.meshes.size()>=3,"scene geometry "+label)
 check(g.valid(JSON.parse_string(old)) and old==JSON.stringify(h.data),"render leaves progress untouched")
 for n in g.live.nodes.values():
  check(is_instance_valid(n) and n.transform.is_finite(),"finite pose "+label)
 counter+=1

func sport(key):
 h.begin(Games[key],{})
 var g=h.game
 g.mount(h,root)
 await show_world(key)
 var v=g.live.view
 match key:
  "kart":
   tap(Vector2(854,128))
   await show_world("garage")
   check(g.garage and g.live.nodes.has("podium2"),"garage preview")
   tap(Vector2(846,73))
   tap(Vector2(861,65))
   await show_world("dusk")
   check(v!=g.live.view,"daylight rebuild")
   tap(Vector2(499,378))
   step(123)
   h.event("down",Vector2(744,355))
   step(6)
   await show_world("race")
   check(g.distance>30 and g.live.nodes.car0.visible,"race under way")
   check(absf(g.live.nodes.car0.position.x-g.lane*g.live.WIDTH)<.01,"follows lane")
   h.event("up",Vector2.ZERO)
   step(124)
   await show_world("corner")
   check(g.live.track(42.).origin.z==-42.,"road ahead")
  "golf":
   for i in 5:
    g.hole=i
    g._setup()
    h.event("down",g.COURSES[i][3])
    await show_world("hole"+str(i))
    var m=g.live
    var world=m.camera.unproject_position(m.at(g.ball))*m.rect.size/Vector2(m.view.size)
    check(world.distance_to(g.ball)<.5,"tee projection")
    check(m.nodes[0].visible and m.nodes.ball.visible,"putt guide and ball")
    h.event("up",g.COURSES[i][3])
    step(70)
    check(g.strokes==1,"one swing")
  "hide":
   tap(Vector2(250,396))
   for j in 5:
    tap(Vector2(97+j*200,398))
    step(5)
    await show_world("seek"+str(j))
    check(g.live.people.size()==2,"two neighbors")
    for i in 2:tap(Vector2(100+200*g.spots[j*2+i],241))
    check(g.found.size()==2*(j+1),"found pair")
   check(h.done,"all ten")
   g.release()
   h.begin(Games[key],h.data)
   g=h.game
   g.mount(h,root)
   tap(Vector2(710,392))
   tap(Vector2(288,250))
   await show_world("hiding")
   check(g.live.people.size()==1 and g.hiding==1,"player hiding")
  "gull":
   g.safe=7. # Isolate delivery from random kite positions.
   tap(g._table(0))
   step(49)
   await show_world("snack")
   check(g.cargo==0 and g.live.nodes.food0.visible,"carrying fries")
   tap(g.NEST)
   step(80)
   check(g.delivered==1,"delivery")
  "tide":
   for i in 5:
    tap(g.spots[i].pos)
    if not check(g.selected==i,"coastal pick"):return
    if not i:await show_world("scoop")
    g.phase=0.
    tap(Vector2(860,351))
   tap(Vector2(862,56))
   await show_world("tank")
   h.event("down",g.decor)
   h.event("move",Vector2(233,308))
   h.event("up",Vector2(232,306))
   for i in 3:
    step(42)
    tap(Vector2(833,312))
    tap(Vector2(842,221))
    await show_world("reef"+str(i))
   check(h.data.meals==3 and h.data.x==232 and h.data.y==306,"feeding and moving")
   tap(Vector2(840,391))
   await show_world("low_tide")
 g.release()
 check(g.live.view==null and g.live.host==null and g.live.nodes.is_empty(),"release "+key)
 h.game=null
 await process_frame

func run():
 var args=OS.get_cmdline_user_args()
 if not "--smoke" in args:
  quit(2)
  return
 visual="--visual" in args and DisplayServer.get_name()!="headless"
 if visual:
  DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://output/sport3d"))
  canvas=Render.new()
  canvas.h=h
  canvas.position=(root.get_visible_rect().size-Vector2(1000,450))*.5
  root.add_child(canvas)
 for key in ["kart","golf","hide","gull","tide"]:await sport(key)
 if canvas:canvas.free()
 check(counter==27,"all scenes "+str(counter))
 print("Festival sports 3D checks=",checked," failures=",failed)
 quit(mini(1,failed))

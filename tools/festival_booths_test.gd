extends "res://tools/festival_sport3d_test.gd"

func booth(key,index):
 h.begin(Games[key],{})
 var g=h.game
 g.mount(h,root)
 match key:
  "mini":
   for track in 3:
    await show_world("tuning"+str(track))
    check(g.track==track,"track selection")
    tap(Vector2(576,24))
   tap(Vector2(854,398))
   step(131)
   await show_world("race")
   var pos=g.live.nodes[0].position
   step(9)
   await show_world("race2")
   check(g.live.nodes[0].position.distance_to(pos)>.04,"mini car travels")
  "cart":
   tap(Vector2(500,403))
   step(36)
   await show_world("cart")
   tap(Vector2(790,299))
   step(17)
   await show_world("detour")
   check(g.live.nodes.cart.position.x>2.5,"cart steering")
   g._cross({"x":g.lane,"type":"ramp","passed":false})
   step(10)
   await show_world("leap")
   check(g.live.nodes.cart.position.y>.4,"cart airborne")
  "auction":
   await show_world("auction")
   tap(g.BOXES[0])
   await show_world("peek")
   check(g.live.nodes.p0.visible and not g.live.nodes[0].visible,"peek flips box")
   for i in range(1,5):check(not g.live.nodes["p"+str(i)].visible,"hidden contents")
  "night":
   tap(Vector2(145+310*index,165))
   if index==0:
    tap(Vector2(300,150))
    step(9)
    await show_world("bunny")
    check(g.flight>0,"ring in flight")
   elif index==1:
    var fish=g.fish[0]
    tap(Vector2(fish.x,fish.y+25))
    await show_world("koi")
    check(g.hits>0,"scooped fish")
    for i in g.fish.size():
     var item=g.live.nodes["fish"+str(i)]
     var uv=g.live.camera.unproject_position(item.position)*g.live.rect.size/Vector2(g.live.view.size)
     check(uv.distance_to(Vector2(g.fish[i].x,g.fish[i].y))<1.,"touch matches goldfish")
   else:
    tap(Vector2(500,245))
    step(57)
    await show_world("fireworks")
    check(not g.rockets.is_empty() and g.live.nodes.jet0.visible,"rocket rises")
    tap(g.rockets[0].p)
    check(g.hits>0,"fireworks score")
  "ghost":
   await show_world("hall")
   for i in 3:
    tap(Vector2(173+325*i,409))
    if i==1:tap(Vector2(251,184))
    step(16)
    await show_world("puzzle"+str(i))
    check(g.room==i+1,"found room")
    if i==1:
     for j in 5:check(g.live.nodes["fire"+str(j)].visible==bool(g.candles&(1<<j)),"candle state")
    tap(Vector2(94,411))
   tap(Vector2(173,409))
   g.wait=0.
   step(2)
   await show_world("haunt")
   check(g.live.nodes.shade.visible,"shadow appeared")
   tap(g.shade)
   check(not g.haunt,"banish shadow")
 var view=g.live.view
 g.release()
 h.game=null
 await process_frame
 await process_frame
 check(not is_instance_valid(view),"freed "+key)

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
 for key in ["mini","cart","auction","ghost","night"]:
  for i in (3 if key=="night" else 1):await booth(key,i)
 if canvas:canvas.free()
 check(counter==18,"all scenes "+str(counter))
 print("Festival booths checks=",checked," failures=",failed)
 quit(mini(1,failed))

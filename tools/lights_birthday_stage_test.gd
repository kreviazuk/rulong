extends "res://tools/lights_childhood_test.gd"

class Canvas extends NullCanvas:
 func draw_texture_rect(_texture,_rect,_repeat):pass

func _initialize():
 run.call_deferred()

func run():
 if "--smoke" not in OS.get_cmdline_user_args() or not prepare_family():
  quit(2)
  return
 h.ui=Canvas.new()
 var game=h.game
 game.mount(h,root)
 var stage=game.stage
 game.draw(h)
 for item in game.ITEMS:
  stage.show(h,"Sky",3,"find",[item],[],0,item,false,.0)
  check(stage.nodes.toy0.mesh.get_surface_count()==1,"model "+item)
  await process_frame
 if begin_entry(0):
  press("help",0)
  check(stage.pair[1].age==3 and stage.nodes.has("toy2"),"all three toys")
  press("find",Childhood.row(0).item)
  check(stage.nodes.has("toy0") and not stage.nodes.has("toy1"),"keepsake")
  press("close",0)
 while N.child_age(sim.s)<4:day()
 if begin_entry(21):
  check(stage.nodes.has("cake"),"birthday cake")
  press("wish",1)
  for j in 3:
   press("light",j)
   check(stage.nodes[j].visible,"flame")
  check(sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"save with wish")
  press("finish",0)
  check(stage.nodes.paper0.visible,"celebrate")
  game.tick(h,.65)
  game.draw(h)
  check(not stage.nodes[2].visible and stage.glow.light_energy==0,"blown out")
  check(sim.valid(sim.s),"complete")
 var vp=weakref(stage.view)
 game.release()
 await process_frame
 check(not vp.get_ref(),"detached")
 print("Birthday 3D: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)

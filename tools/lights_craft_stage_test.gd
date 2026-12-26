extends "res://tools/lights_craft_test.gd"

class RenderSurface extends Surface:
 func draw_texture_rect(_tex,_rect,_tile):pass

func _initialize():call_deferred("models")

func models():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 fresh()
 h.ui=RenderSurface.new()
 show_page()
 h.game.mount(h,root)
 h.game.draw(h)
 var s=h.game.stage
 check(s.view.own_world_3d and s.nodes.has("clay"),"clay stage")
 var mesh=s.nodes.clay.mesh
 choose("begin")
 for i in 5:drag_to(304+Workshop.RADII[0][i],153+i*44)
 check(s.nodes.clay.mesh!=mesh,"wheel turns profile")
 choose("trim")
 choose("glaze",1)
 choose("fire")
 for i in 4:h.step(.05)
 choose("lift")
 choose("tab",2)
 check(s.nodes.has("machine"),"machine")
 for i in 3:choose("spin")
 check(s.nodes.has("toy"),"prize model")
 choose("shelf")
 for i in 12:
  h.game.toy=i
  h.game.draw(h)
  check(s.nodes.toy.mesh.get_surface_count()==1 and s.prize==i,"model "+str(i))
 h.game.toy=-1
 choose("tab",3)
 choose("begin")
 var before=s.nodes.bucket.position
 drag_to(93,319)
 choose("scoop",false)
 check(s.nodes.bucket.position!=before and s.nodes.sand.visible,"bucket moves")
 drag_to(504,189)
 choose("scoop",true)
 check(s.nodes.load0.visible and not s.nodes.sand.visible,"delivery")
 h.game.back(h)
 h.game.draw(h)
 choose("quit")
 choose("tab",1)
 choose("begin")
 choose("gear",1)
 var x=s.nodes.station.position.x
 for i in 76:h.step(.05)
 h.game.draw(h)
 check(s.nodes.station.position.x<x and s.nodes.engine.mesh,"coastal train")
 check(sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"save")
 var token=weakref(s.view)
 h.game.release()
 await process_frame
 await process_frame
 check(not is_instance_valid(token.get_ref()),"release stage")
 print("Pier Workshop 3D: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)

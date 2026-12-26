extends "res://tools/lights_ties_test.gd"

class Canvas extends Surface:
 func draw_texture_rect(_tex,_rect,_tile):pass

func _initialize():stage_run.call_deferred()

func screen_x(st,node):
 return st.rect.position.x+st.camera.unproject_position(node.position).x*st.rect.size.x/st.view.size.x

func stage_run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 fresh()
 show_ties()
 h.ui=Canvas.new()
 h.game.mount(h,root)
 var st=h.game.stage
 choose("tab",3)
 choose("race","solo")
 var old=st.view
 check(old.own_world_3d and st.nodes.boat.mesh,"real boat")
 for phase in [0.,PI*.5,PI*1.5,asin(.31),asin(-.31)]:
  h.game.phase=phase
  h.game.draw(h)
  check(absf(screen_x(st,st.nodes.boat)-(639.+270.*sin(phase)))<.5,"boat aligned")
 for i in 3:
  h.game.phase=PI-.39
  choose("stroke")
 check(T.profile(h.s,1).won==1 and not st.view and old.is_queued_for_deletion(),"race win")
 choose("tab",4)
 check(absf(screen_x(st,st.nodes.host)-481.)<.5,"first seat")
 choose("seat")
 check(absf(screen_x(st,st.nodes.host)-639.)<.5,"center seat")
 choose("meal")
 choose("game")
 check(st.nodes.dish1.visible and not st.nodes.dish0.visible and st.nodes.play1.visible,"menu selection")
 choose("host")
 check(h.data.dinner and not st.view,"dinner stored and room closed")
 h.game.release()
 check(not st.host,"release")
 await process_frame
 print("Bay Ties stage: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)

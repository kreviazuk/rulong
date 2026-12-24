extends SceneTree
# The street camera, in the in-memory smoke world. No save, no effects on gameplay.
var g
func _init():run.call_deferred()
func frame(id,point,turn,tilt,hour,zoom=13.4,day=1,hud=false):
 g.pos=point
 g.hero.node.position=g.at(point)
 g.hero.aim=turn+PI
 g.hero.node.rotation.y=turn+PI
 g.orbit=turn
 g.desired_pitch=tilt
 g.desired_zoom=zoom
 g.s.time=int(hour*60)
 g.s.day=day
 g.scenic=not hud
 g.camera_move(1,true)
 g.lighting()
 g._process(.03)
 g.ui.queue_redraw()
 await process_frame
 await process_frame
 RenderingServer.force_draw(false)
 var img=root.get_texture().get_image()
 var path="res://output/horizon_"+id+".png"
 if img.save_png(path)!=OK:
  printerr("FAIL ",path)
  quit(1)
func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 var pier=Vector2(-4.7,24.75)
 var street=Vector2(0.,3.1)
 await frame("default",g.pos,.29,.51,8.,13.4,1,true)
 await frame("morning",pier,PI-.41,.065,8.)
 await frame("bay",Vector2(.8,24.75),PI-.17,.016,12.5,10.5)
 await frame("dusk",pier,PI+.26,.055,17.5)
 await frame("night",Vector2(.8,24.75),PI-.12,.024,20.5,10.5)
 await frame("town",street,.29,-.095,10.5)
 await frame("lane",street,-1.43,.006,15.,9.,1,true)
 await frame("rain",Vector2(26.7,-10),-PI/2,.06,10.,13.4,3)
 await frame("winter",Vector2(-25.6,5.3),PI/2,.07,10.,13.4,22)
 await frame("close",pier,PI,-.12,12.,7.6)
 await frame("far",pier,PI,-.12,12.,18.5)
 await frame("overhead",pier,PI,.98,12.,18.5)
 print("Horizon gallery complete")
 quit()

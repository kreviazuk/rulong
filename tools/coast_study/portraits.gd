extends SceneTree
# Inspection camera only, directly capture the live 3D viewport, no UI.
var g
var f
var folder
func _init():run.call_deferred()

func shoot(tag,angle,dist,height,fov,shift=0.,tilt=0.,steps=0):
 var s=f.stage
 var near=Vector3(f.point.x,.15,f.point.y)
 var a=f.heading
 var right=Vector3(cos(a),0.,-sin(a))
 var look=near+Vector3.UP*height+right*(.45+shift)
 var pos=look+Vector3(-sin(a+angle),tilt,-cos(a+angle))*dist
 for q in steps:
  f.point+=Vector2(-sin(a),-cos(a))*.064
  s.update(.032,f.point,a,true)
 for i in 6:
  if steps==0:s.update(.016,f.point,a,false)
  s.cam.position=pos
  s.cam.look_at(look)
  s.cam.fov=fov
  s.mirror.position=pos*Vector3(1,-1,1)
  s.mirror.rotation=Vector3(-s.cam.rotation.x,s.cam.rotation.y,0)
  s.mirror.fov=fov
  await process_frame
  RenderingServer.force_draw(false)
 var im=s.viewport.get_texture().get_image()
 var error=im.save_png(folder+"/"+tag+".png")
 if error!=OK:
  push_error("write "+tag)
  quit(2)
 print("FRAME ",tag," ",im.get_size())

func run():
 var opts=OS.get_cmdline_user_args()
 if opts.size()<2 or opts[0]!="--smoke":
  quit(2)
  return
 folder=opts[1]
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 f=g.venues.coast
 if f==null:
  quit(2)
  return
 f.quality=2
 f.open(g)
 f.point=Vector2(8.85,-.7)
 f.heading=1.12
 f.preview=0
 f.sync_light(g)
 f.stage.update(0.,f.point,f.heading,false,true)
 await shoot("portrait",-.18,2.53,1.245,29.,0.,.012)
 await shoot("alex",-.28,1.45,1.61,21.,-.443,.001)
 await shoot("ruby",.19,1.35,1.004,21.,.431,.035)
 await shoot("grip",.05,1.16,.785,22.,0.,-.044)
 f.point=Vector2(9.05,-.7)
 f.heading=.16
 f.stage.update(0.,f.point,f.heading,false,true)
 await shoot("back",PI-.15,2.64,1.169,32.,0.,.068)
 f.heading=.62
 f.point=Vector2(9.,-.57)
 f.stage.update(0.,f.point,f.heading,false,true)
 await shoot("walk",-.46,4.56,.91,27.,0.,.074,6)
 f.heading=1.16
 f.point=Vector2(-8.41,-21.15)
 f.preview=1
 f.sync_light(g)
 f.stage.update(0.,f.point,f.heading,false,true)
 await shoot("sunset",PI-.29,3.31,.993,35.,0.,.065)
 # Observe the existing glance at the same moment in both releases.
 f.preview=0
 f.sync_light(g)
 f.point=Vector2(9.05,-2.16)
 f.heading=1.48
 f.stage.family.clock=1.98
 f.stage.update(0.,f.point,f.heading,false,true)
 await shoot("glance",-.28,2.48,1.259,30.,-.025,-.014)
 f.close(g)
 await process_frame
 g.queue_free()
 await process_frame
 quit()

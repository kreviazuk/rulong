extends SceneTree

var g
var center
var checks=0
var errors=0

func _init():run.call_deferred()
func check(ok,note):
 checks+=1
 if ok:return
 errors+=1
 printerr("FAIL ",note)

func swipe(delta):
 g.handle_press(1,center,true)
 g.handle_drag(1,center+delta)
 g.handle_press(1,center+delta,false)

func controls():
 var zoom=g.desired_zoom
 var yaw=g.orbit
 check(is_equal_approx(g.desired_pitch,g.DEFAULT_PITCH),"default outdoor angle")
 swipe(Vector2(0,-208))
 check(is_equal_approx(g.desired_pitch,g.MIN_PITCH) and g.desired_zoom==zoom and g.orbit==yaw,"swipe up without rotating or zooming")
 g.camera_move(1,true)
 g.ui.queue_redraw()
 await process_frame
 await process_frame
 RenderingServer.force_draw(false)
 var reset=false
 for box in g.hitboxes:
  if box[1]!="camera":continue
  var p=box[0].get_center()
  g.handle_press(1,p,true)
  g.handle_press(1,p,false)
  reset=true
  break
 check(reset and g.desired_pitch==g.DEFAULT_PITCH,"pitch alone exposes working compass")
 g.toggle_scenic()
 swipe(Vector2(0,206))
 check(g.scenic and g.desired_pitch==g.MAX_PITCH,"scenic downward limit")
 swipe(Vector2(62,0))
 check(g.orbit!=yaw and g.desired_pitch==g.MAX_PITCH,"horizontal rotation preserves pitch")
 var left=center-Vector2(65,0)
 var right=center+Vector2(65,0)
 g.handle_press(1,left,true)
 g.handle_press(2,right,true)
 g.handle_drag(1,left-Vector2(48,0))
 g.handle_drag(2,right+Vector2(48,0))
 check(g.desired_zoom<zoom and g.desired_pitch==g.MAX_PITCH,"pinch changes distance only")
 g.handle_press(1,left-Vector2(48,0),false)
 g.handle_drag(2,right+Vector2(48,-70))
 g.handle_press(2,right+Vector2(48,-70),false)
 check(g.scenic and g.desired_pitch<g.MAX_PITCH and g.tap_id<0 and g.pinch_id<0,"resume drag after lifting first finger")
 g.back()
 g.activate("camera")
 check(g.desired_zoom==zoom and g.orbit==yaw and g.desired_pitch==g.DEFAULT_PITCH,"restore complete lens")

func skyline():
 # Face the open bay so the ray cannot legitimately hit a storefront.
 g.pos=Vector2(5.75,24)
 g.hero.node.position=g.at(g.pos)
 g.orbit=PI
 swipe(Vector2(0,-211))
 var top=Vector2(center.x,4)
 for compact in [true,false]:
  g.s.compact=compact
  for zoom in [7.6,18.5]:
   g.desired_zoom=zoom
   g.camera_move(1,true)
   check(g.cam.global_position.y>g.cam.near,"camera stays above ground at zoom "+str(zoom))
   check(g.cam.project_ray_normal(top).y>0,"upper edge points above horizon")
 g.s.compact=true
 g.camera_move(1,true)
 g.handle_press(1,top,true)
 g.handle_press(1,top,false)
 check(g.page=="" and g.auto_id<0 and g.path.is_empty(),"sky tap does not navigate")

func obstruction():
 # Aim through a lamp and a passing car, then lift the camera clear.
 g.desired_zoom=13.4
 g.pos=Vector2(-3.26,6.)
 g.hero.node.position=g.at(g.pos)
 g.orbit=PI
 g.desired_pitch=.0
 var lamp
 for node in g.foreground:
  if node.position.is_equal_approx(g.at(Vector2(-3.26,3.48))):lamp=node
 var car=g.traffic[0][0]
 var start=car.position
 car.position=g.at(Vector2(-3.26,1.))
 g.camera_move(1,true)
 check(g.horizon.dome.visible and is_instance_valid(lamp) and not lamp.visible,"pole near the line of sight")
 check(not car.visible,"traffic between camera and player")
 g.desired_pitch=g.DEFAULT_PITCH
 g.camera_move(1,true)
 check(not g.horizon.dome.visible and car.visible and is_instance_valid(lamp) and lamp.visible,"overhead restores props")
 car.position=start
 var count=g.foreground.size()
 var temporary=g.model("auto1",g.world)
 check(g.foreground.size()==count+1,"register parked car")
 temporary.free()
 check(g.foreground.size()==count,"unregister parked car")
 g.desired_pitch=.065
 g.camera_move(1,true)

func transitions():
 var angle=g.desired_pitch
 var ray=g.cam.project_ray_normal(center)
 g.enter(0)
 g.toggle_scenic()
 swipe(Vector2(0,153))
 check(g.room==0 and g.scenic and g.desired_pitch==angle,"indoor view does not edit outdoor pitch")
 g.back()
 g.activate("leave")
 check(g.room<0 and g.desired_pitch==angle and g.cam.project_ray_normal(center).is_equal_approx(ray),"outdoor pose after leaving")
 var season=g.venues.seasons
 season.open(g)
 season.preview(g)
 swipe(Vector2(42,120))
 check(g.sky.preview and g.desired_pitch>angle,"season preview can tilt")
 g.back()
 check(not g.sky.preview and g.desired_pitch==angle and g.cam.project_ray_normal(center).is_equal_approx(ray),"season preview restores pose")

func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 if g.sim.local:
  printerr("FAIL expected an in-memory simulation")
  quit(1)
  return
 g.s.pace=false
 center=g.view*.5
 await controls()
 skyline()
 obstruction()
 transitions()
 print("Horizon tests: ",checks," checks, failures=",errors)
 quit(mini(1,errors))

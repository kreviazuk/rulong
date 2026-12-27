extends "res://tools/bay32/traffic/street.gd"

const Flow=preload("res://scripts/features/bay32/traffic/rules/flow.gd")
const TYPES=["Cars","Trucks","Buses"]
const HALF=[2.1,2.7,3.25]
var output=""

func run():
 if not boot():return
 if visual:
  var size=DisplayServer.window_get_size()
  output="user://traffic/%dx%d/"%[size.x,size.y]
  check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))==OK,"screenshot directory")
  print("Traffic captures ",ProjectSettings.globalize_path(output))
 _flow_cycle()
 _scene()
 _interrupt()
 _street_clock()
 await _bridge()
 await _port()
 await _pier()
 await _language()
 _restore()
 for level in [0,2]:
  var old=f.stage
  rebuild(level)
  await _flush()
  check(not is_instance_valid(old),"previous coast stage freed")
  _scene()
  select_view(0)
  await _measure("wheel_q"+str(level))
  select_view(2)
  await _snap("port_q"+str(level))
 var previous=layer.root
 reenter()
 await _flush()
 check(not is_instance_valid(previous),"old root gone after re-entry")
 _scene()
 _restore()
 check(checks>=110,"all sections completed")
 await finish("Bay32 traffic")

# Sample the complete common period at 10 Hz, including both hidden wraps.
# These bounds come from the bridge geometry, independently of its renderer.
func _flow_cycle():
 var flow=Flow.new()
 flow.reset()
 var start=flow.cars.duplicate(true)
 check(start.size()==15,"stable vehicle pool")
 var valid=true
 var both=true
 var gap=INF
 var wraps=0
 var fades=0
 var axis=Vector3(cos(deg_to_rad(7.)),0,sin(deg_to_rad(7.)))
 var normal=axis.cross(Vector3.UP)
 for i in 1400:
  var counts=[0,0]
  for car in flow.cars:
   var last=start[car.id]
   var delta=(car.u-last.u)*car.dir
   if delta< -100.:
    valid=valid and car.fade==0. and last.fade==0.
    wraps+=1
   elif i>0:
    valid=valid and delta>.62 and delta<.87
   last.u=car.u
   last.fade=car.fade
   valid=valid and car.speed>6.3 and car.speed<8.7 and car.dir in [-1,1]
   valid=valid and is_equal_approx(car.v,car.dir*1.55) and car.pose.basis.x.dot(axis)*car.dir>.9999
   var expected=Vector3(-75,9.09,176)+axis*car.u+normal*car.v
   valid=valid and car.pose.origin.distance_to(expected)<.0001 and car.pose.basis.y==Vector3.UP
   if absf(car.u)<=61.15:valid=valid and car.fade==1.
   if car.fade>0.:
    counts[int(car.dir>0)]+=1
    valid=valid and absf(car.u)+HALF[car.kind]<66.25
    if car.fade<1.:fades+=1
   for other in flow.cars:
    if car.id<=other.id or car.dir!=other.dir:continue
    gap=minf(gap,absf(other.u-car.u)-HALF[other.kind]-HALF[car.kind])
  both=both and counts.min()>=4
  flow.advance(.1)
 check(both and valid,"both lanes, tyre height, travel, clearance and anchor fades")
 check(gap>3. and wraps==113 and fades>0,"bumper gap, all hidden wraps, gradual fade")
 print("Traffic: 140 s / 1400 samples, min conservative gap=",gap," m, wraps=",wraps,", fading samples=",fades)
 var reference=Flow.new()
 reference.reset()
 for car in flow.cars:
  check(car.pose.is_equal_approx(reference.cars[car.id].pose),"periodic pose "+str(car.id))

func _scene():
 var s=f.stage
 var h=s.get_node("CoastHorizon")
 check(layer.root.get_parent()==s and h.get_child_count()==original_count,"sibling layer")
 check(s.find_children("Bay32Traffic*","Node3D",true,false).size()==1,"one layer")
 check(layer.root.find_children("*","CollisionObject3D",true,false).is_empty(),"no remote collision")
 check(f.guide.NAMES.size()==33 and s.district.buildings.size()==70,"original stops and buildings")
 check(layer.quality==f.quality and (s.reflection==null)==(f.quality==0),"quality and water reflection")
 check(h.get_node("East").material_override==layer.lights.material and layer.lights.material!=east_source,"local East material")
 check(h.get_node("South").material_override==south_source and h.get_node("West").material_override==east_source,"no shared mutation")
 check(h.get_node("Rotor0").material_override.get_shader_parameter("spin"),"wind farms still rotate")
 check(h.get_node("FerryClock").multimesh==s.horizon.clock and s.horizon.last_minute==minutes,"original clock")
 for batch in layer.root.find_children("*","GeometryInstance3D",true,false):
  check((batch.layers&1)==0 and (s.cam.cull_mask&batch.layers)!=0 and batch.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"main lens only, no shadows "+batch.name)
 for i in TYPES.size():
  var mesh=layer.bridge.get_node(TYPES[i]).multimesh.mesh
  var box=mesh.get_aabb()
  check(absf(box.position.y)<.001 and box.end.y<6.81,"tyres and overhead crossbeam "+TYPES[i])
  # Narrowest opening is between tower bases. Hangers start further out.
  check(maxf(absf(box.position.z),box.end.z)+1.55<3.15 and maxf(absf(box.position.x),box.end.x)<=HALF[i],"clear tower legs and hangers "+TYPES[i])
  var contacts={}
  for point in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
   if absf(point.y)<.001:contacts[Vector2(signf(point.x),signf(point.z))]=true
  check(contacts.size()==4,"four contact patches "+TYPES[i])

func _interrupt():
 var s=f.stage
 select_view(0)
 step(.1)
 var first=layer.elapsed
 var pose=layer.flow.cars[1].pose
 var signals=layer.lights.material.get_shader_parameter("signals")
 touch(3,g.view*.5,true)
 check(g.tap_id==3,"street gesture starts")
 g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 layer.root.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 check(g.tap_id==-1,"application pause cancels gesture")
 layer.tick(g,f,1.)
 layer.root.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 layer.root.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 layer.tick(g,f,1.)
 layer.root.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 paused=true
 layer.tick(g,f,1.)
 paused=false
 s.set_rendering(false)
 layer.tick(g,f,1.)
 s.set_rendering(true)
 f.menu(g)
 layer.tick(g,f,1.)
 f.show(g,"photo")
 check(first==layer.elapsed and pose==layer.flow.cars[1].pose and signals==layer.lights.material.get_shader_parameter("signals"),"paused clocks, no movement while hidden")
 step(.1)
 check(is_equal_approx(layer.elapsed,first+.1) and pose!=layer.flow.cars[1].pose,"resume without catch-up")
 pan.x=PI
 step(.4)
 check(not layer.bridge.visible,"behind the camera")
 pan.x=0.
 step(.1)
 var reference=Flow.new()
 reference.reset()
 reference.advance(layer.elapsed)
 check(layer.bridge.visible and layer.flow.cars[1].pose.is_equal_approx(reference.cars[1].pose),"correct phase on turning back")

func _street_clock():
 # Use the game's clock, weather and walk mode, without fixture light overrides.
 select_view(2)
 f.show(g,"walk")
 var s=f.stage
 var previous=Vector4.ZERO
 # Skip the optional 19:00-22:00 newspaper outage. Test it separately at the port.
 for sample in [[1019,0],[1030,1],[1070,2],[1110,3],[1139,4],[1325,4],
   [359,4],[365,4],[376,3],[388,2],[400,1],[405,0]]:
  var minute=sample[0]
  g.s.time=minute
  f.sync_light(g)
  s.update(.02,f.point,f.heading,false,true)
  layer.tick(g,f,.02)
  var rooms=layer.lights.material.get_shader_parameter("rooms")
  var count=0
  var ordered=true
  for i in 4:
   if rooms[i]>0.:count+=1
   if minute>1000:ordered=ordered and rooms[i]>=previous[i]
   else:ordered=ordered and rooms[i]<=previous[i]
  check(ordered and count==sample[1],"window groups in walking mode at "+str(minute))
  if minute==1325:check(rooms==Vector4.ONE,"all four groups at night")
  var arm=s.horizon.clock.get_instance_transform(1) if visual else s.horizon.hand_pose(1)
  var angle=TAU*minute/60.
  var expected=Vector3(0,cos(angle),sin(angle))
  check(s.horizon.last_minute==minute and arm.basis.y.normalized().distance_to(expected)<.001,"clock minute hand at "+str(minute))
  previous=rooms
 f.show(g,"photo")

func _bridge():
 select_view(0)
 set_sky(1268)
 check(f.stage.cam.position.y>18. and layer.bridge.visible,"actual moving gondola")
 await _measure("wheel_night")
 var start=f.stage.cam.position
 for i in 45:step(1./30.)
 check(f.stage.cam.position.distance_to(start)>.5,"camera tracks moving gondola")
 await _snap("wheel_later")
 select_view(1)
 check(f.stage.can_stand(f.point,f.heading) and layer.bridge.visible,"quay view")
 await _snap("quay")
 select_view(3)
 check(f.stage.can_stand(f.point,f.heading) and layer.bridge.visible,"avenue view")
 await _snap("avenue")
 select_view(4)
 set_sky(630)
 check(layer.dusk==0. and not layer.bridge.get_node("LightPools").visible,"day without light pools")
 await _snap("deck_day")
 set_sky(1268,1)
 check(layer.weather>0. and layer.bridge.get_node("LightPools").visible and layer.lights.cables.visible,"wet lit bridge")
 await _snap("deck_rain")
 set_sky(1268,0,true)
 check(not layer.lights.cables.visible and layer.bridge.get_node("LightPools").visible,"outage leaves battery lamps")
 set_sky(1268)
 await _snap("deck_night")
 if not visual:return
 # The headless dummy renderer does not store MultiMesh instance transforms.
 var indices=[0,0,0]
 var pools=layer.bridge.get_node("LightPools").multimesh
 for car in layer.flow.cars:
  var batch=layer.bridge.get_node(TYPES[car.kind]).multimesh
  var index=indices[car.kind]
  indices[car.kind]+=1
  check(batch.get_instance_transform(index).is_equal_approx(car.pose) and pools.get_instance_transform(car.id).is_equal_approx(car.pose),"uploaded vehicle and moving lamps "+str(car.id))
  check(absf(batch.get_instance_custom_data(index).a-car.fade)<.005,"uploaded fade "+str(car.id))

func _port():
 select_view(2)
 check(f.stage.can_stand(f.point,f.heading) and not layer.bridge.visible,"overlook at arcade")
 var mat=layer.lights.material
 set_sky(630)
 check(not layer.city.visible and mat.get_shader_parameter("rooms")==Vector4.ZERO,"unlit in daylight")
 var levels=[]
 for time_of_day in [1030,1095,1155]:
  set_sky(time_of_day)
  var rooms=mat.get_shader_parameter("rooms")
  levels.append(rooms)
  check(layer.city.visible and mat.get_shader_parameter("hour")==1,"twilight "+str(time_of_day))
  await _snap("dusk_"+str(time_of_day))
 check(levels[0].length()<levels[1].length() and levels[1].length()<levels[2].length(),"sunset progression")
 check(levels[1].x!=levels[1].w,"staggered groups")
 print("Traffic: 17:10 / 18:15 / 19:15 windows ",levels)
 set_sky(1268)
 var beacon=mat.get_shader_parameter("signals")
 step(.72)
 check(beacon!=mat.get_shader_parameter("signals") and beacon.length()>0.,"beacon pulse")
 check(layer.lights.halo.visible,"port halos")
 await _snap("port")
 set_sky(1268,0,true)
 check(mat.get_shader_parameter("blackout") and not layer.powered and not layer.city.visible,"outage")
 check(mat.get_shader_parameter("signals")==Vector4.ZERO and mat.get_shader_parameter("rooms")==Vector4.ZERO,"no grid lighting")
 await _snap("outage")
 set_sky(1268,2)
 check(mat.get_shader_parameter("weather")==2 and mat.get_shader_parameter("rooms").length()>0.,"power restored through snow")
 await _snap("restored_snow")
 set_sky(1268)
 check(layer.powered and layer.city.visible and mat.get_shader_parameter("sun_dir").is_equal_approx(f.stage.sun.basis.z),"restored")
 await _measure("port_restored")

func _pier():
 select_view(5)
 var cam=f.stage.cam
 var frame=cam.global_transform
 for p in [Vector3(221,33.62,-29),Vector3(200.64,3.5,-.6),Vector3(200.64,3.5,2.6)]:
  check(cam.is_position_in_frustum(p),"clock and pier in frame "+str(p))
 var mat=layer.lights.material
 layer.tick(g,f,fposmod(-layer.elapsed,6.4))
 var dim=mat.get_shader_parameter("signals").z
 await _snap("pier_dim")
 layer.tick(g,f,3.2)
 var bright=mat.get_shader_parameter("signals").z
 check(bright>dim+.8 and cam.global_transform==frame,"pier pulse after 3.2 seconds without camera movement")
 print("Traffic pier z=1: ",dim," -> ",bright)
 await _snap("pier_bright")
 select_view(2)

func _language():
 var before=g.s.duplicate(true)
 f.menu(g)
 check(not g.language.chinese and g.language.display("Town Map")=="Town Map","English")
 await _snap("en",true)
 var targets=g.hitboxes.duplicate(true)
 f.command(g,"language")
 check(g.language.chinese and g.language.display("Town Map")!="Town Map","Chinese")
 await _snap("zh",true)
 if visual:check(not targets.is_empty() and targets==g.hitboxes,"same translated targets")
 f.command(g,"language")
 f.show(g,"photo")
 check(g.s==before and g.language.path=="","in-memory toggle only")

func _restore():
 var stage=f.stage
 var old=layer.root
 var cars=stage.traffic.cars.duplicate()
 var state=g.s.duplicate(true)
 var point=f.point
 layer.tick(g,f,.05)
 layer.release()
 layer.release()
 layer.tick(g,f,.1)
 check(not is_instance_valid(old) and not stage.has_node("Bay32Traffic"),"release is final and idempotent")
 var h=stage.get_node("CoastHorizon")
 check(h.get_child_count()==original_count and h.get_node("East").material_override==east_source and h.get_node("South").material_override==south_source,"source restored")
 check(g.s==state and point==f.point and stage.traffic.cars==cars,"no gameplay state or road changes")

func _flush():
 for i in (3 if visual else 1):
  await process_frame
  if visual:RenderingServer.force_draw(false)
 if is_instance_valid(layer.root):layer.root.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)

func _snap(label,include_ui=false):
 if not visual:return
 await _flush()
 var viewport=root if include_ui else f.stage.viewport
 var image=viewport.get_texture().get_image()
 check(image and not image.is_empty() and image.save_png(output+label+".png")==OK,label)

func _stats(s):
 var visible=Viewport.RENDER_INFO_TYPE_VISIBLE
 var draws=Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME
 var triangles=Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME
 return Vector4i(s.viewport.get_render_info(visible,draws),s.viewport.get_render_info(visible,triangles),
  s.reflection.get_render_info(visible,draws) if s.reflection else 0,
  s.reflection.get_render_info(visible,triangles) if s.reflection else 0)

func _measure(label):
 var s=f.stage
 if f.quality==0:check(not layer.lights.cables.visible and not layer.lights.halo.visible,"low detail glows disabled")
 if not visual:return
 # Same camera, same frame of the street; measure an actual detach/reattach.
 layer.release()
 await _flush()
 var base=_stats(s)
 layer.attach(g,f)
 await _snap(label)
 var current=_stats(s)
 print("Traffic ",label," main draws/primitives, mirror draws/primitives: ",base," -> ",current)
 check(current.x>base.x and current.y>base.y,"visible additions "+label)
 check(current.z==base.z and current.w==base.w,"no extra mirror geometry "+label)

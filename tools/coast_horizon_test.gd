extends "res://tools/coast_test.gd"

# Capture the playable camera (including the street lens), never a separate mock scene.
const VIEWS=[
 ["north",-7.9,-80.,.23,-.045,0,"Clear"],
 ["west",-118.,-34.,PI*.5,.04,0,"Clear"],
 ["east",142.5,-26.,-PI*.5,-.048,0,"Clear"],
 ["south",-63.,52.,PI-.09,.01,0,"Clear"],
 ["bridge",-54.,5.,PI,-.04,0,"Clear"],
 ["headland",-53.,-11.,PI*.69,.015,1,"Clear"],
 ["summit",-135.,-167.,-2.31,.22,0,"Clear"],
 ["avenue",.0,14.,PI,.08,0,"Clear"],
 ["channel",-119.,-40.,PI*.54,.05,1,"Clear"],
 ["harbour",-63.,52.,PI-.09,.02,2,"Clear"],
 ["skyline",143.8,-25.9,-PI*.48,-.047,2,"Light rain"],
 ["wind",-43.,50.,-PI+.19,.025,1,"Clear"],
 ["strait",-28.,49.,PI-.26,.065,0,"Clear"],
 ["arcade",118.,-25.,-PI*.5,-.017,1,"Clear"],
 ["bank",142.,-90.,-.29,.0,0,"Clear"],
 ["island",-124.,-14.,PI*.53,.014,0,"Clear"],
 ["snow",-7.8,-77.,.20,-.027,0,"Light snow"],
 ["cafe",9.,1.,PI*.44,.018,0,"Clear"]
]
const PARTS=["West","South","East","Foothills","Peaks","Rotor0","Rotor1","Rotor2"]
const EDGES=[
 [Vector2(-155,-134),Vector2.LEFT],
 [Vector2(-62,49),Vector2.DOWN],
 [Vector2(142,-26),Vector2.RIGHT],
 [Vector2(-109,-181),Vector2.UP]
]

var output_dir=""

func run():
 var args=OS.get_cmdline_user_args()
 visual="--visual" in args
 if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name()=="headless"):
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 f=g.venues.coast
 check(g.testing and not g.sim.local and not g.slots,"test game")
 if visual:
  var size=DisplayServer.window_get_size()
  output_dir=OS.get_environment("HOME").path_join("coast_horizon/%dx%d"%[size.x,size.y])
  check(DirAccess.make_dir_recursive_absolute(output_dir)==OK,"create capture directory")
  for shot in VIEWS:await capture(f.stage,shot)
 _inspect(f.stage,1)
 _edges(f.stage)
 for level in [0,2]:
  var old=f.stage.get_node_or_null("CoastHorizon")
  f.quality=level
  f.rebuild(g)
  await process_frame
  check(not is_instance_valid(old),"previous horizon released")
  _inspect(f.stage,level)
  if visual:
   var shot=VIEWS[3].duplicate()
   shot[0]="low" if level==0 else "high"
   await capture(f.stage,shot)
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Coast horizon: ",checks," checks, failures=",failed)
 quit(mini(failed,1))

func _inspect(s,level):
 var group=s.get_node_or_null("CoastHorizon")
 check(s.quality==level and group is Node3D and s.find_children("CoastHorizon*","Node3D",true,false).size()==1,"one horizon at quality "+str(level))
 if not group:return
 check(group.find_children("*","MeshInstance3D",true,false).size()==PARTS.size(),"one mesh per batch")
 check(group.find_children("*","CollisionObject3D",true,false).is_empty(),"no horizon physics")
 check(f.guide.NAMES.size()==33,"no new navigation stops")
 check(s.has_node("ClockOverlook") and s.district.buildings.size()==70,"arcade street overlook keeps all buildings")
 var clock=group.get_node("FerryClock").multimesh
 check(clock.instance_count==6 and s.horizon.last_minute==int(g.s.time),"clock reads town time")
 for t in [0,195,540,720]:
  s.horizon.set_time(t)
  for i in clock.instance_count:
   # The headless dummy renderer returns identity on MultiMesh readback.
   # Use actual GPU instance data in both OpenGL passes.
   var arm=clock.get_instance_transform(i) if visual else s.horizon.hand_pose(i)
   var dial=Vector3(221.,26.55*.72,-29.)
   var start=arm.origin-arm.basis.y*.5
   check(absf(start.distance_to(dial)-(3.76+.13*(i%2)))<.01,"clock hand pivot")
   var normal=[Vector3.LEFT,Vector3.FORWARD,Vector3.BACK][i/2]
   var angle=TAU*t/(720. if i%2==0 else 60.)
   var expected=Vector3.UP*cos(angle)+Vector3.UP.cross(normal)*sin(angle)
   check(arm.basis.y.normalized().distance_to(expected)<.001,"clockwise on each face")
 s.horizon.set_time(g.s.time)
 if level==0:
  check(s.reflection==null,"no mirror at low quality")
 else:
  check(s.mirror.cull_mask==1,"exclude high ridges from the mirror")
  check(s.lens_filter.get_shader_parameter("clip_m")==Vector2(s.cam.near,s.cam.far),"street lens depth matches camera")
  s.orbit=0.
  s.elevation=.08
  s.zoom=7.
  s.update(.05,s.district.bay.highlands.SUMMIT,0.,false,true)
  check(s.mirror.far<153. if level==1 else s.mirror.far==300.,"summit reflection distance")
  s.update(.05,Vector2(-63,52),0.,false,true)
  check(s.mirror.far>=210.,"pier reflection distance")
 var materials=[]
 var rotors={}
 for key in PARTS:
  var part=group.get_node_or_null(key)
  check(part is MeshInstance3D and part.mesh and part.mesh.get_surface_count()>0,key+" geometry")
  if not (part is MeshInstance3D and part.mesh):continue
  var layer=4 if key in ["Foothills","Peaks"] else 1
  check(part.layers==layer and (s.cam.cull_mask&layer)!=0 and part.is_visible_in_tree(),key+" camera layer")
  check(part.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,key+" shadow disabled")
  if key.begins_with("Rotor"):rotors[part]=part.global_transform
  for i in part.mesh.get_surface_count():
   var mat=part.get_active_material(i)
   check(mat is ShaderMaterial and mat.shader!=null,key+" shader")
   if mat is ShaderMaterial and mat not in materials:materials.append(mat)
   var vertices=part.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
   var world=part.global_transform
   var outside=not vertices.is_empty()
   for v in vertices:
    var p=world*v
    if not p.is_finite() or (p.x>=-163. and p.x<=148. and p.z>=-190. and p.z<=58.):
     outside=false
     printerr(key," invalid scenery vertex ",p)
     break
   check(outside,key+" outside the playable area")
 for state in [[1,"Cloudy",false],[2,"Light rain",false],[2,"Light rain",true],[2,"Light rain",false],[0,"Light snow",false],[0,"Clear",false]]:
  s.weather_light(state[0],state[1],1,state[2])
  s.update(.05,f.point,f.heading,false,true)
  for mat in materials:
   check(mat.get_shader_parameter("hour")==state[0] and mat.get_shader_parameter("weather")==s.front and mat.get_shader_parameter("blackout")==state[2],"horizon light "+str(state))
 for rotor in rotors:
  check(rotor.global_transform==rotors[rotor],"shader-only rotation "+str(rotor.name))

# Hold the stick outward from a reachable point, then probe beyond the shore.
func _edges(s):
 for style in ["walk","run","bike"]:
  s.travel=style
  s.family.set_travel(style)
  for edge in EDGES:
   var start=edge[0]
   var direction=edge[1]
   var heading=atan2(-direction.x,-direction.y)
   var beyond=start+direction*12.
   var label=style+" toward "+str(beyond)
   check(s.can_stand(start,heading),label+" reachable approach")
   check(not s.district.contains(beyond) and not s.can_stand(beyond,heading),label+" inaccessible scenery")
   var pos=start
   for i in 100:pos=s.walk(pos,heading,direction.rotated(s.angle),.05)[0]
   check(pos.distance_to(start)>.5 and pos.distance_to(start)<12. and s.district.contains(pos),label+" stopped at bank")
 s.travel="walk"
 s.family.set_travel("walk")

func capture(s,shot):
 var pt=Vector2(shot[1],shot[2])
 check(s.can_stand(pt,shot[3]),shot[0]+" playable viewpoint")
 s.weather_light(shot[5],shot[6],1)
 s.horizon.set_time([610,1095,1268][shot[5]])
 s.orbit=shot[3]
 s.elevation=shot[4]
 s.zoom=8.
 for i in 5:s.update(.05,pt,s.orbit,false,true)
 for i in 3:
  await process_frame
  RenderingServer.force_draw(false)
 var image=s.viewport.get_texture().get_image()
 s.horizon.set_time(g.s.time)
 var path=output_dir.path_join(shot[0]+".png")
 check(image.save_png(path)==OK,shot[0])
 check(image.save_jpg(path.get_basename()+".jpg",.94)==OK,shot[0]+" jpg")
 print(shot[0]," legal=",s.can_stand(pt,shot[3])," draws=",s.viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," triangles=",s.viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))

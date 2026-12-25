extends "res://scripts/features/coast_neighbor_portrait.gd"

# A fixed lens keeps both faces in the same place as the conversation advances.
# The sea is painted at infinity. The tide line, shells and feet share a 3D floor.
const Beach=preload("res://scripts/features/decor_room.gd")
const SUNSET="""
shader_type spatial;
render_mode unshaded, cull_disabled;

float cloud(vec2 p, vec2 center, vec2 size){
 vec2 q=(p-center)/size;
 float a=length(q);
 float b=length((q-vec2(-.32,-.47))*vec2(2.24,.81));
 float c=length((q-vec2(.43,-.28))*vec2(2.06,1.12));
 return 1.-smoothstep(.83,1.06,min(a,min(b,c)));
}
float gull(vec2 p, vec2 center, float size){
 vec2 q=(p-center)/size;
 float wing=abs(q.x)-.65;
 return (1.-smoothstep(.048,.145,abs(q.y-.66*wing*wing+.24)))*(1.-smoothstep(.83,1.,abs(q.x)));
}
void fragment(){
 vec2 p=UV;
 float x=p.x-.5;
 float h=p.y-.247;
 vec3 c;
 if(h<0.){
  c=mix(vec3(.65,.52,.78),vec3(1.,.596,.58),smoothstep(-.34,-.076,h));
  c=mix(c,vec3(1.,.82,.58),smoothstep(-.105,.0,h));
  float mist=cloud(p,vec2(.078,.066),vec2(.158,.016))
            +cloud(p,vec2(.819,.102),vec2(.143,.014))
            +cloud(p,vec2(.995,.048),vec2(.108,.021))
            +cloud(p,vec2(.264,.151),vec2(.104,.007));
  c=mix(c,vec3(1.,.815,.692),.62*min(mist,1.));
  float d=length(vec2(1.039*x,p.y-.138));
  c=mix(c,vec3(1.,.768,.44),.86*(1.-smoothstep(.048,.305,d)));
  c=mix(c,vec3(1.,.911,.61),.80*(1.-smoothstep(.068,.103,d)));
  c=mix(c,vec3(1.,.986,.817),1.-smoothstep(.066,.069,d));
  float cape=max(0.,abs(x)-.27)*(.182+.058*sin(x*41.)+.025*cos(x*97.));
  c=mix(c,vec3(.669,.502,.656),.63*smoothstep(-.003,.0,h+cape));
  float birds=gull(p,vec2(.654,.089),.022)+gull(p,vec2(.706,.062),.015)+gull(p,vec2(.732,.083),.010);
  c=mix(c,vec3(.478,.269,.410),.76*birds);
 }else{
  float t=TIME*.64;
  float y=sqrt(h);
  float swell=sin(92.*y+1.8*sin(16.*x+t)-1.7*t);
  float ripple=sin(209.*y+3.*sin(24.*x+8.*h-t)+1.6*sin(53.*x+t)-t);
  float glitter=swell*.5+ripple*.5;
  c=mix(vec3(.668,.527,.730),vec3(.278,.705,.794),smoothstep(0.,.245,h));
  c=mix(c,vec3(.592,.884,.814),smoothstep(.24,.50,h));
  c+=vec3(.041,.062,.056)*glitter;
  float reflection=abs(x+.024*ripple);
  c=mix(c,vec3(.994,.642,.555),.82*(1.-smoothstep(.03,.34,reflection)));
  c=mix(c,vec3(1.,.895,.608),1.-smoothstep(.034,.126,reflection+.067*glitter));
  c=mix(c,vec3(1.,.978,.835),.86*smoothstep(.65,.91,glitter));
  c=mix(c,vec3(1.,.896,.773),.75*(1.-smoothstep(0.,.007,h)));
 }
 ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
}
"""
const SAND="""
shader_type spatial;
render_mode unshaded;
uniform bool photo=false;
varying vec2 beach;
void vertex(){ beach=(MODEL_MATRIX*vec4(VERTEX,1.)).xz; }
float shade(vec2 p, vec2 size){ return 1.-smoothstep(.18,1.,length(p/size)); }
void fragment(){
 vec2 p=beach;
 float tide=p.y+2.55+.124*sin(3.63*p.x+TIME*.81)+.126*cos(1.23*p.x-TIME*.94)+.043*sin(13.*p.x);
 if(tide<0.) discard;
 vec3 c=mix(vec3(.976,.704,.575),vec3(1.,.896,.749),smoothstep(.13,.83,tide));
 c=mix(c,vec3(1.,.982,.870),1.-smoothstep(.06,.15,tide));
 c+=.046*(fract(52.982*fract(dot(floor(p*171.),vec2(.06711,.00584))))-.5);
 vec2 shoe=vec2(abs(p.x)-(photo?.442:.486),p.y);
 float soft=shade(shoe-vec2(.046,.082),vec2(.466,.302));
 float contact=shade(shoe,vec2(.253,.199));
 float shells=shade(p-vec2(-.846,.054),vec2(.21,.145))+shade(p-vec2(.84,.08),vec2(.184,.186));
 c=mix(c,vec3(.594,.298,.363),.30*soft+.37*contact+.39*shells);
 if(photo){
  vec2 q=p*vec2(7.,4.7);
  q.y+=.59*sqrt(abs(q.x));
  float line=length(q)-.88;
  c+=.106*(1.-smoothstep(.0,.105,abs(line-.115)));
  c=mix(c,vec3(.773,.402,.302),.76*(1.-smoothstep(.042,.119,abs(line))));
 }
 ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
}
"""
var sailboat
var sand

func release():
 sailboat=null
 sand=null
 super.release()

func compose(g,_place_name:String,person_id:int,_item:String="",celebrate:bool=false):
 if person_id<1 or person_id==16 or person_id>20:
  release()
  return
 if not is_instance_valid(viewport):_build(g)
 if resident!=person_id:
  if guest!=null:
   guest.node.visible=false
   guest.node.queue_free()
  guest=_person(g,person_id)
  resident=person_id
 stage_place="beach"
 happy=celebrate
 sand.set_shader_parameter("photo",happy)
 moment=0.
 accumulator=0.
 _pose()

func _paint(parent,mesh,pos,code):
 var surface=MeshInstance3D.new()
 surface.mesh=mesh
 surface.position=pos
 surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var mat=ShaderMaterial.new()
 mat.shader=Shader.new()
 mat.shader.code=code
 surface.material_override=mat
 parent.add_child(surface)
 return mat

func _build(g):
 viewport=SubViewport.new()
 viewport.size=Vector2i(WIDTH,HEIGHT)
 viewport.own_world_3d=true
 viewport.msaa_3d=Viewport.MSAA_2X
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
 g.add_child(viewport)
 scene=Beach.new()
 viewport.add_child(scene)
 scene._primitives()
 camera=scene.camera
 viewport.add_child(camera)
 camera.fov=32.
 camera.near=.05
 camera.far=25.
 camera.current=true
 camera.position=Vector3(0,1.62,4.)
 camera.look_at(Vector3(0,1.04,0))
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("ffc587")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("fff3f1")
 env.ambient_light_energy=.55
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 camera.environment=env
 for spec in [[-37,-27,"fff0dc",.39],[-22,162,"ffbb79",.46]]:
  var light=DirectionalLight3D.new()
  light.rotation_degrees=Vector3(spec[0],spec[1],0)
  light.light_color=Color(spec[2])
  light.light_energy=spec[3]
  viewport.add_child(light)
 var sky=QuadMesh.new()
 var height=40.*tan(deg_to_rad(camera.fov*.5))
 sky.size=Vector2(height*WIDTH/HEIGHT,height)
 _paint(camera,sky,Vector3(0,0,-20.),SUNSET)
 var floor_mesh=PlaneMesh.new()
 floor_mesh.size=Vector2(8,5)
 sand=_paint(scene,floor_mesh,Vector3(0,0,-.8),SAND)
 _boat()
 _shore()
 alex=_person(g,0)

func _boat():
 sailboat=Node3D.new()
 camera.add_child(sailboat)
 _shape(sailboat,2,Vector3(0,-.053,0),Vector3(.382,.016,.072),"ffe2b4",true)
 _shape(sailboat,2,Vector3.ZERO,Vector3(.30,.062,.085),"8a4a54",true)
 _shape(sailboat,0,Vector3(0,.037,.01),Vector3(.556,.031,.13),"ffb677",true)
 _shape(sailboat,0,Vector3(.021,.366,0),Vector3(.015,.659,.012),"955366",true)
 # Two swept sails and a pennant share a surface.
 var cloth=SurfaceTool.new()
 cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
 for panel in [
  ["fff7d8",Vector2(.001,.615),Vector2(-.268,.102),Vector2(.001,.122)],
  ["ffd3b0",Vector2(.039,.528),Vector2(.039,.103),Vector2(.256,.094)],
  ["e34b60",Vector2(.027,.695),Vector2(.027,.61),Vector2(.19,.659)]]:
  cloth.set_color(Color(panel[0]))
  for i in [1,2,3]:cloth.add_vertex(Vector3(panel[i].x,panel[i].y,.02))
 var flag=MeshInstance3D.new()
 flag.mesh=cloth.commit()
 var mat=StandardMaterial3D.new()
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.vertex_color_use_as_albedo=true
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 flag.material_override=mat
 sailboat.add_child(flag)

func _shore():
 # Batch the scallop ribs, starfish arms, grains and stones into one mesh.
 for i in 9:
  var a=(i-4)*.262
  var r=.119-.018*absf(a)
  scene.oval(-.847+.087*sin(a),.021+.031*cos(a),.117-.065*cos(a),.029,.025,r,
   "fff0c8" if i%2==0 else "ffa789",0,-rad_to_deg(a),23)
 scene.oval(-.847,.023,.14,.057,.026,.037,"ffd9ac")
 for i in 5:
  var a=i*TAU/5.+.32
  scene.oval(.84+.073*sin(a),.023,.08+.073*cos(a),.044,.031,.108,"ff7151",0,rad_to_deg(a))
  for j in 3:
   var r=.054+.035*j
   scene.oval(.84+r*sin(a),.054-.004*j,.08+r*cos(a),.009,.006,.009,"ffdf90")
 scene.oval(.84,.033,.08,.069,.036,.069,"ff9762")
 for i in 33:
  var x=1.24*sin(i*37.92)
  var z=-.39-.94*cos(i*.767)*cos(i*.767)
  var r=.009+.004*(i%5)
  scene.oval(x,.004,z,r,r*.51,r*.72,["e9a76f","f9dbb8","fff5d8","e78a74"][i%4])
 var shore=MeshInstance3D.new()
 shore.mesh=scene._mesh()
 scene.add_child(shore)

func _date_actor(person,side,speaking):
 _actor(person,side,speaking)
 var t=moment
 var turn=sin(t*1.73+side)
 var body=person.node
 body.position=Vector3(side*(.442 if happy else .486),.002,0)
 body.rotation.y=PI-side*((.102 if happy else .354)+.032*turn)
 var actor=person.actor
 var head=actor.bone[Motion.HEAD]
 var tilt=side*(.058 if happy else .019)*(.86+.14*turn)
 var pose=actor.rig.get_bone_pose_rotation(head)
 actor.rig.set_bone_pose_rotation(head,pose*Quaternion(Vector3.FORWARD,tilt))

func _pose():
 var chat=0. if happy else smoothstep(-.34,.34,cos(moment*1.84))
 _date_actor(alex,-1,0. if happy else 1.-chat)
 _date_actor(guest,1,chat)
 sailboat.position=Vector3(-2.512+.054*sin(moment*.42),1.361+.013*sin(moment*1.63),-10.)
 sailboat.rotation.z=.038*sin(moment*1.36)
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

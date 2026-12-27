extends RefCounted

const Flight=preload("../rules/flight.gd")
const Wake=preload("wake.gd")
const Batch=preload("res://scripts/features/coast_batch.gd")
const GLOW=preload("res://assets/coast/bay32/air/feedback/flares.gdshader")
const CONTACT=preload("res://assets/coast/bay32/air/feedback/contact.gdshader")
const CORNERS=[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]
var trail_points=0
var _clock=0.
var _plane:Node3D
var _strip:MeshInstance3D
var _markers:MultiMeshInstance3D
var _shadow:MeshInstance3D
var _nav:ShaderMaterial
var _wake
var _airport_range=0.

func _geometry(node,parent,title):
 node.name=title
 node.layers=4
 node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(node)

func _lamp(surface,at,kind,radius):
 for uv in CORNERS:
  surface.set_uv(uv)
  surface.set_uv2(Vector2(kind,radius))
  surface.add_vertex(at)

func _lights(surface,parent,title,distance):
 var lights=MeshInstance3D.new()
 lights.mesh=surface.commit()
 var mat=ShaderMaterial.new()
 mat.shader=GLOW
 # Composite transparent lights and contact after the priority 126 street lens.
 mat.render_priority=127
 mat.set_shader_parameter("range_m",distance)
 lights.material_override=mat
 lights.extra_cull_margin=1.6
 _geometry(lights,parent,title)
 return lights

func _apron(parent):
 var trim=Batch.new()
 var strip=SurfaceTool.new()
 strip.begin(Mesh.PRIMITIVE_TRIANGLES)
 var origin=Vector3(Flight.STRIP_X,0.,-34.)
 # Follow the actual taxi radii. Stop the painted
 # lines at the white runway edge; leave the original centreline clear.
 for outbound in [true,false]:
  var length=Flight.TAXI_OUT if outbound else Flight.TAXI_IN
  var n=ceili(length/.48)
  var a=Flight.taxi_point(outbound,0.)-origin
  for i in range(1,n+1):
   var b=Flight.taxi_point(outbound,length*i/n)-origin
   if minf(a.x,b.x)>4.47:
    var middle=a.lerp(b,.5)
    var turn=Basis(Vector3.UP,atan2(b.x-a.x,b.z-a.z))
    var width=a.distance_to(b)+.022
    trim._piece(middle+Vector3.UP*.005,Vector3(.174,.009,width),"544334",turn)
    trim._piece(middle+Vector3.UP*.012,Vector3(.09,.008,width),"f7bf47",turn)
    if i%4==0:
     for side in [-1.,1.]:
      var p=middle+turn.x*side*1.96
      if p.x<4.7:continue
      trim._piece(p+Vector3.UP*.047,Vector3(.21,.095,.21),"3c4855",turn)
      trim._piece(p+Vector3.UP*.117,Vector3(.123,.054,.123),"7cc5ea",turn)
      _lamp(strip,p+Vector3.UP*.15,6,.255)
   a=b
 # Low threshold bars and the centre lead-in line fit on the south shore.
 for side in [-1.,1.]:
  for i in 5:
   var p=Vector3(side*(.71+i*.79),.19,29.94)
   trim._piece(p,Vector3(.43,.08,.22),"354450")
   trim._piece(p+Vector3.UP*.058,Vector3(.28,.044,.098),"eafbec")
   _lamp(strip,p+Vector3.UP*.09,7,.37)
 for i in 4:
  var z=30.47+i*.99
  for j in range(-1,2):
   var p=Vector3(.56*j,.203,z)
   trim._piece(p,Vector3(.228,.096,.216),"293a46")
   trim._piece(p+Vector3.UP*.069,Vector3(.144,.064,.139),"ffedc8")
   _lamp(strip,p+Vector3.UP*.103,8,.38)
 _markers=MultiMeshInstance3D.new()
 _markers.multimesh=trim._mesh(trim.cube)
 _markers.position=origin
 var surface=StandardMaterial3D.new()
 surface.vertex_color_use_as_albedo=true
 surface.roughness=.77
 _markers.material_override=surface
 _geometry(_markers,parent,"GuideLights")
 _strip=_lights(strip,parent,"Approach",_airport_range)
 _strip.position=origin

func build(root,aircraft,sockets,quality):
 _plane=aircraft
 _airport_range=[68.,108.,155.][quality]
 _apron(root)
 var surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var anchors=[sockets.left,sockets.right,sockets.tail,sockets.beacon,sockets.nose]
 for i in anchors.size():_lamp(surface,anchors[i],i,[.255,.255,.202,.273,.44][i])
 _nav=_lights(surface,aircraft,"PositionLights",[90.,235.,335.][quality]).material_override
 _shadow=MeshInstance3D.new()
 var plane=PlaneMesh.new()
 plane.size=Vector2(10.,14.)
 plane.center_offset=Vector3(0.,0.,-2.)
 _shadow.mesh=plane
 _shadow.material_override=ShaderMaterial.new()
 _shadow.material_override.shader=CONTACT
 _shadow.material_override.render_priority=127
 _geometry(_shadow,root,"ContactLight")
 if quality>0:
  _wake=Wake.new()
  _wake.build(root,sockets,quality)

func update(s,state,dt):
 _clock+=dt
 var haze=[0.,.67,1.,.35][s.front] if s.front in [1,2,3] else 0.
 var dusk=[0.,.42,1.][s.hours]
 var windy=s.front>=4
 var p=_plane.position
 var gust=smoothstep(1.,7.,p.y)*(.026 if windy else .009)
 _plane.rotation=Vector3(state.pitch+gust*.5*sin(_clock*1.91),state.yaw,state.bank+gust*sin(_clock*2.56))
 var final_leg=state.phase in ["approach","landing","rollout","go_around"]
 var stop=1. if state.blocked or state.waiting else 0.
 var environment=Vector4(_clock,dusk,haze,stop)
 _strip.visible=s.cam.position.distance_squared_to(_strip.position)<_airport_range*_airport_range
 _markers.visible=_strip.visible
 if _strip.visible:
  var mat=_strip.material_override
  mat.set_shader_parameter("conditions",environment)
  mat.set_shader_parameter("approach",1. if final_leg else .12)
  mat.set_shader_parameter("power_grid",.19 if s.blackout else 1.)
 var landing=0. if state.phase=="parked" else (1.-smoothstep(8.,21.,p.y))
 _nav.set_shader_parameter("conditions",environment)
 _nav.set_shader_parameter("landing",landing)
 var ground=.15 if absf(p.x-Flight.STRIP_X)>4.45 else Flight.DECK
 var height=maxf(0.,p.y-ground)
 _shadow.visible=height<5.8 and p.z> -63. and p.z< -4.1 and _plane.visible
 if _shadow.visible:
  _shadow.position=Vector3(p.x,ground+.013,p.z)
  _shadow.rotation.y=state.yaw
  var mat=_shadow.material_override
  mat.set_shader_parameter("height_m",height)
  mat.set_shader_parameter("nose_lift",state.pitch)
  mat.set_shader_parameter("beam",landing*(.025+.27*dusk+.068*haze)*(1.-smoothstep(.0,.17,state.pitch)))
 if _wake:
  _wake.update(_plane,dt,dusk,haze,windy)
  trail_points=_wake.count

func release():
 # All geometry belongs to the host's one disposable root.
 _plane=null
 _strip=null
 _markers=null
 _shadow=null
 _nav=null
 _wake=null
 _clock=0.
 trail_points=0

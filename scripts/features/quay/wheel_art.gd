extends RefCounted

# This ride has its own world. The town sky and the coloured primitive
# builder are shared resources; the town camera, light and clock are not.
const Rules=preload("res://scripts/features/quay/wheel_rules.gd")
const Painter=preload("res://scripts/features/decor_room.gd")
const SkyDome=preload("res://scripts/features/canopy_sky.gdshader")
const MILK="fff2d5"
const INK="244358"
const TEAL="187773"
const GOLD="f5b444"
const BRASS="b96c2e"
const CORAL="df4941"
const WALNUT="744137"
const BEAM="ffde93"
const CARS=10
# Sink the sky's sea/air join below the lowest saddle, and lift the
# celestial disc by the same angular amount to keep it above the peaks.
const SKY_DROP=25.
const SUN=Vector3(.37,.338,-1)

# The light path follows the viewer. Shorter broken reflections sit below
# the harbour lights. No TIME uniform, so a pause freezes even the water.
const WATER="""
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform float phase;
uniform bool night;
uniform vec3 sun;
uniform vec3 distant;
varying vec2 world;
void vertex(){world=VERTEX.xz;}
float shimmer(vec2 lamp,float noise,float eye_x){
 vec2 d=world-lamp;
 float x=d.x+(lamp.x-eye_x)*d.y/(-lamp.y);
 return (1.-smoothstep(.16,1.82,abs(x+noise)))*(1.-smoothstep(.1,15.,abs(d.y)));
}
void fragment(){
 vec2 from_eye=world-CAMERA_POSITION_WORLD.xz;
 float range=length(from_eye);
 vec2 azimuth=from_eye/max(range,.001);
 float wave=sin(1.44*world.x+.74*world.y+phase);
 float drift=sin(.38*world.x-.85*world.y-.76*phase);
 float ripple=sin(5.3*world.y+1.6*wave+1.4*phase);
 float crest=smoothstep(.74,1.,ripple)*smoothstep(.12,.89,drift+.31*wave);
 float path=smoothstep(.966,1.,dot(azimuth,normalize(sun.xz))+.003*wave);
 vec3 c=night ? mix(vec3(.09,.35,.45),vec3(.087,.162,.34),smoothstep(4.,68.,range))
              : mix(vec3(.21,.825,.777),vec3(.058,.495,.723),smoothstep(4.,68.,range));
 c+=.021*drift+.011*wave;
 float d=length((world-vec2(0.,-48.))*vec2(.4,1.));
 c=mix(c,c*.4,1.-smoothstep(1.,3.2,d));
 c+=.19*(1.-smoothstep(.0,.25,abs(d-2.85-.14*wave)));
 float sail=abs(world.x-CAMERA_POSITION_WORLD.x*(world.y+48.)/48.+.53*wave+.73*ripple);
 float reflection=(1.-smoothstep(.0,4.8,sail))*(1.-smoothstep(2.,14.,abs(world.y+48.)));
 c=mix(c,night ? vec3(.93,.50,.31) : vec3(1.,.79,.73),reflection*(.18+.12*wave+.4*crest));
 vec3 light=night ? vec3(.65,.78,1.) : vec3(1.,.96,.78);
 c=mix(c,light,clamp(.16*path+(.18+.8*path)*crest,0.,1.));
 if(night){
  float noise=.49*wave+.31*ripple;
  float eye_x=CAMERA_POSITION_WORLD.x;
  float glow=shimmer(vec2(-24.,-30.),noise,eye_x)+shimmer(vec2(31.,-30.),noise,eye_x);
  glow+=shimmer(vec2(-33.,-34.),noise,eye_x)+shimmer(vec2(22.,-35.),noise,eye_x);
  c=mix(c,vec3(1.,.668,.23),min(1.,glow*(.44+.26*drift+.59*crest)));
 }
 ALBEDO=mix(c,distant,smoothstep(58.,154.,range));
}
"""

var view:SubViewport
var camera:Camera3D
var cabin:Node3D
var _rim:MeshInstance3D
var _cars:Array[MeshInstance3D]=[]
var _rotor:MeshInstance3D
var _boat:MeshInstance3D
var _dome:MeshInstance3D
var _water:ShaderMaterial
var _clock=0.
var _last=0.

func mount(g,night:bool):
 release()
 view=SubViewport.new()
 view.own_world_3d=true
 view.size=Vector2i(1300,585)
 view.msaa_3d=Viewport.MSAA_2X
 view.render_target_update_mode=SubViewport.UPDATE_ONCE
 g.add_child(view)
 camera=Camera3D.new()
 camera.fov=54
 camera.near=.06
 camera.far=260
 view.add_child(camera)
 camera.current=true
 cabin=Node3D.new()
 view.add_child(cabin)
 _sky(night)
 var p=_painter()
 var lit=_painter()
 lit.mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 _coast(p,lit,night)
 _lighthouse(p,lit)
 _pier(p,lit)
 _windmill(p,lit)
 _mesh(view,p)
 _mesh(view,lit)
 _blades(p)
 _sailboat(p,lit)
 _wheel(p)
 _interior(p,lit)
 for brush in [p,lit]:
  brush.camera.free()
  brush.free()
 sync(0.,0.,false,0.)

func sync(angle:float,yaw:float,low_motion:bool,elapsed:float=0.):
 if not is_instance_valid(view):return
 camera.global_transform=Rules.eye(angle,yaw)
 cabin.global_transform=Rules.cabin(angle)
 _dome.position=camera.position+Vector3.DOWN*SKY_DROP
 _rim.rotation.z=angle
 for i in _cars.size():
  _cars[i].transform=Rules.cabin(angle+TAU*(i+1)/CARS)
 # Freeze scenic motion in place, including when toggled mid-ride.
 if elapsed<_last:_clock=0.
 elif not low_motion:_clock+=elapsed-_last
 _last=elapsed
 _rotor.rotation.z=.55-.42*_clock
 _boat.position.y=.06*sin(_clock*1.4)
 _boat.rotation.z=.014*sin(_clock*1.16)
 _water.set_shader_parameter("phase",_clock*.8)
 view.render_target_update_mode=SubViewport.UPDATE_ONCE

func paint(h):
 if is_instance_valid(view):
  h.ui.draw_texture_rect(view.get_texture(),Rect2(0,0,1000,450),false)

func release():
 if is_instance_valid(view):
  view.render_target_update_mode=SubViewport.UPDATE_DISABLED
  view.queue_free()
 view=null
 camera=null
 cabin=null
 _rim=null
 _cars.clear()
 _rotor=null
 _boat=null
 _dome=null
 _water=null
 _clock=0.
 _last=0.

func _painter():
 var p=Painter.new()
 p._primitives()
 var cone=CylinderMesh.new()
 cone.top_radius=.035
 cone.bottom_radius=1.
 cone.height=1.
 cone.radial_segments=12
 cone.rings=0
 p.shapes.append(cone.surface_get_arrays(0))
 var round_mesh=SphereMesh.new()
 round_mesh.radius=1.
 round_mesh.height=2.
 round_mesh.radial_segments=20
 round_mesh.rings=9
 p.shapes.append(round_mesh.surface_get_arrays(0))
 return p

func _mesh(parent,p,at=Vector3.ZERO):
 var obj=MeshInstance3D.new()
 obj.mesh=p._mesh()
 obj.position=at
 parent.add_child(obj)
 return obj

func _cone(p,x,y,z,r,h,color):
 p.stamp(4,Vector3(x,y,z),Vector3(r,h,r),color,Vector3.ZERO)

func _round(p,x,y,z,w,h,d,color):
 p.stamp(5,Vector3(x,y,z),Vector3(w,h,d),color,Vector3.ZERO)

func _sky(night):
 var env=Environment.new()
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("b2b6fb" if night else "e1ebff")
 env.ambient_light_energy=.36 if night else .43
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 env.fog_enabled=true
 env.fog_density=.0031 if night else .0039
 env.fog_light_color=Color("535188" if night else "c1e3ef")
 env.fog_sky_affect=0.
 camera.environment=env
 var key=DirectionalLight3D.new()
 key.rotation_degrees=Vector3(-46,-37,0)
 key.light_color=Color("95b9ff" if night else "fff1d9")
 key.light_energy=.47 if night else .64
 key.shadow_enabled=true
 key.shadow_opacity=.54
 key.directional_shadow_max_distance=78.
 key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 key.shadow_normal_bias=1.4
 view.add_child(key)
 var sky=ShaderMaterial.new()
 sky.shader=SkyDome
 var far_sea=Vector3(.49,.38,.58) if night else Vector3(.98,.93,.83)
 sky.set_shader_parameter("sun",SUN.normalized())
 sky.set_shader_parameter("moon",SUN.normalized())
 sky.set_shader_parameter("night",1. if night else 0.)
 sky.set_shader_parameter("rim",far_sea)
 sky.set_shader_parameter("zenith",Vector3(.045,.083,.26) if night else Vector3(.22,.67,.96))
 sky.set_shader_parameter("distant",far_sea)
 _dome=MeshInstance3D.new()
 _dome.mesh=SphereMesh.new()
 _dome.mesh.radius=222.
 _dome.mesh.height=444.
 _dome.material_override=sky
 _dome.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 view.add_child(_dome)
 _water=ShaderMaterial.new()
 _water.shader=Shader.new()
 _water.shader.code=WATER
 _water.set_shader_parameter("night",night)
 _water.set_shader_parameter("sun",SUN.normalized())
 _water.set_shader_parameter("distant",far_sea)
 var sea=MeshInstance3D.new()
 sea.mesh=PlaneMesh.new()
 sea.mesh.size=Vector2(390,390)
 sea.material_override=_water
 sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 view.add_child(sea)
 if night:
  for pos in [Vector3(-30,10,-39),Vector3(-24,4,-34),Vector3(31,4,-35)]:
   var light=OmniLight3D.new()
   light.position=pos
   light.light_color=Color("ffb15b")
   light.light_energy=2.6
   light.omni_range=10.
   view.add_child(light)

func _tree(p,x,y,z,s,i):
 p.oval(x+.26,y+.39,z-.25,1.28*s,.086,1.01*s,"508245")
 p.tube(x,y+.88*s,z,.24*s,1.76*s,WALNUT)
 if i%3==0:
  _cone(p,x,y+2.45*s,z,1.58*s,3.76*s,"286c5c")
  _cone(p,x,y+3.32*s,z,1.25*s,3.25*s,"46925e")
 else:
  var leaf=["8fbd58","4c9952","eda441","75b85d","e67843"][i%5]
  p.oval(x,y+2.5*s,z,1.57*s,1.76*s,1.55*s,leaf)
  p.oval(x-.84*s,y+2.2*s,z+.18*s,.94*s,1.15*s,1.21*s,leaf)

func _islet(p,x,z,w,d):
 _round(p,x,-.01,z,w*1.21,.094,d*1.27,"57beba")
 _round(p,x,-.09,z,w*1.11,.95,d*1.12,"ebbf82")
 _round(p,x,.44,z,w,1.09,d,"83b862")

func _house(p,lit,x,y,z,i):
 var h=2.8+i%3*.65
 var color=["e26840","38856f","ed9951","407694"][i%4]
 p.oval(x+.62,y+.29,z-.34,3.57,.14,2.63,"568449")
 p.b(x,y+h*.5,z,4.8,h,4.1,["ffe8b4","efad77","f4e3c5"][i%3])
 p.b(x,y+.36,z,4.94,.67,4.25,WALNUT)
 for side in [-1,1]:
  p.b(x+side*1.31,y+h+.12,z,3.02,.39,4.7,WALNUT,-24*side)
  p.b(x+side*1.33,y+h+.31,z,3.02,.53,4.84,color,-24*side)
  p.b(x+side*1.31,y+h*.55,z+2.076,1.22,1.49,.1,WALNUT)
  lit.b(x+side*1.31,y+h*.55,z+2.16,.91,1.15,.12,BEAM)
  p.b(x+side*1.31,y+h*.55,z+2.25,.108,1.17,.08,TEAL)
  p.b(x+side*1.31,y+h*.55-.74,z+2.24,1.39,.16,.37,WALNUT)
  lit.b(x+side*2.41,y+h*.59,z,.15,1.1,.93,BEAM)
 p.b(x,y+h,z,2.42,1.11,4.,MILK)
 p.b(x,y+1.,z+2.16,1.02,2.,.26,TEAL)
 p.b(x+1.46,y+h+.93,z-.92,.67,2.13,.73,"b5694c")
 p.b(x+1.46,y+h+1.99,z-.92,.82,.22,.92,MILK)
 if i%3==1:
  for j in 9:
   p.b(x+(j-4)*.51,y+h*.91,z+2.56,.516,.17,1.28,color if j%2==0 else MILK,0,0,18)

func _jetty(p,lit,x,z):
 p.b(x,.78,z-4.,2.6,.42,8.5,WALNUT)
 for i in 18:
  p.b(x,1.04,z-i*.47,2.82,.12,.446,"d5985d" if i%2==0 else "e5ab6e")
 for side in [-1,1]:
  for i in 4:
   var dx=x+side*1.39
   var dz=z-i*2.31
   p.tube(dx,.84,dz,.159,1.87,WALNUT)
   p.tube(dx,1.73,dz,.184,.17,MILK)
   if i%3==0:_lamp(p,lit,dx,1.8,dz)
  p.tube(x+side*1.39,1.53,z-3.48,.073,7.01,BRASS,0,90)

func _lamp(p,lit,x,y,z):
 p.tube(x,y-.081,z,.132,.41,INK)
 p.tube(x,y+.47,z,.08,.97,INK)
 p.tube(x,y+.97,z,.32,.16,INK)
 lit.tube(x,y+1.34,z,.277,.66,"fff2a4")
 _cone(p,x,y+1.82,z,.46,.37,INK)

func _haze(lights):
 # One instanced additive quad per lantern. A single draw call also
 # covers the glow around the lighthouse, which is several metres wide.
 var map=GradientTexture2D.new()
 map.gradient=Gradient.new()
 map.gradient.offsets=PackedFloat32Array([0.,.24,.52,1.])
 map.gradient.colors=PackedColorArray([Color("ffdf93d6"),Color("ffa44474"),Color("ff852330"),Color("ff7d2600")])
 map.fill=GradientTexture2D.FILL_RADIAL
 map.fill_from=Vector2(.5,.5)
 map.fill_to=Vector2(1.,.5)
 map.width=64
 map.height=64
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
 mat.billboard_keep_scale=true
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 mat.albedo_texture=map
 var mesh=MultiMesh.new()
 mesh.transform_format=MultiMesh.TRANSFORM_3D
 mesh.mesh=QuadMesh.new()
 mesh.mesh.material=mat
 mesh.instance_count=lights.size()
 for i in lights.size():
  var size=9. if i==0 else 3.2
  mesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),lights[i]))
 var halos=MultiMeshInstance3D.new()
 halos.multimesh=mesh
 halos.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 view.add_child(halos)

func _coast(p,lit,night):
 # Concentric layers give the side windows parallax at the top of the ride.
 for i in 23:
  var a=(i-11)*.176
  var h=21.+sin(i*4.47)*7.+cos(a*8.)*3.7
  p.oval(sin(a)*149.,-1.,-cos(a)*149.,32.,h,23.,"94a9b3")
  p.oval(sin(a+.09)*118.,-.4,-cos(a+.09)*118.,21.,11.+6.*cos(a*15.),18.,"6b9f9a")
  if i%3==2 and not night:
   var angle=a-.27 if a<.1 else a+.39
   var center=Vector3(sin(angle)*126.,37.+i%4*1.9,-cos(angle)*126.)
   for j in 5:
    var pos=center+Vector3(cos(angle),0,sin(angle))*(j-2.)*6.6
    var radius=[2.6,5.1,8.4,6.2,3.7][j]
    _round(lit,pos.x,pos.y+radius*.72,pos.z,8.1,radius,7.,"fffdf4")
 # The harbour to port is a fishing village, the far shore to starboard a grove.
 var glows=[Vector3(-30,11.23,-40.55)]
 _islet(p,-28.,-77,22.,12.)
 _islet(p,34.,-78,26.,16.)
 for i in 6:
  var x=-12.-6.2*i
  _house(p,lit,x,1.,-76.+sin(i*3.65)*2.,i)
  _tree(p,x+2.8,.91,-74.,1.+.17*(i%3),i)
  _tree(p,x-.6,1.,-81.,1.58+.23*(i%3),i+1)
  _lamp(p,lit,x,1.16,-70.8+cos(i))
  glows.append(Vector3(x,2.5,-70.5+cos(i)))
  if i<5:_house(p,lit,16.+i*6.38,1.,-71.-i*1.27,i+2)
  for j in 3:
   _tree(p,14.+i*6.35+1.83*j,1.,-78.-4.2*j+cos(i*4.3)*3.,1.95+.4*sin(i*2.+j),(i+j)*3)
 _jetty(p,lit,-24.,-30.)
 _jetty(p,lit,31.,-30.)
 for x in [-24.,31.]:
  for s in [-1,1]:
   for z in [-29.7,-36.63]:glows.append(Vector3(x+s*1.39,3.14,z))
 _islet(p,-32.,-43.,14.4,9.9)
 _islet(p,32.,-44.,16.,11.1)
 _house(p,lit,-37.,1.34,-42.,1)
 _house(p,lit,-24.,1.1,-46.,0)
 _house(p,lit,38.,1.1,-40.,4)
 for i in 4:
  _tree(p,20.+i*1.83,1.,-44.+sin(i)*2.6,1.04+.16*i,i)
 for sign_x in [-1,1]:
  var x=sign_x*32.
  _islet(p,sign_x*54.,-18,12.,18.)
  for i in 4:
   var z=-30.+7.6*i
   _house(p,lit,sign_x*(52.+(i%2)*4.),.92,z,i+sign_x+1)
   _tree(p,sign_x*(48.+(i%2)*3.1),.71,z+2.8,1.5+.12*i,i)
   _tree(p,sign_x*(34.+2.*i),1.,-45.+.8*(i%2),1.+i%2*.29,i+sign_x+1)
  for i in 9:
   var a=.1+i*.354
   var rock_x=x+(13.1+sign_x)*cos(a)
   if absf(rock_x-(-24. if x<0 else 31.))<2.2:continue
   p.oval(rock_x,.63,-43.8+8.7*sin(a),1.48,.69+.41*((i+1+sign_x)%3),1.26,["918375","bbab88","a7947a"][i%3])
  for i in 8:
   var dx=x-9.+i*2.52
   if absf(dx-(-24. if x<0 else 31.))<2.2:continue
   var dz=-38.+sin(i+sign_x)
   p.oval(dx,1.34,dz,1.37,.73,1.23,["457b56","77ad51"][i%2])
   for j in 5:p.oval(dx-.79+.39*j,1.69+.18*(j%2),dz+.73,.25,.26,.24,[GOLD,MILK,"fc8276"][(i+j)%3])
   if i%3==2:
    _lamp(p,lit,dx,1.3,dz)
    glows.append(Vector3(dx,2.64,dz+.29))
 if night:_haze(glows)
 for i in 4:
  var x=-23.+i*15.1
  var z=-23.+(i%2)*4.9
  p.tube(x,.18,z,.36,.39,INK)
  p.tapered(x,.56,z,.31,.58,CORAL)
  p.tube(x,1.,z,.071,.47,MILK)
  lit.oval(x,1.23,z,.153,.15,.15,BEAM)

func _lighthouse(p,lit):
 var x=Rules.LANDMARKS[0].x
 var z=Rules.LANDMARKS[0].z
 p.tube(x,1.55,z,2.75,.74,INK)
 for i in 5:
  var y=2.72+1.62*i
  p.tube(x,y,z,2.15-i*.188,1.625,MILK if i%2==0 else CORAL)
  if i==0:
   p.b(x,y+.08,z+2.1,1.26,1.88,.32,TEAL)
   p.oval(x,y+.81,z+2.11,.63,.56,.18,TEAL)
  if i%2==1:
   p.tube(x,y,z+2.15-i*.188,.492,.18,INK,0,90)
   lit.tube(x,y,z+2.26-i*.188,.316,.11,BEAM,0,90)
 p.tube(x,10.,z,1.94,.37,INK)
 p.tube(x,10.24,z,1.87,.13,MILK)
 lit.tube(x,11.18,z,1.22,1.77,"fff5ae")
 for i in 10:
  var a=i*TAU/10
  p.tube(x+1.86*cos(a),10.61,z+1.86*sin(a),.061,.72,INK)
  if i%2==0:p.tube(x+1.21*cos(a),11.13,z+1.21*sin(a),.09,1.84,INK)
 p.tube(x,12.09,z,1.61,.22,INK)
 _cone(p,x,12.84,z,1.84,1.47,CORAL)
 p.oval(x,13.54,z,.29,.31,.29,GOLD)
 p.tube(x,14.08,z,.055,1.16,INK)
 p.b(x+.68,14.32,z,1.36,.58,.078,CORAL,-6)

func _windmill(p,lit):
 var hub:Vector3=Rules.LANDMARKS[2]
 var x=hub.x
 var z=hub.z-2.25
 p.tapered(x,4.94,z,2.79,6.92,MILK)
 p.tube(x,1.92,z,2.88,.61,WALNUT)
 p.b(x,3.2,z+2.59,1.22,2.4,.25,TEAL)
 for side in [-1,1]:
  p.b(x+side*1.46,4.46,z+1.93,.88,1.36,.46,WALNUT)
  lit.b(x+side*1.46,4.46,z+2.18,.56,1.02,.21,BEAM)
 p.tube(x,8.37,z,2.38,.42,WALNUT)
 _cone(p,x,9.59,z,2.74,2.69,"e95132")
 p.oval(x,10.92,z,.4,.4,.4,GOLD)
 p.tube(x,8,z+2.25,.51,1.04,WALNUT,0,90)

func _blades(p):
 var hub:Vector3=Rules.LANDMARKS[2]
 for i in 4:
  var a=i*PI*.5
  p.b(2.68*cos(a),2.68*sin(a),.49,5.56,.29,.22,WALNUT,90*i)
  var mid=Vector2(3.54,.62).rotated(a)
  p.b(mid.x,mid.y,.39,3.67,1.18,.23,BRASS,90*i)
  for j in 5:
   var slat=Vector2(2.18+j*.682,.62).rotated(a)
   p.b(slat.x,slat.y,.56,.57,.91,.16,MILK if j!=4 else CORAL,90*i)
 p.tube(0,0,.73,.68,.29,CORAL,0,90)
 p.tube(0,0,.91,.367,.18,GOLD,0,90)
 _rotor=_mesh(view,p,hub)

# Double-sided folded canvas, with a seam and contrasting narrow panels.
func _sail(p,a:Vector3,b:Vector3,c:Vector3,color):
 var start=p.vertices.size()
 var normal=(b-a).cross(c-a).normalized()
 if normal.z<0.:normal=-normal
 p.vertices.append_array(PackedVector3Array([a,b,c]))
 for i in 3:
  p.normals.append(normal)
  p.colors.append(Color(color))
 for i in [0,1,2,2,1,0]:p.indices.append(start+i)

func _sailboat(p,lit):
 p.oval(0,.17,0,5.62,.89,1.68,INK)
 p.oval(0,.62,0,5.89,.72,1.73,CORAL)
 p.oval(0,1.,0,5.82,.49,1.69,MILK)
 p.tube(0,6.21,0,.135,10.3,WALNUT)
 p.tube(-.39,1.97,0,.108,10.48,WALNUT,90)
 p.oval(0,1.29,0,4.49,.21,1.47,BRASS)
 p.tube(0,1.79,1.,.055,7.2,INK,90)
 for i in 7:
  var x=(i-3)*1.18
  var z=1.68-.046*x*x
  p.tube(x,.74,z,.213,.137,INK,0,90)
  lit.tube(x,.74,z+.09,.123,.089,BEAM,0,90)
  p.tube(x,1.58,1.,.045,.49,INK)
  lit.oval(x,1.8,1.,.095,.1,.095,BEAM)
 for side in [-1,1]:
  var peak=Vector3(side*.15,10.7 if side<0 else 9.42,0.)
  var hem=Vector3(side*.15,2.,0.)
  var edge=Vector3(side*(5.66 if side<0 else 4.85),2.07,0.)
  for j in 5:
   var f=j*.2
   var g=(j+1)*.2
   var a=peak.lerp(hem,f)
   var b=peak.lerp(edge,f)
   var c=peak.lerp(hem,g)
   var d=peak.lerp(edge,g)
   b.z=.55*sin(f*PI)
   d.z=.55*sin(g*PI)
   var color=MILK if j%2==0 else (CORAL if side<0 else GOLD)
   _sail(p,a,c,d,color)
   if j>0:_sail(p,a,d,b,color)
 _sail(p,Vector3(0,11.3,0),Vector3(0,10.32,0),Vector3(2.31,10.73,0),CORAL)
 var keel:Vector3=Rules.LANDMARKS[1]
 _boat=_mesh(view,p,Vector3(keel.x,0.,keel.z))
 _mesh(_boat,lit)

func _pier(p,lit):
 p.b(0,.39,0,20,.67,8.7,WALNUT)
 for i in 25:
  p.b(0,.76,4.18-i*.35,20,.094,.342,["cc8853","e9aa67","dc9259"][i%3])
 for i in 13:
  var x=(i-6)*1.58
  p.tube(x,.84,-4.21,.099,1.99,TEAL)
  p.tube(x,1.86,-4.21,.126,.097,GOLD)
  if i%3==0:lit.oval(x,2.,-4.21,.138,.151,.138,BEAM)
 for y in [1.13,1.64]:p.tube(0,y,-4.21,.047,18.96,TEAL,90)
 for side in [-1,1]:
  for i in 2:
   var x=side*(13.+i*8.)
   var z=-30.+i*11.
   p.oval(x,.11,z,2.62,.68,1.02,TEAL if i==0 else CORAL)
   p.oval(x,.46,z,2.48,.42,.95,MILK)
   p.oval(x,.66,z,1.91,.24,.76,WALNUT)
   for dx in [-.8,.77]:p.b(x+dx,.84,z,.31,.11,1.45,GOLD)
  for i in 6:
   var x=side*(5.1+i*.77)
   p.b(x,1.08,-3.48,.75,.54,.75,BRASS)
   p.oval(x,1.42,-3.48,.53,.34,.423,"438456")
   for j in 5:
    p.oval(x+cos(j*2.51)*.29,1.58+.17*sin(j*2.51),-3.22,.094,.1,.095,[MILK,CORAL,GOLD][j%3])

func _wheel(p):
 # A cantilever on the rear axle carries a level basket on each pivot.
 for side in [-1,1]:
  p.b(3.32*side,5.47,2.31,.47,12.94,.51,TEAL,side*31)
  p.b(3.32*side,5.47,2.03,.19,12.94,.054,GOLD,side*31)
 p.tube(0,11,2.31,1.09,1.54,TEAL,0,90)
 _mesh(view,p)
 for i in 40:
  var a=i*TAU/40.
  var mid=a+PI/40.
  for radius in [9.52,10.]:
   p.b(sin(mid)*radius*.997,-cos(mid)*radius*.997,0.,radius*.158,.123,.2,TEAL if radius<10 else MILK,rad_to_deg(mid))
  if i%4==0:
   p.b(sin(a)*5.,-cos(a)*5.,0.,.17,10.,.17,MILK,rad_to_deg(a))
   p.tube(sin(a)*10.,-cos(a)*10.,-.22,.171,.43,BRASS,0,90)
  p.oval(sin(a)*10.,-cos(a)*10.,-.14,.082,.082,.071,GOLD)
 _rim=_mesh(view,p,Vector3(0,11,1.5))
 var basket
 for i in CARS-1:
  if i==0:
   p.tube(0,.33,0,1.17,.62,"b54437")
   p.tube(0,.13,0,1.18,.081,MILK)
   p.tube(0,.66,0,1.18,.09,GOLD)
   p.tube(0,1.37,0,1.09,1.37,"63abb8")
   p.tube(0,1.93,0,1.17,.13,TEAL)
   for j in 6:
    var a=j*TAU/6
    p.tube(1.09*sin(a),1.37,1.09*cos(a),.066,1.43,MILK)
   _round(p,0,2.08,0,1.32,.22,1.32,"ba4b42")
   p.tube(0,2.31,0,.26,.13,GOLD)
   p.b(0,1.06,1.27,.1,2.26,.1,INK)
   p.b(0,2.16,.69,.1,.1,1.23,INK)
   basket=_mesh(view,p)
   _cars.append(basket)
  else:
   var other=MeshInstance3D.new()
   other.mesh=basket.mesh
   view.add_child(other)
   _cars.append(other)

func _interior(p,lit):
 # Panoramic wraparound pane. The mullions are at 68 degrees, beyond
 # every target bearing. The slim upper and lower rails follow its arc.
 p.tube(0,.011,0,1.129,.11,TEAL)
 p.tube(0,2.14,0,1.177,.124,TEAL)
 p.tube(0,2.06,0,1.124,.068,MILK)
 var step=deg_to_rad(8.)
 for i in range(-14,14):
  var a=(i+.5)*step
  var x=sin(a)
  var z=-cos(a)
  var yaw=-rad_to_deg(a)
  p.b(x*1.124,.34,z*1.124,.161,.68,.075,TEAL,0,yaw)
  p.b(x*1.106,.684,z*1.106,.161,.077,.126,WALNUT,0,yaw)
  p.b(x*1.082,.73,z*1.082,.153,.039,.088,"d99854",0,yaw)
  p.b(x*1.106,.766,z*1.106,.157,.044,.048,"a4d4d5",0,yaw)
  p.b(x*1.129,.807,z*1.129,.159,.034,.054,INK,0,yaw)
  p.b(x*1.116,2.002,z*1.116,.161,.099,.081,TEAL,0,yaw)
  p.b(x*1.084,1.953,z*1.084,.157,.021,.051,GOLD,0,yaw)
  p.b(x*1.125,1.92,z*1.125,.162,.027,.031,INK,0,yaw)
  if i%2==0:
   p.tube(x*1.052,1.977,z*1.052,.023,.091,BRASS)
   lit.oval(x*1.052,1.923,z*1.052,.032,.04,.032,"ffeaad")
  p.oval(x*1.038,.684,z*1.038,.011,.011,.011,GOLD)
 for side in [-1,1]:
  for deg in [68,108]:
   var a=deg_to_rad(deg*side)
   var x=sin(a)
   var z=-cos(a)
   p.b(x*1.113,1.36,z*1.113,.098,1.26,.103,TEAL,0,-deg*side)
   p.b(x*1.048,1.36,z*1.048,.046,1.254,.033,MILK,0,-deg*side)
   for y in [.843,1.896]:
    p.b(x*1.09,y,z*1.09,.122,.123,.13,BRASS,0,-deg*side)
    p.oval(x*1.026,y,z*1.026,.025,.025,.025,GOLD)
  # Upholstered segments with piping, button tufts and rounded armrests.
  p.b(side*.882,.314,.025,.41,.41,.89,WALNUT)
  _round(p,side*.847,.521,.033,.286,.109,.54,"296664")
  _round(p,side*1.016,.711,.033,.103,.28,.497,"164853")
  for i in 4:
   var z=-.306+i*.221
   _round(p,side*.984,.72,z,.104,.264,.146,"2d7374")
   _round(p,side*.892,.817,z,.015,.017,.017,"e9b568")
  p.tube(side*.956,.954,.021,.014,.709,"d6b376",0,90)
  for z in [-.458,.458]:
   p.tube(side*.796,.593,z,.023,.414,BRASS)
   _round(p,side*.87,.806,z,.185,.033,.051,WALNUT)
   _round(p,side*.87,.832,z,.164,.016,.041,"c68a57")
 _mesh(cabin,p)
 _mesh(cabin,lit)

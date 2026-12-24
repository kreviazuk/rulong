extends RefCounted
# Camera-relative sky and cloud layers share the town's clock and weather.
# Only the islands have parallax. No sky cubemap or reflection probe is needed.
const SKY=preload("res://scripts/features/canopy_sky.gdshader")
const CLOUDS=preload("res://scripts/features/canopy_clouds.gdshader")
const COAST=preload("res://scripts/features/canopy_coast.gdshader")
var dome:MeshInstance3D
var air=ShaderMaterial.new()
var clouds=ShaderMaterial.new()
var shore=ShaderMaterial.new()
var ocean
var wind_speed=.01

func install(g):
 dome=MeshInstance3D.new()
 air.shader=SKY
 clouds.shader=CLOUDS
 shore.shader=COAST
 ocean=g.canopy.materials.lagoon
 var shell=SphereMesh.new()
 shell.radius=189.
 shell.height=378.
 shell.radial_segments=40
 shell.rings=20
 dome.mesh=shell
 dome.material_override=air
 dome.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 g.world.add_child(dome)
 _paint(g.model("clouds",dome),clouds)
 _paint(g.model("hills",g.world),shore)

func _paint(root,material):
 for piece in root.find_children("*","MeshInstance3D",true,false):
  piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  piece.material_override=material

func follow(camera,angle,dt):
 dome.position=camera.position
 # Keep the ocean extension visible until even the upper corners hit the water.
 dome.visible=angle<deg_to_rad(camera.fov*.5)+.11
 dome.rotation.y=wrapf(dome.rotation.y+dt*wind_speed,-PI,PI)

func apply(hour,sunset,season,overcast,wind,night,dusk,morning):
 var progress=clampf((hour-7.)/(sunset-7.),0.,1.)
 var azimuth=lerpf(-.94,.91,progress)
 var elevation=.44*sin(PI*progress)-.19*maxf(0.,hour-sunset)
 var sun=Vector3(sin(azimuth)*cos(elevation),sin(elevation),cos(azimuth)*cos(elevation))
 var moon=Vector3(-.24,clampf((hour-sunset)*.115,-.22,.46),1.).normalized()
 # The sky uniforms are in display space for the compatibility renderer.
 var rim=Color("b4efff").lerp(Color("fff0ce"),morning*.79).lerp(Color("ffac68"),dusk)
 var zenith=Color("2586e8").lerp(Color("548bea"),morning).lerp(Color("715aaa"),dusk)
 var far_sea=Color("51a8ca").lerp(Color("f4967d"),dusk*.88)
 rim=rim.lerp(Color("c3d5e2"),overcast).lerp(Color("486294"),night)
 zenith=zenith.lerp(Color("758ead"),overcast).lerp(Color("101943"),night)
 far_sea=far_sea.lerp(Color("6c91ad"),overcast).lerp(Color("293f68"),night)
 wind_speed=.0025+wind*.0065
 for mat in [air,shore,clouds,ocean]:
  mat.set_shader_parameter("rim",Vector3(rim.r,rim.g,rim.b))
  mat.set_shader_parameter("night",night)
 for mat in [air,ocean]:
  mat.set_shader_parameter("sun",sun)
  mat.set_shader_parameter("moon",moon)
  mat.set_shader_parameter("distant",Vector3(far_sea.r,far_sea.g,far_sea.b))
  mat.set_shader_parameter("cover",overcast)
 for mat in [clouds,ocean]:
  mat.set_shader_parameter("dusk",dusk)
 air.set_shader_parameter("zenith",Vector3(zenith.r,zenith.g,zenith.b))
 clouds.set_shader_parameter("cover",overcast)
 shore.set_shader_parameter("season",season)

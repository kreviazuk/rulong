extends RefCounted

# A short ring buffer in world space. Neither traces nor powder can grow
# unbounded during a long descent, or bridge a checkpoint teleport.
const Run = preload("../rules/run.gd")
const PAIRS := 56
var lines := MultiMesh.new()
var flakes := MultiMesh.new()
var spray := []
var rng := RandomNumberGenerator.new()
var last := []
var index := 0
var distance := 0.
var residue := 0.

func build(root:Node3D,quality:int):
 rng.seed = 2134
 var cut := BoxMesh.new()
 cut.size = Vector3.ONE
 var groove := StandardMaterial3D.new()
 groove.albedo_color = Color("89acca")
 groove.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 cut.material = groove
 _pool(root,lines,cut,PAIRS*2)
 var sprite := QuadMesh.new()
 sprite.size = Vector2.ONE
 var snow := StandardMaterial3D.new()
 var ramp := Gradient.new()
 ramp.offsets = PackedFloat32Array([0.,.32,.84,1.])
 ramp.colors = PackedColorArray([Color.WHITE,Color(.97,1.,1.,.88),Color(.84,.94,1.,.31),Color(.91,.96,1.,0.)])
 var cloud := GradientTexture2D.new()
 cloud.gradient = ramp
 cloud.fill = GradientTexture2D.FILL_RADIAL
 cloud.fill_from = Vector2.ONE*.5
 cloud.fill_to = Vector2(1.,.5)
 snow.albedo_texture = cloud
 snow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 snow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
 snow.billboard_keep_scale = true
 snow.vertex_color_use_as_albedo = true
 snow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 sprite.material = snow
 flakes.use_colors = true
 _pool(root,flakes,sprite,[18,36,56][quality])

func _pool(root,mm,shape,count):
 mm.transform_format = MultiMesh.TRANSFORM_3D
 mm.mesh = shape
 mm.instance_count = count
 mm.visible_instance_count = 0
 var batch := MultiMeshInstance3D.new()
 batch.multimesh = mm
 batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 root.add_child(batch)

func clear():
 last.clear()
 lines.visible_instance_count = 0
 flakes.visible_instance_count = 0
 spray.clear()
 index = 0
 residue = 0.

func step(s:Dictionary,body:Node3D,dt:float):
 if not last.is_empty() and (s.d<distance or s.d-distance>3.):
  clear()
 if last.is_empty() or s.d-distance>.123:
  _trace(s,body)
 var turn := maxf(absf(s.lean),s.skid)
 var strength := clampf(turn*1.6,0.,1.)*clampf(s.speed*.31,0.,1.)
 residue += strength*dt*flakes.instance_count*2.4
 while residue>=1.:
  residue -= 1.
  var side := -signf(s.lean) if s.skid<.5 else (-1. if rng.randf()<.5 else 1.)
  var start := body.transform*Vector3(side*rng.randf_range(.13,.32),.072,rng.randf_range(.09,.66))
  var v := Vector3(side*rng.randf_range(.8,2.76),rng.randf_range(.63,2.85),rng.randf_range(-1.4,.51))
  var diameter := rng.randf_range(.045,.112) if rng.randf()<.56 else rng.randf_range(.26,.51)
  if spray.size()<flakes.instance_count:
   spray.append([start,v,.0,diameter])
 for i in range(spray.size()-1,-1,-1):
  var a = spray[i]
  a[2] += dt
  var age:float = a[2]
  if age>.47:
   spray.remove_at(i)
   continue
  a[0] += a[1]*dt
  a[1].y -= 8.7*dt
 for i in spray.size():
  var a = spray[i]
  var fade:float = 1.-a[2]/.47
  var scale:float = a[3]*(1.+a[2])
  flakes.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale),a[0]))
  flakes.set_instance_color(i,Color(1.,1.,1.,fade*(.67 if scale>.18 else 1.)))
 flakes.visible_instance_count = spray.size()

func _trace(s,body):
 var next := []
 for i in 2:
  var point:Vector3 = body.transform*Vector3((2.*i-1.)*(.183+.096*s.skid),0.,.29)
  point.y = Run.height_at(s.route,-point.z)+.016
  next.append(point)
  if last.is_empty():continue
  var axis:Vector3 = point-last[i]
  var b := Basis.looking_at(axis.normalized()).scaled_local(Vector3(.058+.075*s.skid,.008,axis.length()+.018))
  lines.set_instance_transform(index*2+i,Transform3D(b,point.lerp(last[i],.5)))
 if not last.is_empty():
  index = (index+1)%PAIRS
  lines.visible_instance_count = mini(lines.visible_instance_count+2,PAIRS*2)
 distance = s.d
 last = next

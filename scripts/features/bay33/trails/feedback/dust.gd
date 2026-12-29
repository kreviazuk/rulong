extends MultiMeshInstance3D

# A single draw for small puffs behind planted hooves or the rear wheel.
# Age advances with the ride, so a pause never emits or animates particles.
const POOL=18
var _motes=[]
var _distance=0.
var _land=0.
var _step=0

func _init():
 var grain=SphereMesh.new()
 grain.radial_segments=6
 grain.rings=2
 var clay=StandardMaterial3D.new()
 clay.vertex_color_use_as_albedo=true
 clay.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 clay.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 grain.material=clay
 multimesh=MultiMesh.new()
 multimesh.transform_format=MultiMesh.TRANSFORM_3D
 multimesh.use_colors=true
 multimesh.mesh=grain
 multimesh.instance_count=POOL
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 clear()

func clear():
 _motes.clear()
 multimesh.visible_instance_count=0
 _distance=0.
 _land=0.
 _step=0

func update(track,s,dt):
 var on_wood=s.s>=track.BRIDGE_START and s.s<=track.BRIDGE_END+1.
 var spot=null
 if not on_wood and s.speed>2. and s.jump<=0.:
  spot=track.sample(s.s-(.47 if s.vehicle=="bike" else .43),s.branch)
 scatter(s,dt,spot)

# A rear hoof or wheel in world coordinates. Pass null on a bridge,
# in rain or in the air so only previously emitted particles age.
func scatter(s,dt,sample):
 var bike=s.vehicle=="bike"
 var braking=bike and (s.gait=="brake" or s.slip>.01)
 var landed=s.land>_land and not bike
 _land=s.land
 if sample!=null:
  _distance+=s.speed*dt
  if landed or _distance>=(.24 if braking else (.8 if bike else 1.21)):
   _distance=0.
   for i in (6 if landed else (3 if braking else 2)):
    if _motes.size()>=POOL:break
    var sign_x=1. if _step%2 else -1.
    var x=s.x+sign_x*(.035 if bike else .154)
    var pos=sample.pos+sample.right*x+Vector3.UP*.058
    var drift=sample.right*sign_x*(.24+.2*cos(_step*1.37))-sample.forward*.31
    drift.y=.37+.165*sin(_step*2.28)
    _motes.append([pos,drift,0.,.33 if landed or braking else .23])
    _step+=1
 for i in range(_motes.size()-1,-1,-1):
  var mote=_motes[i]
  mote[2]+=dt
  if mote[2]>=.44:_motes.remove_at(i)
 for i in _motes.size():
  var mote=_motes[i]
  var life=mote[2]/.44
  var size=mote[3]*(.32+life)
  var b=Basis.IDENTITY.scaled(Vector3(1.13,.64,1.)*size)
  multimesh.set_instance_transform(i,Transform3D(b,mote[0]+mote[1]*mote[2]))
  multimesh.set_instance_color(i,Color(.87,.67,.46,.53*(1.-life)))
 multimesh.visible_instance_count=_motes.size()

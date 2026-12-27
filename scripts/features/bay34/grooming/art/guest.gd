extends "res://scripts/features/bay32/pets/art/companion.gd"

const Coat=preload("coat.gd")
const Velvet=preload("coat.gdshader")
const Cloth=preload("shapes.gd")
const COLORS={"mint":"119e90","coral":"e44752","gold":"f9a42c"}
var scarf:MeshInstance3D
var velvet:=ShaderMaterial.new()
var cheeks:=0.
var jitters:=0.
var paw_up:=0.
var t:=0.
var wave:=0.
var neck:=Transform3D.IDENTITY
var style:=""

func bring_in(holder:Node3D,p:Dictionary,q:int,reflection:=false,other=null):
 var mesh=Coat.new().bake(p,q) if other==null else other.skin.mesh
 cache[[p.species=="cat",p.young,p.name=="Cream",p.get("coat",""),q]]=mesh
 mount(holder,p,q)
 velvet.shader=Velvet
 velvet.set_shader_parameter("reflection",reflection)
 skin.material_override=velvet
 skin.layers=1
 # Resize the seat for the youngster while keeping the head-body proportions.
 radius=.94 if young else 1.
 rig.scale=Vector3.ONE*radius

func pose_in_mirror(other):
 for j in range(Pelt.TIP+1):
  rig.set_bone_pose(j,other.rig.get_bone_pose(j))
 velvet.set_shader_parameter("brushed",Vector4.ONE)
 if other.style!=style:
  style=other.style
  if is_instance_valid(scarf):scarf.free()
  if style!="":
   scarf=MeshInstance3D.new()
   scarf.mesh=other.scarf.mesh
   rig.add_child(scarf)
 if style!="":scarf.transform=other.scarf.transform

func pamper(dt:float,s:Dictionary,facing:float):
 t+=dt
 var near:float=-signf(sin(facing))
 var tranquil:float=smoothstep(0.,.25,s.relax)
 var startled:float=smoothstep(0.,.18,s.shake)
 var pulse:=1.-exp(-dt*12.)
 var fond:float=.5 if s.phase=="brush" and s.dragging else 0.
 cheeks=lerpf(cheeks,maxf(tranquil,fond),pulse)
 jitters=lerpf(jitters,1. if s.tense else 0.,pulse)
 var hi:=.0
 if s.phase in ["welcome","review"]:hi=smoothstep(.66,.98,sin(2.9*t-.43))
 if s.phase=="inspect":hi=.58+.25*sin(t*3.)
 if s.get("hover","")=="paws" and s.dragging:hi=.28
 paw_up=lerpf(paw_up,hi,pulse)
 var breath:=.006*sin(t*(3.5+2.*jitters))
 var bounce:=sin(34.*t)*startled
 var sway:=sin(34.*t-1.2)*startled
 body=Transform3D(Basis.from_euler(Vector3(-paw_up*.073,bounce*.16,sway*.115)),
  Vector3(bounce*.023,.291+breath-.017*jitters,-.068))
 rig.set_bone_pose(Pelt.BODY,body)
 var tilt:=.094*sin(t*1.88)+.27*bounce+.11*cheeks*near
 var look:float=-sin(facing)*(.61+.23*maxf(cos(facing),0.))-.19*sway+.05*sin(1.56*t)
 var pitch:float=-.172-.058*sin(t*1.3)+.16*jitters-.121*cheeks
 var size:=1.09 if young else 1.
 var at:=body*Vector3(0,.243-.038*cheeks,.286)
 head=Transform3D(Basis.from_euler(Vector3(pitch,look,tilt)).scaled(Vector3.ONE*size),at)
 rig.set_bone_pose(Pelt.HEAD,head)
 var blink:=smoothstep(.046,.081,absf(fposmod(t+.91,3.49)-.15)) if s.phase!="review" else 1.
 var gaze:=maxf(.018,blink*(1.-smoothstep(.43,.77,cheeks))*(1.-startled))
 if s.phase in ["style","review"]:gaze=1.
 elif gaze<.61:gaze=.018
 var center:=Vector3(0,Pelt.EYE_Y,0)
 rig.set_bone_pose(Pelt.EYES,head*Transform3D(Basis.from_scale(Vector3(1,gaze,1)),center if gaze>.27 else center+Vector3.FORWARD*.14))
 rig.set_bone_pose(Pelt.LIDS,head*Transform3D(Basis.IDENTITY,center if gaze<.27 else Vector3.FORWARD*.16))
 var showing:=.85-.79*jitters+.1*sin(t*6.)
 rig.set_bone_pose(Pelt.TONGUE,head*Transform3D(Basis.from_scale(Vector3.ONE*showing),Vector3(0,-.111,.232)))
 for side in [-1.,1.]:
  var twitch:float=smoothstep(.51,1.,sin(t*3.34+side))*sin(t*15.+side)
  var fold:float=side*(.23*twitch+.33*jitters+.23*cheeks)+.51*sway
  if cat:fold=-fold
  var root:=Vector3(Pelt.EAR_X*side*(.83 if cat else 1.),Pelt.EAR_Y,Pelt.EAR_Z)
  var pin:=Transform3D(Basis.from_euler(Vector3(-.23*twitch-.29*jitters,.083*twitch,fold)),root)
  rig.set_bone_pose(Pelt.LEFT if side<0 else Pelt.RIGHT,head*pin)
 for i in 4:
  var side:=1. if i%2 else -1.
  if i<2 and side==near:
   _wave(i,side)
  else:_paw(i,0.,0.)
 # Keep the tail gently moving even at rest, and limit its swing during a pass.
 wave+=dt*(.37 if s.dragging else (.91 if s.phase in ["welcome","review"] else .58))
 _tail(wave,"follow")
 var z:Dictionary=s.zones
 velvet.set_shader_parameter("damp",Vector4(z.back.wet,z.side.wet,z.paws.wet,z.tail.wet))
 velvet.set_shader_parameter("brushed",Vector4(z.back.brush,z.side.brush,z.paws.brush,z.tail.brush))
 if style!=s.scarf:_dress(s.scarf)
 if style!="":
  neck=body*Transform3D(Basis.from_euler(Vector3(-.38,look*.47,.125*tilt)),Vector3(0,.118,.179))
  scarf.transform=neck

func _wave(i:int,side:float):
 var root:=body*Vector3(.106*side,-.017,.148)
 var p:=Vector3(side*(.113+.059*paw_up),.046+.193*paw_up,.101+.175*paw_up)
 var span:=p-root
 var normal:=span.cross(Vector3.RIGHT).normalized()
 var bend:=sqrt(maxf(.0004,.137*.137-span.length_squared()*.25))
 var elbow:=root+span*.5-normal*bend
 var j:=Pelt.LEGS+i*3
 _limb(j,root,elbow)
 _limb(j+1,elbow,p)
 rig.set_bone_pose(j+2,Transform3D(Basis.from_euler(Vector3(-1.334*paw_up,.34*side*paw_up,0)),p))

func _dress(color:String):
 style=color
 if is_instance_valid(scarf):scarf.free()
 if style=="":return
 var c=COLORS[style]
 var b:=Cloth.new(2)
 # A curved bandana following the neck with a folded hem, little gold snaps,
 # knot and a contrasting embroidered paw on its point.
 b.loft(0,Vector3.ZERO,[
  Vector4(-.063,.188,.175,.006),Vector4(-.051,.198,.184,.008),
  Vector4(-.01,.203,.19,.007),Vector4(.031,.191,.185,.009),
  Vector4(.056,.164,.161,.009)],c,48)
 for i in 2:
  var ring:=PackedVector3Array()
  for k in 49:
   var a:=k*TAU/48.
   ring.append(Vector3(.197*sin(a),.025-.072*i,.187*cos(a)+.008))
  b.pipe(ring,.007,"ffefa7",Vector3.UP)
 b.loft(0,Vector3.ZERO,[
  Vector4(-.203,.004,.003,.198),Vector4(-.194,.019,.012,.202),
  Vector4(-.139,.09,.026,.206),Vector4(-.061,.163,.06,.171),
  Vector4(-.032,.152,.062,.137),Vector4(-.026,.083,.039,.126)],c,32)
 b.pipe([Vector3(-.121,-.089,.206),Vector3(-.061,-.14,.227),Vector3(0,-.18,.222),
  Vector3(.061,-.14,.227),Vector3(.121,-.089,.206)],.006,"fff4ce")
 b.oval(Vector3(0,-.121,.237),Vector3(.022,.016,.005),"ffecad")
 for i in range(-1,2):
  b.oval(Vector3(i*.018,-.094-abs(i)*.006,.234),Vector3(.007,.011,.005),"ffecad",-.42*i)
 for side in [-1,1]:
  b.oval(Vector3(side*.205,-.011,.014),Vector3(.008,.021,.021),"ffc357")
 b.oval(Vector3(0,0,-.185),Vector3(.069,.047,.036),c)
 for side in [-1,1]:
  b.oval(Vector3(side*.081,0,-.205),Vector3(.04,.105,.037),c,1.19*side)
 scarf=b.finish(rig,"Kerchief")

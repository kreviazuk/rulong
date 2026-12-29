extends RefCounted

# Station in metres on the centre line. The two paths have the same station
# numbers at their ends, so reversing through a fork never skips a checkpoint.
const LENGTH=240.0
const LOG=38.0
const BRIDGE_START=102.0
const BRIDGE_END=122.0
const SPLIT=155.0
const JOIN=209.0
const CHECKPOINTS=[0.0,25.0,55.0,95.0,133.0,216.0]
# Gold flag zones sit off the centre line. Both branches have the same
# number of flags, with the fourth one on the inside of the chosen trail.
const FLAGS=[65.,89.,136.,183.,225.]
const FLAG_X=1.28
const FLAG_RADIUS=.88
const PITCH=0.25
var _line=PackedVector3Array()

func flag_side(index:int,branch:int)->int:
 if index==3:return -1 if branch==1 else 1
 return -1 if index%2==0 else 1

func _heading(s:float)->float:
 var u=fposmod(s,LENGTH*.5)
 return (PI if s>=LENGTH*.5 else 0.)+1.44*smoothstep(8.,68.,u)+(PI-1.44)*smoothstep(68.,98.,u)

func _init():
 # The second half turns through exactly the opposite set of tangents.
 # Midpoint integration gives a smooth closed lap with a straight bridge.
 var p=Vector3.ZERO
 _line.append(p)
 for i in int(LENGTH/PITCH):
  var a=_heading((i+.5)*PITCH)
  p+=Vector3(sin(a),0.,-cos(a))*PITCH
  _line.append(p)
 _line[-1]=Vector3.ZERO

func _point(s:float,branch:int)->Vector3:
 s=fposmod(s,LENGTH)
 var fi=s/PITCH
 var i=floori(fi)
 var p=_line[i].lerp(_line[i+1],fi-i)
 p.y=2.6+4.2*smoothstep(8.,54.,s)-6.4*smoothstep(56.,93.,s)+2.2*smoothstep(127.,220.,s)
 if branch!=0 and s>SPLIT and s<JOIN:
  var a=_heading(s)
  # Smoothly separate the higher ridge from the creek, including grade
  # and lateral velocity at both ends. Right is the inside of the turn.
  var t=sin(PI*(s-SPLIT)/(JOIN-SPLIT))
  p+=Vector3(cos(a),0.,sin(a))*(7.*branch*t*t)
  p.y-=branch*1.3*smoothstep(.36,1.,t*t)
 return p

func sample(s:float,branch:int=0)->Dictionary:
 s=fposmod(s,LENGTH)
 var p=_point(s,branch)
 var incoming=p-_point(s-.5,branch)
 var outgoing=_point(s+.5,branch)-p
 var tangent=incoming+outgoing
 var flat=Vector2(tangent.x,tangent.z)
 var right=Vector3(-tangent.z,0.,tangent.x).normalized()
 var curve=Vector2(incoming.x,incoming.z).angle_to(Vector2(outgoing.x,outgoing.z))*2.
 var bridge=s>=BRIDGE_START and s<=BRIDGE_END
 var neck=smoothstep(96.,BRIDGE_START,s)*(1.-smoothstep(BRIDGE_END,128.,s))
 var zone="forest"
 if s>=226. or s<8.:zone="camp"
 elif s>=56. and s<95.:zone="slope"
 elif bridge:zone="bridge"
 elif s>=SPLIT and s<JOIN:zone="fork"
 return {"pos":p,"forward":tangent.normalized(),"right":right,"grade":tangent.y/flat.length(),
  "curve":curve,"width":lerpf(2.6,1.55,neck),"zone":zone}

extends RefCounted

# Street performances are temporary. The town owns every friendship and choice.
const Sidewalk=preload("res://scripts/features/lights/sidewalk.gd")
const Events=Sidewalk.Events
const BEAT=3.6
const GAPS=[-.88,.88,-4.52,-2.76,2.76,4.52]
var seats={}
var pairs={}
var current=-1

# Reserve adjacent places for both friends before assigning other pedestrians.
# Put the first pair opposite the entrance, then fill the wings of the street.
func arrange(s):
 seats.clear()
 pairs.clear()
 current=-1
 var used={}
 var d=Events.T.read(s)
 if d.is_empty() or not Events.R.active(s):return used
 for a in Events.groups(s):
  var p=Events.T.person(d,a)
  var b=int(p.partner)
  var place=int(p.at)
  var slot=used.get(place,0)
  seats[a]=slot
  seats[b]=slot+1
  used[place]=slot+2
  var pair={"first":a,"second":b,"live":false,"elapsed":0.}
  pairs[a]=pair
  pairs[b]=pair
 return used

static func offset(slot):
 # Keep rows near the storefront to the sides of the doorway.
 if slot<6:return Vector2(GAPS[slot],1.10)
 if slot<10:return Vector2(GAPS[slot-4],2.43)
 if slot<14:return Vector2(GAPS[slot-8],3.53)
 return Vector2(GAPS[slot-14],.04)

func paired(id):
 var pair=pairs.get(id)
 if pair==null or not pair.live:return -1
 return pair.second if id==pair.first else pair.first

func joined(c,id,p):
 if id==c.stroll.who or (id==c.neighbors.BEN and c.ben_stop!=-1):return false
 return not p.indoors and p.route.is_empty() and p.pos.distance_squared_to(p.anchor)<1.25

func update(c,dt):
 var people=c.neighbors.paths
 for a in pairs:
  var pair=pairs[a]
  if a!=pair.first:continue
  var b=pair.second
  var left=people.get(a)
  var right=people.get(b)
  pair.live=left!=null and right!=null and joined(c,a,left) and joined(c,b,right) and left.pos.distance_squared_to(right.pos)<10.
  if not pair.live:
   pair.elapsed=0.
   continue
  pair.elapsed+=dt
  for id in [a,b]:
   var p=people[id]
   if p.walking:continue
   var direction=people[paired(id)].pos-p.pos
   var aim=atan2(-direction.x,-direction.y)
   p.yaw=aim if pair.elapsed==0. else lerp_angle(p.yaw,aim,1.-exp(-dt*9.))
   p.gesture="talk" if speaker(pair)==id else "listen"

func speaker(pair):
 return pair.first if fmod(pair.elapsed,BEAT*2.)<BEAT else pair.second

# Use the existing rig. A short arm sweep alternates with a listening nod.
# The initial and final poses blend into the relaxed hands between lines.
func pose(motion,actor,p,id):
 var pair=pairs[id]
 var t=fmod(pair.elapsed,BEAT)
 var weight=smoothstep(0.,.45,t)*(1.-smoothstep(BEAT-.58,BEAT,t))
 var answer=p.gesture=="talk"
 var nod=.075*sin(t*4.5) if answer else -.16*pow(maxf(0.,sin(t*5.1)),2.)
 var rig=actor.rig
 var head=actor.bone[motion.HEAD]
 rig.set_bone_pose_rotation(head,rig.get_bone_pose_rotation(head)*Quaternion(Vector3.RIGHT,nod*weight))
 if not answer:return
 var arm=motion.R_ARM if id==pair.first else motion.L_ARM
 var side=1. if arm==motion.R_ARM else -1.
 var upper=Quaternion(Vector3.RIGHT,.47+.21*sin(t*3.))*Quaternion(Vector3.BACK,side*(.26+.11*sin(t*4.)))
 var elbow=Quaternion(Vector3.RIGHT,.71+.26*sin(t*3.6))
 var i=actor.bone[arm]
 var j=actor.bone[arm+1]
 rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i).slerp(upper,weight))
 rig.set_bone_pose_rotation(j,rig.get_bone_pose_rotation(j).slerp(elbow,weight))

# Only two lines per approach. Reuse the existing small greeting caption.
func caption(g,n,id):
 var pair=pairs[id]
 if current!=pair.first:
  current=pair.first
  pair.elapsed=0.
  n.hello=""
 if pair.elapsed>=BEAT*2.:
  n.hello=""
  return
 var actor=speaker(pair)
 if actor==n.hello_id and n.hello!="":return
 n.hello_id=actor
 n.hello_until=g.time+BEAT
 var line=Sidewalk.line(g.s,actor,paired(actor))
 n.hello=g.Life.PEOPLE[actor]+"    ·    "+line if line!="" else ""

func leave(n):
 if current<0:return
 current=-1
 n.hello=""
 n.hello_id=-1
 n.hello_until=0.

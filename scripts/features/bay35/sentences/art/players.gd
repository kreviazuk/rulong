extends "res://scripts/features/bay35/sentences/art/objects.gd"

const SKIN = "ffbb8c"
const BLUSH = "ef806d"
const HAIR = "272742"
const COCOA = "6d352e"

func _face(person,mia):
 var hair = COCOA if mia else HAIR
 var light = "944732" if mia else "393953"
 var shade = "522633" if mia else "1b1a32"
 ball(0,0,0,.5,.476,.473,SKIN)
 ball(0,.159,-.073,.532,.447,.485,hair)
 ball(0,.068,-.233,.493,.482,.348,shade)
 for s in [-1,1]:
  ball(s*.49,-.053,-.012,.094,.121,.081,SKIN)
  oval(s*.519,-.057,.051,.044,.059,.023,BLUSH)
  ball(s*.442,.131,.178,.078,.279,.14,hair,10*s,18*s)
  ball(s*.483,.219,.089,.074,.221,.139,light,18*s,23*s)
  # Each eye sits on its own angled patch on the face.
  ball(.179*s,-.017,.433,.078,.103,.021,"fff5de",0,21*s)
  ball(.276*s,-.107,.384,.066,.024,.009,"f59372",0,34*s)
  for i in range(-1,2):
   oval((.277+i*.027)*s,-.111+.008*(i%2),.395-i*.017,.009,.007,.006,"d6573d")
  ball(.17*s,.129,.427,.079,.016,.019,shade,-8*s,21*s)
  if mia:
   ball(s*.45,.299,-.212,.218,.221,.227,hair)
   ball(s*.464,.313,-.2,.211,.179,.197,light)
   ring(s*.38,.224,-.141,.139,.13,.151,ROSE,-40*s)
   ball(s*.41,-.139,-.193,.154,.351,.138,hair,14*s)
   ball(s*.383,.244,.299,.088,.2,.097,hair,25*s,23*s)
 # Individual locks through the hairline and across the brow.
 ball(.269,.318,.294,.104,.253,.114,hair,43,21)
 ball(-.257,.34,.278,.124,.277,.13,light,-42,-23)
 ball(-.034,.341,.369,.119,.276,.127,hair,-53,-11)
 ball(.073,.448,.296,.101,.233,.123,light,-63,-7)
 ball(.309,.368,.223,.093,.229,.129,light,55,23)
 if not mia:
  ball(-.135,.524,-.029,.248,.105,.159,light,13)
  ball(.056,.569,-.083,.179,.074,.078,hair,40)
  ball(-.144,.393,.347,.076,.219,.081,light,-59,-15)
 else:
  for i in 5:oval(.351+.062*cos(i*TAU/5),.351+.062*sin(i*TAU/5),.344,.045,.044,.03,MILK)
  ball(.351,.351,.362,.045,.045,.032,SUN)
 oval(0,-.089,.464,.033,.026,.029,"f2a174")
 var head = part("Head",person)
 for s in [-1,1]:
  ball(.179*s,0,.449,.063,.086,.022,"201324",0,21*s)
  ball(.181*s,-.011,.456,.056,.074,.022,"b56a42" if mia else "198384",0,21*s)
  ball(.18*s,.002,.461,.052,.065,.025,"1b1324",0,21*s)
  oval(.181*s-.018,.031,.487-.007*s,.018,.022,.01,"fffef3")
  oval(.183*s+.019,-.031,.486-.008*s,.008,.009,.006,"fffef3")
 var eyes = part("Eyes",head)
 for i in range(-4,4):
  var a = Vector3(.018*i,.00127*i*i,-.00016*i*i)
  var j = i+1
  rod(a,Vector3(.018*j,.00127*j*j,-.00016*j*j),.007,"8a3036")
 var smile = part("Smile",head)
 smile.position = Vector3(0,-.165,.45)
 ball(0,0,0,.062,.044,.011,"782434")
 ball(0,-.022,.009,.043,.018,.009,"f78579")
 var happy = part("Happy",head)
 happy.position = smile.position
 return [head,eyes,smile,happy]

func player(mia=false):
 var person = Node3D.new()
 person.name = "Mia" if mia else "Alex"
 add_child(person)
 var shirt = "f08a78" if mia else "fbb228"
 var bib = "3d9284" if mia else "218e96"
 var jeans = "33465f"
 for s in [-1,1]:
  tube(s*.128,.47,0,.114,.669,jeans)
  ball(s*.128,.128,.053,.147,.112,.204,ROSE)
  ball(s*.128,.071,.069,.151,.066,.211,MILK)
 ball(0,.797,0,.277,.205,.214,jeans)
 lathe(0,0,0,[[.223,.779],[.304,.826],[.291,1.205],[.278,1.358],[.175,1.453],[0,1.453]],shirt,24,.83)
 tube(0,1.465,0,.129,.199,SKIN)
 for s in [-1,1]:
  ball(s*.117,1.385,.159,.092,.126,.079,MILK if mia else "ffcd58",-s*34)
  b(s*.167,1.193,.198,.05,.427,.041,bib,-s*5)
  b(s*.161,1.249,.237,.061,.057,.026,"17636b")
  b(s*.16,1.253,.251,.041,.022,.009,SUN)
 soft(0,1.009,.227,.422,.366,.076,bib,.045)
 soft(0,1.021,.267,.217,.145,.018,"45ab9e")
 for i in 5:oval(.035*cos(i*TAU/5),1.108+.035*sin(i*TAU/5),.272,.021,.021,.014,MILK)
 oval(0,1.108,.283,.025,.025,.012,SUN)
 part("Outfit",person)
 var face = _face(person,mia)
 var arms = []
 for s in [-1,1]:
  # Geometry for a unit bone runs along +Y and is posed between joints.
  ball(0,.098,0,.119,.286,.118,shirt)
  tube(0,.472,0,.112,.765,shirt)
  tube(0,.836,0,.118,.15,MILK)
  var upper = part("Sleeve",person)
  ball(0,0,0,.087,.249,.087,SKIN)
  tube(0,.469,0,.086,.942,SKIN)
  tube(0,.795,0,.091,.093,SEA if not mia else ROSE)
  var lower = part("Elbow",person)
  ball(0,0,0,.107,.105,.1,SKIN)
  ball(-s*.074,.047,.036,.059,.051,.06,SKIN,-19*s)
  for i in 3:oval(-s*.047,.031-i*.04,.073,.061,.027,.038,SKIN)
  arms.append([upper,lower,part("Palm",person)])
 return {"body":person,"head":face[0],"eyes":face[1],"smile":face[2],"happy":face[3],"arms":arms}

func look_at_prop(actor,target,breath,blink,delight):
 var head = actor.head
 var local = actor.body.to_local(target)
 head.position = Vector3(0,1.932+breath*.011,.073)
 head.rotation.y = clampf(local.x*.54,-.59,.59)
 head.rotation.x = clampf((1.93-local.y)*.32,-.16,.39)-.24*delight
 head.rotation.z = -.042*breath-.085*delight
 actor.eyes.position = Vector3(clampf(local.x,-.8,.8)*.015,-.017-.016*head.rotation.x,0)
 actor.eyes.scale.y = 1.-.965*blink
 actor.smile.visible = delight<.42
 actor.happy.visible = not actor.smile.visible

func _bone(node,a,bp):
 var vec = bp-a
 node.transform = Transform3D(Basis(Quaternion(Vector3.UP,vec.normalized())).scaled_local(
  Vector3(1,vec.length(),1)),a)

func reach(actor,side:int,target:Vector3):
 var arm = actor.arms[1 if side>0 else 0]
 var wrist = actor.body.to_local(target)
 var shoulder = Vector3(.259*side,1.329,.008)
 var limb = wrist-shoulder
 var pole = Vector3(.55*side,-1.,-.37)
 var elbow = shoulder+.49*limb+pole.slide(limb.normalized()).normalized()*sqrt(maxf(.002,.167-limb.length_squared()*.244))
 _bone(arm[0],shoulder,elbow)
 _bone(arm[1],elbow,wrist)
 arm[2].position = wrist
 arm[2].rotation.x = -.19

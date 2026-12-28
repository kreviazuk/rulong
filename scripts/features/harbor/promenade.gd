extends RefCounted

# X/Z are world metres. Keep the pier level with the present street and its
# hand-laid stone border. The only step is the 12 mm lip of the deck boards.
const Batch=preload("res://scripts/features/coast_batch.gd")
const INK="254453"
const TEAL="287577"
const OAK="985837"
const HONEY="e8ae69"
const CREAM="fff1d0"
const GLASS="ffe2a0"
const SIDES=[-1.,1.]
const PLANKS=["edbf85","efc891","e1b076","ebbc83","deb07b","e7b482"]
var frame=Batch.new()
var boards=Batch.new()
var trim=Batch.new()
var foliage=Batch.new()

func build(s):
 for x in s.district.harbor.LINKS:
  _approach(s,x)
 # Every third joist carries a brass joint. Stagger the two board
 # ends between joints and lighten the continuous walking lane.
 frame._box(68.,-.026,38.5,96.,.358,13.,"714536")
 for i in 24:
  var x=22.+i*4.
  _floor(x,38.5,4.,13.,i,true)
  frame._box(x,-.33,38.5,.36,.34,12.95,INK)
  for z in [32.55,38.5,44.45]:_pile(x,z)
  if i%3==2 and i<23:trim._box(x+2.,.166,38.5,.074,.006,13.,HONEY)
 for z in [37.92,42.56]:
  trim._box(68.,.167,z,96.,.009,.154,OAK)
  trim._box(68.,.169,z+.11,96.,.006,.041,CREAM)
 # Close the water side and the two ends. The low north edge leaves
 # openings for all three approaches even when viewed along the shore.
 _rail(Vector2(20.14,44.86),Vector2(115.86,44.86))
 for x in [20.14,115.86]:_rail(Vector2(x,32.14),Vector2(x,44.86))
 for run in [Vector2(20.14,29.),Vector2(35.,65.),Vector2(71.,101.),Vector2(107.,115.86)]:
  var x=(run.x+run.y)*.5
  frame._box(x,.22,32.09,run.y-run.x,.13,.17,TEAL)
  trim._box(x,.296,32.09,run.y-run.x,.026,.18,HONEY)
 # Leave the three sea outlooks open and the primary lane free of
 # collision bodies. Group each bench with flowers and shade on one side.
 for x in [24.,40.,53.,76.,89.,111.]:
  _seat(s,x)
  _lamp(s,x-2.16,44.12)
 for x in [45.5,59.5,83.5,95.5,114.5]:
  _shade(s,x,43.86,1.04+.06*cos(x))
 var flat=PlaneMesh.new()
 flat.size=Vector2.ONE
 var bud=SphereMesh.new()
 bud.radial_segments=7
 bud.rings=3
 _draw(s,"SouthPier",frame,frame.cube,[123.,172.,222.][s.quality],false)
 _draw(s,"PierBoards",boards,flat,[111.,154.,194.][s.quality])
 _draw(s,"PierTrim",trim,trim.cube,[79.,109.,136.][s.quality])
 _draw(s,"PierBlooms",foliage,bud,[70.,91.,113.][s.quality])

func _draw(s,key,batch,mesh,reach,small=true):
 var node=MultiMeshInstance3D.new()
 node.name=key
 node.multimesh=batch._mesh(mesh)
 node.material_override=s.mat(2)
 node.visibility_range_end=reach
 if small or s.quality==0:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if small and s.quality<2:node.layers=4
 s.add_child(node)
 return node

# Separate top faces keep the many narrow caulking lines without
# submitting five unseen faces per board to the mobile renderer.
func _floor(x,z,w,d,seed,stagger=false):
 var count=ceili(d/.318)
 var step=d/count
 for k in count:
  var y=z+(k+.5)*step-d*.5
  var wood=PLANKS[posmod(k*7+floori(k*.27)+seed*5,PLANKS.size())]
  if y>38. and y<42.5 and k%3==0:wood="f1cf9d"
  var offset=[-.73,.18,1.05,-.21,.64][k%5] if stagger else 0.
  var left=x-w*.5+(offset if seed%3!=0 else 0.)
  var right=x+w*.5+(offset if seed%3!=2 else 0.)
  boards._piece(Vector3((left+right)*.5,.162,y),Vector3(right-left-.016,1.,step-.012),wood)

func _pile(x,z):
 frame._box(x,-.87,z,.38,1.59,.4,"704338")
 frame._box(x,-.35,z,.5,.26,.53,TEAL)
 trim._box(x,-.54,z,.412,.094,.427,HONEY)

func _approach(s,x):
 # The old stone paving runs past the street into a brass threshold.
 # Keep both handrails beyond the last curb and the adjacent lamppost.
 frame._box(x,-.026,26.5,6.,.358,11.,"714536")
 _floor(x,26.5,6.,11.,int(x))
 frame._box(x,.157,20.51,5.92,.02,.98,"d2ad83",-.009)
 for z in [20.14,20.95,31.96]:
  trim._box(x,.167,z,5.81,.012,.078,HONEY)
 for side in SIDES:
  var edge=x+side*2.86
  _rail(Vector2(edge,21.),Vector2(edge,32.))
  for z in [23.,27.,31.]:_pile(edge,z)
  trim._box(x+side*2.34,.167,26.5,.083,.009,10.94,CREAM)
  _shade(s,x+side*2.47,23.9,1.09)
  _planter(s,x+side*3.21,19.83)
 _lamp(s,x+2.53,29.44)
 _sign(s,x-2.39,20.61)
 # Painted chevrons point from the old street down to the water.
 for k in 2:
  for side in SIDES:
   trim._piece(Vector3(x+side*.23,.169,21.56+.36*k),Vector3(.55,.009,.093),TEAL,Basis(Vector3.UP,.57*side))

func _rail(a:Vector2,b:Vector2):
 var length=a.distance_to(b)
 var n=ceili(length/2.54)
 var dir=a.direction_to(b)
 var basis=Basis(Vector3.UP,atan2(-dir.y,dir.x))
 var p=a.lerp(b,.5)
 for row in [[-.11,.24,.4,TEAL],[.22,.27,.14,OAK],[.54,.046,.05,INK],[.95,.12,.1,TEAL],[1.02,.153,.04,HONEY]]:
  frame._piece(Vector3(p.x,row[0],p.y),Vector3(length,row[2],row[1]),row[3],basis)
 for j in n+1:
  var foot=a.lerp(b,float(j)/n)
  frame._box(foot.x,.61,foot.y,.147,.974,.147,INK)
  trim._box(foot.x,1.105,foot.y,.182,.065,.182,HONEY)
  trim._box(foot.x,.347,foot.y,.19,.112,.19,TEAL)

func _sign(s,x,z):
 var sign=Batch.new()
 sign._box(0.,1.24,0.,.122,2.19,.125,INK)
 sign._box(0.,2.19,0.,2.27,.67,.15,OAK)
 sign._box(0.,2.19,0.,2.19,.597,.16,HONEY)
 sign._box(0.,2.19,0.,2.13,.536,.17,TEAL)
 sign._box(0.,2.57,0.,2.36,.084,.296,INK)
 for i in [-1,0,1]:sign._box(.71*i,2.511,-.12,.073,.052,.066,GLASS)
 var node=_draw(s,"SouthPierSign",sign,sign.cube,[22.,36.,56.][s.quality])
 node.position=Vector3(x,0,z)
 sign._words(s,node,s.district.harbor.NAME,Vector3(0.,2.19,-.115),1.88,.37,PI)
 sign._words(s,node,"South Harbor",Vector3(0.,2.19,.115),1.93,.35)
 s.obstacles.append([Vector2(x,z),.4*.4])
 s.district.landmarks.append([AABB(Vector3(x-1.19,.15,z-.135),Vector3(2.38,2.5,.27)),node])

func _shade(s,x,z,size):
 # Stage.model registers street trees only north of z=20.
 var foot=Vector3(x,.16,z)
 var tree=s.model("tree_a",foot,x*.57,size,3)
 var p=Vector2(x,z)
 s.trees.append([tree,p,(foot+Vector3.UP*3.12*size)*s.CANOPY_SPACE,pow(2.02*size,2.)])
 s.obstacles.append([p,.72*.72])
 frame._box(x,.265,z,.98,.21,.98,TEAL)
 trim._box(x,.381,z,1.03,.03,1.03,HONEY)
 trim._box(x,.398,z,.9,.024,.9,"694435")

func _lamp(s,x,z):
 var lamp=s.model("lamp",Vector3(x,.16,z),0.,1.,5)
 lamp.material_override=s.garden.lantern
 lamp.visibility_range_end=[26.,39.,55.][s.quality]
 s.trees.append([lamp,Vector2(x,z)])
 s.obstacles.append([Vector2(x,z),.415*.415])
 s.bulb(lamp.position+Vector3(0.,2.5,-.21),"ffc178",6.27,5.21)

func _seat(s,x):
 # Slatted back toward town, facing the water.
 for side in SIDES:
  frame._box(x+side*.73,.39,43.62,.117,.46,.51,INK)
  frame._box(x+side*.73,.766,43.36,.092,.68,.09,INK,-.14)
 for j in 4:trim._box(x,.63,43.39+j*.151,1.98,.074,.134,HONEY)
 for j in 3:trim._box(x,.772+j*.133,43.36-j*.017,1.98,.113,.074,OAK,-.14)
 s.clip_boxes.append(Rect2(x-1.24,42.99,2.48,1.18))
 _planter(s,x+1.73,43.72)

func _planter(s,pot,z):
 frame._box(pot,.383,z,1.05,.445,.72,TEAL)
 trim._box(pot,.63,z,1.12,.091,.79,CREAM)
 trim._box(pot,.686,z,.99,.038,.65,"674235")
 s.clip_boxes.append(Rect2(pot-.76,z-.62,1.52,1.24))
 for j in 9:
  var p=Vector3(pot+.392*cos(j*2.4),.768+.08*sin(5.*j),z+.21*sin(j*2.4))
  foliage._piece(p,Vector3(.364,.291,.278),["648e45","86ae4e","347264"][j%3],Basis(Vector3.BACK,j))
  foliage._piece(p+Vector3.UP*.13,Vector3(.139,.116,.136),["ff7d78","ffefb8","f19f36"][j%3])

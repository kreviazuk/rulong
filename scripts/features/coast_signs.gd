extends RefCounted

# Reuse the bridge trim and the terrace's light-sensitive bulbs.
const GOLD="e4aa5c"
const BULB="ff00ff"
const WOOD="523534"
var parts=preload("res://scripts/features/coast_bridges.gd").new()
var plates={}

func setup(s,d):
 _gate(s,d,Vector3(32.,3.75,3.),3.12,d.COLUMNS[0],"9b3940")
 _gate(s,d,Vector3(68.,3.75,-99.),4.78,d.river.AREA,"236a67")
 _gate(s,d,Vector3(86.,3.75,-110.),4.35,d.river.SIDES[0],"a03e2e")
 for row in [[119.,-44.5,d.SIDES[1]],[122.,-21.5,d.SIDES[1]],[50.,-44.5,d.SIDES[2]],[86.,8.5,d.SIDES[3]],[140.,-109.,d.river.SIDES[1]]]:
  var at=Vector2(row[0]+2.06,row[1])
  var post=s.model("lamp",Vector3(at.x,.15,at.y),0.,1.,5)
  post.material_override=s.garden.lantern
  plate(s,post,row[2])
  s.trees.append([post,at])
  s.obstacles.append([at,.42*.42])

# Street plaques use the existing lamp posts, so they also hide with any
# post between the camera and the player. Share the meshes at every junction.
func plate(s,post,title,turn=false):
 var width=.26*title.length()+.36
 if not plates.has(title):
  parts._piece(Vector3.ZERO,Vector3(width,.45,.14),GOLD)
  parts._piece(Vector3.ZERO,Vector3(width-.052,.398,.15),"214c59" if turn else "1b6057")
  for side in [-1.,1.]:
   parts._piece(Vector3(side*(width*.5-.09),0,0),Vector3(.04,.04,.164),GOLD)
  var letters=TextMesh.new()
  letters.font=preload("res://assets/maple.ttf")
  letters.text=title
  letters.font_size=48
  letters.pixel_size=.26/48.
  letters.depth=.008
  plates[title]=[parts._mesh(parts.cube),letters]
 var board=MultiMeshInstance3D.new()
 board.name="StreetName"
 board.multimesh=plates[title][0]
 board.material_override=s.garden.garden
 board.position=Vector3.UP*1.81
 board.rotation.y=PI*.5 if turn else 0.
 board.scale=Vector3.ONE/post.scale.y
 board.visibility_range_end=[14.,23.,32.][s.quality]
 board.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 board.layers=4
 post.add_child(board)
 for face in [-1.,1.]:
  var words=MeshInstance3D.new()
  words.mesh=plates[title][1]
  words.material_override=s.pigment("fff7de",.93)
  words.position=Vector3(0,.012,.083*face)
  words.rotation.y=0. if face>0. else PI
  words.visibility_range_end=board.visibility_range_end
  words.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  words.layers=4
  board.add_child(words)

func _gate(s,d,p,half,title,tint):
 var wide=half>4.
 var width=4.12 if wide else 5.36
 var sphere=SphereMesh.new()
 sphere.radial_segments=12
 sphere.rings=6
 for k in [-1.,1.]:
  var foot=Vector3(p.x+half*k,0.,p.z)
  for row in [[2.,3.7,.21,WOOD],[.43,.56,.46,tint],[.77,.12,.5,GOLD],[3.36,.11,.34,GOLD],[3.99,.14,.41,tint]]:
   parts._piece(foot+Vector3.UP*row[0],Vector3(row[2],row[1],row[2]),row[3])
  var pole=parts._batch(s,parts.cube,s.garden.garden,"GatePost")
  var point=Vector2(foot.x,foot.z)
  s.obstacles.append([point,.38*.38])
  s.trees.append([pole,point])
  s.bulb(foot+Vector3(-k*.62,2.91,0),"ffbd77",5.7,5.8)

 var crown=[AABB(p-Vector3(half+.34,1.3,.37),Vector3(half*2.+.68,2.19,.74))]
 d.river.strings.append(crown)
 parts._piece(p,Vector3(half*2.+.59,.31,.30),WOOD)
 for row in [[width+.22,1.42,.35,WOOD],[width+.13,1.33,.39,GOLD],[width,1.2,.43,tint]]:
  parts._piece(p,Vector3(row[0],row[1],row[2]),row[3])
 var lanterns=[]
 for side in [-1.,1.]:
  for j in (3 if wide else 1):
   var delta=(half-.5-j*.79) if wide else half-.29
   var hanger=p+Vector3(side*delta,0,0)
   lanterns.append(hanger-Vector3.UP*.85)
   parts._piece(hanger-Vector3.UP*.39,Vector3(.048,.55,.048),WOOD)
   for h in [.60,1.1]:
    parts._piece(hanger-Vector3.UP*h,Vector3(.17,.084,.17),GOLD)
 crown.append(parts._batch(s,parts.cube,s.garden.garden,"StreetMarquee"))
 for pos in lanterns:parts._piece(pos,Vector3(.44,.51,.44),"ffffff")
 crown.append(parts._batch(s,sphere,s.pigment("ff7343",1.12),"GateLantern"))
 var count=roundi(width/.34)
 for i in count+1:
  var x=width*(float(i)/count-.5)
  for face in [-1.,1.]:
   parts._piece(p+Vector3(x,.648,face*.22),Vector3.ONE*.086,BULB)
   parts._piece(p+Vector3(x,-.648,face*.22),Vector3.ONE*.086,BULB)
 crown.append(parts._batch(s,sphere,s.garden.garden,"MarqueeBulbs"))
 # A shared solid mesh keeps both faces legible in the wet paving.
 var letters=TextMesh.new()
 letters.text=title
 letters.font=preload("res://assets/maple.ttf")
 letters.font_size=64
 letters.pixel_size=minf(.015 if wide else .012,(width-.42)/(64.*title.length()))
 letters.depth=.035
 for face in [-1.,1.]:
  var node=MeshInstance3D.new()
  node.mesh=letters
  node.material_override=s.pigment("fff2c7",1.48)
  node.position=p+Vector3(0,.04,.23*face)
  node.rotation.y=0 if face>0 else PI
  node.visibility_range_end=[48.,75.,106.][s.quality]
  s.add_child(node)
  crown.append(node)

extends RefCounted

# Mesh batches reuse the home's wood, porcelain and appliance materials.
# The worktop occupies its real tile and turns toward the reachable edge.
const Motion=preload("res://scripts/features/coast_motion.gd")
const CREAM="fff3d4"
const INK="29424a"
const RED="d85538"
const TEAL="347d78"
const GOLD="efb04c"
const OAK="ba6c42"
const LEAF="65a653"
var node
var tools={}
var item=""
var target=-1
var grip=Vector3.ZERO

func part(room,key):
 var m=MeshInstance3D.new()
 m.mesh=room._mesh()
 m.name=key
 node.add_child(m)
 tools[key]=m
 return m

func make(room,p):
 target=p.target
 item=p.dish
 node=Node3D.new()
 room.add_child(node)
 var old=room.shift
 var angle=room.turn
 room.shift=Vector3.ZERO
 room.turn=0.
 var sweet=item in ["31","bake"]
 room.b(0,.34,0,1.57,.66,.83,TEAL)
 for i in [-1,1]:
  room.b(i*.387,.32,-.423,.745,.545,.048,"92c8b6")
  room.b(i*.387,.32,-.453,.64,.435,.028,"73af9c")
  room.oval(i*.115,.466,-.493,.038,.035,.036,GOLD)
 room.b(0,.68,0,1.72,.079,.969,OAK)
 room.b(0,.722,0,1.73,.043,.98,"edb878")
 for j in 6:room.b(0,.746,-.398+.159*j,1.709,.006,.153,"f7d099" if j%2 else "f2c889")
 for i in 4:
  room.b(0,.758,-.36+i*.035,1.71,.009,.015,"fff3d0" if i%2 else "e16559")
 for i in 2:
  var x=-.671+i*.173
  room.tube(x,.856,-.118,.072,.214,CREAM if not i else TEAL)
  room.tube(x,.964,-.118,.075,.033,OAK)
  room.b(x,.858,-.193,.077,.061,.009,RED if not i else GOLD)
 room.tube(.622,.866,-.069,.106,.235,"e48455")
 for j in 6:
  var a=j*TAU/6.
  room.oval(.622+cos(a)*.084,1.05+.077*(j%2),-.069+sin(a)*.063,.056,.112,.052,LEAF if j%2 else "8ebb5f",j*51)
 part(room,"counter")
 # A close-up cutaway keeps the house's west and north walls out of the lens.
 for i in 19:room.b(0,-.022,-1.66+i*.22,7.,.039,.212,"f0c07e" if i%2 else "eeb169")
 for i in 19:
  var x=(i-9)*.37
  room.b(x,1.65,1.83,.364,3.3,.08,"f8dfbd" if i%2 else "fff1c7")
 room.b(0,.47,1.75,7,.94,.071,"8ec3ac")
 room.b(0,.96,1.69,7,.087,.164,OAK)
 room.b(.632,1.98,1.733,1.763,1.86,.102,OAK)
 room.b(.632,1.98,1.668,1.59,1.7,.071,"96d9e4")
 room.oval(.24,2.36,1.611,.217,.211,.031,"fff8d7")
 for i in 7:room.oval(-.023+.214*i,1.371,1.619,.151,.335+.117*sin(i*5),.055,LEAF)
 room.b(.632,2.,1.519,.059,1.7,.091,CREAM)
 room.b(.632,1.936,1.519,1.609,.056,.091,CREAM)
 for i in 2:
  var y=1.411+i*.71
  room.b(-1.413,y,1.579,1.881,.078,.411,"97512f")
  for j in 4:
   var x=-.784-j*.388
   var height=.248+.12*sin(j*22+i)
   room.tube(x,y+.054+height/2.,1.519,.119,height,["ce6e47","88bcac","fff5dc","dba14b"][(j+i)%4])
   room.tube(x,y+.07+height,1.519,.124,.055,OAK)
   room.b(x,y+.05+height/2.,1.396,.114,.071,.018,CREAM)
 part(room,"backdrop").visible=false
 room.b(0,.774,.113,.826,.051,.49,OAK)
 room.b(0,.798,.113,.795,.015,.456,"e2a95f")
 if sweet:
  room.tube(-.137,.86,.1,.136,.102,CREAM)
  room.oval(-.137,.923,.1,.138,.072,.13,"fffbee")
  room.oval(.184,.876,.08,.059,.085,.061,"ffdf9c")
  room.oval(.233,.88,.203,.062,.093,.064,CREAM)
 else:
  for j in 5:
   room.tube(-.15+j*.075,.864,.149,.061,.062,"ef8234",90)
   room.tube(-.15+j*.075,.864,.149,.046,.064,"ffa84a",90)
  for j in 3:room.oval(-.263,.866,.08+j*.054,.093,.038,.035,LEAF,21)
 part(room,"board")
 room.tube(0,.775,.104,.32,.047,INK)
 room.tube(0,.806,.104,.238,.036,RED)
 room.tube(0,.89,.104,.235,.15,TEAL if sweet else RED)
 room.tube(0,.968,.104,.245,.032,CREAM)
 room.tube(0,.982,.104,.217,.015,"ffc352" if sweet else "f59145")
 for i in [-1,1]:room.b(.265*i,.939,.104,.106,.04,.081,INK)
 part(room,"pan")
 for j in 11:
  var a=TAU*j/11
  var r=.093+.06*(j%2)
  room.oval(cos(a)*r,0.,sin(a)*r,.035,.017,.024,(["ffffdd","edaa6b"] if sweet else [LEAF,RED,CREAM])[j%(2 if sweet else 3)])
 part(room,"swirl")
 room.tube(0,.773,.115,.377,.036,TEAL)
 room.tube(0,.795,.115,.356,.022,CREAM)
 if item=="bake":
  room.tube(0,.899,.114,.26,.18,"d99a4b")
  room.tube(0,.898,.114,.267,.039,"ffe8bf")
  room.tube(0,1.004,.114,.273,.052,CREAM)
  for j in 8:
   var a=TAU*j/8
   room.oval(.205*cos(a),1.047,.114+.205*sin(a),.047,.051,.044,RED if j%2 else CREAM)
 elif item=="31":
  for j in 6:
   var a=TAU*j/6
   var x=.195*cos(a)
   var z=.114+.195*sin(a)
   room.tube(x,.846,z,.095,.068,"d98c45")
   room.tube(x,.88,z,.089,.017,"ffc873")
   for t in 3:room.oval(x+cos(t*2.)*.045,.891,z+sin(t*2.)*.045,.017,.012,.017,"6f3a24")
 else:
  for i in ([-1,1] if item=="party" else [0]):
   var x=i*.182
   var rad=.154 if i else .266
   room.tube(x,.902,.114,rad,.189,TEAL)
   room.tube(x,1.,.114,rad+.006,.025,CREAM)
   room.tube(x,1.013,.114,rad*.899,.015,"ef9743")
   for j in 7:
    var a=TAU*j/7
    room.oval(x+cos(a)*rad*.61,1.028,.114+sin(a)*rad*.61,.041,.019,.027,[LEAF,RED,CREAM][j%3],0,j*39)
 part(room,"finished")
 room.oval(0,.886,.106,.29,.083,.25,"5b352a")
 part(room,"char")
 room.b(0,0,0,.047,.042,.162,OAK)
 room.b(0,-.051,-.154,.019,.108,.166,"aebfc2")
 part(room,"knife")
 room.tube(0,-.094,0,.019,.287,OAK)
 room.oval(0,-.238,0,.044,.065,.023,"d89150")
 part(room,"spoon")
 for j in 4:
  room.oval(0,0,0,.035,.058,.038,"fff6d6")
  part(room,"steam"+str(j))
 for i in 5:
  room.oval(0,0,0,.021,.016,.018,("ed6262" if sweet else LEAF) if i%2 else CREAM)
  part(room,"crumb"+str(i))
 room.shift=old
 room.turn=angle

func animate(entry,p,clock):
 var a=entry.actor
 var rig=a.rig
 var progress=p.fraction
 var phase=clampi(int(progress*4.),0,3)
 var done=progress>=1.
 var wave=sin(clock*9.)
 var beat=sin(clock*4.)
 var yaw=node.rotation.y
 var sweet=item in ["31","bake"]
 var mix=phase==1 or phase==2 and not sweet
 var lift=.82+.29*wave if phase==0 else 1.33+.15*beat
 var bend=.54+.14*wave
 if phase==3:
  lift=1.32+.17*wave if not done else .47+.06*beat
  bend=.67 if not done else .82
 var scale_value=entry.scale
 var pos=node.position+Vector3(0.,.036,.51).rotated(Vector3.UP,yaw)
 a.body.transform=Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale_value),pos)
 entry.feet=pos+Vector3.UP*.13
 entry.head=pos+Vector3.UP*1.43*entry.height
 rig.set_bone_pose_rotation(a.bone[Motion.HEAD],Quaternion(Vector3.RIGHT,-.27 if not done else -.04)*Quaternion(Vector3.UP,.089*beat))
 for id in [Motion.L_ARM,Motion.R_ARM]:
  var right=id==Motion.R_ARM
  var toward=-.35+.29*beat if mix else -.27
  var upper=Quaternion(Vector3.BACK,toward if right else .12)*Quaternion(Vector3.RIGHT,lift if right else 1.03+.087*beat)
  rig.set_bone_pose_rotation(a.bone[id],upper)
  rig.set_bone_pose_rotation(a.bone[id+1],Quaternion(Vector3.RIGHT,bend if right else .43))
 var hand=rig.get_bone_global_pose(a.bone[Motion.R_ARM+1])*Vector3(.016,-.178,-.009)
 grip=Vector3(0,.036,.51)+hand*scale_value
 tools.knife.visible=phase==0 and not sweet
 tools.knife.position=grip
 tools.spoon.visible=mix or phase==0 and sweet
 tools.spoon.position=grip
 tools.spoon.rotation.z=-.42+.32*beat
 tools.spoon.rotation.x=.34*wave
 tools.board.visible=phase==0
 tools.pan.visible=phase in [1,2]
 tools.swirl.visible=tools.pan.visible
 tools.swirl.position=Vector3(0.,.995,.104)
 tools.swirl.rotation.y=clock*2.4
 tools.char.visible=p.get("burnt",false)
 tools.finished.visible=phase==3 and not tools.char.visible
 for i in 4:
  var puff=tools["steam"+str(i)]
  puff.visible=phase>=2 and (phase==2 or not sweet)
  var u=fposmod(clock*1.15+i*.25,1.)
  puff.position=Vector3(sin(i*13.+u*4.)*.113,1.062+u*.354,.072+cos(i*26.)*.13)
  puff.scale=Vector3.ONE*maxf(.01,sin(PI*u))
 for i in 5:
  var flake=tools["crumb"+str(i)]
  flake.visible=phase==3 and not done
  var u=fposmod(clock*2.12+i*.2,1.)
  flake.position=grip.lerp(Vector3(sin(i*4.)*.148,1.,cos(i*3.)*.138+.11),u)+Vector3.UP*(.115*sin(u*PI))

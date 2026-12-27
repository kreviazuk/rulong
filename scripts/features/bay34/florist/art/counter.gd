extends "res://scripts/features/bay34/florist/art/botany.gd"

const CHERRY="b12f49"
const HONEY="efb96e"
const WALNUT="935437"

func counter():
 # Honey-coloured oak, staggered joints and a narrow inlaid pinstripe.
 b(0,-.124,.5,16.,.19,5.62,WALNUT)
 for i in 13:
  var z=i*.42-2.
  var oak=["dfa068","eeaf74","efa972","e6a365"][i%4]
  b(0,-.034,z,16.,.066,.412,oak)
  for j in 4:
   var x=sin(i*7.+j)*2.+(j-1.5)*2.
   oval(x,-.001,z+.151*sin(3.*i+j),.73+.36*cos(x+i),.002,.008,"d58e59",0,.63*sin(i))
  for j in [-1,1]:
   var x=j*(2.+sin(1.2*i+j))
   b(x,-.001,z,.011,.004,.41,"b36737")
 b(0,.003,-2.,16.,.013,.044,BRASS)
 b(0,.003,-1.923,16.,.013,.009,WALNUT)
 # Scattered trimmings
 for i in 16:
  var a=i*2.4
  var x=(-1. if i%2 else 1.)*(1.13+.8*absf(sin(2.1*i)))
  var z=.4+sin(1.35*i)*.85
  if i%3==0:
   var base=Vector3(x,.008,z)
   leaf(base,base+Vector3(.32*cos(a),0,.32*sin(a)),.092,"3e8a56",a,.016)
  else:
   oval(x,.024,z,.11,.02,.067,["fa8798","ffcec0",SHELL][i%3],6.,rad_to_deg(a))
 _ribbons(-2.11,.84)
 _pots()
 pack(self,"Workbench")

func _ribbons(x,z):
 for j in 3:
  var p=Vector3(x-.33*(j%2),.003+.256*(j/2),z-.464*(j%2))
  var col=[CHERRY,"34877e","ffab65"][j]
  pottery(p,[[.09,0.],[.268,0.],[.268,.032],[.239,.035,col],[.233,.22,col],[.268,.223],
   [.268,.25],[.09,.25],[.08,.24,WALNUT],[.08,.01,WALNUT]],SHELL,24)
  bead(p+Vector3.UP*.116,.238,.009,BRASS,22)
 var trail=[]
 for j in 22:
  trail.append(Vector3(x+.051*j,.028+.024*sin(j*.57),z+.232+.174*sin(j*.29)))
 sweep(trail,.095,.009,CHERRY)
 var right=Vector3(2.018,.035,.86)
 for i in 4:
  b(right.x,right.y+i*.018,right.z,1.,.015,.82,["d25c65","faf0d2","489683","f2cfa2"][i],0,8.*sin(i*4.))
 for i in 2:
  var pos=right+Vector3(.13*i,.105,.14*i)
  pole(pos-Vector3(.26,0,.196),pos+Vector3(.26,0,.196),.032,[SAGE,CHERRY][i])

func _pots():
 for side_sign in [-1,1]:
  var p=Vector3(2.59 if side_sign>0 else -3.58,.002,-.97)
  pottery(p,[[.4,0.],[.434,.02],[.531,.82],[.568,.83],[.568,.93],[.513,.93],
   [.496,.79,"734735"],[.001,.79,"513124"]],"bd6f4b")
  bead(p+Vector3.UP*.687,.52,.023,SHELL)
  for j in 10:
   var a=j*2.4
   var axis=Vector3(cos(a),0,sin(a))
   var tip=p+axis*(.528+.251*sin(j*7.))+Vector3.UP*(1.47+.32*sin(j*3.7+2.))
   var base=p+Vector3.UP*.84
   pole(tip,base,.018,STEM)
   leaf(base+axis*.205,base+axis*.974+Vector3.UP*.286,.124,
    ["408c64","6aa553","27775b"][j%3],a,.28,false)
   var col=["fff0c9","ffc55d","ff847f"][(j+side_sign+3)%3]
   for k in 6:
    var angle=TAU*k/6.
    oval(tip.x+.113*cos(angle),tip.y+.105*sin(angle),tip.z,.109,.117,.083,col)
   oval(tip.x,tip.y,tip.z+.071,.087,.083,.071,"ef9127")

func shop():
 # Open centre window, a distant grove and two side shelving bays. Keep
 # the value range in the centre narrow to silhouette the player's bouquet.
 b(0,1.,-8.5,32.,16.,.19,"c0e3e5")
 for i in 26:
  oval(sin(1.43*i)*9.,-.5+cos(2.45*i)*2.,-7.1+.46*sin(i),1.9,1.3,.89,
   ["a7ce9a","c8db9e","e3e8b2","ffe9b7"][i%4])
 b(0,-.78,-4.7,19.,1.75,.2,SAGE)
 b(0,.125,-4.5,19.,.24,.96,HONEY)
 for side in [-1,1]:
  var x=side*4.87
  b(x,1.7,-4.6,3.44,6.,.17,"538e80")
  b(side*3.11,1.7,-4.52,.15,6.,.34,WALNUT)
  b(side*2.99,1.7,-4.49,.17,6.,.44,SHELL)
  b(side*1.97,1.7,-4.81,.105,6.,.112,SHELL)
  for i in 3:
   var h=.29+i*1.43
   b(x,h,-4.15,3.53,.12,.65,HONEY)
   for j in 4:
    var p=Vector3(x-.982+.651*j,h+.065,-4.24)
    var ink=["fff4cd","4c9f95","d87b67","ffbd61"][(j+i)%4]
    pottery(p,[[.198,0.],[.222,.028],[.284,.403],[.173,.489],[.164,.582],[.196,.611],
     [.18,.661],[.01,.661]],ink,14)
    bead(p+Vector3.UP*.32,.27,.013,BRASS,14)
    if j%2==0:
     for k in 5:
      var a=TAU*k/5.
      var start=p+Vector3.UP*.641
      leaf(start,start+Vector3(.34*cos(a),.27,.34*sin(a)),.116,"75b344",a,.127,false)
  # Trailing ivy, copper lamp.
  for j in 3:
   var start=Vector3(side*(2.62+.25*j),3.32,-3.94)
   var height=1.27-.334*j
   pole(start,start-Vector3.UP*height,.017,"477448")
   for k in 8:
    var p=start-Vector3.UP*(k*height*.125)
    var a=PI*(k%2)+.4
    leaf(p,p+Vector3(.213*cos(a),-.243,.092),.09,["58996a","76ae4f"][k%2],a,.042,false)
  var lamp=Vector3(2.53 if side>0 else -3.74,2.86,-2.82)
  pottery(lamp,[[.01,-.017,SHELL],[.487,0.],[.481,.043],[.221,.317],[.107,.341],
   [.083,.47],[.026,.48],[.026,1.68]],"c78948",30)
  oval(lamp.x,2.816,lamp.z,.168,.116,.168,"fff2bb")
 for j in 19:
  var x=(j-9)*.54
  var tint="f19b8e" if j%2 else SHELL
  b(x,3.55,-4.16,.54,.91,.25,tint)
  oval(x,3.14,-4.16,.27,.246,.126,tint)
 var background=pack(self,"Conservatory")
 background.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func wheel(parent):
 var origin=Vector3.ZERO
 pottery(origin,[[.001,.001],[1.04,.001],[1.119,.032],[1.119,.071],[1.08,.086],
  [1.073,.091],[1.085,.118,BRASS],[1.083,.145,"8d543c"],[1.053,.165,"a86c4c"],
  [1.04,.166,"e5aa69"],[.958,.166,"f3be80"],[.942,.167,SAGE],
  [.01,.167,"357d73"]],"864730",68)
 for i in 48:
  var a=TAU*i/48.
  var r=.863
  b(r*cos(a),.168,r*sin(a),.082 if i%4==0 else .036,.006,.011,BRASS,0,-rad_to_deg(a))
 bead(Vector3.UP*.17,.757,.006,HONEY,64)
 for i in 3:
  oval(0,.168+i*.002,0,.643-.066*i,.002,.643-.066*i,["306d5f","255c54","1d524e"][i])
 pack(parent,"Turntable")

func vessel(parent,kind):
 var root=group(parent,"Vase")
 if kind==0:
  pottery(Vector3.ZERO,[[.352,.045],[.411,.04],[.469,.092],[.5,.249],[.52,.61],
   [.519,.748],[.483,.894],[.36,1.102],[.354,1.247],[.339,1.255]],"71c9be",56)
  var shell_mesh=pack(root,"Glass")
  var glaze=ShaderMaterial.new()
  glaze.shader=preload("res://assets/coast/bay34/florist/art/crystal.gdshader")
  glaze.render_priority=127
  shell_mesh.material_override=glaze
  shell_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  bead(Vector3.UP*.063,.42,.035,"81c6c4",48)
  bead(Vector3.UP*.103,.446,.013,"defbea",48)
  bead(Vector3.UP*.631,.517,.008,"c6ebd9",48)
  bead(Vector3.UP*1.247,.349,.023,"b6e3dc",48)
  bead(Vector3.UP*1.258,.359,.009,"f5fff7",48)
  bead(Vector3.UP*1.186,.357,.013,BRASS,48)
 else:
  pottery(Vector3.ZERO,[[.001,.012],[.399,.012],[.449,.041],[.474,.119],[.558,.355],
   [.571,.614],[.54,.785],[.408,1.03],[.365,1.147],[.361,1.245],[.329,1.254],
   [.315,1.221,"8dc9b9"],[.318,1.067,"186b69"],[.001,.34,"0c4745"]],"25847b",96,16)
  for y in [.047,1.12,1.239]:
   bead(Vector3.UP*y,.453 if y<.5 else .366,.026,BRASS,48)
  for i in 16:
   var a=i*TAU/16.
   for j in 3:
    var origin=Vector3(cos(a)*.586,.42+j*.061,sin(a)*.586)
    var size=.046 if j==1 else .021
    oval(origin.x,origin.y,origin.z,size*.56,size,size*.56,SHELL)
 pack(root,"GildedLip")
 return root

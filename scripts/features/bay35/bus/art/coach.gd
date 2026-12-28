extends "enamel.gd"

# Driver on the left, double folding entrance on the right. Local forward
# is -Z. Keep the axles on the road while the sprung cabin rocks above them.
const ENTRANCE = -1.65
const SEATS = [Vector3(.59,.51,-.38),Vector3(-.59,.51,-.38)]
const DRIVING = Vector3(-.49,.51,-1.74)
var shell_body
var tires = []
var hinges = []
var blades = []
var wheel
var needle
var rear_lamps
var indicators = []
var compression = 0.
var travel = 0.
var drops
var tick_time = 0.
var steering = 0.
var night = false

func assemble(wet):
 night = wet
 shell_body = pivot(self,"Suspension")
 _coachwork()
 _axles()
 _folds()
 _saloon()
 _cockpit()
 _lights()

func _coachwork():
 pad(0,2.504,0,2.15,.262,5.63,.128,IVORY)
 pad(0,2.411,0,2.159,.078,5.65,.039,AMBER)
 pad(0,2.637,.42,1.35,.14,2.28,.065,"ded3b9")
 for i in 8:b(0,2.708,.1*i+.35,1.14,.024,.042,CHROME)
 pad(0,.398,0,2.04,.199,5.52,.097,DARK)
 b(0,.49,0,2.016,.03,5.40,"845943")
 for i in 10:b((i-4.5)*.196,.508,0,.187,.012,5.40,"bc8353")
 # The front and rear belt lines are continuous; leave a real opening
 # beside the driver's seat for the articulated door and lower tread.
 for side_dir in [-1.,1.]:
  var tail = side_dir>0
  var z = side_dir*2.692
  pad(0,.736,z,2.09,.622,.208,.082,TEAL)
  pad(0,.465,z,2.108,.178,.242,.086,DARK)
  pad(0,.87,z+side_dir*.094,2.08,.11,.067,.032,AMBER)
  pad(0,1.133,z,2.11,.239,.214,.086,IVORY)
  pad(0,2.225,z,2.114,.368,.219,.083,TEAL)
  pad(0,2.216,z+side_dir*.099,1.55,.29,.066,.03,INK)
  pad(0,.517,z+side_dir*.119,.494,.156,.048,.021,IVORY)
  label(shell_body,Vector3(0,.516,z+side_dir*.147),"MB  031",.39,INK,0 if tail else PI)
  label(shell_body,Vector3(0,2.219,z+side_dir*.136),
   "31   MAPLE BAY" if tail else "31   FLORIST",1.34,"ffcf71",0 if tail else PI)
  for j in 4:b(0,.655+j*.046,z+side_dir*.111,.90,.028,.025,DARK)
  for sx in [-1.,1.]:
   pad(.963*sx,1.647,z,.178,.926,.173,.074,IVORY)
   pad(.832*sx,.763,z+side_dir*.099,.292,.438,.082,.039,DARK)
   for y in [.692,.876]:
    disc(.832*sx,y,z+side_dir*.137,.106,.055,CHROME,0,90)
   disc(.863*sx,2.244,z+side_dir*.11,.061,.032,AMBER,0,90)
  if tail:
   pad(0,1.017,2.803,1.23,.194,.054,.025,TEAL)
   label(shell_body,Vector3(0,1.017,2.833),"M A P L E   B A Y",1.03)
   pad(0,1.647,z,.055,.916,.091,.026,DARK)
  else:
   for k in [-1,1]:
    # The wing mirrors sit beyond the swept area of the two wipers.
    rod(Vector3(k*.955,2.249,-2.61),Vector3(k*1.24,2.09,-2.74),.032,DARK)
    pad(k*1.24,1.942,-2.74,.186,.33,.074,.036,INK)
    pad(k*1.24,1.942,-2.701,.154,.282,.039,.019,"80bac9")
    pad(k*1.24,1.942,-2.778,.184,.076,.031,.015,ORANGE)
 for side_dir in [-1.,1.]:
  var x = side_dir*.991
  for segment in ([[-2.368,.54],[.735,3.835]] if side_dir>0 else [[0.,5.335]]):
   var z = segment[0]
   var span = segment[1]
   pad(x,.803,z,.121,.803,span,.058,TEAL)
   pad(x,1.162,z,.141,.21,span,.058,IVORY)
   b(side_dir*1.056,.963,z,.02,.116,span,AMBER)
   b(side_dir*1.056,.852,z,.02,.038,span,IVORY)
   pad(x,2.302,z,.15,.231,span,.053,TEAL)
   pad(x,2.188,z,.147,.076,span,.032,DARK)
  for z in [-2.08,-1.195,-.254,.687,1.628,2.564]:
   pad(x,1.73,z,.107,1.079,.095,.046,IVORY)
   b(side_dir*1.044,1.73,z,.031,.982,.05,DARK)
  for z in [-.742,1.72]:
   # Dark half-round wheel wells and bright chrome eyebrows.
   disc(.976*side_dir,.42,z,.425,.213,RUBBER,90)
   for i in 16:
    var a = i*PI/16.
    var p = Vector3(1.066*side_dir,.426+sin(a)*.426,z+cos(a)*.426)
    var q = Vector3(1.066*side_dir,.426+sin(a+PI/16.)*.426,z+cos(a+PI/16.)*.426)
    rod(p,q,.031,CHROME)
  # Painted oval flank badge with an inset nautical stripe.
  disc(side_dir*1.064,.687,.221,.338,.036,AMBER,90)
  disc(side_dir*1.084,.687,.221,.301,.027,DARK,90)
  label(shell_body,Vector3(side_dir*1.102,.692,.221),"31",.334,IVORY,side_dir*PI*.5)
 pack(shell_body,"Coachwork")
 # A lightly tinted pair of panes. No solid body hidden behind the windows.
 for sx in [-1.,1.]:
  b(sx*.988,1.733,.691,.015,.967,3.89,"ffffff")
  b(sx*.988,1.733,-2.34,.015,.967,.52,"ffffff")
  if sx<0:b(sx*.988,1.733,ENTRANCE,.015,.967,.88,"ffffff")
 b(0,1.647,2.675,1.879,.858,.021,"ffffff")
 b(0,1.647,-2.675,1.879,.858,.021,"ffffff")
 pack(shell_body,"Glazing",glass)

func _axles():
 for sx in [-1.,1.]:
  for z in [-.742,1.72]:
   var axle = pivot(self,"SteeringKnuckle",Vector3(sx*.942,.376,z))
   var spin = pivot(axle,"Tread")
   disc(0,0,0,.376,.249,RUBBER,90)
   disc(sx*.029,0,0,.349,.234,"171e27",90)
   disc(sx*.093,0,0,.257,.13,CHROME,90)
   disc(sx*.138,0,0,.207,.064,IVORY,90)
   disc(sx*.177,0,0,.11,.047,TEAL,90)
   disc(sx*.203,0,0,.066,.027,CHROME,90)
   for i in 6:
    tube(sx*.171,.155*sin(i*PI/3),.155*cos(i*PI/3),.026,.036,DARK,90)
   pack(spin,"Steel")
   tires.append([axle,spin,z<0])

func _folds():
 # Two linked leaves per jamb. The hinge swings into the saloon;
 # the moving edge stays on the door track at every angle.
 for end in [-1.,1.]:
  var outer = pivot(shell_body,"Outer",Vector3(1.001,0,ENTRANCE+end*.431))
  var inner = pivot(outer,"Inner",Vector3(0,0,-end*.2155))
  for pane in [outer,inner]:
   var z = -end*.10775
   b(0,.84,z,.059,.672,.218,TEAL)
   b(.022,.949,z,.033,.12,.219,AMBER)
   b(0,1.338,0,.065,1.682,.048,DARK)
   b(0,1.163,z,.069,.061,.22,IVORY)
   b(0,2.088,z,.069,.066,.22,IVORY)
   pack(pane,"Leaf")
   b(0,1.628,z,.019,.855,.214,"ffffff")
   pack(pane,"Pane",glass)
  hinges.append([outer,inner,end])
 pad(1.031,.299,ENTRANCE,.20,.106,.884,.034,DARK)
 b(1.118,.332,ENTRANCE,.044,.049,.882,AMBER)
 b(.994,.531,ENTRANCE,.067,.046,.868,AMBER)
 b(.986,2.242,ENTRANCE,.144,.239,.987,TEAL)
 pack(shell_body,"Step")

func _saloon():
 var seats = [DRIVING]
 for z in [-.38,.658,1.695,2.322]:
  for sx in [-1.,1.]:seats.append(Vector3(.59*sx,.51,z))
 for p in seats:
  tube(p.x,.658,p.z,.067,.278,DARK)
  pad(p.x,.817,p.z,.572,.145,.54,.063,"bf6142")
  pad(p.x,1.127,p.z+.237,.576,.614,.13,.063,"f19053")
  pad(p.x,1.349,p.z+.243,.52,.18,.147,.064,IVORY)
  pad(p.x,1.254,p.z+.32,.352,.069,.052,.025,DARK)
 for sx in [-1.,1.]:
  rod(Vector3(sx*.361,2.11,-1.076),Vector3(sx*.361,2.11,2.4),.026,AMBER)
  for z in [-1.06,.546,2.05]:
   tube(sx*.361,1.377,z,.023,1.73,AMBER)
  for j in 6:
   var p = Vector3(.361*sx,2.107,j*.556-.852)
   for w in [-.08,.08]:
    rod(p,p+Vector3(0,-.164,w),.014,IVORY)
   rod(p+Vector3(0,-.164,-.08),p+Vector3(0,-.164,.08),.021,AMBER)
 rod(Vector3(.868,.645,-1.14),Vector3(.868,2.19,-1.14),.029,AMBER)
 pad(0,2.34,.136,.244,.069,4.35,.028,IVORY)
 pack(shell_body,"Saloon")
 b(0,2.301,.136,.183,.021,4.21,"ffdeb0")
 b(.91,2.143,ENTRANCE,.082,.023,.69,"ffcb74")
 pack(shell_body,"InteriorLight",lit)

func _cockpit():
 pad(0,1.121,-2.49,1.92,.24,.396,.074,"364852")
 pad(-.482,1.224,-2.404,.682,.221,.249,.081,INK)
 pad(.288,1.246,-2.399,.606,.205,.229,.048,TEAL)
 b(.286,1.252,-2.278,.542,.157,.013,INK)
 for i in 3:
  pad(.108+i*.153,1.177,-2.225,.114,.038,.109,.015,[AMBER,ORANGE,TEAL][i])
 for x in [-.656,-.385]:
  disc(x,1.231,-2.267,.112,.052,CHROME,0,90)
  disc(x,1.231,-2.247,.101,.032,DARK,0,90)
  for i in 13:
   var a = (i/12.-.5)*PI*1.41
   b(x+sin(a)*.081,1.231+cos(a)*.081,-2.229,.008,.025,.006,IVORY,-rad_to_deg(a))
 b(-.385,1.271,-2.222,.012,.081,.008,ORANGE,-27.)
 rod(Vector3(-.49,.658,-2.365),Vector3(-.49,1.202,-2.07),.067,DARK)
 pack(shell_body,"Console")
 label(shell_body,Vector3(.285,1.252,-2.266),"31   FLORIST",.463,"84ffbb")
 needle = pivot(shell_body,"Speed",Vector3(-.656,1.231,-2.22))
 b(0,.038,0,.012,.08,.011,ORANGE)
 pack(needle,"Pointer",lit)
 var shaft = pivot(shell_body,"Column",Vector3(-.49,1.212,-2.064))
 shaft.rotation.x = -.69
 wheel = pivot(shaft,"Steering")
 for j in 32:
  var a = TAU*j/32
  var p = Vector3(cos(a),sin(a),0)*.224
  rod(p,p.rotated(Vector3.BACK,TAU/32),.021,INK)
 for j in [-1.,1.]:rod(Vector3.ZERO,Vector3(.207*j,.06,0),.023,CHROME)
 rod(Vector3.ZERO,Vector3(0,-.221,0),.023,INK)
 disc(0,0,.016,.079,.068,DARK,0,90)
 disc(0,0,.049,.036,.01,AMBER,0,90)
 pack(wheel,"SteeringWheel")
 for x in [-.112,.754]:
  var arm = pivot(shell_body,"Wiper",Vector3(x,1.256,-2.716))
  rod(Vector3.ZERO,Vector3(-.067,.48,0),.014,INK)
  b(0,.49,0,.025,.472,.022,RUBBER)
  disc(0,0,0,.034,.039,INK,0,90)
  pack(arm,"Blade")
  blades.append(arm)
 if night:
  var water := ShaderMaterial.new()
  water.shader = preload("windscreen.gdshader")
  b(0,1.647,-2.705,1.873,.858,.016,"ffffff")
  drops = pack(shell_body,"Droplets",water)

func _lights():
 for sx in [-1.,1.]:
  for side_dir in [-1.,1.]:
   disc(.832*sx,.877,side_dir*2.848,.091,.028,AMBER,0,90)
   disc(.832*sx,.692,side_dir*2.848,.091,.028,"fffbe2" if side_dir<0 else "cf2825",0,90)
 pack(shell_body,"RunningLights",lit)
 for sx in [-1.,1.]:
  disc(.832*sx,.692,2.866,.097,.014,"ff6140",0,90)
 b(0,2.382,2.827,.658,.034,.016,"ff5f32")
 rear_lamps = pack(shell_body,"StopLights",lit)
 for sx in [-1.,1.]:
  for end in [-1.,1.]:
   disc(.832*sx,.877,end*2.866,.097,.014,"fff1ad",0,90)
   pad(1.065*sx,.652,end*2.352,.064,.094,.17,.028,"ffb12d")
  indicators.append(pack(shell_body,"Signal",lit))
 if night:
  var head := SpotLight3D.new()
  head.position = Vector3(0,1.157,-2.848)
  head.rotation.x = -.19
  head.spot_angle = 34
  head.spot_range = 14.
  head.light_energy = 3.2
  head.light_color = Color("ffedbc")
  head.light_specular = .17
  shell_body.add_child(head)
  var warm := OmniLight3D.new()
  warm.position = Vector3(0,2.145,-.55)
  warm.light_color = Color("ffcb8d")
  warm.light_energy = 1.24
  warm.light_specular = .055
  warm.omni_range = 3.54
  shell_body.add_child(warm)

func animate(shift,dt):
 tick_time += dt
 position = Vector3(shift.pos.x,0,shift.pos.y)
 rotation.y = shift.yaw
 travel += shift.speed*dt
 steering = shift.wheel
 for pair in tires:
  pair[0].rotation.y = -.417*steering if pair[2] else 0.
  pair[1].rotation.x = -travel/.376
 wheel.rotation.z = -steering*1.15
 needle.rotation.z = 2.17 - shift.speed*.44
 rear_lamps.visible = shift.acceleration<-.7 or shift.speed<.1
 for i in 2:
  var turn = -1 if i==0 else 1
  indicators[i].visible = sin(tick_time*9.24)>0. and (shift.door>0. or turn*steering>.28)
 var load_shift = clampf(shift.acceleration*.009,-.044,.041)
 compression = lerpf(compression,load_shift,1.-exp(-dt*8.5))
 var weight = minf(shift.speed*.34,1.)
 shell_body.position.y = (.012*sin(travel*2.7)+.007*sin(travel*6.7))*weight-.029*shift.door
 shell_body.rotation.x = compression
 shell_body.rotation.z = .046*steering*weight-.017*shift.door
 for parts in hinges:
  var a = parts[2]*1.43*smoothstep(0.,1.,shift.door)
  parts[0].rotation.y = a
  parts[1].rotation.y = -a*2.
 var sweep = .82+.738*cos(tick_time*4.37) if night else 1.56
 for blade in blades:blade.rotation.z = sweep
 if night:drops.material_override.set_shader_parameter("clock",tick_time)

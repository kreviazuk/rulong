extends "enamel.gd"

var kiosks = []
var markers = []
var now := -1
var signs = []

func install(line):
 for i in line.stops.size():
  var stop = line.stops[i]
  var stand = pivot(self,"Stop"+str(i),Vector3(stop.platform.x,0,stop.platform.y))
  stand.rotation.y = stop.yaw
  kiosks.append(stand)
  var accent = "ac6c49" if stop.id<0 else TEAL
  # Tactile platform, low kerb lamps, brass rail and slatted bench.
  pad(.846,.058,1.11,1.69,.119,6.208,.052,"c8a17c")
  for j in 15:
   b(.122,.124,j*.401-1.692,.177,.018,.376,AMBER)
   for k in 3:
    oval(.122,.136,j*.401-1.817+.12*k,.026,.012,.026,IVORY)
  for z in [1.257,3.58]:
   tube(1.32,.473,z,.052,.706,DARK)
   rod(Vector3(1.28,.53,z),Vector3(.574,.53,z),.043,DARK)
  for j in 4:
   pad(.67+j*.157,.567,2.42,.151,.092,2.56,.036,"bc6936")
   pad(1.258,.699+j*.129,2.42,.092,.121,2.56,.036,"d88748")
  for z in [.997,3.81]:
   tube(1.389,1.39,z,.064,2.54,DARK)
  pad(.991,2.682,2.40,1.867,.17,3.405,.076,accent)
  pad(.991,2.783,2.40,1.863,.076,3.404,.036,IVORY)
  for j in 10:b(.99,2.831,.84+j*.344,1.83,.025,.154,accent)
  pack(stand,"Shelter")
  b(.721,2.586,2.421,.058,.043,2.518,"ffdc89")
  for j in 5:
   b(0,.091,-1.64+j*1.39,.027,.041,.247,"ffcf67")
  pack(stand,"ShelterLights",lit)
  # Sign faces approaching traffic. The platform centre and door stripe
  # coincide, so the driver's positioning cue agrees with the service rule.
  var sign = pivot(stand,"Sign",Vector3(.57,0,-1.534))
  signs.append(sign)
  tube(0,1.50,0,.057,2.82,DARK)
  disc(0,.198,0,.184,.157,DARK)
  pad(0,2.556,0,1.724,.711,.149,.073,IVORY)
  pad(0,2.556,.052,1.656,.641,.157,.073,accent)
  disc(0,3.163,0,.389,.138,IVORY,0,90)
  disc(0,3.163,.068,.336,.092,ORANGE,0,90)
  pad(0,1.651,0,.426,.686,.098,.042,IVORY)
  for j in 6:b(0,1.845-j*.086,.055,.261,.026,.023,accent)
  pad(0,2.556,-.052,1.656,.641,.157,.073,accent)
  disc(0,3.163,-.068,.336,.092,ORANGE,0,90)
  pack(sign,"Signpost")
  label(sign,Vector3(0,3.171,-.121),"31",.418,IVORY,PI)
  label(sign,Vector3(0,2.569,-.139),stop.name,minf(1.464,.265*stop.name.length()),IVORY,PI)
  label(sign,Vector3(0,3.171,.121),"31",.418)
  label(sign,Vector3(0,2.569,.139),stop.name,minf(1.464,.265*stop.name.length()))
  b(-.593,.019,0,1.184,.015,.114,AMBER)
  for z in [-1.023,4.27]:
   b(-.886,.014,z,1.711,.018,.072,AMBER)
  for j in 6:b(-1.73,.014,-.986+j*.947,.061,.018,.464,AMBER)
  pack(stand,"Bay")
  for j in 3:
   for d in [-1.,1.]:
    b(-.401,.026,d*.103+j*.443,.296,.013,.066,"6af6ae",0,d*38.)
  pad(0,3.696,-1.534,.072,.061,.012,.005,IVORY)
  markers.append(pack(stand,"DoorTarget",lit))
 # Driver-assistance paint follows the actual sampled lane through both turns.
 for j in range(4,int(line.length),6):
  var p = line.pose(j)
  var f = Vector2(-sin(p.yaw),-cos(p.yaw))
  var side = Vector2(cos(p.yaw),-sin(p.yaw))
  for d in [-1.,1.]:
   var at = p.pos + side*d*.149
   b(at.x,.009,at.y,.39,.015,.083,"ffcc78" if line.night else "42b698",0,rad_to_deg(p.yaw)-d*32.)
 pack(self,"Route",lit)

func track(shift,eye,target):
 if shift.index!=now:
  now = shift.index
  for j in markers.size():markers[j].visible = now==j and shift.needed
 for i in kiosks.size():
  var stand = kiosks[i]
  stand.visible = stand.position.distance_squared_to(eye)<2116.
  if not stand.visible:continue
  var point = signs[i].global_position+Vector3.UP*2.14
  var near = Geometry3D.get_closest_point_to_segment(point,eye,target)
  signs[i].visible = point.distance_squared_to(near)>.996 and not (i==now and shift.phase in ["open","ready"])

extends "res://scripts/features/bay33/terminal/art/model.gd"

const ROWS=[2.,-.5,-3.]
const SEATS=[-1.693,1.134,2.029]
const NAMES=["1A","2B","3C"]
var bridge
var cabin
var lamps=[]
var doors=[]

func build(shared):
 share(shared)
 bridge=group("Pier")
 cabin=group("Hopper")
 _passage()
 _fuselage()

func _passage():
 block(0,-.148,0,3.69,.271,13.87,OCEAN,CLOTH)
 block(0,-.081,0,2.314,.154,13.86,"41758a",CLOTH)
 block(0,3.68,0,3.742,.136,13.87,VANILLA)
 for side in [-1,1]:
  var x=side*1.817
  block(x,.29,0,.137,.578,13.78,OAK,WOOD)
  block(x*.96,.564,0,.12,.105,13.78,TEAL)
  block(x*.93,1.078,0,.094,.113,13.78,SILVER,STEEL)
  block(x*.51,.002,0,.071,.011,13.6,MINT,LIT)
  block(x*.71,3.529,0,.097,.171,13.6,"fff3cc",LIT)
  for j in 7:
   var z=-6.+2.*j
   block(x,1.808,z,.148,3.57,.141,NIGHT)
   block(x,2.026,z+1.,.126,3.546,.104,TEAL,STEEL,0.,0.,.588*(-1 if j%2 else 1))
   pane(x,1.966,z+1.,2.,2.878,PI*.5)
   block(0,3.506,z,3.736,.152,.147,NIGHT)
   block(x*.44,.004,z,.104,.015,.358,GOLD,LIT)
   tube(x*.891,1.06,z,.069,.248,SLATE,STEEL,PI*.5)
   block(x*.09,.006,z+.68,.397,.014,.095,VANILLA,PAINT,0.,-.611*side)
  var panel=group("Door",bridge)
  flush(bridge)
  pad(0,1.347,-5.68,1.267,2.706,.132,OCEAN)
  pad(0,1.324,-5.586,1.147,2.56,.104,VANILLA)
  pad(0,1.701,-5.517,.478,.741,.07,NIGHT)
  pad(0,1.715,-5.463,.379,.611,.03,"93d3e6",LIT)
  block(0,.916,-5.507,1.11,.125,.027,TEAL)
  flush(panel)
  doors.append(panel)
 # Visible vestibule beyond the open doors.
 block(0,1.615,-6.574,3.84,3.258,.137,"dcc7ac")
 pad(0,2.904,-5.56,3.61,.512,.247,NIGHT)
 sign_text(bridge,0,2.914,-5.405,"WELCOME  ABOARD",.278)
 for dx in [-1,1]:
  block(dx*1.559,1.34,-5.522,.659,2.72,.135,OCEAN)
  block(dx*1.264,1.34,-5.422,.049,2.58,.039,MINT,LIT)
 flush(bridge)

func _fuselage():
 block(0,-.148,0,5.81,.275,13.82,"34485a",CLOTH)
 block(0,-.034,0,1.574,.061,13.75,"3c6076",CLOTH)
 block(0,3.689,0,3.22,.16,13.89,"ffeed1")
 # Front bulkhead, cockpit hatch, galley and fasten-belt sign.
 block(0,1.821,-5.866,5.68,3.722,.171,"e1d7c6")
 pad(0,1.338,-5.743,1.346,2.664,.169,MAPLE,WOOD)
 pad(0,1.316,-5.656,1.194,2.537,.121,OAK,WOOD)
 pad(.298,1.106,-5.556,.307,.08,.096,SLATE,STEEL)
 pad(0,2.153,-5.558,.901,.299,.089,NIGHT)
 sign_text(cabin,0,2.164,-5.497,"FLIGHT DECK",.118,GOLD)
 pad(0,2.921,-5.656,2.133,.355,.136,NIGHT)
 sign_text(cabin,0,2.929,-5.561,"FASTEN SEAT BELT",.178,GOLD)
 for side in [-1,1]:
  var x=side*2.812
  pad(side*1.754,1.21,-5.382,1.374,2.416,.682,SILVER)
  for j in 4:
   pad(side*1.754,.351+j*.567,-5.044,1.288,.513,.062,VANILLA)
   pad(side*1.754,.414+j*.567,-4.993,.397,.042,.068,SLATE)
  # Curved inner walls, portholes and overhead bins.
  block(x,.543,0,.174,1.116,13.781,VANILLA)
  block(x,2.716,0,.18,1.206,13.787,VANILLA)
  block(side*2.35,3.298,0,.16,1.453,13.76,VANILLA,PAINT,side*.995)
  block(side*1.414,3.408,0,.071,.099,13.713,"ffd98e",LIT)
  block(side*2.698,1.063,0,.069,.081,13.713,TEAL)
  block(side*.714,.001,0,.034,.009,13.598,OAK)
  for i in 10:
   var z=-5.616+i*1.272
   block(x,1.63,z,.196,1.087,.486,VANILLA)
   pane(side*2.908,1.611,z+.636,.827,1.068,PI*.5)
   for end in [-1,1]:
    pad(side*2.689,1.585,z+.636+end*.39,.178,1.08,.163,SILVER)
    pad(side*2.677,1.607+end*.483,z+.636,.194,.156,.871,SILVER)
   pad(side*2.13,2.785,z,.947,.712,1.255,"eee7d7",PAINT,.173*side)
   pad(side*1.681,2.778,z,.126,.629,1.163,VANILLA,PAINT,.173*side)
   pad(side*1.575,2.636,z,.127,.063,.344,SLATE)
   tube(side*2.003,2.401,z,.137,.049,"fff0a9",LIT)
 for row in 3:
  for place in 3:
   var x=SEATS[place]
   var z=ROWS[row]
   if place==0:
    pad(-2.464,.77,z,.583,1.423,.931,"b38f64",WOOD)
    pad(-2.464,1.491,z,.625,.071,.987,OAK,WOOD)
    tube(-2.486,1.538,z,.227,.068,INK)
    tube(-2.486,1.63,z,.154,.176,VANILLA,PAINT)
    tube(-2.486,1.729,z,.166,.046,NIGHT)
   _seat(x,z,place==row)
 flush(cabin,false)
 for i in 3:
  var x=SEATS[i]
  var z=ROWS[i]
  var tag=group("Reservation",cabin)
  pad(x,1.495,z+.619,.62,.329,.084,NIGHT)
  sign_text(tag,x,1.514,z+.666,NAMES[i],.234)
  block(x,1.344,z+.655,.431,.027,.039,GOLD,LIT)
  flush(tag,false)
  var lamp=group("ReadingLight",cabin)
  pad(x,1.496,z+.581,.749,.406,.102,GOLD,LIT)
  for side in [-1,1]:
   block(.56*signf(x),.006,z+side*.107,.081,.017,.314,GOLD,LIT,0.,-.74*side*signf(x))
  flush(lamp,false)
  lamps.append(lamp)

func _seat(x,z,is_ticket):
 var trim=TEAL if is_ticket else OCEAN
 shade(x,z,1.39,1.92)
 for dx in [-.311,.311]:
  block(x+dx,.213,z,.103,.388,.557,SLATE,STEEL)
  block(x+dx,.082,z,.16,.088,.781,INK)
 pad(x,.448,z,.837,.269,.871,trim,CLOTH)
 pad(x,.57,z-.034,.786,.083,.76,"387882",CLOTH)
 pad(x,1.011,z+.361,.896,1.374,.311,trim,CLOTH,0.,0.,.138)
 pad(x,1.501,z+.426,.778,.451,.324,VANILLA,CLOTH,0.,0.,.138)
 pad(x,1.547,z+.245,.661,.316,.091,VANILLA,CLOTH,0.,0.,.138)
 for side in [-1,1]:
  pad(x+side*.377,.727,z,.088,.262,.593,SLATE,STEEL)
  pad(x+side*.377,.856,z,.106,.077,.649,OAK,WOOD)
 pad(x,.999,z+.527,.697,.47,.065,SILVER,STEEL,0.,0.,.138)
 pad(x,1.012,z+.567,.608,.402,.039,VANILLA,PAINT,0.,0.,.138)
 pad(x,1.191,z+.614,.148,.042,.038,SLATE)
 pad(x,.593,z+.46,.624,.289,.087,INK,CLOTH)
 for i in 2:
  block(x+(i-.5)*.269,.694,z+.478,.219,.284,.038,[GOLD,VANILLA][i],PAINT,(i-.5)*.16)

func update(view):
 cabin.visible=view.zone=="cabin"
 bridge.visible=view.zone=="bridge"
 if bridge.visible:
  var open=1.-smoothstep(-4.,-1.,view.pos.y)
  for i in 2:doors[i].position.x=(2*i-1)*(.635+open*.893)
 for i in 3:lamps[i].visible=view.st==i

extends RefCounted

const DESK = Vector3(.83,.97,3.57)
var board
var flight
var lamp
var scan
var curtains = []
var strips

func build(m,night:bool,quality:int):
 _apron(m,night)
 _interior(m,night,quality)
 _chute(m,quality)
 _board(m)
 _station(m)

func _apron(m,night):
 # The terminal is a few steps above the apron. Keeping the propeller
 # below the top edge leaves room for the flight selector on wide phones.
 var apron = Node3D.new()
 apron.position.y = -.788
 m.add_child(apron)
 m.b(0.,-.08,-11.,42.,.136,15.,"4d6279" if night else "9fb9c7")
 for i in 19:
  m.b(i-9.,-.006,-5.6,.65,.01,.12,m.SUN)
 m.b(0.,2.4,-17.,42.,5.,.25,"253f5c" if night else "80b3cd")
 for i in 17:
  m.oval(i*2.-16.,1.,-15.+sin(i*1.2),3.,1.3+1.2*cos(i*1.56),2.,"24485a" if night else "67a5a7")
 for i in 6:
  m.b(-10.+i*3.75,.92,-12.,3.6,1.84+sin(i*5.),1.57,"405667" if night else "c2d5da")
 m.bake(apron,"Runway",true)
 var plane = Node3D.new()
 apron.add_child(plane)
 plane.position = Vector3(2.946,0.,-6.82)
 plane.scale = Vector3.ONE*.824
 plane.rotation.y = -.19
 m.oval(0.,1.22,0.,3.35,.61,.62,"fff8e9")
 m.oval(-1.65,1.17,.014,1.77,.51,.55,"fff8e9")
 m.oval(-2.43,1.425,.105,.682,.199,.395,"225064")
 m.oval(-2.67,1.414,.174,.038,.218,.339,"e5e8dd")
 for i in 8:
  var x = i*.391-1.5
  m.oval(x,1.41,.59*sqrt(1.-x*x/11.3),.114,.122,.055,"295163")
 m.oval(.13,1.1,.55,2.38,.098,.11,"008e9b")
 m.pad(2.53,1.975,0.,.918,2.,.204,.08,"de5438",Vector3(0.,0.,.46))
 m.oval(2.65,2.36,.12,.226,.225,.044,m.CREAM)
 m.pad(2.35,1.37,0.,.88,.13,2.51,.054,m.TRIM)
 m.pad(.04,1.05,0.,1.44,.174,5.16,.07,m.METAL)
 m.oval(.077,.761,1.581,.958,.361,.378,"da553c")
 m.tube(-.8,.76,1.58,.284,.169,"2d4757",90.)
 m.oval(-.91,.76,1.58,.113,.59,.08,m.RUBBER,0,-11,9)
 for x in [-2.27,1.19]:
  m.tube(x,.388,.015,.053,.69,m.TRIM)
  m.tube(x,.198,.019,.198,.29,m.RUBBER,0.,90.)
 m.bake(plane,"Shuttle",true)
 for i in 27:
  m.oval(i*.69-8.94,.063,-5.05,.042,.036,.042,"fff0bf")
 m.bake(apron,"ApronLights",true)

func _interior(m,night,quality):
 m.b(0.,-.068,1.96,31.,.136,13.4,"8daebb" if night else "bccecf")
 for i in 17:
  m.b(1.48*(i-8)+.32,.001,1.94,.011,.002,13.4,"8199a3")
 for i in 9:
  m.b(0.,.001,1.47*(i-2)-.95,24.,.002,.012,"829ca7")
 for side in [-1.,1.]:
  m.b(side*4.65,.004,.84,.101,.004,9.,m.SUN)
  m.b(side*4.77,.004,.84,.028,.004,9.,m.CREAM)
 m.b(0.,.14,-4.48,24.,.28,.43,m.INK)
 m.b(0.,.302,-4.43,24.,.073,.51,m.TRIM)
 m.b(0.,2.95,-4.46,24.,.057,.15,"4d778a")
 for i in 11:
  var x = i*2.34-11.61
  m.b(x,2.36,-4.49,.121,4.72,.21,"497082")
  m.b(x+.017,2.36,-4.372,.077,4.72,.059,"a0c5cb")
  if i%3==1:
   m.b(x,2.33,-4.12,.37,4.69,.37,m.METAL)
   m.b(x,.299,-4.12,.442,.598,.443,"325669")
   m.b(x,.637,-4.12,.45,.079,.448,m.SUN)
 m.bake(m,"Concourse")
 for side in [-1.,1.]:
  _plant(m,side*3.58,-2.73,quality)
  _plant(m,side*5.03,2.12,quality)
  for i in 4:
   var x = side*(4.56+i*.871)
   m.pad(x,.45,-2.75,.815,.171,.66,.077,m.AQUA)
   m.pad(x,.829,-3.035,.815,.765,.145,.068,"208a91",Vector3(-.17,0.,0.))
   for dx in [-.394,.394]:
    m.b(x+dx,.31,-2.75,.056,.62,.079,m.INK)
    m.b(x+dx,.627,-2.76,.088,.064,.638,m.TRIM)
  m.contact(m,side*5.88,.012,-2.66,5.09,1.69)
 m.bake(m,"WaitingArea")
 for side in [-1.,1.]:
  for i in 7:
   m.b(side*4.14,.008,-1.49+.69*i,.173,.012,.24,"ffe8a6")
 m.b(0.,.181,-4.242,22.,.035,.05,"fff4b9")
 m.bake(m,"GuideLights",true)

func _plant(m,x,z,quality):
 m.tube(x,.276,z,.311,.552,"e4c29c")
 m.tube(x,.537,z,.338,.104,m.CREAM)
 m.tube(x,.59,z,.273,.034,"593d38")
 m.contact(m,x,.011,z,1.31,1.21)
 for i in (8 if quality==0 else 13):
  var a = i*2.4
  var p = Vector3(x,.57,z)
  var tip = Vector3(sin(a)*(.44+.144*cos(i*.41)),.73+.31*cos(i*1.6),cos(a)*.429)
  var u = p+tip*.7
  m.rod(p,u,.014,"255347")
  m.stamp(2,u,Vector3(.126,tip.length()*.416,.065),["158073","71ae76","387c5a"][i%3],
   Basis(Quaternion(Vector3.UP,tip.normalized())).get_euler()*180./PI)

func _chute(m,quality):
 # Double row of soft flaps above the roller bed in the feeder tunnel.
 var x = -1.632
 m.pad(x,.925,-3.14,2.29,1.88,1.66,.113,"284b5e")
 m.pad(x,1.865,-3.12,2.37,.45,1.784,.095,m.AQUA)
 m.pad(x,.355,-2.17,2.225,.659,1.223,.106,"577383")
 for side in [-1.,1.]:
  m.pad(x+side*1.073,1.024,-2.41,.19,1.251,.48,.06,m.METAL)
  m.b(x+side*1.063,.695,-1.93,.158,.088,.769,m.SUN)
 for i in 8:
  m.rod(Vector3(x-.956,.665,-2.323+i*.093),Vector3(x+.956,.665,-2.323+i*.093),.046,"adbfc4")
 m.bake(m,"Feeder")
 for i in 10:
  var dx = -.873+.194*i
  m.pad(dx if quality==0 else 0.,-.424,0.,.184,.855,.062,.021,"192e3d" if i%2 else "223c4c")
  if quality==0 and i<9: continue
  var flaps = m.bake(m,"Flap")
  flaps.position = Vector3(x if quality==0 else x+dx,1.619,-2.245)
  curtains.append(flaps)
 m.caption(m,Vector3(x,1.87,-2.212),"ARRIVALS",1.263)
 for side in [-1.,1.]:
  m.b(x+side*.928,1.846,-2.214,.114,.115,.034,m.SUN)
 m.b(x,1.649,-2.162,1.943,.057,.052,"ffebaf")
 m.bake(m,"ChuteLamp",true)

func _board(m):
 m.pad(0.,.754,.325,2.306,.724,.232,.109,m.INK)
 m.pad(-.782,.754,.431,.674,.6,.06,.029,m.SUN)
 m.b(.37,.541,.447,1.245,.026,.017,m.AQUA)
 for x in [-.84,.84]:
  m.tube(x,.461,.28,.053,.35,m.METAL)
 m.bake(m,"CarouselBoard")
 board = m.caption(m,Vector3(-.784,.756,.47),"01",.478,m.INK)
 flight = m.caption(m,Vector3(.341,.81,.46),"MB204",1.197)
 m.oval(.948,.539,.459,.057,.051,.021,"78ffd5")
 lamp = m.bake(m,"Clear",true)

func _station(m):
 var station = Node3D.new()
 m.add_child(station)
 station.position = DESK
 m.pad(0.,-.497,0.,2.543,.911,1.263,.177,"167b83")
 m.pad(0.,-.838,0.,2.452,.261,1.241,.1,m.INK)
 m.pad(0.,-.497,0.,2.521,.643,1.298,.128,"169698")
 m.pad(0.,-.133,0.,2.712,.117,1.406,.05,m.INK)
 m.pad(0.,-.073,0.,2.756,.12,1.454,.052,"e6a956")
 m.pad(0.,-.011,0.,2.707,.047,1.413,.023,m.CREAM)
 m.pad(0.,.004,0.,1.962,.038,1.263,.019,"264752")
 m.pad(0.,.017,0.,1.821,.029,1.138,.014,"396472")
 for side in [-1.,1.]:
  for edge in [-1.,1.]:
   m.b(.791*side,.035,.457*edge,.153,.009,.026,"a6f6d0")
   m.b(.85*side,.035,.4*edge,.031,.009,.134,"a6f6d0")
 # Countertop reader and a tray for the report slip.
 m.pad(1.144,.169,-.264,.288,.376,.551,.06,m.INK,Vector3(-.43,0.,0.))
 m.pad(1.144,.335,-.365,.231,.087,.407,.032,"6cbab1",Vector3(-.43,0.,0.))
 m.pad(1.144,.061,.354,.292,.096,.367,.035,"42616a")
 m.b(1.144,.115,.337,.231,.023,.279,m.CREAM)
 for i in 3:
  m.b(1.14,.129,.301+.059*i,.153,.007,.011,m.INK)
 m.bake(station,"InspectionDesk")
 m.contact(m,DESK.x,.011,DESK.z,4.36,2.93)
 m.caption(station,Vector3(0.,-.43,.659),"BAGGAGE",1.436)
 m.b(0.,.036,-.004,1.465,.011,.057,"85ecd6")
 for side in [-1.,1.]:
  m.b(.638*side,.037,-.071,.216,.013,.042,"85ecd6",0,37.*side)
  m.b(.638*side,.037,.061,.216,.013,.042,"85ecd6",0,-37.*side)
 strips = m.bake(station,"DropLights",true)
 m.b(0.,0.,0.,1.792,.019,.019,"a0ffee")
 scan = m.bake(station,"ReaderLight",true)

func update(v,time,reduced,age):
 flight.text = v.flight
 board.text = "%02d"%int(v.belt)
 lamp.visible = v.cleared
 strips.visible = v.held=="" and not v.done
 if not reduced:
  for i in curtains.size():
   curtains[i].rotation.x = -.051-.044*sin(2.71*time-i*.6)
 scan.visible = v.event=="verified" and age<.64 and not reduced
 if scan.visible:
  scan.position = Vector3(0.,.511,.452-.904*age/.64)

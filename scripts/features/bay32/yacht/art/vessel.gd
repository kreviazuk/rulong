extends RefCounted

const CREAM = "fff6df"
const NAVY = "183249"
const JADE = "138691"
const SUN = "ffc55e"
const CORAL_RED = "f15c3d"
const TEAK = "b36b43"
const CHROME = "cfdee5"
const SKIN = "ffc59b"
const WHEEL = Vector3(.43,1.32,.04)
const SIDES = [-1,1]

# Each station is [distance aft, half beam, sheer]. The cap rail,
# rub strake, boot stripe and cutwater follow the same sections.
const STATIONS = [
 [-3.30,.017,.30], [-3.09,.42,.24], [-2.75,.74,.18],
 [-2.18,1.01,.12], [-1.64,1.16,.07], [-.65,1.25,.03],
 [.61,1.25,.0], [1.90,1.21,.0], [2.70,1.12,.0], [2.92,.98,.0]
]

func _shell(p):
 for s in SIDES:
  var last = []
  for station in STATIONS:
   var z = station[0]
   var x = station[1]*s
   var u = station[2]
   var rib = [
    Vector3(0,-.66,z+.2),Vector3(x*.74,-.32,z+.1),
    Vector3(x*.90,.08+u,z),Vector3(x*.92,.15+u,z),
    Vector3(x*.93,.19+u,z),Vector3(x*.983,.49+u,z),
    Vector3(x,.57+u,z),Vector3(x*.995,.64+u,z),
    Vector3(x,.73+u,z),Vector3(x*.96,.795+u,z),
    Vector3(x*.82,.795+u,z),Vector3(x*.82,.63+u,z),Vector3(0,.63+u,z)]
   var paint = [NAVY,JADE,CREAM,SUN,JADE,NAVY,CHROME,CREAM,CREAM,CREAM,NAVY,TEAK]
   for i in paint.size():
    if last:
     p.panel(last[i],rib[i],rib[i+1],last[i+1],paint[i],-s)
    if station == STATIONS.back() and s == 1 and i < 9:
     var mirror = Vector3(-1,1,1)
     p.panel(rib[i]*mirror,rib[i],rib[i+1],rib[i+1]*mirror,paint[i])
   if last and z <= .61:
    var high = Vector3.UP*.35
    p.rod(rib[9]+high,last[9]+high,.023,CHROME)
    if z != -.65:
     p.rod(rib[9]+high,rib[9],.019,CHROME)
   last = rib
  for z in [-1.14,-.75,-.36]:
   p.oval(s*(1.196+.049*z),.372,z,.053,.106,.157,CHROME,0,s*4)
   p.oval(s*(1.226+.049*z),.372,z,.043,.083,.127,NAVY,0,s*4)
  p.tube(s*1.11,.826,1.56,.051,.12,CHROME)
  p.b(s*1.11,.886,1.56,.086,.046,.29,CHROME)
  p.oval(s*1.074,.92,-1.56,.07,.05,.104,"ff393000" if s < 0 else "6affb300")
 # Salt-white foredeck, slatted sun pad, skylight and mooring cleats.
 p.oval(0,.734,-1.78,.845,.134,1.052,CREAM,0,0,5)
 for i in 7:
  p.oval((i-3)*.194,.855,-1.8,.128,.081,.672-.023*abs(i-3),"ecb587",0,0,5)
 p.b(0,.962,-2.62,.54,.082,.42,NAVY,0,0,7)
 p.b(0,1.013,-2.62,.448,.032,.328,"4d9cac",0,0,7)
 p.b(0,1.076,-2.97,.218,.07,.092,CHROME)
 # Recessed swim deck with a brass boarding ladder and twin jet drives.
 p.b(0,.42,3.094,1.944,.117,.386,CREAM)
 for i in 13:
  p.b((i-6)*.141,.487,3.094,.133,.025,.35,"cd8c54")
 for s in SIDES:
  p.tube(s*.563,.197,3.031,.189,.255,NAVY,0,90)
  p.tube(s*.563,.197,3.172,.147,.051,CHROME,0,90)
  p.tube(s*.563,.197,3.203,.117,.043,NAVY,0,90)
  p.b(s*.194,.287,3.287,.042,.487,.045,CHROME)
 for i in 3:
  p.b(0,.112+.158*i,3.286,.4,.033,.053,CHROME)
 p.b(0,.767,2.902,1.93,.217,.124,CREAM)
 p.b(0,.837,2.975,1.72,.054,.028,NAVY)
 for i in 10:
  p.b((i-4.5)*.192,.644,1.05,.185,.021,3.4,"d79561")
 # Aft bench with stitched cushions and rescue float.
 p.b(0,.769,2.264,1.96,.243,1.04,CREAM)
 p.b(0,1.,2.692,1.91,.365,.189,"a65738",0,0,9)
 for i in 8:
  var x = (i-3.5)*.23
  p.oval(x,.906,2.185,.176,.086,.51,"f3c593")
  p.oval(x,1.069,2.602,.16,.17,.113,"d89260",0,0,9)
 p.b(.532,1.026,2.154,.548,.14,.493,NAVY)
 p.b(.532,1.117,2.154,.568,.097,.513,CREAM)
 p.b(.532,1.174,2.154,.38,.02,.108,CORAL_RED)
 p.b(.532,1.174,2.154,.108,.02,.38,CORAL_RED)
 for s in SIDES:
  var x = s*.43
  p.tube(x,.794,.731,.141,.292,CHROME)
  p.oval(x,.975,.723,.422,.137,.467,NAVY)
  p.oval(x,1.039,.723,.41,.119,.467,"cd8756")
  p.oval(x,1.255,1.019,.424,.328,.154,CREAM,0,0,12)
  p.oval(x,1.29,.982,.381,.292,.144,"da905c",0,0,12)
  p.oval(x,1.348,1.157,.307,.039,.024,JADE)
 # Raked wraparound windscreen, open sight line above the visor.
 p.b(0,.998,-.543,1.884,.689,.614,CREAM)
 p.b(0,1.362,-.546,1.982,.07,.711,TEAK)
 p.b(0,1.423,-.705,1.914,.14,.402,NAVY)
 for s in SIDES:
  p.b(s*.962,1.298,-.506,.044,.371,.683,JADE)
  p.rod(Vector3(s*.94,1.396,-.89),Vector3(s*1.01,1.668,-.59),.037,CHROME)
  p.rod(Vector3(s*1.01,1.668,-.59),Vector3(s*1.04,.812,.431),.028,CHROME)
  p.b(s*1.036,1.562,-.352,.049,.267,.119,NAVY)
  p.oval(s*1.061,1.684,-.313,.118,.071,.061,CREAM)
  p.oval(s*1.061,1.684,-.281,.093,.055,.041,"68bccc")
 p.b(0,1.672,-.592,2.047,.037,.043,CHROME)

func _console(p):
 # Two brass bezels, luminous graduations and mechanical needles.
 for i in 2:
  var x = [.213,.596][i]
  p.tube(x,1.456,-.367,.171,.092,SUN,0,74)
  p.tube(x,1.46,-.353,.15,.096,NAVY,0,74)
  for j in 11:
   var a = (j-5)*.451
   p.b(x+.117*sin(a),1.476+.113*cos(a),-.294-.032*cos(a),.012,.031,.011,
    "ff7d3b00" if j > 8 else "ffefc100",-rad_to_deg(a))
 for i in 4:
  p.tube(-.714+.121*i,1.287,-.218,.036,.048,CORAL_RED if i == 1 else "55ccbd00",0,90)
 p.b(-.485,1.426,-.366,.622,.332,.09,NAVY,0,0,-16)
 p.b(-.485,1.437,-.318,.574,.281,.024,"287484",0,0,-16)
 for i in 4:
  p.b(-.485,1.367+.04*i,-.283-.012*i,.498,.004,.006,"55aca3")
 for i in 3:
  p.oval(-.635+.098*i,1.471-.056*i,-.309+.02*i,.036,.028,.014,SUN)
 p.tube(WHEEL.x,1.242,-.167,.084,.445,NAVY,0,70)
 p.tube(.861,1.243,-.106,.036,.337,CHROME,0,-28)
 p.oval(.862,1.388,-.172,.063,.076,.067,CORAL_RED)

func _instruments(stage,p,boat):
 p.hoop(Vector3.ZERO,.283,.029,"642d23",true,"d8a74c",32)
 p.tube(0,0,0,.084,.081,NAVY,0,90)
 p.tube(0,0,.048,.063,.025,SUN,0,90)
 p.tube(0,0,.068,.045,.019,JADE,0,90)
 for i in 5:
  var a = TAU*i/5.
  p.b(sin(a)*.161,cos(a)*.161,0,.033,.222,.025,CHROME,-rad_to_deg(a))
 p.oval(0,.282,.022,.032,.038,.025,CORAL_RED)
 var joint = Node3D.new()
 boat.add_child(joint)
 joint.position = WHEEL
 joint.rotation.x = -.32
 stage.put("wheel",p,Vector3.ZERO,joint)
 p.b(0,.048,0,.013,.117,.014,"ff704200")
 p.tube(0,0,.01,.018,.02,SUN,0,90)
 stage.put("speed",p,Vector3(.213,1.477,-.289),boat)
 stage.copy("turn","speed",Vector3(.596,1.477,-.289),boat)
 # Owner's ensign and gold laurel trim.
 p.tube(.921,1.292,2.658,.025,1.144,SUN)
 p.oval(.921,1.874,2.658,.051,.054,.051,SUN)
 p.b(.679,1.684,2.66,.474,.304,.034,"c92f3d")
 for s in SIDES:
  p.b(.678+s*.057,1.687,2.68,.081,.15,.018,SUN,-s*41)
  p.b(s*.573,.754,2.983,.643,.057,.027,SUN)
 p.b(.678,1.684,2.681,.086,.219,.019,SUN)
 stage.put("ensign",p,Vector3.ZERO,boat)

func _person(p,visitor):
 var hair = "773b31" if visitor else "272139"
 var top = "6e519b" if visitor else "168899"
 p.oval(0,.217,0,.296,.359,.238,top)
 p.oval(0,.287,.026,.311,.277,.252,"ff8825")
 p.oval(0,.262,.015,.323,.048,.268,"ffe6ab")
 for s in SIDES:
  p.b(s*.128,.284,-.213,.049,.289,.056,NAVY,8*s)
  p.oval(s*.129,.059,-.166,.13,.129,.257,NAVY)
  p.oval(s*.129,-.078,-.368,.111,.187,.103,NAVY)
  p.oval(s*.129,-.226,-.431,.135,.095,.175,CREAM)
 p.oval(0,.851,.047,.403,.411,.376,hair)
 p.oval(0,.813,-.044,.377,.368,.356,SKIN)
 for s in SIDES:
  p.oval(s*.375,.786,-.036,.063,.076,.066,SKIN)
  p.oval(s*.129,.807,-.37,.047,.071,.029,"29192b")
  p.oval(s*.126+.009,.835,-.393,.016,.019,.013,"fff9eb00")
  p.oval(s*.213,.735,-.323,.062,.033,.021,"ff8f74",0,s*-28)
  p.oval(s*.143,.913,-.354,.068,.014,.016,hair,-s*8)
 p.oval(0,.687,-.373,.047,.029,.017,"9c483e")
 for j in 13:
  var a = j*TAU/13.
  p.oval(.319*sin(a),.816+.237*cos(a),-.306*cos(a),.123,.173,.138,hair,17*cos(a))
 if visitor:
  p.oval(0,1.113,.094,.392,.213,.353,hair)
  p.oval(0,1.326,.147,.183,.157,.155,SUN)
  p.oval(0,1.393,.164,.198,.154,.173,hair)
 else:
  p.oval(0,1.167,.029,.441,.199,.416,CREAM)
  p.oval(0,1.09,.016,.439,.077,.417,NAVY)
  p.oval(0,1.056,-.324,.375,.052,.32,NAVY)
  p.oval(0,1.154,-.397,.066,.066,.027,SUN)
  for s in SIDES:
   p.oval(.287*s,.313,-.214,.102,.102,.272,top,0,-s*3,-11)
   p.oval(.291*s,.281,-.464,.092,.09,.102,SKIN)

func build(stage,p):
 _shell(p)
 _console(p)
 var boat = stage.put("boat",p)
 _instruments(stage,p,boat)
 _person(p,false)
 stage.put("pilot",p,Vector3(.43,1.075,.536),boat)
 _person(p,true)
 p.oval(-.309,.307,-.128,.092,.094,.227,"765aa3",0,-12,7)
 p.oval(-.367,.277,-.351,.093,.082,.089,SKIN)
 var swimmer = stage.put("swimmer",p)
 p.oval(.038,.171,0,.099,.234,.099,"765aa3",-11)
 p.oval(.091,.404,0,.092,.119,.094,SKIN)
 stage.put("arm",p,Vector3(.313,.339,0),swimmer)
 p.hoop(Vector3.ZERO,.475,.102,CORAL_RED,false,CREAM)
 stage.put("float",p)
 p.tube(0,0,0,.023,1.,"ffcf6b44")
 stage.put("line",p)
 stage.copy("guest","swimmer",Vector3(-.43,1.075,.536),boat)
 stage.copy("sleeve","arm",Vector3(.313,.339,0),stage.nodes.guest).rotation.x = -1.82
 # Reusable spray clouds avoid particle emitters on mobile.
 for i in 28:
  var u = i/28.
  var r = .028+.053*absf(sin(i*2.4))
  p.oval(1.01+u*1.4+.15*cos(i),.053+sin(PI*u)*(.18+.52*absf(sin(i*3.7))),
   5.02*u-.35,r,.85*r,1.87*r,"d7faff77" if i%3 else "faffff55",0,18,-21)
 stage.put("spray",p,Vector3.ZERO,boat)
 stage.copy("foam","spray",Vector3.ZERO,boat)

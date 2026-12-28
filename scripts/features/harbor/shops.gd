extends RefCounted

# Local +Z faces the promenade. All pieces of a storefront share the same
# occluder, with one instanced draw per primitive and one for the lettering.
const Pier=preload("res://scripts/features/quay/pier_art.gd")
const STALLS=[
 # x, sign, sign centre, sign width, colour, collision half-width / depth, roof
 [25.,"Bay Festival",Vector3(0,2.84,1.91),4.18,"90314b",3.04,1.93,4.78],
 [42.,"Night Bites",Vector3(-.75,2.94,1.62),3.73,"97392c",3.5,1.76,3.98],
 [55.,"Pet Salon",Vector3(0,3.14,2.17),3.52,"79405c",3.1,1.98,4.54],
 [79.,"Beach Camp",Vector3(0,2.76,2.32),3.18,"255547",3.54,2.06,4.23],
 [92.,"Pier Workshop",Vector3(0,3.09,2.05),4.03,"2a5059",3.35,2.07,4.21],
 [111.,"Pearl Island Ferry",Vector3(0,3.03,2.21),5.02,"225773",3.38,2.04,4.5]]
const CREAM=Pier.MILK
const HONEY=Pier.BRASS
const LIGHT=Pier.GLOW
const NAVY=Pier.INK
const GLASS="f1b473"
const OAK="794530"
const GREEN="327663"
const CORAL="db5344"
const SIDES=Pier.SIDES
var art=Pier.new()
var b=art.boxes

func build(s):
 for i in STALLS.size():
  var row=STALLS[i]
  var unit=art._group(s,"HarborShop"+str(i),Vector2(row[0],34.7))
  match i:
   0:_tickets()
   1:_truck()
   2:_salon()
   3:_camp()
   4:_workshop()
   5:_ferry()
  var panel=row[2]
  var width=row[3]
  b._piece(panel,Vector3(width,.7,.122),OAK)
  b._piece(panel+Vector3.BACK*.064,Vector3(width-.05,.66,.042),HONEY)
  b._piece(panel+Vector3.BACK*.088,Vector3(width-.117,.589,.042),row[4])
  for side in SIDES:
   art._ball(panel+Vector3(side*(width*.5-.185),0,.116),Vector3.ONE*.08,LIGHT)
  var far_range=[49.,73.,99.][s.quality]
  var shell=art._batch(s,unit,b,b.cube,far_range)
  b._words(s,shell,row[1],panel+Vector3.BACK*.153,width-.59,.405)
  art._finish(s,unit,far_range)
  art._solid(s,unit,row[5],row[7],row[6])
  s.bulb(unit.position+Vector3(panel.x,2.16,2.29),"ffbe78",5.1,5.3)

func _awning(x,y,z,w,color,count):
 var step=w/count
 for i in count:
  var xx=x+step*(i-(count-1)*.5)
  var cloth=CREAM if i%2 else color
  b._box(xx,y,z,step,.085,.85,cloth,.27)
  b._box(xx,y-.16,z+.38,step,.145,.067,cloth)
  art._ball(Vector3(xx,y-.224,z+.38),Vector3(step,.176,.067),cloth)
 for side in SIDES:
  var end=x+side*(w*.5-.09)
  art._rod(Vector3(end,y-.58,z-.41),Vector3(end,y-.131,z+.38),.036,OAK)

func _counter(x,z,w,tone):
 b._box(x,.553,z,w,1.11,.63,tone)
 for i in 11:
  b._box(x+(i-5)*w/11.,.535,z+.33,w/11.-.018,.798,.042,Pier.WOOD)
 for height in [.105,.949]:
  b._box(x,height,z+.34,w+.02,.071,.068,OAK)
 b._box(x,1.127,z,w+.14,.135,.84,CREAM)
 b._box(x,1.19,z,w+.205,.061,.89,OAK)

func _tickets():
 # The ticket booth has a scalloped circus roof, scalloped brass fretwork
 # and a pair of tied balloon bouquets on the rail.
 b._box(0,1.22,-.55,4.58,2.44,2.21,"a33c4d")
 b._box(0,1.67,.584,4.42,1.63,.106,GLASS)
 for x in [-2.17,0.,2.17]:
  b._box(x,1.73,.68,.125,1.71,.15,CREAM)
 for side in SIDES:
  var x=side*2.42
  b._box(x,1.34,0,.29,2.68,3.3,"b54057")
  for z in [-1.53,1.53]:
   art._disk(Vector3(x,1.41,z),.16,2.82,CREAM)
   for y in [.16,.46,2.16,2.47]:art._disk(Vector3(x,y,z),.2,.104,HONEY)
  for j in 3:
   var top=Vector3(x+side*(.36+.23*j),1.98+.34*(j%2)-.17*j,1.61+.08*j)
   art._rod(Vector3(x,.62,1.46),top,.015,CREAM)
   art._ball(top,Vector3(.41,.54,.41),[HONEY,CORAL,"399eaa"][j])
  # A little ticket roll at either window.
  art._disk(Vector3(side*1.53,1.366,1.48),.145,.22,HONEY,Vector3.BACK)
  art._disk(Vector3(side*1.53,1.366,1.607),.056,.036,OAK,Vector3.BACK)
  b._box(side*1.34,1.248,1.44,.42,.041,.202,HONEY)
 _counter(0,1.478,4.62,CORAL)
 for j in 15:
  var x=(j-7)*.4
  var color=CREAM if j%2 else CORAL
  for side in SIDES:
   b._box(x,3.14,side*.981,.4,.159,2.211,color,.475*side)
   art._ball(Vector3(x,2.558,1.935*side),Vector3(.41,.396,.158),color)
   art._ball(Vector3(x,2.523,2.021*side),Vector3.ONE*.095,LIGHT)
 b._box(0,3.692,0,6.06,.14,.15,OAK)
 for side in SIDES:
  art._disk(Vector3(side*2.64,4.,0),.042,.782,OAK)
  art._ball(Vector3(side*2.64,4.45,0),Vector3.ONE*.175,HONEY)
  for j in 5:
   b._box(side*(2.58-.148*j),4.136,0,.149,.36-j*.066,.067,CORAL)
 var center=Vector3(0,3.82,1.048)
 art._disk(center,.71,.144,"90314b",Vector3.BACK)
 art._ring(center+Vector3.BACK*.083,.66,.047,HONEY)
 for i in 5:
  var a=PI*.5+TAU*i/5.
  art._rod(center+Vector3.BACK*.115+art._radial(a)*.521,center+Vector3.BACK*.115+art._radial(a+TAU*.4)*.521,.066,LIGHT)

func _truck():
 # A two-tone food van with whitewall tyres and a raised serving hatch.
 var paint="339899"
 b._box(0,.53,0,6.66,.29,2.64,NAVY)
 b._box(-.72,1.623,0,5.19,2.18,2.79,paint)
 b._box(-.72,2.736,0,5.28,.203,2.88,CREAM)
 b._box(2.58,1.47,0,1.4,1.896,2.66,CREAM)
 b._box(2.58,1.899,0,1.45,.815,2.72,"366176")
 b._box(2.58,2.454,0,1.555,.183,2.806,paint)
 b._box(2.632,1.043,0,1.51,.837,2.76,paint)
 b._box(3.369,.555,0,.223,.184,2.903,CREAM)
 for side in SIDES:
  for x in [1.968,3.204]:
   b._box(x,1.94,side*1.37,.132,.98,.07,CREAM)
  b._box(-.72,.87,side*1.403,5.17,.16,.079,CREAM)
  for x in [-2.13,2.51]:
   for ring in [[.478,1.247,.36,"293139"],[.313,1.442,.071,CREAM],[.201,1.497,.066,CORAL],[.086,1.54,.063,HONEY]]:
    art._disk(Vector3(x,.478,side*ring[1]),ring[0],ring[2],ring[3],Vector3.BACK)
  art._disk(Vector3(3.419,1.14,side*.948),.179,.093,LIGHT,Vector3.RIGHT)
 b._box(-.756,1.875,1.416,4.35,1.269,.128,OAK)
 b._box(-.756,1.875,1.485,4.16,1.145,.04,"422d31")
 b._box(-.756,1.286,1.658,4.535,.104,.677,HONEY)
 _awning(-.75,2.528,1.838,4.804,CORAL,13)
 for j in 4:
  var x=-2.52+.308*j
  art._disk(Vector3(x,1.499,1.738),.092,.32,[CORAL,HONEY,CREAM,GREEN][j])
  art._disk(Vector3(x,1.704,1.738),.043,.11,CREAM)
 for j in 5:
  b._box(.569,2.136-j*.125,1.529,1.03-.09*(j%3),.036,.023,CREAM)
  b._box(1.152,2.136-j*.125,1.529,.145,.036,.023,HONEY)
 for x in [-1.64,-.75,.14]:
  b._box(x,2.822,1.383,.076,.571,.106,OAK)
 # Oversized layered sandwich above the cab.
 for i in 5:
  art._ball(Vector3(.91,2.994+i*.106,.01),Vector3(1.65,[.312,.163,.239,.139,.515][i],1.21),["ee9632",GREEN,OAK,CORAL,"fba844"][i])
 for j in 6:
  art._ball(Vector3(.5+j*.159,3.573+.051*sin(j*.641),.312),Vector3(.088,.052,.089),CREAM)

func _cabin(paint,roof,trim):
 b._box(0,1.47,-.24,5.799,2.94,3.646,paint)
 b._box(0,.202,-.24,5.89,.391,3.714,trim)
 for side in SIDES:
  for z in [-1.999,1.532]:
   b._box(side*2.851,1.61,z,.194,2.82,.24,trim)
  b._box(0,3.44,side*1.107-.174,6.562,.16,2.558,roof,side*.489)
  b._box(0,2.88,side*2.207-.174,6.659,.173,.168,trim)
  # The side halves meet under the ridge beam.
  for i in 8:
   b._box(side*2.858,2.935+i*.13,-.174,.087,.131,4.066-i*.496,paint)
  for i in 5:
   var z=side*(.24+i*.426)-.174
   b._box(0,4.121-(.24+i*.426)*.53,z,6.571,.079,.081,trim)
 b._box(0,4.091,-.174,6.731,.187,.299,trim)
 for x in [-1.899,1.899]:
  b._box(x,1.531,1.607,1.585,1.67,.117,trim)
  b._box(x,1.531,1.692,1.398,1.468,.078,GLASS)
  b._box(x,1.53,1.77,.066,1.491,.072,trim)
  b._box(x,1.745,1.772,1.43,.074,.076,trim)
  b._box(x,.708,1.762,1.681,.11,.344,trim)
 b._box(0,1.232,1.629,1.569,2.476,.18,trim)
 b._box(0,1.178,1.756,1.333,2.341,.137,roof)
 b._box(0,1.649,1.839,1.,1.018,.06,GLASS)
 b._box(0,.525,1.858,1.033,.606,.054,trim)
 art._ball(Vector3(.483,1.052,1.897),Vector3.ONE*.139,HONEY)
 _awning(0,2.59,1.977,2.336,roof,7)

func _salon():
 _cabin("f7c49b","a94f64",CREAM)
 # Paw medallion and two small baskets of shampoo and rolled towels.
 var crest=Vector3(0,3.874,1.226)
 art._disk(crest,.62,.157,"79405c",Vector3.BACK)
 art._ring(crest+Vector3.BACK*.091,.589,.043,HONEY)
 art._ball(crest+Vector3(0,-.113,.11),Vector3(.571,.421,.122),CREAM)
 for j in 4:
  art._ball(crest+Vector3((j-1.5)*.201,.239-.096*absf(j-1.5),.116),Vector3(.15,.192,.086),CREAM)
 for side in SIDES:
  art._lantern(Vector3(side*.993,1.997,1.888),LIGHT,.585)
  var x=1.928*side
  for j in 3:
   var xx=x+.327*(j-1)
   art._disk(Vector3(xx,.941,1.873),.122,.389,["73c8bf","ed886f","f4c45f"][j])
   art._disk(Vector3(xx,1.165,1.873),.069,.084,CREAM)
   art._disk(Vector3(xx,.474,1.87),.153,.443,CREAM,Vector3.BACK)
   art._disk(Vector3(xx,.474,2.095),.083,.033,"d7a074",Vector3.BACK)
  b._box(x,.229,1.929,1.263,.446,.597,"529f92")
  b._box(x,.426,1.929,1.298,.061,.629,HONEY)

func _camp():
 # A canvas A-frame with a recessed tent opening, tied flaps and pine badge.
 var khaki="ebb159"
 b._box(0,.089,0,6.321,.169,4.261,OAK)
 for i in 17:
  b._box(0,.221+.205*i,-1.88,5.49-.318*i,.207,.124,"856337")
 for side in SIDES:
  var tilt=side*.688
  for i in 9:
   var z=(i-4)*.496
   b._piece(Vector3(side*1.488,1.945,z),Vector3(.117,4.532,.504),khaki if i%2 else "f2c574",Basis(Vector3.BACK,tilt))
  for z in [-2.19,2.19]:
   art._rod(Vector3(0,3.765,z),Vector3(side*2.997,.126,z),.066,GREEN)
  art._rod(Vector3(side*.807,2.639,-2.156),Vector3(side*3.407,.163,-2.209),.019,CREAM)
  art._rod(Vector3(0,3.772,1.88),Vector3(side*1.846,.164,1.88),.103,OAK)
  # Rolled entrance curtains extend from the eaves to the tie-backs.
  for j in 5:
   var foot=side*(1.576+j*.264)
   art._rod(Vector3(side*.07*j,3.57-j*.11,1.964),Vector3(foot,.237,1.964),.144,"d88540" if j%2 else "efa965")
  art._rod(Vector3(side*.953,1.151,2.063),Vector3(side*1.957,1.151,2.063),.066,CREAM)
  art._lantern(Vector3(side*1.324,1.669,2.148),LIGHT,.77)
  # Pack a stack of bedrolls beside the entrance.
  for j in 3:
   var xx=side*(2.362 if j==2 else 2.122+j*.486)
   var h=.372 if j<2 else .785
   art._disk(Vector3(xx,h,1.612),.234,1.256,[GREEN,"648353","aea565"][j],Vector3.BACK)
   art._disk(Vector3(xx,h,2.252),.132,.039,CREAM,Vector3.BACK)
   art._disk(Vector3(xx,h,2.276),.068,.031,OAK,Vector3.BACK)
 b._box(0,3.793,0,.187,.122,4.754,GREEN)
 _counter(0,1.144,2.655,GREEN)
 for i in 4:
  b._box(0,3.292+i*.167,2.247,.963-i*.21,.181,.064,GREEN)
 art._disk(Vector3(0,3.998,2.246),.094,.078,HONEY,Vector3.BACK)

func _workshop():
 _cabin("e1ae71","327370","734133")
 # Brass enamel gear over a carpentry shop with pottery curing in the sun.
 var hub=Vector3(0,3.832,1.196)
 art._disk(hub,.453,.125,OAK,Vector3.BACK)
 art._ring(hub+Vector3.BACK*.073,.37,.075,HONEY)
 art._disk(hub+Vector3.BACK*.129,.136,.128,CREAM,Vector3.BACK)
 for j in 10:
  var a=TAU*j/10.
  b._piece(hub+art._radial(a)*.444+Vector3.BACK*.092,Vector3(.148,.131,.156),HONEY,Basis(Vector3.BACK,a))
 for side in SIDES:
  art._lantern(Vector3(side*2.783,2.176,1.878),LIGHT,.83)
  var x=1.987*side
  for dx in SIDES:b._box(x+dx*.657,.421,1.991,.073,.809,.48,OAK)
  for height in [.2,.808]:
   b._box(x,height,1.987,1.687,.075,.662,Pier.WOOD)
   for j in 3:
    var xx=x+.446*(j-1)
    var tone=["ab523b","4495a8","f2bf6d"][j]
    art._ball(Vector3(xx,height+.218,2.09),Vector3(.399,.39,.399),tone)
    art._disk(Vector3(xx,height+.409,2.09),.117,.115,tone)
    art._disk(Vector3(xx,height+.473,2.09),.14,.056,CREAM)
    art._disk(Vector3(xx,height+.504,2.09),.105,.01,OAK)

func _ferry():
 # Open waiting shelter with wraparound windows, seats, luggage and a clock.
 b._box(0,.117,-.018,6.862,.217,4.287,"6c96a0")
 b._box(0,1.52,-1.821,6.689,2.643,.124,"548396")
 for j in 7:
  b._box((j-3)*1.074,1.417,-1.725,.079,2.576,.143,CREAM)
 for side in SIDES:
  var x=side*3.23
  for z in [-1.799,1.814]:
   art._disk(Vector3(x,1.553,z),.115,2.917,"226381")
   for y in [.288,.526,2.532,2.756]:art._disk(Vector3(x,y,z),.161,.11,HONEY)
  b._box(0,2.917,side*1.002,7.446,.179,2.148,"2a7894",side*.238)
  b._box(0,2.653,side*2.029,7.538,.207,.11,CREAM)
  for y in [.726,1.126]:
   b._box(x,y,0,.072,.097,3.66,CREAM)
  # Slatted benches, with space for passengers in the middle.
  var seat=side*1.875
  for dx in SIDES:b._box(seat+.828*dx,.41,-.838,.144,.473,.684,NAVY)
  for j in 4:
   b._box(seat,.674,-1.128+.182*j,2.265,.105,.163,"c97d3f")
   b._box(seat,.842+.182*j,-1.22,2.265,.162,.098,"c97d3f")
  var ring=Vector3(x,1.58,1.98)
  for j in 20:
   art._rod(ring+art._radial(TAU*j/20.)*.439,ring+art._radial(TAU*(j+1)/20.)*.439,.101,CREAM if j%5<2 else CORAL)
  art._lantern(Vector3(x,2.36,1.966),LIGHT,.674)
  # Baggage straps, clasps and a small carry handle.
  var bag=side*2.126
  var paint="c0613e" if side<0 else "489488"
  b._box(bag,.613,1.124,.946,.762,.532,paint)
  for dx in SIDES:
   b._box(bag+dx*.298,.613,1.124,.071,.775,.553,OAK)
   b._box(bag+dx*.298,.767,1.413,.093,.088,.033,HONEY)
   b._box(bag+dx*.154,1.056,1.124,.055,.129,.087,OAK)
  b._box(bag,1.111,1.124,.346,.056,.087,OAK)
 b._box(0,3.196,0,7.59,.132,.242,CREAM)
 var dial=Vector3(0,3.771,.89)
 art._disk(dial,.698,.252,NAVY,Vector3.BACK)
 art._disk(dial+Vector3.BACK*.136,.595,.073,CREAM,Vector3.BACK)
 art._ring(dial+Vector3.BACK*.174,.59,.042,HONEY)
 dial.z+=.201
 for i in 12:
  var a=TAU*i/12.
  art._rod(dial+art._radial(a)*.446,dial+art._radial(a)*.518,.022,NAVY)
 art._rod(dial,dial+Vector3(-.261,.155,0),.041,NAVY)
 art._rod(dial,dial+Vector3(.322,.214,0),.035,NAVY)
 art._ball(dial+Vector3.BACK*.029,Vector3.ONE*.106,CORAL)

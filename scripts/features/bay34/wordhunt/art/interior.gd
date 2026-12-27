extends "res://scripts/features/bay34/wordhunt/art/sitting_room.gd"

const PANE="acdfe4"
const MAPLE="c8824f"
const SUN="ffdd91"
const TEAL="205857"

func prop(room,key):
 match room:
  "cafe":_cafe(key)
  "market":_market(key)
  "home":_household(key)
 return mesh_node(key)

func build_room(room):
 _walls(room)
 match room:
  "cafe":_coffee_shop()
  "market":_greengrocer()
  "home":_lounge()
 return mesh_node("Interior")

func _walls(room):
 var wall={"cafe":"ffdfaa","market":"d5e8db","home":"b9d6c8"}[room]
 # Keep walls beyond the full camera orbit, including magnified pans.
 b(0,6.,-3.54,35.,14.,.16,wall)
 for s in [-1,1]:
  b(16.52*s,6.,0,.18,14.,39.,wall)
  b(16.39*s,.81,0,.132,1.68,39.,TEAL)
  b(16.33*s,1.65,0,.22,.103,39.,OAK)
  for i in 12:b(16.41*s,3.82,i-.175,.12,4.32,.046,CREAM)
 b(0,.747,-3.398,34.,1.54,.12,TEAL)
 b(0,1.524,-3.327,34.,.074,.141,OAK)
 b(0,-.154,0,40.,.288,36.,"815138")
 for j in 17:
  var z=.667*j-3.07
  if room=="market":
   for i in 27:b((i-13)*.662,-.056,z,.648,.112,.652,"ecdcbf" if (i+j)%2 else "72aca0")
  else:
   for i in 6:b((i-2.5)*3.7+(j%2-.5)*1.44,-.056,z,3.683,.112,.655,
    ["c98c58","e1ac73","d79a6c","c78a5c"][(i+j*3)%4])

func _bay_window(x,w,wood):
 # Stacked, recessed panes frame the sea, hills and treetops at the sill.
 b(x,3.18,-3.32,w,3.61,.17,wood)
 b(x,3.18,-3.19,w-.17,3.42,.11,PANE)
 b(x,2.,-3.106,w-.172,.819,.074,"52aec7")
 for i in 8:
  var u=x+(i-3.5)*w*.111
  oval(u,2.41,-3.062,.122*w,.363+.27*sin(8*i),.051,"71af88")
  oval(u,2.28+.103*sin(i*5.4),-3.004,.094*w,.284,.054,"55885d")
  if i%3==1:
   oval(u,3.927-.185*sin(i*1.9),-3.049,.124*w,.149,.042,IVORY)
   oval(u+w*.077,3.847-.185*sin(i*1.9),-3.044,.095*w,.117,.04,IVORY)
 for i in [-1,0,1]:
  b(x+i*w*.481,3.176,-2.972,.089,3.55,.112,wood)
  b(x,3.17+i*1.747,-2.98,w,.087,.125,wood)
 b(x,1.408,-2.93,w+.273,.127,.507,CREAM)
 b(x,1.322,-2.99,w+.142,.057,.34,WOOD)

func _fronds(x,y,z,r):
 tapered(x,y+.287*r,z,.313*r,.578*r,"a14c31")
 tube(x,y+.547*r,z,.344*r,.115*r,"cc713b")
 tube(x,y+.617*r,z,.295*r,.05*r,BARK)
 for i in 12:
  var a=i*2.4
  var h=r*(1.124+.336*cos(i*33.))
  var shift=Vector3(sin(a)*.398*r,h,cos(a)*.398*r)
  stick(Vector3(x,y+.613*r,z),Vector3(x,y,z)+shift,.019*r,LEAF)
  oval(x+shift.x,y+h,z+shift.z,.157*r,.441*r,.117*r,[MINT,PINE,LEAF,"8aba44"][i%4],0,i*137.5,47)

func _pendant(x,y,z,tint):
 tube(x,y+1.79,z,.017,3.184,INK)
 tube(x,y+.327,z,.087,.134,BRASS)
 tapered(x,y+.177,z,.284,.237,tint)
 tube(x,y+.058,z,.298,.047,BRASS)
 tube(x,y+.026,z,.251,.033,SUN)
 ball(x,y-.014,z,.134,.131,.134,"fffacf")

func _awning(width,count,y,z,tint):
 var w=width/count
 for i in count:
  var x=(i-(count-1)*.5)*w
  var col=tint if i%2 else CREAM
  b(x,y+.212,z-.419,w+.002,.114,.98,col,0,0,24)
  b(x,y-.038,z,w+.002,.163,.085,col)
  oval(x,y-.106,z,.502*w,.156,.048,col)

func _stand(y,z,w,tint,surface_color):
 b(0,y*.5-.046,z,w-.111,y-.112,1.208,tint)
 b(0,y-.134,z,w,.05,1.247,BEAN)
 b(0,y-.063,z,w+.035,.123,1.266,surface_color)
 b(0,y-.069,z+.635,w+.041,.024,.025,BRASS)
 for s in [-1,1]:
  b(s*(w*.5-.112),y*.5-.083,z,.082,y-.167,1.243,BARK)
  b(s*(w*.5-.067),y*.5-.083,z,.026,y-.167,.073,OAK)

func _coffee_shop():
 _bay_window(-4.978,3.07,TEAL)
 _bay_window(4.978,3.07,TEAL)
 _awning(7.52,19,3.654,-2.099,TEAL)
 # Chalkboard, understated gilded motif and cup emblem.
 b(0,2.617,-3.237,6.726,1.926,.178,WOOD)
 b(0,2.614,-3.132,6.578,1.777,.041,JADE)
 for s in [-1,1]:
  b(0,2.632+s*.799,-3.087,6.414,.037,.036,SUN)
  b(3.184*s,2.632,-3.087,.039,1.606,.036,SUN)
  for i in 6:
   var x=s*(.621+i*.385)
   b(x,2.924,-3.089,.392,.021,.034,CREAM)
   for j in [-1,1]:oval(x,2.924+j*.063,-3.073,.117,.034,.024,SUN,24*s*j)
 tube(0,2.911,-3.037,.42,.074,BRASS,0,90)
 tube(0,2.911,-2.983,.386,.072,INK,0,90)
 b(0,2.746,-2.92,.529,.041,.036,CREAM)
 ball(0,2.916,-2.93,.214,.159,.041,CREAM)
 b(0,2.974,-2.933,.426,.116,.051,CREAM)
 hoop(.184,2.929,-2.919,.095,.287,.088,CREAM,0,90)
 for i in range(-1,2):oval(i*.092,3.126,-2.917,.013,.065,.028,CREAM,12)
 _stand(2.05,-1.31,7.06,TEAL,"ce8d59")
 _stand(1.495,0.,6.644,TEAL,"e2a66b")
 _stand(.96,1.365,6.47,TEAL,"f2c892")
 for j in 3:
  var y=[2.05,1.495,.96][j]
  var z=[-1.31,0.,1.365][j]
  for i in range(-12,13):
   b(i*.244,y-.32,z+.608,.224,.286,.028,"347265" if i%2 else "2c685f")
  for i in range(-2,3):
   var x=i*[1.39,1.305,1.225][j]
   b(x,y-.212,z+.628,.491,.145,.021,BARK)
   b(x,y-.212,z+.645,.431,.113,.024,CREAM)
   for k in [-1,0,1]:b(x+k*.092,y-.211,z+.668,.064,.025,.021,BARK)
 for s in [-1,1]:
  _pendant(3.88*s,2.747,-.764,TEAL)
  _fronds(4.48*s,.001,1.596,1.24)
  _fronds(3.986*s,1.423,-2.732,.762)
  tube(3.92*s,.792,2.64,.506,.095,MAPLE)
  tube(3.92*s,.4,2.64,.066,.791,INK)
  tube(3.92*s,.033,2.64,.309,.064,INK)
  b(4.441*s,.671,-.603,1.649,1.341,2.91,TEAL)
  b(4.441*s,1.37,-.603,1.754,.142,2.996,"e6ad76")
 _espresso(-4.456,1.443,-.644)
 for i in 4:
  var x=3.951+i*.335
  var y=1.444
  tube(x,y+.201,-.969,.149,.397,[BARK,WOOD,CARAMEL,TEAL][i])
  tube(x,y+.418,-.969,.157,.058,BRASS)
  b(x,y+.216,-.827,.185,.134,.021,CREAM)
 _fronds(4.28,1.443,-.095,.711)

func _espresso(x,y,z):
 b(x,y+.531,z-.239,1.266,1.05,.428,"b93227")
 b(x,y+.812,z,1.357,.421,.787,"bf4333")
 b(x,y+.097,z,1.332,.182,.884,INK)
 b(x,y+.191,z+.132,1.264,.041,.581,"b8c1c5")
 b(x,y+1.055,z,1.334,.068,.842,BRASS)
 for s in [-1,1]:
  tube(x+s*.364,y+.548,z+.197,.111,.143,INK)
  tube(x+s*.364,y+.826,z+.419,.122,.045,BRASS,0,90)
  tube(x+s*.364,y+.826,z+.445,.092,.024,CREAM,0,90)
  b(x+s*.342,y+.833,z+.462,.021,.072,.016,INK,-28)
 for i in 5:tube(x+(i-2)*.087,y+.821,z+.438,.032,.087,INK,0,90)

func _greengrocer():
 for s in [-1,1]:
  _cold_case(s*4.421,-1.788)
  b(s*3.888,3.817,-.571,1.637,.132,.53,"567e80")
  b(s*3.888,3.749,-.571,1.553,.059,.437,IVORY)
  for j in range(-1,2,2):tube(s*3.888+j*.601,4.672,-.571,.025,1.69,NAVY)
 _awning(6.928,17,3.553,-2.077,"d6543d")
 b(0,2.378,-2.977,6.742,1.773,.063,"75372c")
 for i in 5:
  var x=(i-2)*1.32
  var color=[PINE,CHERRY,"ba7d27",BLUE,PINE][i]
  b(x,2.578,-2.839,1.25,1.269,.12,color)
  b(x,3.113,-2.766,1.166,.05,.035,CREAM)
  for j in range(-1,2):
   b(x+.242*j,2.81,-2.754,.099,.269,.051,SUN,j*21)
  b(x,2.564,-2.73,.953,.036,.039,CREAM)
 for j in 3:
  var y=[2.05,1.495,.96][j]
  var z=[-1.31,0.,1.365][j]
  var w=[1.39,1.305,1.225][j]
  _stand(y,z,5*w+.133,"295948","8eb063")
  for i in 6:
   var dx=(i-2.5)*w
   b(dx,y+.019,z,.059,.172,1.244,MAPLE)
   b(dx,y-.143,z+.648,.071,.401,.066,WOOD)
  for i in 5:
   var x=(i-2)*w
   for k in 3:
    b(x,y+.024-k*.147,z+.638,w-.072,.127,.049,["e4ae64","ce8d49","e2ae76"][k])
   for s in [-1,1]:tube(x+(w*.5-.108)*s,y-.144,z+.673,.022,.034,BARK,0,90)
   b(x,y-.168,z+.682,.414,.201,.028,JADE)
   b(x,y-.163,z+.705,.367,.147,.025,CREAM)
   for k in range(-1,2):b(x+k*.075,y-.163,z+.722,.042,.084,.014,INK,k*12)
 for i in range(-2,3):
  b(i*1.214,.262,1.984,1.152,.386,.072,"32725b")
  b(i*1.214,.265,2.031,.379,.082,.038,JADE)
 for s in [-1,1]:
  for j in 4:
   var y=.186+j*.213
   var x=s*4.1
   b(x,y,1.267,.971,.357,.862,["d94329","e89d25"][j%2])
   b(x,y+.189,1.267,1.039,.077,.971,CHERRY)
   b(x,y,1.702,.387,.051,.024,NAVY)
  for j in [-1,1]:
   stick(Vector3(s*4.1,.998,1.267+j*.421),Vector3(s*4.1,1.635,1.267+j*.421),.041,NAVY)
  b(s*4.1,1.636,1.267,.078,.081,.924,NAVY)

func _cold_case(x,z):
 b(x,1.901,z,1.803,3.796,.251,"22545e")
 for sign_x in [-1,1]:b(x+.893*sign_x,1.911,z+.461,.104,3.822,1.167,"3d7069")
 b(x,3.599,z+.556,1.813,.37,1.142,"36746c")
 b(x,3.612,z+1.151,1.657,.225,.042,"e1f8e4")
 for row in 4:
  var y=.487+row*.754
  b(x,y-.059,z+.58,1.763,.12,1.036,"e8e2c2")
  b(x,y-.059,z+1.115,1.751,.071,.05,"6bb3b5")
  for i in 5:
   var u=x+(i-2)*.33
   var color=[AQUA,"75953f","d79033","bc4843"][row]
   if row%2:
    b(u,y+.246,z+.724,.278,.492,.416,color)
    b(u,y+.222,z+.94,.186,.185,.022,IVORY)
    b(u,y+.417,z+.94,.179,.039,.023,SUN)
   else:
    tube(u,y+.214,z+.733,.139,.435,color)
    tube(u,y+.431,z+.733,.144,.051,BRASS)
    tube(u,y+.227,z+.733,.142,.194,CREAM)
    b(u,y+.224,z+.873,.123,.079,.018,color)

func _lounge():
 _bay_window(0,4.508,CREAM)
 for s in [-1,1]:
  for i in 5:
   var x=s*(2.161-.181*i)
   b(x,3.077,-2.691,.197,3.537,.174,"cd6950" if i%2 else "de8765")
   b(x,3.119,-2.588,.19,3.51,.118,"e59572" if i%2 else "eca383")
   b(x,2.628,-2.49,.207,.114,.087,SUN)
  _bookcase(s*4.25)
  _chair(s*4.292,.525)
  _fronds(s*3.894,.007,2.319,1.135)
  _pendant(s*2.692,2.994,-1.611,"e7ac65")
  b(s*2.914,2.913,-3.259,.928,1.347,.217,BARK)
  b(s*2.914,2.913,-3.132,.829,1.246,.043,CREAM)
  for k in 3:
   b(s*2.914,2.663+.287*k,-3.082,.588,.271,.042,[PINE,HONEY,"6494b3"][k])
  tube(s*2.943,3.177,-3.042,.106,.039,SUN,0,90)
 # The upper shelf over a low sideboard. Front row is a separate table.
 _stand(2.05,-1.31,7.067,"be7545","e4ab72")
 _stand(1.495,0.,6.644,"ad673d","f1c787")
 for i in range(-2,3):
  for row in 3:
   var y=1.138-row*.398
   b(i*1.262,y,.631,1.183,.355,.074,"cd8353")
   b(i*1.262,y,.674,1.088,.276,.037,"e19760")
   tube(i*1.262,y,.733,.064,.089,BRASS,0,90)
  for j in 6:
   var x=i*1.32+.192*(j-2.5)
   b(x,1.683,-.634,.173,.317,.103,[WOOD,"9c6747","ab6034"][j%3])
 for s in [-1,1]:
  for t in [-1,1]:
   stick(Vector3(s*2.871,.847,1.365+t*.381),Vector3(s*2.954,.005,1.365+t*.492),.064,BARK)
 b(0,.829,1.365,6.047,.186,1.092,BARK)
 b(0,.889,1.365,6.378,.142,1.313,"e4ae78")
 for s in [-1,1]:
  tube(s*3.176,.887,1.365,.656,.141,"e4ae78")
  b(0,.961,1.365+s*.599,6.41,.004,.019,BARK)
 b(0,.009,2.211,7.303,.017,3.022,"327879")
 for i in range(-9,10):
  for z in [2.55,3.309]:
   b(i*.379,.019,z,.221,.004,.223,"eeb667",0,45)
   b(i*.379,.023,z,.147,.004,.146,TEAL,0,45)
 for i in 70:b((i-34.5)*.104,.012,3.751,.046,.009,.174,CREAM)

func _bookcase(x):
 b(x,2.,-2.389,1.914,4.,.194,"754636")
 for s in [-1,1]:b(x+.932*s,2.,-2.027,.127,4.,.918,MAPLE)
 for j in 5:
  var y=.319+.746*j
  b(x,y,-2.046,1.962,.096,.99,OAK)
  if j==4:
   _fronds(x-.249,y+.049,-1.952,.623)
  else:
   for k in 10:
    var h=.399+.201*absf(cos((j+1)*(k+3)))
    var col=[JADE,CHERRY,BRASS,"5f8795","d37e5b",CREAM][(j+k)%6]
    var dx=x+.167*(k-4.5)
    b(dx,y+h*.5+.052,-1.929,.153,h,.473,col)
    b(dx,y+.16,-1.686,.149,.041,.014,SUN)

func _chair(x,z):
 for s in [-1,1]:
  b(x+s*.464,.217,z,.133,.424,.135,BARK)
  ball(x+s*.624,.82,z,.169,.314,.708,"277279")
 b(x,.585,z,1.361,.374,1.331,"1d656c")
 ball(x,.765,z,.659,.174,.718,"4d9d9a")
 ball(x,1.098,z-.48,.723,.72,.185,"357d82",0,0,-12)
 for k in range(-1,2):oval(x+.301*k,1.376,z-.358,.043,.037,.046,TEAL)

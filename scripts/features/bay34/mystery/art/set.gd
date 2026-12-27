extends "res://scripts/features/bay34/mystery/art/miniature.gd"

const INK="193041"
const FIR="245956"
const TEAL="2e7774"
const HONEY="ffb948"
const CREAM="fff1c8"
const CHERRY="d93740"
const BRASS="b86a37"
const WOOD="9e5738"

func bench():
 # Bezel and inlaid felt. Mark the four cardinal directions differently.
 disc(0,-.169,0,2.27,.167,INK,true)
 disc(0,-.098,0,2.241,.101,BRASS,true)
 disc(0,-.059,0,2.21,.059,HONEY,true)
 disc(0,-.031,0,2.157,.032,INK,true)
 disc(0,-.019,0,1.977,.02,"41877a",true)
 disc(0,-.012,0,1.933,.018,FIR,true)
 for j in 64:
  var a=j*PI/32.
  var p=Vector3(1.033*sin(a),-.014,1.033*cos(a))
  if j%16==0:bead(p.x,p.y,p.z,.074,.018,.074,HONEY)
  else:box(p.x,p.y,p.z,.015,.008,.069 if j%4==0 else .038,CREAM,0,a)
 # Ink well, files, pencil and a loupe at the edges of the desk.
 for j in 16:
  box(0,-.328,(j-7.5)*.53,7,.178,.527,["7b4334","895139","905339"][j%3])
 for j in 3:
  box(-1.323,-.226+j*.027,.558,.423,.025,.784,["d79c54","ddbb83","fff2bd"][j],0,-.15*j)
 rod(Vector3(-1.056,-.128,.82),Vector3(-1.273,-.128,.237),.059,HONEY)
 rod(Vector3(-1.036,-.128,.874),Vector3(-1.056,-.128,.82),.063,CHERRY)
 disc(1.246,-.102,-.553,.299,.266,INK,true)
 disc(1.246,.046,-.553,.132,.069,HONEY,true)
 disc(1.387,-.196,.592,.549,.062,BRASS,true)
 disc(1.387,-.159,.592,.513,.035,HONEY,true)
 disc(1.387,-.148,.592,.476,.034,INK,true)
 disc(1.387,-.133,.592,.417,.024,"539695",true)
 rod(Vector3(1.259,-.187,.827),Vector3(.878,-.187,1.456),.087,INK)
 # Green baize backing behind the worktop. Keep contrast low at the frame.
 for j in range(-7,8):
  box(.441*j,1.365,-1.772,.438,3.613,.138,"1d4347" if j%2==0 else "20464a")
 box(0,.078,-1.661,6,.198,.118,INK)
 box(0,.193,-1.661,6,.019,.12,BRASS)
 for i in [-1,1]:
  for j in 3:
   var x=i*(1.046+j*.191)
   var h=.85+j*.25
   tile(x,.5*h,-1.475,.187,h,.452,.029,["2e676a","543a40","344f55"][j])
   for y in [.269,h-.106]:box(x,y,-1.245,.175,.019,.014,BRASS)
 return finish()

func porch(npc):
 var day=npc<2
 var sill="99543f" if day else "233f58"
 var wall="e2b579" if day else "335271"
 var glass="98cbd0" if day else "374465"
 box(0,1.,-1.49,5,3,.271,wall)
 for i in [-1,1]:
  tile(.736*i,1.427,-1.26,1.168,1.623,.213,.057,sill)
  tile(.736*i,1.427,-1.144,1.037,1.514,.031,.037,glass)
  for j in 4:
   var h=.72+.072*sin(j)
   var x=i*(.348+j*.246)
   box(x,.669,-1.106,.205,h,.074,"50848e" if day else "202c46")
   for k in 2:box(x,.837+.137*k,-1.065,.062,.067,.017,HONEY if not day else "c7dfca")
  box(.736*i,1.441,-1.033,.053,1.527,.089,sill)
  box(.736*i,1.64,-1.034,1.069,.06,.089,sill)
 box(0,.598,-1.,3.3,.111,.364,WOOD)
 for j in range(-7,8):
  var c=["c4413a","d4862f","27797b","3561a3"][npc] if j%2 else CREAM
  tile(.212*j,2.116,-.664,.212,.503,.129,.096,c)
  box(.212*j,2.333,-1.,.211,.129,.731,c,0.,0.,.324)
  var y=1.785+.137*sin(j*1.057)
  rod(Vector3(.195*j,2.11,-.779),Vector3(.195*j,y,-.779),.012,INK)
  bead(.195*j,y,-.779,.096,.114,.096,HONEY)
  bead(.195*j,y-.007,-.765,.079,.083,.094,CREAM)
 for side in [-1.,1.]:
  var x=.773*side
  disc(x,.803,-.815,.308,.333,"ce6340",true)
  disc(x,.918,-.815,.354,.063,"faa755",true)
  for j in 7:
   var a=(j-3)*.437
   bead(x+.169*sin(a),.964+.12*cos(a),-.78+.04*cos(j),.143,.364,.126,["499652","7cb24e","216756"][j%3],-a)
  for j in 3:bead(x+.113*(j-1),1.187+.068*sin(j*3.7),-.699,.108,.106,.113,"f48466" if j%2 else HONEY)
 return finish()

func stand():
 tile(0,.327,0,.877,.613,.628,.059,WOOD,0,-PI*.5)
 for j in 3:
  box(0,.128+j*.186,.308,.867,.167,.031,BRASS)
  for s in [-1,1]:
   box(.446*s,.128+j*.186,0,.023,.167,.623,BRASS)
   disc(.38*s,.127+j*.186,.334,.038,.019,"603535")
 tile(0,.642,0,1.012,.738,.09,.069,INK,0,-PI*.5)
 tile(0,.673,0,1.015,.745,.067,.054,TEAL,0,-PI*.5)
 tile(0,.305,.339,.445,.221,.042,.037,INK)
 for j in [-1,0,1]:disc(.104*j,.305,.365,.055,.015,HONEY)
 return finish()

func marker():
 # Detective's loupe. Two sided, so it can be seen on either approach.
 rod(Vector3(.107,-.107,0),Vector3(.307,-.307,0),.105,INK)
 rod(Vector3(.207,-.207,0),Vector3(.283,-.283,0),.112,HONEY)
 disc(0,0,0,.464,.089,INK)
 disc(0,0,0,.425,.113,HONEY)
 disc(0,0,0,.327,.129,TEAL)
 for s in [-1,1]:
  box(0,0,s*.068,.049,.201,.014,CREAM)
  box(0,0,s*.068,.201,.049,.014,CREAM)
 return finish()

func keepsake(npc):
 match npc:
  0:
   for s in [-1,1]:bead(s*.033,.023,0,.131,.164,.173,CHERRY,s*-.18)
   rod(Vector3(0,.08,0),Vector3(.022,.157,0),.014,WOOD)
   bead(-.028,.127,0,.092,.039,.043,"74b439",-.51)
   bead(-.048,.053,.074,.026,.043,.019,CREAM,-.245)
  1:
   disc(0,0,0,.174,.197,CREAM,true)
   disc(0,.058,0,.177,.051,CHERRY,true)
   disc(0,.097,0,.147,.012,"522729",true)
   arc(.084,.017,0,.073,.065,.028,CREAM,-PI*.52,PI*.52,11)
   disc(0,-.024,.088,.046,.012,CHERRY)
  2:
   tile(0,0,0,.236,.137,.016,.018,CHERRY)
   tile(0,0,.008,.215,.113,.008,.012,CREAM)
   box(0,.035,.014,.215,.022,.006,INK)
   for j in 7:box(-.071+j*.011,-.023,.014,.006,.052,.009,INK)
   disc(.059,-.014,.015,.055,.017,HONEY)
  3:
   rod(Vector3(0,-.137,0),Vector3(0,.137,0),.038,"8cacae")
   rod(Vector3(0,-.138,0),Vector3(0,.069,0),.051,CHERRY)
   arc(0,.163,0,.058,.061,.041,"b7d4dc",2.22,7.21,12)
 return finish()

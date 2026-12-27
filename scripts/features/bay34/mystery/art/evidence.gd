extends "res://scripts/features/bay34/mystery/art/miniature.gd"

const PAPER="fff2cb"
const HONEY="f6b34c"
const WHITE="fff9e4"
const GOLD="ffc963"
const BRASS="b16b38"
const CHESTNUT="793f32"
const INK="192f49"
const PLUM="553349"
const RED="da4047"
const BLUE="248dcb"
const AQUA="58cec5"
const JADE="207673"
const SAND="e4c194"
const WOOD="ae673e"

# The date stamp is on the reverse of a physical tag. Pass its centre
# back to the lens so the ink follows the same pivot as the printed stock.
func evidence(item):
 var anchor:Vector3
 match item.kind:
  "basket":anchor=_basket()
  "receipt":anchor=_bill()
  "sign":anchor=_sign(item.site==14)
  "clock":anchor=_timer()
  "ticket":anchor=_ticket()
  "tag":anchor=_parcel(item.site==12)
 _stamp(anchor)
 return anchor+Vector3.FORWARD*.043

func _stamp(p):
 tile(p.x,p.y,p.z,1.02,.61,.034,.052,INK)
 tile(p.x,p.y,p.z-.019,.992,.582,.015,.041,GOLD)
 tile(p.x,p.y,p.z-.031,.952,.541,.014,.033,WHITE)
 for x in [-.438,.438]:
  for y in [-.215,.215]:
   disc(x+p.x,y+p.y,p.z-.04,.036,.009,BRASS)

func _basket():
 # Each woven strand passes behind alternating uprights. The rear row
 # sits higher, so all six scored rolls can be counted from above.
 tile(0,.32,0,1.47,.92,.63,.18,"9e542c",0,-PI*.5)
 for side in [-1.,1.]:
  for j in 10:box((j-4.5)*.128,.315,.459*side,.058,.59,.038,"da8a43")
  for j in 5:box(.73*side,.315,(j-2)*.152,.039,.6,.054,"da8a43")
  for i in 5:
   var y=.08+i*.111
   for j in 10:
    var high=(i+j)%2==0
    box((j-4.5)*.128,y,side*(.485 if high else .466),.129,.081,.039,"f4ad52" if high else "c57637")
   for j in 5:
    var high=(i+j)%2==0
    box(side*(.752 if high else .73),y,(j-2)*.152,.041,.081,.15,"ee9e43" if high else "c57637")
 for y in [.046,.604]:
  tile(0,y,0,1.57,1.05,.089,.192,"80452f",0,-PI*.5)
  tile(0,y+.027,0,1.574,1.052,.062,.185,"ef9646",0,-PI*.5)
 # Gingham napkin, bent over the lip.
 box(0,.65,.336,1.25,.022,.41,PAPER)
 for j in 13:
  var x=(j-6)*.093
  box(x,.55,.53,.093,.264,.028,"e74443" if j%2 else PAPER)
  box(x,.562,.547,.093,.089,.008,"b1253a" if j%2 else "f19072")
  box(x,.454,.547,.093,.028,.008,"b1253a" if j%2 else "f19072")
 for i in 6:
  var x=(i%3-1)*.44
  var y=.763+.19*(i/3)+.023*sin(i)
  var z=.228-.433*(i/3)
  var tilt=(i%3-1)*-.145
  bead(x,y,z,.46,.514,.479,"c76a2c",tilt)
  bead(x,y+.042,z+.014,.448,.491,.47,"f09b3c",tilt)
  for k in [-1,0,1]:
   var a=.68+.36*k
   bead(x,y+.03+.245*cos(a),z+.012+.226*sin(a),.239,.047,.036,"ffdd82",.24,0,-a)
 arc(0,.56,-.047,.733,.956,.092,CHESTNUT,0,PI)
 arc(0,.56,-.047,.729,.963,.076,"ec9f48",0,PI)
 for side in [-1,1]:
  disc(.727*side,.57,.034,.113,.12,BRASS)
  disc(.727*side,.57,.105,.068,.04,GOLD)
 # The blue ribbon on the handle matches the torn address tag.
 _bow(-.574,1.164,.024,.81)
 return Vector3(0,.349,-.542)

func _bow(x,y,z,s):
 for side in [-1.,1.]:
  bead(x+.136*side*s,y+.049*s,z,.304*s,.151*s,.099*s,BLUE,side*.39)
  bead(x+.135*side*s,y+.031*s,z+.035*s,.211*s,.073*s,.041*s,"154c8e",side*.37)
  box(x+.054*side*s,y-.136*s,z-.002,.094*s,.314*s,.031*s,"2fa7df",side*.36)
 bead(x,y,z+.045*s,.144*s,.144*s,.113*s,AQUA)

func _bill():
 # Enamel diner check holder, spring clip and a serrated receipt.
 tile(0,.754,0,1.18,1.51,.108,.109,"622e33")
 tile(0,.762,.052,1.131,1.455,.054,.083,"b15c3a")
 tile(0,.734,.093,.928,1.231,.029,.019,WHITE)
 for j in 16:box((j-7.5)*.055,.118,.093,.039,.058,.027,WHITE,PI*.25)
 tile(0,1.354,.123,.64,.263,.069,.071,INK)
 tile(0,1.398,.149,.58,.188,.071,.046,"cba25d")
 tile(0,1.467,.15,.181,.193,.061,.084,GOLD)
 disc(0,1.487,.184,.079,.024,INK)
 for side in [-1,1]:disc(side*.22,1.4,.192,.054,.019,WHITE)
 # Oval bowl, handle and wisps of steam.
 bead(-.037,1.032,.121,.313,.175,.028,RED)
 box(-.037,.961,.122,.414,.021,.017,INK)
 arc(.112,1.063,.124,.056,.043,.019,RED,-PI*.52,PI*.52,7)
 for j in 3:box((j-1)*.061-.037,1.161,.126,.014,.061,.017,BRASS,.18)
 for i in 6:
  var x=(i%3-1)*.158-.128
  var y=.82-.166*(i/3)
  bead(x,y,.128,.127,.111,.037,HONEY)
  box(x,y,.149,.066,.016,.006,PAPER,.54)
 for y in [.647,.82]:box(.239,y,.126,.218,.038,.014,INK)
 box(0,.538,.12,.76,.014,.011,INK)
 for j in 22:
  var h=.097 if j%3 else .144
  box(.027*j-.333,.307,.119,.009+.005*(j%4),h,.016,INK)
 return Vector3(0,.768,-.072)

func _sign(service):
 # The two notices use the same hanging hardware. One is painted wood,
 # the other has a slotted steel edge and the station's unlit LED dots.
 var tint=INK if service else CHESTNUT
 var body=JADE if service else WOOD
 for side in [-1.,1.]:
  rod(Vector3(.58*side,1.034,0),Vector3(0,1.51,0),.038,BRASS)
 disc(0,1.495,0,.109,.102,GOLD)
 tile(0,.56,0,1.76,1.12,.134,.108,tint)
 tile(0,.56,.066,1.702,1.063,.061,.086,body)
 tile(0,.56,.103,1.535,.911,.031,.06,PAPER)
 for x in [-.766,.766]:
  for y in [.115,1.]:
   disc(x,y,.113,.06,.037,GOLD)
   box(x,y,.135,.039,.008,.007,tint,.57)
 if service:
  tile(0,.69,.142,1.31,.465,.064,.048,INK)
  for x in 11:
   for y in 3:disc((x-5)*.106,.69+.119*(y-1),.177,.056,.016,"526174")
  for side in [-1,1]:
   box(0,.664,.215,.118,.683,.036,RED,side*.785)
   box(.47*side,.283,.139,.225,.079,.023,JADE)
  box(0,.27,.142,.432,.036,.022,INK)
 else:
  # Clouds, rain and water over the bottom two steps.
  for j in 3:
   bead(-.301+(j-1)*.192,.758+.079*(j%2),.127,.342,.265,.113,"316087")
   box(-.295+(j-1)*.19,.513,.153,.046,.15,.039,BLUE,-.26)
   box(.104+j*.177,.363+j*.161,.142,.182,.191+j*.324,.069,WOOD)
  for j in 8:
   bead((j-3.5)*.173,.293+.024*sin(j*3.),.189,.232,.14,.041,BLUE)
  box(0,.226,.177,1.414,.147,.048,BLUE)
  box(-.177,.219,.221,.66,.029,.022,AQUA)
 return Vector3(0,.56,-.083)

func _timer():
 # Bench timer with alarm bells, side knobs, separate minute & hour hands
 # showing 21:50 and a service socket around the back.
 for side in [-1.,1.]:
  rod(Vector3(.41*side,.038,0),Vector3(.31*side,.275,0),.103,INK)
  bead(.415*side,.044,0,.212,.097,.282,BRASS)
  bead(.425*side,1.338,-.045,.526,.314,.357,RED,-side*.45)
  bead(.437*side,1.295,-.045,.552,.244,.39,"981e36",-side*.45)
  bead(.391*side,1.402,.025,.337,.098,.185,"f57049",-side*.45)
 box(0,1.479,0,.044,.277,.036,INK)
 tile(0,1.563,0,.22,.1,.084,.037,GOLD)
 disc(0,.769,0,1.326,.392,INK)
 disc(0,.769,.013,1.32,.336,JADE)
 disc(0,.769,.172,1.24,.171,GOLD)
 disc(0,.769,.233,1.16,.081,INK)
 disc(0,.769,.271,1.103,.061,PAPER)
 for j in 60:
  var a=j*TAU/60.
  if j%5==0:
   box(.468*sin(a),.769+.468*cos(a),.303,.035,.108,.013,RED if j==0 else INK,-a)
  else:
   box(.494*sin(a),.769+.494*cos(a),.304,.011,.043,.011,BRASS,-a)
 for i in 2:
  var a=[(9.+50./60.)*TAU/12.,50.*TAU/60.][i]
  var r=[.144,.222][i]
  box(r*sin(a),.769+r*cos(a),.323+i*.024,.069-i*.023,2.*r,.028,INK if not i else RED,-a)
 disc(0,.769,.368,.133,.055,BRASS)
 disc(0,.769,.395,.068,.027,GOLD)
 for j in 4:
  var x=(j-1.5)*.071
  disc(x,.512,.306,.046,.027,"40b472")
  disc(x,1.227,-.203,.069,.025,GOLD)
 for j in 5:box((j-2)*.108,.323,-.201,.043,.116,.02,JADE)
 return Vector3(0,.769,-.213)

func _ticket():
 tile(0,.509,0,1.81,1.018,.055,.089,RED)
 tile(0,.509,.028,1.72,.918,.021,.041,WHITE)
 tile(0,.509,-.028,1.72,.918,.021,.041,WHITE)
 for side in [-1.,1.]:
  box(0,.828,.047*side,1.714,.153,.019,INK)
  box(-.237,.828,.06*side,.805,.019,.012,GOLD)
  for i in 8:box(.433,.11+.106*i,.061*side,.01,.058,.016,RED)
  for i in 11:box(.521+.025*i,.39,.058*side,.008+.004*(i%3),.433,.017,INK)
 # Bus enamel and a sunset over the hills. The boarding punch has a
 # depressed core and catches a narrow rim on the reverse.
 disc(-.417,.503,.061,.411,.017,HONEY)
 tile(-.199,.408,.071,.791,.36,.062,.07,JADE)
 for j in 4:tile(-.487+.19*j,.481,.111,.147,.122,.034,.028,AQUA)
 box(-.19,.368,.114,.78,.054,.025,GOLD)
 for x in [-.456,.037]:
  disc(x,.219,.116,.147,.053,INK)
  disc(x,.219,.143,.077,.022,SAND)
 for side in [-1,1]:
  disc(.649,.804,.065*side,.194,.029,BRASS)
  disc(.649,.804,.079*side,.149,.02,"132b33")
 return Vector3(-.175,.411,-.062)

func _parcel(service):
 if service:
  # Bound parcel and folded corner. Exposed wiring passes under the band.
  tile(0,.567,0,1.427,1.134,.449,.073,"d38b4c")
  box(0,.558,.222,1.41,.062,.028,"b36942")
  for side in [-1,1]:
   box(.579*side,.576,0,.088,1.151,.48,RED)
   for j in 6:box(.579*side,.125+j*.184,.244,.065,.065,.011,WHITE,.75)
  tile(0,.59,.245,.932,.857,.042,.041,PAPER)
  arc(-.061,.584,.251,.228,.244,.046,JADE)
  arc(-.061,.584,.258,.139,.154,.034,INK)
  for j in 8:
   disc(-.061+.231*cos(j*PI*.25),.584+.24*sin(j*PI*.25),.283,.077,.044,GOLD)
  box(.287,.595,.277,.239,.061,.026,JADE)
  for side in [-1,1]:box(.369,.597+.064*side,.278,.136,.035,.031,INK)
  box(.366,.921,.278,.136,.136,.019,SAND,.785)
  return Vector3(0,.568,-.242)
 tile(0,.697,0,1.205,1.394,.093,.095,BRASS)
 tile(0,.697,.046,1.121,1.31,.028,.076,PAPER)
 tile(0,.697,-.046,1.121,1.31,.028,.076,PAPER)
 for side in [-1.,1.]:
  disc(0,1.187,.075*side,.194,.047,GOLD)
  disc(0,1.187,.095*side,.113,.028,CHESTNUT)
 _bow(.011,1.391,.077,1.22)
 box(0,1.261,.111,.061,.165,.052,BLUE)
 # Striped canopy and the torn lower edge of the address copy.
 tile(0,.63,.08,.695,.504,.039,.014,"c47c4b")
 box(-.126,.558,.116,.219,.354,.031,INK)
 box(.158,.623,.116,.211,.202,.032,AQUA)
 for i in 7:
  var tint=RED if i%2 else WHITE
  box((i-3)*.116,.866,.127,.115,.207,.101,tint)
  disc((i-3)*.116,.763,.151,.118,.064,tint)
 for i in 10:box((i-4.5)*.106,.057,.051,.075,.075,.029,PAPER,PI*.25)
 for i in 3:box(-.173+i*.262,.225,.069,.199,.028,.021,WOOD)
 return Vector3(0,.647,-.079)

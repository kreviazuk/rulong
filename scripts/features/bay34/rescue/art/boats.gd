extends RefCounted

const CREAM = "fff4dc"
const INK = "162d45"
const STEEL = "a8c6cb"
const TEAL = "087d8a"
const FLAME = "ff5b24"
const RED = "d73325"
const SUN = "ffba30"
const HAIR = "35223a"
const SKIN = "f5b686"
const BRASS = "df9638"
const FLASH = "ffed8100"
const PALETTE = {"yellow":"ffb217","blue":"1283ed","red":"fa3e31"}

# Sheer profile along each side, including the radiused transom.
const PROFILE = [
 Vector3(0,.20,-2.55),Vector3(.35,.18,-2.47),Vector3(.71,.115,-2.18),
 Vector3(.93,.05,-1.68),Vector3(1,.014,-1.09),Vector3(1,0,1.73),
 Vector3(.96,0,1.96),Vector3(.8,0,2.08),Vector3(0,0,2.08)]

func _hull(b,paint,rescue):
 var heights = [-.49,.10,.16,.43,.49,.62,.67,.44]
 var widths = [.56,.89,.93,1.,1.025,1.025,.83,.79]
 var bands = [INK,CREAM,paint,INK,paint,CREAM,STEEL]
 for side in [-1,1]:
  var prev = []
  for p in PROFILE:
   var row = []
   for i in heights.size():
    var a = Vector3(p.x*side*widths[i],heights[i]+p.y,p.z*(.86+.14*widths[i]))
    row.append(a)
    if i>0 and not prev.is_empty():
     if side==1:
      b.panel(prev[i-1],prev[i],a,row[i-1],bands[i-1])
     else:
      b.panel(row[i-1],a,prev[i],prev[i-1],bands[i-1])
   if not prev.is_empty():
    var q = row[7]
    b.panel(prev[7],q,Vector3(0,q.y,q.z),Vector3(0,prev[7].y,prev[7].z),"ab6742")
    if p.x!=0:
     b.rod(prev[5],row[5],.055,paint)
     b.oval(row[5].x,row[5].y,row[5].z,.056,.056,.056,paint)
   prev=row
  # Raised bow rails and cleats.
  var last = Vector3(0,1.13,-2.48)
  for j in [2,3,4]:
   var pos = PROFILE[j]*Vector3(side*.926,1.,.963)+Vector3.UP*.94
   b.rod(last,pos,.022,STEEL)
   b.rod(pos,pos-Vector3.UP*.30,.024,STEEL)
   last=pos
  for z in [-.87,1.4]:
   b.post(side*.91,.71,z,.055,.10,INK)
   b.box(side*.91,.768,z,.086,.04,.28,STEEL)
  for z in [-1.,.98]:
   b.box(side*1.024,.38,z,.038,.33,.16,CREAM)
   b.box(side*1.04,.37,z,.016,.29,.058,paint)
  if rescue:
   b.box(side*1.012,.31,-.01,.05,.14,.36,CREAM)
   b.box(side*1.012,.31,-.01,.05,.27,.13,CREAM)
   for j in 3:
    b.box(side*1.006,.3,1.24+j*.15,.068,.29,.071,SUN,Vector3(.49,0,0))
 for i in range(-4,5):
  b.box(.162*i,.455,.23,.15,.026,2.8,"d2965d" if i%2 else "dca56d")
 b.box(0,.52,-1.53,1.31,.11,.56,CREAM)
 b.box(0,.59,-1.5,1.19,.05,.45,"6ca0a8")
 b.post(0,.77,-1.97,.087,.19,STEEL)
 b.post(0,.885,-1.97,.142,.071,INK)

func _motor(b,x):
 b.box(x,.36,2.15,.35,.36,.34,STEEL)
 b.box(x,.06,2.33,.22,.73,.19,INK)
 b.box(x,.49,2.33,.42,.45,.46,INK)
 b.oval(x,.67,2.33,.226,.16,.235,"234258")
 b.box(x,.55,2.34,.431,.055,.47,FLAME)
 b.box(x,.68,2.34,.40,.036,.48,STEEL)
 b.box(x,.43,2.57,.24,.062,.012,TEAL)
 for j in 3:
  b.box(x,.37-j*.04,2.57,.16,.018,.01,"456779")

func _locker(b,x,z):
 b.box(x,.50,z,.57,.08,.45,INK)
 b.box(x,.65,z,.54,.29,.43,TEAL)
 b.box(x,.817,z,.556,.057,.458,CREAM)
 b.box(x,.856,z,.09,.035,.30,RED)
 b.box(x,.857,z,.29,.035,.09,RED)
 b.box(x,.7,z+.23,.13,.11,.04,BRASS)

func launch(b):
 _hull(b,FLAME,true)
 for side in [-1,1]:
  _motor(b,side*.47)
  b.rod(Vector3(.76*side,.6,-.78),Vector3(.76*side,1.22,-.57),.04,INK)
  b.rod(Vector3(.76*side,1.22,-.57),Vector3(.76*side,.68,-.12),.028,STEEL)
  b.box(.76*side,1.22,-.57,.19,.084,.178,INK)
  b.oval(.76*side,1.29,-.57,.08,.06,.075,"21ffd400" if side==1 else "ff423500")
  b.box(.767*side,.56,.61,.076,.18,.65,INK)
  b.rod(Vector3(.79*side,.94,.96),Vector3(.79*side,.94,.27),.036,STEEL)
  for z in [.96,.27]:
   b.post(side*.79,.79,z,.036,.30,STEEL)
 b.box(0,.77,-.65,1.38,.69,.53,CREAM)
 b.box(0,1.08,-.61,1.41,.14,.58,INK)
 b.box(0,1.235,-.792,1.43,.34,.048,"639fae",Vector3(.48,0,0))
 b.box(0,1.41,-.715,1.48,.04,.062,STEEL)
 for x in [-.69,.16,.69]:
  b.rod(Vector3(x,1.09,-.865),Vector3(x,1.4,-.718),.031,STEEL)
 b.box(.39,1.14,-.50,.355,.22,.08,INK,Vector3(-.32,0,0))
 b.box(.39,1.164,-.443,.312,.17,.023,"42e7e144",Vector3(-.32,0,0))
 for i in 4:
  b.oval(.25+i*.088,1.06,-.313,.026,.022,.015,[RED,SUN,TEAL,"96e8a000"][i])
 b.rod(Vector3(-.18,1.02,-.38),Vector3(-.18,1.127,-.16),.047,STEEL)
 # Fuel lever and leather seat.
 b.rod(Vector3(.24,.86,-.32),Vector3(.25,1.,-.102),.032,STEEL)
 b.oval(.25,1.,-.102,.063,.057,.053,FLAME)
 b.post(-.18,.614,.48,.127,.29,STEEL)
 b.oval(-.18,.769,.48,.38,.119,.33,INK)
 b.box(-.18,.956,.72,.55,.39,.145,TEAL,Vector3(.12,0,0))
 b.oval(-.18,1.14,.75,.28,.065,.086,INK)
 b.box(-.18,1.04,.817,.42,.068,.011,CREAM)
 # Aft life ring, coiled mooring line and fairlead.
 b.box(-.42,.551,1.47,.62,.15,.65,INK)
 b.ring(Vector3(-.42,.717,1.47),Vector3.UP,.264,.086,RED,CREAM)
 _locker(b,.418,1.46)
 for i in 3:
  b.ring(Vector3(.46,.507+i*.055,.58),Vector3.UP,.205,.037,BRASS,"",16)
 b.post(0,.728,1.985,.098,.31,STEEL)
 b.post(0,.907,1.985,.145,.055,INK)
 b.ring(Vector3(0,.795,1.98),Vector3.UP,.116,.033,SUN,"",16)
 # Emergency light, radio aerial and searchlight mount.
 b.post(-.82,1.253,1.029,.032,1.25,INK)
 b.post(-.82,1.929,1.029,.089,.093,STEEL)
 b.post(-.82,2.025,1.029,.08,.13,"19d3ff00")
 b.post(-.82,2.336,1.029,.011,.48,INK)
 b.post(.514,1.415,-.734,.07,.366,INK)
 b.post(.514,1.615,-.734,.115,.059,STEEL)
 # Pilot's boots and trousers.
 for s in [-1,1]:
  var x = -.18+.14*s
  b.rod(Vector3(x,.889,.436),Vector3(x,.782,.06),.106,"25435b")
  b.rod(Vector3(x,.78,.09),Vector3(x,.558,.022),.084,INK)
  b.oval(x,.537,.004,.097,.082,.159,INK)
  b.oval(x,.51,-.004,.098,.037,.164,SUN)

func wheel(b):
 b.ring(Vector3.ZERO,Vector3.BACK,.205,.026,INK)
 for i in 3:
  var angle = i*TAU/3.
  b.rod(Vector3.ZERO,Vector3(sin(angle),cos(angle),0)*.203,.019,STEEL)
 b.oval(0,0,0,.063,.063,.036,BRASS)

func searchlight(b):
 b.box(0,.045,0,.325,.075,.18,INK)
 b.rod(Vector3(0,.156,.145),Vector3(0,.156,-.121),.153,INK)
 b.rod(Vector3(0,.156,.074),Vector3(0,.156,-.049),.158,SUN)
 b.rod(Vector3(0,.156,-.125),Vector3(0,.156,-.166),.136,FLASH)
 b.oval(0,.156,-.158,.112,.113,.051,"fffcdd00")

func body(b,guest):
 b.oval(0,.19,0,.252,.312,.204,TEAL if guest else INK)
 b.oval(0,.233,0,.271,.257,.22,FLAME)
 b.oval(0,.153,0,.28,.049,.227,INK)
 b.oval(0,.14,0,.054,.044,.236,STEEL)
 for s in [-1,1]:
  b.oval(.134*s,.319,0,.121,.194,.224,FLAME)
  b.box(.132*s,.354,0,.144,.069,.46,"ffdf70")
 b.box(0,.258,.212,.066,.19,.016,CREAM)
 b.box(0,.258,.215,.19,.065,.017,CREAM)
 if not guest:
  for s in [-1,1]:
   var elbow = Vector3(.305*s,.199,-.17)
   var hand = Vector3(.212*s,.278,-.512)
   b.rod(Vector3(.183*s,.361,0),elbow,.084,SUN)
   b.oval(elbow.x,elbow.y,elbow.z,.09,.094,.09,SUN)
   b.rod(elbow,hand,.077,SUN)
   b.rod(hand*.89+elbow*.11,hand,.078,INK)
   b.oval(hand.x,hand.y,hand.z,.075,.083,.074,SKIN)
 else:
  b.rod(Vector3(-.187,.32,0),Vector3(-.296,.044,-.112),.076,TEAL)
  b.oval(-.296,.04,-.112,.077,.087,.075,SKIN)

func head(b,guest):
 var locks = "824335" if guest else HAIR
 b.oval(0,.268,-.017,.357,.359,.337,SKIN)
 b.oval(0,.362,.043,.392,.358,.356,locks)
 for i in 12:
  var a = (i-5.5)*.318
  b.oval(.31*sin(a),.233+.031*cos(3.*a),.283*cos(a)+.02,.099,.196,.091,locks,Vector3(.17,a,.16))
 for i in 5:
  var a = (i-2)*.425
  b.oval(.296*sin(a),.458+.017*i,-.302*cos(a),.115,.172,.068,locks,Vector3(.06,-a,-.61))
 for s in [-1,1]:
  b.oval(s*.339,.208,-.039,.071,.089,.059,SKIN)
  b.oval(s*.132,.228,-.324,.041,.058,.027,"392036")
  b.oval(s*.132-.013,.252,-.35,.014,.016,.008,CREAM)
  b.oval(s*.205,.169,-.28,.055,.024,.017,"f28d78",Vector3(0,-s*.53,0))
  b.oval(s*.128,.32,-.335,.052,.015,.015,locks,Vector3(0,-s*.32,s*.11))
  b.rod(Vector3(0,.127,-.329),Vector3(.045*s,.141,-.32),.008,"8b3d42")
 if guest:
  b.oval(0,.58,.02,.414,.235,.377,SUN)
  b.oval(0,.527,.02,.427,.072,.395,"f39a37")
  b.oval(0,.84,.02,.098,.092,.098,CREAM)
 else:
  b.oval(0,.558,0,.429,.254,.405,INK)
  b.oval(0,.529,-.052,.426,.063,.41,TEAL)
  b.oval(0,.515,-.276,.386,.041,.288,INK,Vector3(-.14,0,0))
  b.oval(0,.646,-.372,.084,.087,.022,SUN,Vector3(-.33,0,0))
  b.oval(0,.643,-.39,.046,.049,.018,TEAL)
  for s in [-1,1]:
   b.oval(s*.392,.287,-.011,.083,.14,.124,INK)
   b.oval(s*.46,.29,-.011,.044,.105,.093,SUN)
  b.rod(Vector3(.421,.269,-.018),Vector3(.298,.145,-.334),.016,INK)
  b.rod(Vector3(.298,.145,-.334),Vector3(.132,.146,-.396),.016,INK)
  b.oval(.132,.146,-.396,.048,.027,.024,INK)

func skiff(b,color,lamp):
 b.frame = Transform3D(Basis.from_scale(Vector3(.803,.874,.772)),Vector3.ZERO)
 _hull(b,PALETTE[color],false)
 b.box(0,.732,.66,1.75,.097,.417,"b77a49")
 b.box(0,.718,-.795,1.739,.085,.35,"b77a49")
 _locker(b,-.339,1.37)
 b.ring(Vector3(.356,.558,1.425),Vector3.UP,.25,.083,RED,CREAM)
 b.frame = Transform3D.IDENTITY
 for s in [-1,1]:
  b.box(s*.55,.916,1.208,.065,.78,.069,STEEL)
  b.box(s*.66,.45,.13,.34,.32,.101,PALETTE[color])
  b.oval(s*.845,.208,.213,.086,.192,.089,CREAM)
  b.rod(Vector3(s*.799,.55,.211),Vector3(s*.842,.334,.213),.015,INK)
 b.box(0,1.329,1.208,1.37,.111,.724,PALETTE[color])
 b.box(0,1.282,1.208,1.41,.044,.757,CREAM)
 b.post(0,1.82,1.208,.045,1.,INK)
 b.post(0,1.572,1.208,.068,.314,CREAM)
 b.box(0,2.293,1.208,.67*lamp,.065,.113,INK)
 for i in lamp:
  b.post(.67*(i-(lamp-1)*.5),2.35,1.208,.15,.093,INK)
 for s in [-1,1]:
  b.oval(s*.117,.604,.286,.106,.104,.221,INK)
  b.rod(Vector3(s*.117,.615,.172),Vector3(s*.117,.478,.091),.077,INK)

func wave_arm(b):
 b.rod(Vector3.ZERO,Vector3(.222,.167,.04),.073,TEAL)
 b.rod(Vector3(.222,.167,.04),Vector3(.275,.415,.03),.07,TEAL)
 b.oval(.275,.436,.03,.082,.097,.069,SKIN)

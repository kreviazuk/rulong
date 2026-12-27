extends "res://scripts/features/bay34/wordhunt/art/studio.gd"

const SUGAR="fff1c9"
const GLAZE="ef80a2"
const SYRUP="b34b1d"

func _handle(x,y,w,h,col):
 for i in 10:
  var a=i*PI/10
  var p=(i+1)*PI/10
  var from=Vector3(x+sin(a)*w,y+cos(a)*h,0)
  stick(from,Vector3(x+sin(p)*w,y+cos(p)*h,0),.041,col)
  oval(from.x,from.y,0,.042,.042,.042,col)

func _frost(x,y,z,col):
 ball(x,y,z,.068,.076,.068,col)
 grain(x-.022,y+.03,z+.051,.015,.021,.01,"ffdad2",-28)
 for i in 3:grain(x,y+.065,z,.068,.012,.024,PINE,11,i*60)

func _pastry(top):
 turn(0,0,0,[[0,0],[.25,0],[.31,.045],[.33,.124],[.335,.31],[.31,.332],[0,.332]],CARAMEL)
 for i in 16:
  var a=i*TAU/16
  b(sin(a)*.324,.177,cos(a)*.324,.024,.267,.021,HONEY,0,i*22.5)
 ball(0,.348,0,.394,.167,.394,top)
 for i in 14:
  var a=TAU*i/14.
  var r=.21+.106*cos(i*13.)
  oval(sin(a)*r,.51-.6*r*r,cos(a)*r,.033,.025,.038,BEAN)

func _hot_dog():
 for side_sign in [-1,1]:
  ball(0,.211,.129*side_sign,.458,.208,.148,HONEY)
  ball(0,.256,.111*side_sign,.449,.176,.132,"ffcd78")
 ball(0,.337,0,.533,.103,.101,"bc3926")
 for i in 14:
  var p=-.38+.055*i
  var q=p+.055
  stick(Vector3(p,.443-.235*p*p,sin(i*1.57)*.07),
   Vector3(q,.443-.235*q*q,sin((i+1)*1.57)*.07),.021,"ffcc11")

func _burger():
 ball(0,.101,0,.393,.129,.393,HONEY)
 disc(0,.166,0,.381,.072,SUGAR)
 for i in 12:
  var a=i*PI/6.
  oval(.333*sin(a),.221,.333*cos(a),.131,.044,.123,GREEN,i*37)
 disc(0,.266,0,.391,.09,"763321")
 hoop(0,.292,0,.385,.65,.385,BEAN)
 b(0,.324,0,.663,.033,.657,"ffb324",0,27)
 disc(0,.379,0,.351,.076,CHERRY)
 ball(0,.475,0,.396,.184,.396,"e38b32")
 for i in 21:
  var r=.315*sqrt((i+.5)/21.)
  oval(sin(i*2.4)*r,.664-.72*r*r,cos(i*2.4)*r,.015,.009,.035,SUGAR,0,73*i)

func _toast():
 for i in 3:
  var y=.056+i*.186
  b(0,y,0,.735,.12,.687,CARAMEL,0,i*9-10)
  b(0,y+.031,0,.69,.078,.636,SUGAR,0,i*9-10)
  if i==2:break
  b(0,y+.096,0,.65,.052,.635,"ec6a72",0,16-i*27)
  for j in 10:
   var a=j*PI/5.
   oval(.312*sin(a),y+.134,.296*cos(a),.116,.037,.116,"95bd39",i*12)
 for i in 3:b(0,.502,.155*i-.155,.42,.007,.041,HONEY,0,24)
 stick(Vector3(.01,.482,0),Vector3(-.022,.701,0),.012,WOOD)
 ball(-.018,.561,0,.071,.065,.068,"79932b")

func _cafe(key):
 match key:
  "teapot":
   _handle(.225,.325,.23,.195,JADE)
   ball(0,.291,0,.333,.284,.313,AQUA)
   disc(0,.046,0,.213,.081,JADE)
   hoop(0,.238,0,.327,.326,.307,GOLD)
   disc(0,.535,0,.223,.035,GOLD)
   ball(0,.562,0,.223,.072,.222,JADE)
   ball(0,.655,0,.068,.061,.068,GOLD)
   stick(Vector3(-.227,.224,0),Vector3(-.393,.39,0),.085,AQUA)
   stick(Vector3(-.368,.366,0),Vector3(-.468,.586,0),.06,AQUA)
   tube(-.471,.58,0,.078,.041,GOLD,24)
   tube(-.473,.597,0,.053,.018,JADE,24)
   for i in 5:oval(.062*sin(i*TAU/5.),.36+.064*cos(i*TAU/5.),.305,.049,.058,.017,CREAM,-i*72)
   oval(0,.36,.325,.037,.037,.021,GOLD)
  "mug":
   _handle(.23,.317,.205,.169,"bc3e2a")
   turn(-.045,0,0,[[0,0],[.244,0],[.283,.047],[.304,.146],[.304,.541],[.29,.574,CREAM],
    [.264,.571,IVORY],[.26,.502,"efd6a3"],[0,.502,BEAN]],CHERRY)
   for i in range(-2,3):ball(-.045+sin(i*.715)*.301,.297,cos(i*.715)*.303,.058,.058,.012,IVORY,0,41*i)
   for i in 4:oval(-.045,.503,.138-.078*i,.073+i*.029,.007,.046,CREAM)
   oval(-.045,.508,0,.014,.007,.206,CREAM)
  "wine_glass":
   turn(0,0,0,[[0,0],[.223,0],[.209,.03],[.042,.077],[.032,.371],[.174,.43],[.233,.495],
    [.259,.589],[.238,.734],[.222,.807],[.202,.806,IVORY],[.215,.699],[0,.699,"972040"]],"aedce3")
   turn(0,0,0,[[.036,.38],[.181,.436],[.243,.499],[.265,.586],[.25,.681]],"ac2448")
   oval(-.103,.621,.235,.031,.09,.012,IVORY,-12,0,-3)
  "bowl":
   turn(0,0,0,[[0,0],[.197,0],[.199,.071,NAVY],[.279,.115],[.386,.238],[.434,.389],
    [.44,.442,"378ccc"],[.429,.46,NAVY],[.396,.46],[.377,.357],[.327,.254],[.202,.146],[0,.119]],IVORY)
   for i in 14:
    var a=TAU*i/14.
    oval(.398*sin(a),.296,.398*cos(a),.041,.062,.013,BLUE,18,360.*i/14.,20)
  "plate":
   turn(0,0,0,[[0,0],[.246,0],[.262,.035],[.461,.096],[.493,.131],[.483,.151],
    [.454,.158,"246e97"],[.32,.078],[.309,.068,GOLD],[0,.068]],IVORY)
   hoop(0,.071,0,.316,.12,.316,BLUE)
   for i in 12:oval(.392*sin(i*PI/6.),.13,.392*cos(i*PI/6.),.019,.009,.019,BLUE)
  "cake":
   turn(0,0,0,[[0,0],[.375,0],[.384,.143],[.384,.212,IVORY],[.384,.269,CHERRY],[.384,.392],
    [.39,.432,GLAZE],[.39,.477,IVORY],[0,.477,IVORY]],"f4b966")
   for i in 14:
    var a=i*PI/7.
    ball(.352*sin(a),.464,.352*cos(a),.063,.065,.063,IVORY)
    if not i%2:_frost(.26*sin(a),.54,.26*cos(a),CHERRY)
   _frost(0,.547,0,CHERRY)
  "pancakes":
   for i in 5:
    var x=sin(i*3.9)*.027
    ball(x,.06+.089*i,0,.395,.074,.393,"ffbe67")
    disc(x,.089+.089*i,0,.365,.038,CARAMEL)
   disc(0,.485,0,.299,.032,SYRUP)
   for i in range(-2,3):
    var a=i*.74
    var h=.084+.091*cos(i*32.)**2
    oval(.364*sin(a),.46-h*.65,.364*cos(a),.038,h,.041,SYRUP)
    oval(.308*sin(a),.49,.308*cos(a),.079,.014,.081,SYRUP)
   b(.028,.549,.01,.197,.087,.182,"ffe263",0,22)
  "donut":
   turn(0,0,0,[[.26,.009],[.373,.034],[.438,.131],[.438,.217,GLAZE],[.37,.304,GLAZE],
    [.244,.33,GLAZE],[.135,.283,GLAZE],[.108,.19,GLAZE],[.114,.117],[.181,.026],[.26,.009]],"e39343")
   for i in 24:
    var a=i*2.4
    var r=.256+.084*sin(i*3.7)
    b(r*sin(a),.332-maxf(0.,r-.24)*.19,r*cos(a),.02,.021,.057,[SUGAR,"6cedc7",CHERRY,GOLD][i%4],0,i*33)
    if i%3==0:oval(.421*sin(a),.164,.421*cos(a),.037,.067,.034,GLAZE)
  "muffin":_pastry("de933b")
  "cookies":
   for i in 5:
    var x=-.174 if i<3 else .184
    var y=.052+(i%3)*.096
    var z=-.102 if i<3 else .128
    disc(x,y,z,.266,.086,"bc682b")
    ball(x,y+.023,z,.26,.047,.26,"ecaa56")
    for j in 11:
     var a=j*2.41
     var r=sqrt((j+.35)/11.)*.231
     grain(x+r*sin(a),y+.069-.44*r*r,z+r*cos(a),.033,.016,.035,BEAN,j*23)
  "hamburger":_burger()
  "fries":
   for i in 20:
    b((i%7-3)*.079,.503,.08*(i/7-1),.068,.432+.189*cos(i*35.),.076,
     [GOLD,"ffda51",HONEY][i%3],(3-i%7)*4,i*21)
   turn(0,0,0,[[0,0],[.24,0],[.36,.384],[.366,.434,GOLD],[.345,.434],[.293,.232,BEAN]],CHERRY,.577,12)
   oval(0,.206,.178,.106,.114,.016,GOLD)
   for i in 3:b((i-1)*.04,.214,.195,.023,.078+.026*(i%2),.015,CHERRY,(1-i)*-13)
  "pizza":
   disc(0,.061,0,.457,.104,HONEY)
   disc(0,.12,0,.419,.023,CHERRY)
   disc(0,.139,0,.395,.022,"ffd577")
   hoop(0,.103,0,.436,.85,.436,CARAMEL)
   for i in 10:
    var a=i*2.399
    var r=sqrt((i+.3)/10.)*.344
    tube(r*sin(a),.153,r*cos(a),.066,.018,"d74022")
    oval(r*sin(a+.6),.156,r*cos(a+.6),.027,.019,.051,PINE,0,73*i)
   for i in 3:b(0,.166,0,.01,.009,.909,"95431f",0,60*i+13)
  "hot_dog":_hot_dog()
  "sandwich":_toast()

extends "shapes.gd"

const GOLD="edac5c"
const IVORY="fff3d9"
const JADE="207471"
const HONEY="d88a53"
const SKY="c6ebde"

func build(parent:Node3D):
 # Sunlit windows above sea-glass wainscoting, little oak shelves and
 # folded towels. Leave a quiet band behind the silhouette of the patient.
 box(Vector3(0,-.29,-.12),Vector3(4.8,.1,3.2),"dc945b",.03)
 box(Vector3(0,.33,-1.19),Vector3(4.8,1.7,.08),"b4d8ca")
 for y in 4:
  for i in range(-8,9):
   var c:String=["83c9c0","93d6c7","9bd7c6","8bcfc8"][posmod(i*7+y,4)]
   box(Vector3(i*.24+(.12 if y%2 else 0.),y*.122-.19,-1.139),Vector3(.236,.119,.032),c,.009)
 box(Vector3(0,.272,-1.123),Vector3(4.5,.07,.11),"549f94",.02)
 box(Vector3(0,.315,-1.09),Vector3(4.5,.034,.18),IVORY)
 for i in range(-8,9):
  var p:=Vector3(.25*i,.666,-1.147)
  box(p,Vector3(.247,.67,.06),"ffe2ae",.01)
 for side in [-1.,1.]:
  var win:=Vector3(.88*side,.69,-1.095)
  box(win,Vector3(1.24,.78,.081),"bf7145",.03)
  box(win+Z*.055,Vector3(1.19,.76,.074),IVORY,.024)
  box(win+Z*.095,Vector3(1.12,.7,.021),"82d5e8")
  for j in 4:
   oval(win+Vector3((j-1.5)*.245,-.203+.07*sin(j),.102),Vector3(.193,.142,.016),
    "68bdb0" if j%2 else "bee2a4")
  for j in range(-1,2):
   box(win+Vector3(.278*j,0,.131),Vector3(.027,.72,.041),IVORY)
  box(win+Vector3(0,-.093,.139),Vector3(1.14,.032,.046),IVORY)
  box(win+Vector3(0,-.358,.083),Vector3(1.33,.065,.322),"db955f",.024)
 # A painted paw medallion in the timber between the windows.
 disc(Vector3(0,.49,-1.05),.181,.045,HONEY,Basis(X,PI*.5),36)
 disc(Vector3(0,.49,-1.018),.159,.035,JADE,Basis(X,PI*.5),36)
 paw(Vector3(0,.474,-.996),.95,IVORY)
 for side in [-1.,1.]:
  var x:float=side*1.03
  box(Vector3(x,-.083,-.584),Vector3(1.18,.32,.59),JADE,.035)
  box(Vector3(x,.098,-.579),Vector3(1.24,.07,.644),HONEY,.03)
  box(Vector3(x,.147,-.578),Vector3(1.25,.042,.659),IVORY,.02)
  for i in range(-2,3):
   box(Vector3(x+i*.23,-.018,-.288),Vector3(.217,.135,.025),"69b7a5")
   disc(Vector3(x+i*.23,.003,-.259),.024,.038,GOLD,Basis(X,PI*.5))
 plant(Vector3(.835,.166,-.646))
 plant(Vector3(-1.317,.166,-.582))
 towels(Vector3(-.956,.166,-.589))
 bottles(Vector3(1.203,.166,-.572))
 bottles(Vector3(-.568,.166,-.597))
 towels(Vector3(1.543,.166,-.576))
 # Raised non-slip wash stand with a porcelain lip, brass trim, a woven
 # peach pad and a row of embossed dots round its rim.
 disc(Vector3(0,-.152,0),.79,.195,JADE,Basis.IDENTITY,64,.91)
 disc(Vector3(0,-.106,0),.81,.056,GOLD,Basis.IDENTITY,64,.91)
 disc(Vector3(0,-.066,0),.832,.068,"fff1d9",Basis.IDENTITY,64,.91)
 disc(Vector3(0,-.032,0),.76,.037,"6ecbbd",Basis.IDENTITY,64,.9)
 disc(Vector3(0,-.014,0),.682,.027,"faac86",Basis.IDENTITY,64,.94)
 for i in 76:
  var a:=TAU*i/76.
  oval(Vector3(.647*cos(a),-.002,.607*sin(a)),Vector3(.009,.004,.009),IVORY)
 faucet(Vector3(.626,.0,-.255))
 return finish(parent,"CoveBath",.58)

func paw(p:Vector3,s:float,c:String):
 oval(p,Vector3(.063,.047,.012)*s,c)
 for i in range(-1,2):
  oval(p+Vector3(i*.056,.077-abs(i)*.022,0)*s,Vector3(.023,.032,.012)*s,c,-.37*i)

func faucet(p:Vector3):
 var path:=PackedVector3Array([p,p+UP*.173])
 for i in 13:
  var a:=i*PI/12.
  path.append(p+Vector3((cos(a)-1.)*.073,.198+.073*sin(a),0))
 path.append(p+Vector3(-.146,.168,0))
 pipe(path,.021,GOLD)
 disc(p,.053,.06,JADE)
 disc(p+UP*.056,.047,.081,GOLD)
 disc(p+UP*.107,.03,.035,HONEY)
 disc(p+Vector3(-.146,.172,0),.033,.044,HONEY)
 disc(p+Vector3(-.146,.148,0),.031,.018,IVORY)
 box(p+Vector3(.029,.132,0),Vector3(.118,.025,.043),GOLD,.012)

func plant(p:Vector3):
 disc(p+Vector3(0,.088,0),.112,.173,"d07953")
 disc(p+UP*.152,.123,.046,"ffad71")
 disc(p+UP*.169,.101,.021,"6e433a")
 for i in 14:
  var a:=i*2.4
  var offset:=Vector3(cos(a),0,sin(a))
  var pos:Vector3=p+UP*(.297+.134*cos(i*.75))+offset*(.089+.058*sin(i*.9))
  pipe([p+UP*.151,pos],.007,"477b55")
  oval(pos,Vector3(.051,.103,.029),["408e6b","63ac68","91c46a"][i%3],-.74*cos(a),.83*sin(a))

func towels(p:Vector3):
 for i in 3:
  var color:String=["f88d77","fff7d8","5bc4ba"][i]
  var center:=p+UP*(.047+.089*i)+X*(.012*cos(i*5.))
  box(center,Vector3(.394-i*.017,.106,.284),color,.049)
  for j in 11:
   box(center+Vector3(j*.025-.125,0,.142),Vector3(.014,.006,.003),"ffe2aa",.001)

func bottles(p:Vector3):
 for i in 2:
  var c:String=["ffbb59","ef8373"][i]
  var origin:=p+Vector3(i*.149-.074,0,i*.046)
  var h:=.224-.068*i
  disc(origin+UP*h*.5,.072,h,c)
  disc(origin+UP*h*.44,.074,h*.43,IVORY)
  paw(origin+UP*h*.418+Z*.074,.34,JADE)
  disc(origin+UP*h,.043,.055,JADE)
  disc(origin+UP*(h+.046),.019,.048,GOLD)
  box(origin+Vector3(-.028,h+.076,0),Vector3(.13,.025,.045),JADE,.012)

func looking_glass(parent:Node3D)->MeshInstance3D:
 # The portrait is made of a second, live instance of the same skin behind
 # a brass surround. It needs no render target or screen-reading shader.
 var towards:=Basis(X,PI*.5)
 disc(Z*-.054,.389,.065,HONEY,towards,64)
 disc(Z*-.026,.374,.049,GOLD,towards,64)
 disc(Z*-.018,.349,.035,"a4dce1",towards,64)
 hoop(0,Z*.012,.347,.347,.009,"fff5cb")
 oval(Vector3(0,-.189,.005),Vector3(.216,.041,.008),"77b7c0")
 for j in 2:
  var c:=Vector3(-.235+j*.026,.145,.006)
  pipe([c+Vector3(-.048,-.052,0),c+Vector3(.048,.052,0)],.008-j*.004,"dcfff3")
 for i in 18:
  var a:=i*TAU/18.
  oval(Vector3(.365*sin(a),.365*cos(a),.009),Vector3.ONE*.009,IVORY)
 for side in [-1.,1.]:
  oval(Vector3(side*.397,0,-.044),Vector3(.042,.049,.031),GOLD)
  disc(Vector3(side*.402,-.21,-.056),.019,.415,GOLD)
 box(Vector3(0,-.416,-.042),Vector3(.91,.063,.15),HONEY,.031)
 return finish(parent,"DressingMirror",.32)

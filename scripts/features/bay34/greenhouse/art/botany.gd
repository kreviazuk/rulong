extends "batch.gd"

const STALK="50883d"
const MINT=["276f50","409643","6db344","a4d748"]
const BERRY=["2e6843","488636","67a53a","96bf37"]
const CLAY=["d06b42","1f8b8b","d77955","c25843","e7a543","579c99"]
const CREAM="fff0c7"
var cache={}
var detail=1

func pot(i:int,water:int):
 var key=Vector2i(i,water)
 if cache.has(key):return cache[key]
 var n=[20,32,40][detail]
 var tone=Color(CLAY[i])
 var dark=tone.darkened(.29)
 # A lipped drain dish and a hollow vessel with a rolled clay rim.
 spin(Vector3.ZERO,[Vector2(0,.005),Vector2(.47,.005),Vector2(.51,.025),
  Vector2(.55,.096),Vector2(.546,.118),Vector2(.512,.127),Vector2(.482,.074),
  Vector2(.416,.068),Vector2(.0,.068)],dark,n,GLAZE)
 spin(Vector3.ZERO,[Vector2(.347,.067),Vector2(.373,.081),Vector2(.388,.129),
  Vector2(.465,.624),Vector2(.46,.694),Vector2(.39,.658)],tone,n,GLAZE)
 spin(Vector3.ZERO,[Vector2(.446,.54),Vector2(.493,.555),Vector2(.504,.578),
  Vector2(.504,.691),Vector2(.491,.717),Vector2(.452,.721),Vector2(.426,.695),
  Vector2(.417,.619)],tone.lightened(.11),n,GLAZE)
 for y in [.573,.683]:
  rod(Vector3.UP*y,Vector3.UP*(y+.017),.505,CREAM,GLAZE,n)
 for j in 16:
  var a=TAU*j/16.
  var axis=Basis(Vector3.UP,a)
  var p=axis*Vector3(0,.34,.418)
  var stamp=axis*Basis(Vector3.RIGHT,.157)*Basis(Vector3.BACK,.7854)
  box(p,Vector3(.082,.082,.012),CREAM,MATTE,stamp)
  box(p+axis*Vector3(.082,0,-.009),Vector3(.025,.025,.013),CREAM,MATTE,stamp)
 var soil=Color("a26643").lerp(Color("432820"),float(water)/3.)
 disk(Vector3.UP*.607,.425,.048,soil,SOIL,n)
 for j in 24:
  var d=.399*sqrt(float(j)/24.)
  ball(Vector3(d*cos(j*2.4),.655,d*sin(j*2.4)),Vector3(.064,.035,.044),soil.lightened(.32 if j%7==0 else .095),SOIL,Basis.IDENTITY,6)
 if water>=2:
  for j in 5:
   ball(Vector3(.32*cos(j*3.5),.664,.33*sin(j*3.5)),Vector3(.071,.022,.052),"a1d2c6",GLAZE)
 cache[key]=mesh()
 return cache[key]

# Each leaf has a raised spine and mirrored folds tapering towards the tip.
func leaf(p:Vector3,a:float,length:float,width:float,lift:float,color,serrate=false):
 var f=Vector3(cos(a),0.,sin(a))
 var side=f.cross(Vector3.UP)
 var last=p
 var prev=0
 var count=8 if serrate and detail>0 else 5
 var col=Color(color)
 for j in range(count+1):
  var u=float(j)/count
  var arc=sin(PI*u)
  var q=p+f*length*u+Vector3.UP*(lift*u+.085*arc)
  var w=.5*width*pow(arc if arc>0 else 0.,.7)*(.84 if serrate and j%2 else 1.)
  var normal=(Vector3.UP*length-f*(lift+.267*cos(PI*u))).normalized()
  var k=positions.size()
  for edge in [-1,0,1]:
   var c=col.lerp(Color("d4ea65"),.23*u+.14 if edge==0 else .1*u).darkened(.29*(1.-u))
   point(q+w*side*edge-Vector3.UP*w*absf(edge)*.36,(normal+edge*.42*side).normalized(),tint(c,FOLIAGE))
  if j>0:
   face(prev,k,k+1,prev+1)
   face(prev+1,k+1,k+2,prev+2)
   if detail>0 and length>.25:rod(last,q,.0055,"b9d462",FOLIAGE,4)
  prev=k
  last=q

func blossom(p:Vector3,a:float,r:float,daisy:bool):
 var axis=Basis(Vector3.UP,.58*sin(a))*Basis(Vector3.RIGHT,.78+.37*cos(a))
 var n=12 if daisy else 5
 for j in n:
  var rot=axis*Basis(Vector3.UP,TAU*j/n)
  var col=("fff8df" if j%2 else "ffecd1") if daisy else "ffdbd8"
  ball(p+rot.z*r*.65,r*Vector3(.395 if daisy else .79,.248,.835),col,FOLIAGE,rot*Basis(Vector3.RIGHT,-.17),6)
 ball(p+axis.y*.025,r*Vector3(.806,.54,.806),"f8aa16",FOLIAGE,axis)
 ball(p+axis.y*r*.28,r*Vector3(.51,.21,.51),"ffdd39",FOLIAGE,axis)

func strawberry(p:Vector3,ripe:bool):
 var col="ef3431" if ripe else "e88c58"
 spin(p,[Vector2(0,-.17),Vector2(.056,-.146),Vector2(.125,-.048),Vector2(.145,.049),
  Vector2(.123,.104),Vector2(.081,.135),Vector2(0,.136)],col,12,GLAZE)
 for i in 15:
  var a=.68*(i%5-2)+.15*(i/5)
  var y=.073-.079*(i/5)
  var r=[.139,.142,.106][i/5]
  ball(p+Vector3(r*sin(a),y,r*cos(a)),Vector3(.02,.034,.02),"ffe18d",MATTE,Basis.IDENTITY,6)
 for j in 5:
  var axis=Basis(Vector3.UP,j*TAU/5.)
  ball(p+axis.z*.065+Vector3.UP*.127,Vector3(.062,.028,.133),"77ae24",FOLIAGE,axis*Basis(Vector3.RIGHT,.53),6)

func crop(kind:int,stage:int,wilt:bool,front:bool):
 var short_stem=front and kind==2
 var key=Vector3i(kind,stage,int(wilt)+2*int(short_stem))
 if cache.has(key):return cache[key]
 if stage==0:
  for i in 4:
   var a=1.57*i
   ball(Vector3(.12*cos(a),0.,.12*sin(a)),Vector3(.053,.046,.085),"f7c57b")
 elif stage==1:
  rod(Vector3.ZERO,Vector3.UP*.165,.017,STALK)
  for i in 2:leaf(Vector3.UP*.159,PI*i+.18,.18,.15,-.071 if wilt else .065,"8bad39")
 else:
  var tones=MINT if kind==0 else BERRY
  var plants=(3 if stage>=3 else 1) if kind==0 else 1
  for plant in plants:
   var foot=Vector3((plant-1)*.253,0.,.046 if plant!=1 else -.088) if plants==3 else Vector3.ZERO
   var h=.19 if kind else [.0,.0,.35,.51,.68][stage]*(1. if plant==1 else .71)
   var count=stage*2+1
   if wilt:h*=.7
   var crown=.164 if wilt else .0
   rod(foot,foot+Vector3.UP*(crown+h),.019,STALK)
   for i in count:
    var u=float(i)/count
    var a=i*2.4+plant
    var pl=foot+Vector3.UP*(crown+h*u)
    var bend=(-.148-.106*u) if wilt else (.136+.14*u)
    var length=(.4-.17*u) if kind==0 else .52-.11*u
    leaf(pl,a,length,.296-.074*u,bend,tones[mini(3,i*4/count)],kind!=2)
  if kind==1 and stage>=3:
   for i in 4:
    var a=1.51*i-.66
    var end=Vector3(.426*cos(a),.34+.074*(i%3),.435*sin(a))
    if wilt:end.y*=.77
    rod(Vector3.UP*.07,end,.015,STALK)
    blossom(end,a,.131,false)
   for i in (4 if stage==4 else 1):
    var a=.403+i*.79
    var up=Vector3(.32*cos(a),.426,.32*sin(a))
    var end=Vector3(.556*cos(a),.192+.087*(i%2),.556*sin(a))
    rod(Vector3.ZERO,up,.018,STALK)
    rod(up,end+Vector3.UP*.13,.015,STALK)
    strawberry(end,stage==4)
  elif kind==2 and stage>=3:
   for i in 5:
    var a=i*2.41
    var end=Vector3(.38*cos(a),.55+.106*(i%3),.34*sin(a))
    if i==4:end=Vector3(0,.927,-.04)
    # Shorter near-side stalks keep the blooms below the far row labels.
    if short_stem:end.y*=.654
    if wilt:end.y*=.673
    var mid=end*.51
    rod(Vector3.ZERO,mid,.022,STALK)
    rod(mid,end,.016,STALK)
    leaf(mid,a+.81,.23,.131,.106,"8db939")
    if stage==4:blossom(end,a,.179,true)
    else:ball(end,Vector3(.144,.172,.141),"f8cf64",FOLIAGE)
  elif kind==0 and stage==4:
   for j in 2:
    var p=Vector3(.215*j,.66-.16*j,0)
    rod(p,p+Vector3.UP*.19,.011,STALK)
    for i in 5:ball(p+Vector3.UP*.046*i,Vector3.ONE*(.123-i*.014),"cfaff6",FOLIAGE)
 # Shape drought at the tips. Reserve clearance for the rolled ceramic
 # lip (.063 above the compost), including sway when the vent is open.
 if stage>0:
  for i in positions.size():
   var v=positions[i]
   var r=Vector2(v.x,v.z).length()
   var clearance=.116*smoothstep(.285,.391,r)*(1.-smoothstep(.516,.583,r))
   if v.y<clearance:
    v.y=clearance
    positions[i]=v
 cache[key]=mesh()
 return cache[key]

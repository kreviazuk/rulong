extends RefCounted

const INK="183556"
const HONEY="ffb217"
const CREAM="fff4d7"
const RED="ff593b"
const LIME="d5f74d"
const REEF="10bbc0"
const DEEP="116782"

# Loft the chines along the keel. Each row is z, beam/2, deck y and depth.
func _hull(b,sections,paint):
 var previous=[]
 for row in sections:
  var p=[]
  for point in [[-1.,0.],[-.9,.48],[-.4,1.],[.4,1.],[.9,.48],[1.,0.]]:
   p.append(Vector3(row[1]*point[0],row[2]-point[1]*row[3],row[0]))
  if previous:
   for j in 5:b.panel(p[j],previous[j],previous[j+1],p[j+1],paint[0] if j in [0,4] else paint[1])
   b.panel(previous[0],p[0],p[5],previous[5],paint[2])
  else:b.panel(p[0],p[2],p[3],p[5],paint[0])
  previous=p
 b.panel(previous[0],previous[2],previous[3],previous[5],paint[0])

func board(b,accent):
 _hull(b,[[-1.41,.012,.29,.04],[-1.13,.253,.181,.125],[-.74,.367,.13,.184],[-.39,.404,.119,.192],[.43,.374,.119,.179],[.98,.277,.124,.169],[1.13,.204,.141,.114],[1.21,.034,.146,.117]],[accent,INK,CREAM])
 for s in [-1,1]:
  b.box(Vector3(.189*s,.13,.159),Vector3(.238,.024,1.25),accent)
  for i in 6:b.box(Vector3(.189*s,.144,.62-i*.071),Vector3(.181,.008,.019),INK,Vector3(0,s*.24,0))
 b.box(Vector3(0,.142,.12),Vector3(.051,.018,1.82),INK)
 b.egg(Vector3(0,.181,-.959),Vector3(.12,.019,.163),accent,Vector3(.14,0,0))
 b.egg(Vector3(0,-.084,.884),Vector3(.037,.256,.175),INK,Vector3(-.35,0,0))

func sail(b):
 b.rod(Vector3.ZERO,Vector3(0,3.27,.53),.038,INK)
 b.rod(Vector3(0,.93,.149),Vector3(0,.98,1.65),.035,INK)
 for s in [-1,1]:
  b.rod(Vector3(0,.93,.149),Vector3(s*.268,.947,.632),.03,RED)
  b.rod(Vector3(s*.268,.947,.632),Vector3(0,.98,1.65),.029,INK)
 var ribs=[[.084,.017,.14],[.49,.081,1.19],[.96,.154,1.69],[1.31,.216,1.71],[2.03,.337,1.467],[2.23,.362,1.42],[2.92,.475,1.08],[3.27,.53,.646]]
 var previous=[]
 for i in ribs.size():
  var r=ribs[i]
  var a=Vector3(0,r[0],r[1])
  var c=Vector3(0,r[0],r[2])
  var p=[a,a.lerp(c,.16)+Vector3.RIGHT*.036,a.lerp(c,.62)+Vector3.RIGHT*.074,c]
  if i>0:
   for j in 3:
    if i in [2,3] and j>0:continue
    var tone=RED if j==0 else [INK,HONEY,CREAM,CREAM,REEF,CREAM,RED,HONEY][i]
    b.panel(previous[j],previous[j+1],p[j+1],p[j],tone)
   b.rod(c,previous[3],.019,CREAM)
   b.rod(a,c,.016,INK)
  previous=p

func jet(b):
 _hull(b,[[-1.59,.02,.54,.22],[-1.42,.37,.474,.28],[-1.,.553,.38,.49],[-.57,.617,.302,.56],[.95,.602,.202,.49],[1.46,.48,.201,.32]],[RED,INK,HONEY])
 _hull(b,[[-1.46,.09,.51,.029],[-1.1,.32,.65,.209],[-.71,.412,.72,.46],[-.3,.26,.56,.21],[-.136,.1,.36,.146]],[CREAM,RED,REEF])
 b.egg(Vector3(0,.37,.415),Vector3(.286,.194,.79),INK)
 b.egg(Vector3(0,.52,.817),Vector3(.304,.121,.46),"375578")
 b.box(Vector3(0,.278,1.266),Vector3(.642,.059,.275),INK)
 b.rod(Vector3(0,.556,-.586),Vector3(0,.874,-.244),.087,INK)
 b.rod(Vector3(-.43,.88,-.24),Vector3(.43,.88,-.24),.034,INK)
 b.box(Vector3(0,.848,-.253),Vector3(.258,.12,.124),RED)
 for s in [-1,1]:
  b.rod(Vector3(.19*s,.88,-.24),Vector3(.422*s,.88,-.24),.049,REEF)
  b.box(Vector3(.41*s,.255,.33),Vector3(.251,.09,1.49),INK)
  for i in 5:b.box(Vector3(.41*s,.303,.836-.176*i),Vector3(.213,.021,.052),DEEP)
  b.rod(Vector3(.528*s,.18,1.23),Vector3(.537*s,.324,-1.14),.048,CREAM)
  b.egg(Vector3(.223*s,.558,-1.197),Vector3(.116,.052,.135),CREAM)
 b.rod(Vector3(0,.065,1.38),Vector3(0,.065,1.5),.12,INK)
 b.box(Vector3(0,.175,1.47),Vector3(.37,.086,.031),RED)

func towboat(b):
 _hull(b,[[-2.15,.01,.84,.57],[-1.45,.774,.734,.74],[-.66,1.,.59,.96],[1.82,.92,.57,.86]],[REEF,INK,CREAM])
 b.egg(Vector3(0,.768,-.281),Vector3(.793,.411,.581),INK)
 b.egg(Vector3(0,.626,-.78),Vector3(.862,.248,.652),CREAM)
 b.box(Vector3(0,.73,.647),Vector3(1.15,.318,.61),HONEY)
 for s in [-1,1]:
  b.rod(Vector3(.86*s,.55,.23),Vector3(.86*s,1.54,.527),.039,INK)
  b.rod(Vector3(.86*s,.55,1.45),Vector3(.86*s,1.54,.527),.039,INK)
 b.rod(Vector3(-.86,1.54,.527),Vector3(.86,1.54,.527),.037,RED)
 b.box(Vector3(0,1.59,.22),Vector3(1.98,.091,1.31),RED)
 b.rod(Vector3(0,.51,1.41),Vector3(0,1.16,1.41),.05,INK)
 b.egg(Vector3(0,1.16,1.41),Vector3.ONE*.089,HONEY)

func _rim(i,t):
 var a=i*TAU/20.
 return Vector3(2.47*sin(a)*sin(t),1.62*cos(t),1.93*cos(a)*sin(t))

func para(b):
 for i in 20:
  for j in 4:
   var a=(j+.3)*.342
   var c=a+.342
   var tone=[RED,HONEY,CREAM,REEF,DEEP][i%5]
   b.panel(_rim(i,a),_rim(i+1,a),_rim(i+1,c),_rim(i,c),CREAM if j==1 else tone)
   b.rod(_rim(i,a),_rim(i,c),.024,CREAM)
  var side=1. if i<10 else -1.
  b.rod(_rim(i,1.47),Vector3(.417*side,-2.046,-.06),.011,INK)
  b.rod(_rim(i,1.47),_rim(i+1,1.47),.034,CREAM)
 for s in [-1,1]:
  b.rod(Vector3(.417*s,-2.046,-.06),Vector3(.33*s,-2.93,.0),.032,RED)
  b.rod(Vector3(.35*s,-2.92,0),Vector3(0,-2.91,-.68),.019,INK)

func gate(b,radius,air,hot):
 var paint=LIME if hot else RED
 if air:
  b.hoop(Vector3.ZERO,radius,.115,paint,CREAM)
  b.hoop(Vector3.ZERO,radius+.132,.041,INK)
 for s in [-1,1]:
  var q=Vector3(s*radius,0,0)
  if air:
   b.egg(q,Vector3.ONE*.19,HONEY)
  else:
   b.egg(q,Vector3(.342,.38,.342),paint)
   b.rod(q,q+Vector3.UP*1.48,.054,INK)
   b.rod(q+Vector3.UP*.4,q+Vector3.UP*.8,.062,CREAM)
   b.box(q+Vector3(.331*s,1.207,0),Vector3(.65,.466,.047),paint)
   b.box(q+Vector3(.331*s,1.207,.027),Vector3(.45,.064,.022),INK)
  if hot:
   var tip=Vector3(s*(radius-.76),0. if air else .86,0)
   for j in [-1,1]:b.rod(tip,tip+Vector3(s*.36,.316*j,0),.061,LIME)

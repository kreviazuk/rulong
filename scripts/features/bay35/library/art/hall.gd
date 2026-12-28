extends "joinery.gd"

const ROWS = {"A":-5., "B":-1., "C":3.}
const HUES = ["257672","b84e40","3d678c"]
const SHELL = ["b3333f","457796","278271","ba6c33","675283","a83d55","237379","485b84"]
const GOLD = "e9ad59"
const GREEN = "175b56"
const WALNUT = "76422e"
const INK = "253044"
const OAK_LIGHT = "b66d40"
const IVORY = "fff1bd"
const DESK = Vector3(5.55,0,3.)
const GAP = .473
const BOOK = Vector3(.364,.828,.47)
const BASE = .831
const TOP = .901
const TRAY = .875

static func slot(key:String) -> Vector3:
 return Vector3((int(key[1])-3.5)*GAP,BASE+BOOK.y*.5,ROWS[key[0]]+.116)

func _plant(p, scale):
 turn(p,[Vector2(.102,0),Vector2(.153,.214),Vector2(.16,.221),Vector2(.16,.25),Vector2(0,.25)],
  "e5cca2",CLOTH,13,Basis.IDENTITY,Vector3.ONE*scale)
 for i in 12:
  var yaw = Basis(Vector3.UP,2.4*i)
  var b = yaw*Basis(Vector3.FORWARD,.32+i*.088)
  var dim = Vector3(.099,.367,.15)*scale
  var stem = p+Vector3.UP*.233*scale
  var tip = stem+b.y*dim.y*.72
  rod(stem,tip,.011*scale,GREEN,CLOTH,5)
  oval(tip,dim,["448258","96ae54","327665"][i%3],CLOTH,b,7)

func _lamp(p):
 turn(p,[Vector2(.154,0),Vector2(.143,.043),Vector2(.071,.057),Vector2(.034,.1),
  Vector2(.025,.336),Vector2(.07,.395),Vector2(.039,.564),Vector2.ZERO],GOLD,BRASS,18)
 turn(p,[Vector2(.002,.372),Vector2(.257,.375),Vector2(.254,.424),
  Vector2(.186,.517),Vector2(.1,.55),Vector2(0,.552)],GREEN,CLOTH,22)
 for y in [.356,.544]:
  rod(p+Vector3.UP*y,p+Vector3.UP*(y+.023),.261 if y<.4 else .087,GOLD,BRASS,24)
 oval(p+Vector3.UP*.352,Vector3(.475,.147,.475),"ffe79d",BULB)
 rod(p+Vector3(.14,.187,.03),p+Vector3(.14,.367,.03),.006,GOLD,BRASS,5)
 oval(p+Vector3(.14,.18,.03),Vector3(.025,.048,.025),GOLD,BRASS)

func _bindery(p, count):
 for i in count:
  var h = .253+.145*absf(cos(i*43.+p.x*17.))
  var base = p+Vector3(i*.121,0,.032*sin(i*4.86))
  box(base+Vector3.UP*h*.5,Vector3(.115,h,.32),SHELL[(i*3+int(absf(p.x*7)))%8])
  box(base+Vector3(0,h*.27,.162),Vector3(.114,.024,.006),IVORY,BRASS)

# The west bays carry the reading bench and the New Arrivals display from
# stop 9. Select the furniture triangles only, leaving the old floor intact.
func _reading_nook():
 var source = preload("res://assets/venues/library/interior/visit.glb").instantiate()
 var mesh = source if source is MeshInstance3D else source.find_children("*","MeshInstance3D",true,false)[0]
 var a = mesh.mesh.surface_get_arrays(0)
 var vertices:PackedVector3Array = a[Mesh.ARRAY_VERTEX]
 var shades:PackedColorArray = a[Mesh.ARRAY_COLOR]
 var faces:PackedInt32Array = a[Mesh.ARRAY_INDEX]
 var b = Basis(Vector3.UP,PI*.5)
 for index in range(0,faces.size(),3):
  var point = vertices[faces[index]]
  if point.z<4. or point.z>6.6 or point.y<.032 or absf(point.x)<2.78 or absf(point.x)>7.31: continue
  var src = Vector3(5.17,0,5.32) if point.x>0 else Vector3(-4.62,0,5.27)
  var dest = Vector3(-5.69,0,-.66 if point.x>0 else 4.12)
  var start = points.size()
  var n = (vertices[faces[index+2]]-point).cross(vertices[faces[index+1]]-point).normalized()
  for j in 3:
   var id = faces[index+j]
   _vertex(dest+b*(vertices[id]-src),b*n,Color(shades[id].linear_to_srgb(),0.))
   triangles.append(start+j)
 source.free()

func building(root):
 box(Vector3(.98,-.11,.43),Vector3(17.3,.22,16.5),"c18962",FLOOR)
 _reading_nook()
 for sign_x in [-1.,1.]:
  var x = .65+7.84*sign_x
  var b = Basis(Vector3.UP,-PI*.5*sign_x)
  for j in 5:
   _window(Vector3(x,0,-5.44+j*3.04),b)
  for j in 4:
   var z = -4.+3.*j
   _plant(Vector3(x-sign_x*.64,.01,z),1.25)
 for j in 5:
  _window(Vector3(.65+3.04*(j-2),0,-7.02),Basis.IDENTITY)
 for i in 3:
  var z = -5.+4.*i
  box(Vector3(0,.008,z+1.58),Vector3(4.26,.013,1.53),HUES[i],RUG)
  for sign_x in [-1.,1.]:
   box(Vector3(0,.016,z+1.58+sign_x*.655),Vector3(4.05,.003,.036),"d7b375",RUG)
   box(Vector3(sign_x*2.025,.016,z+1.58),Vector3(.035,.003,1.355),"d7b375",RUG)
   for j in 3:
    box(Vector3(sign_x*(1.62+j*.115),.019,z+1.58),Vector3(.069,.006,.154),IVORY,RUG)
 for x in [-5.,4.8,6.7]:
  box(Vector3(x,.37,-5.96),Vector3(1.64,.74,.98),WALNUT,OAK,.047)
  box(Vector3(x,.764,-5.96),Vector3(1.75,.089,1.03),"d49963",OAK,.025)
  _lamp(Vector3(x+.51,.809,-6.06))
  _bindery(Vector3(x-.64,.809,-5.85),5)
  _plant(Vector3(x-.08,.809,-6.24),.68)
 flush(root,"ReadingRoom",false)

func _window(p,b):
 box(p+b.y*.57,Vector3(3.04,1.14,.22),WALNUT,OAK,0.,b)
 box(p+b.y*3.6-b.z*.14,Vector3(3.04,5.1,.05),INK,GLASS,0.,b)
 for j in 6:
  box(p+b*Vector3(.503*j-1.264,.51,.122),Vector3(.045,.91,.067),OAK_LIGHT,OAK,0.,b)
 for y in [.122,1.137,4.55]:
  box(p+b.y*y,Vector3(3.04,.141,.351),OAK_LIGHT,OAK,.02,b)
 box(p+b.y*3.59,Vector3(3.04,.082,.188),WALNUT,OAK,0.,b)
 for x in [-1.48,0.,1.48]:
  box(p+b*Vector3(x,2.82,0),Vector3(.109,3.26,.217),WALNUT,OAK,0.,b)
 box(p+b*Vector3(1.5,3.3,.249),Vector3(.084,.08,.36),GOLD,BRASS,0.,b)
 var socket = p+b*Vector3(1.5,2.92,.418)
 rod(socket,socket+Vector3.UP*.36,.104,"ffcb7c",BULB)
 for y in [0.,.342]:
  rod(socket+Vector3.UP*y,socket+Vector3.UP*(y+.04),.135,GOLD,BRASS)

func stack(root, key):
 var hue = HUES["ABC".find(key)]
 box(Vector3(0,1.,-.28),Vector3(4.1,2.,.115),"482935",OAK)
 for side in [-1.,1.]:
  var x = side*2.
  box(Vector3(x,1.049,0),Vector3(.176,2.07,.728),WALNUT,OAK,.026)
  box(Vector3(x,1.094,.367),Vector3(.134,1.83,.072),OAK_LIGHT,OAK,.022)
  for y in [.287,1.86]:
   oval(Vector3(x,y,.4),Vector3(.063,.063,.037),GOLD,BRASS)
 for y in [.16,.774,1.891,2.243]:
  box(Vector3(0,y,0),Vector3(4.19,.113,.784),OAK_LIGHT,OAK,.021)
  box(Vector3(0,y-.02,.394),Vector3(4.137,.022,.014),GOLD,BRASS)
 _bindery(Vector3(-1.843,.217,.146),31)
 box(Vector3(0,2.064,0),Vector3(4.064,.286,.672),hue,CLOTH,.013)
 box(Vector3(0,1.81,.248),Vector3(3.88,.046,.071),"ffd689",BULB)
 for i in 8:
  var x = (i-3.5)*GAP
  box(Vector3(x,1.285,-.19),Vector3(.399,.852,.022),"64463c",OAK)
  box(Vector3(x,.836,.101),Vector3(.422,.009,.544),hue)
  box(Vector3(x,.845,.324),Vector3(.378,.012,.044),"ffca67",BULB)
  if i<7: box(Vector3(x+GAP*.5,1.311,-.046),Vector3(.023,.964,.355),WALNUT,OAK)
 for side in [-1.,1.]:
  var x = side*1.71
  _lamp(Vector3(x,2.302,0))
  box(Vector3(side*1.166,2.322,0),Vector3(.528,.046,.362),SHELL[int(side+1)],SPINE,.012)
 _plant(Vector3(-.77,2.301,0),.65)
 # A fleuron caps each end of the lacquered nameplate.
 for side in [-1.,1.]:
  var badge = Vector3(side*1.707,2.065,.344)
  for axis in [-1.,1.]:
   oval(badge + Vector3(axis*.063,0,0),Vector3(.058,.135,.026),GOLD,BRASS,Basis(Vector3.BACK,-axis*.71))
  oval(badge + Vector3.UP*.038,Vector3(.053,.11,.026),GOLD,BRASS)
 var row = flush(root,"Stack"+key)
 row.position.z = ROWS[key]
 label(row,key+"    /    "+["N A T U R E","S T O R I E S","A R T S"]["ABC".find(key)],Vector3(0,2.063,.351),.176,IVORY)

 return row

func book(root,b):
 var hue = SHELL[(int(b.id.substr(1))*3+int(b.volume))%8]
 box(Vector3(0,0,-.009),Vector3(.323,.788,.414),"ecd6a6",PAPER,.01)
 for side in [-1.,1.]:
  box(Vector3(.171*side,0,0),Vector3(.022,.828,.47),hue,SPINE,.007)
  for height in [.365,.335]:
   box(Vector3(0,side*height,.235),Vector3(.338,.013,.007),GOLD,BRASS)
 box(Vector3(0,0,.199),Vector3(.361,.828,.072),hue,SPINE,.033)
 box(Vector3(0,-.082,.238),Vector3(.326,.412,.013),"fff0bc",PAPER,.005)
 box(Vector3(0,.21,.237),Vector3(.085,.085,.009),GOLD,BRASS,.003,Basis(Vector3.BACK,PI*.25))
 oval(Vector3(0,.21,.242),Vector3(.044,.044,.009),hue,SPINE)
 var node = flush(root,"Accession_"+b.id)
 var code = "%s%02d\n%s\nV%d C%d" % [b.section,b.number,b.author,b.volume,b.copy]
 label(node,code,Vector3(0,-.082,.249),.096,"131f31")
 return node

func counter(root):
 box(Vector3(0,.427,0),Vector3(2.56,.815,.918),GREEN,OAK,.074)
 for x in [-.884,0.,.884]:
  box(Vector3(x,.414,.455),Vector3(.771,.558,.046),"21726c",OAK,.018)
  box(Vector3(x,.543,.483),Vector3(.135,.04,.048),GOLD,BRASS,.016)
 box(Vector3(0,.834,0),Vector3(2.71,.133,1.002),"ce8a50",OAK,.026)
 box(Vector3(0,.727,0),Vector3(2.64,.038,.984),GOLD,BRASS)
 _lamp(Vector3(.995,TOP,-.217))
 box(Vector3(-1.03,.935,0),Vector3(.441,.068,.464),INK,CLOTH,.027)
 box(Vector3(-1.03,.978,.02),Vector3(.346,.016,.27),"56ddcd",BULB)
 box(Vector3(-1.03,1.14,-.165),Vector3(.358,.369,.074),INK,CLOTH,.031,Basis(Vector3.RIGHT,-.19))
 box(Vector3(-1.03,1.203,-.124),Vector3(.285,.133,.034),"0d665f",CLOTH,.008,Basis(Vector3.RIGHT,-.19))
 box(Vector3(.158,.929,.196),Vector3(1.721,.056,.354),WALNUT,OAK,.016)
 for x in [-.681,.997]:
  box(Vector3(x,1.054,.196),Vector3(.042,.247,.267),GOLD,BRASS)
 var desk = flush(root,"LoansCounter")
 desk.position = DESK
 label(desk,"SCAN",Vector3(-1.03,1.207,-.095),.079,IVORY)
 label(desk,"H O L D S",Vector3(0,.403,.495),.11,IVORY)
 box(Vector3.ZERO,Vector3(.37,.012,.017),"ff5934",BULB)
 var beam = flush(desk,"ScanLight",false)
 beam.position = Vector3(-1.03,.995,.03)
 return beam

func cart(root):
 for y in [.28,TRAY-.047]:
  box(Vector3(0,y,0),Vector3(1.251,.094,.589),GREEN,CLOTH,.028)
  box(Vector3(0,y,.29),Vector3(1.151,.023,.023),GOLD,BRASS)
 for side in [-1.,1.]:
  var x = side*.611
  box(Vector3(x,.702,0),Vector3(.052,.797,.578),"267775",CLOTH,.02)
  rod(Vector3(x,.528,.216),Vector3(x,.902,.478),.03,GOLD)
 rod(Vector3(-.638,.902,.478),Vector3(.638,.902,.478),.031,GOLD)
 rod(Vector3(-.39,.902,.478),Vector3(.39,.902,.478),.04,WALNUT,OAK)
 box(Vector3(0,.557,.213),Vector3(1.199,.455,.096),GREEN,CLOTH,.021)
 var cart_body = flush(root,"BookTruck")
 label(cart_body,"R E T U R N S",Vector3(0,.553,.269),.104,IVORY)
 return cart_body

func caster(parent):
 rod(Vector3(-.047,0,0),Vector3(.047,0,0),.109,INK,CLOTH,16)
 rod(Vector3(-.051,0,0),Vector3(.051,0,0),.067,GOLD,BRASS,16)
 for side in [-1.,1.]:
  box(Vector3(.054*side,0,0),Vector3(.012,.028,.125),WALNUT)
 return flush(parent,"Caster")

extends RefCounted

const PAINT = {
 "blue":"2765d8", "red":"de3436", "green":"30b558", "yellow":"ffbd13",
 "teal":"0a979e", "orange":"ff7225", "purple":"8746be"
}
const SIZES = {"small":.84,"medium":1.,"large":1.16}
const HANDLE = Vector3(.665,0.,0.)

var bag:Dictionary
var body:Node3D
var shadow:MeshInstance3D
var tag
var size:float
var slot:float
var from_pose:Transform3D
var state := ""
var age := 0.
var roll := 0.

func build(m,parent,item:Dictionary,metres:float):
 bag = item
 size = SIZES[bag.size]
 slot = metres
 var base = Color(PAINT[bag.color])
 var accent = Color(PAINT[bag.strap])
 var dark = base.darkened(.36)
 var soft = bag.material=="soft"
 m.pad(0.,0.,0.,1.082,.395,.73,.115,m.RUBBER)
 for side in [-1.,1.]:
  m.pad(0.,side*.113,0.,1.092,.206,.744,.094,base if side>0 else base.darkened(.095))
  for z in [-.208,.208]:
   m.tube(-.544,.121*side,z,.071,.069,m.RUBBER,0,90.)
   m.tube(-.545,.122*side,z,.042,.081,m.TRIM,0,90.)
  for x in [-.41,.41]:
   m.pad(x,side*.152,.288,.205,.157,.158,.063,dark)
   m.pad(x,side*.152,-.288,.205,.157,.158,.063,dark)
 if soft:
  m.pad(0.,.202,0.,.976,.103,.582,.05,dark)
  m.pad(0.,.222,0.,.941,.093,.546,.046,base.lightened(.09))
  m.b(.159,.273,.14,.522,.011,.022,m.RUBBER)
  m.b(.379,.281,.091,.034,.024,.109,m.METAL)
 else:
  for i in 7:
   m.pad(-.425+.143*i,.207,0.,.055,.045,.573,.022,base.lightened(.092))
   m.pad(-.425+.143*i,-.207,0.,.055,.045,.573,.022,base)
 # Handle crossbar +X is the actual attachment point during the handoff.
 for z in [-.135,.135]:
  m.pad(.594,0.,z,.142,.088,.061,.023,m.RUBBER)
  m.b(.569,0.,z,.042,.095,.065,m.TRIM)
 m.pad(HANDLE.x,0.,0.,.091,.092,.353,.045,m.RUBBER)
 m.b(.666,.043,.012,.052,.012,.179,m.TRIM)
 # A webbing belt, contrasting stitched edge, clasp and repeated motif.
 var y = .278 if soft else .239
 for z in [-.368,.368]:
  m.pad(-.204,0.,z,.184,.427,.031,.012,accent)
  m.b(-.204,.018,z*1.052,.152,.09,.024,m.INK)
  m.b(-.204,.018,z*1.086,.104,.044,.012,m.METAL)
 for side in [-1.,1.]:
  var level = y if side>0 else .239
  m.pad(-.204,level*side,0.,.185,.03,.668,.015,accent)
  for edge in [-1.,1.]:
   m.b(-.204+.081*edge,(level+.017)*side,0.,.008,.006,.62,m.CREAM)
   m.b(-.204,(level*.5+.097)*side,edge*.343,.184,.037,.093,accent,0,0,-side*edge*(49. if soft and side>0 else 28.))
 for i in 4:
  var p = Vector3(-.204,y+.018,i*.149-.22)
  match bag.pattern:
   "stripe":
    m.b(p.x,p.y,p.z,.129,.011,.043,m.CREAM,0.,28.)
   "dots":
    m.tube(p.x,p.y,p.z,.043,.012,m.CREAM)
   "star":
    _star(m,p,.065,m.CREAM)
 # Keep the sticker visible from the far side of the carousel.
 var top = .277 if soft else .233
 m.tube(.186,top,-.061,.163,.014,m.CREAM)
 m.tube(.186,top+.008,-.061,.142,.009,m.INK)
 match bag.pattern:
  "star": _star(m,Vector3(.186,top+.016,-.061),.125,m.SUN)
  "stripe":
   for i in 3:
    m.b(.132+.055*i,top+.015,-.096+.035*i,.031,.01,.149,m.CREAM,0.,-33.)
  "dots":
   for i in 3:
    m.tube(.186+.07*sin(i*TAU/3.),top+.013,-.061+.07*cos(i*TAU/3.),.042,.009,m.CREAM)
 _ticket(m)
 body = m.bake(parent,"Case_"+bag.id)
 tag = m.caption(body,Vector3(.093,-.273,.019),bag.flight+"\n"+bag.tag,.42,m.INK)
 tag.pixel_size = .433 / m.FONT.get_string_size(bag.tag,HORIZONTAL_ALIGNMENT_LEFT,-1,76).x
 tag.rotation.x = PI*.5
 tag.visible = false
 shadow = m.contact(parent,0.,0.,0.,1.78*size,1.25*size)

func _star(m,p,r,col):
 for i in 5:
  var a = i*TAU/5.
  m.b(p.x+sin(a)*r*.325,p.y,p.z+cos(a)*r*.325,r*.42,.008,r*1.159,col,0,rad_to_deg(a))

func _ticket(m):
 # The string is looped around the physical handle. Its tag is deliberately
 # face down on the carousel; only the reverse-inspection pose reveals it.
 m.rod(Vector3(.671,-.046,.082),Vector3(.366,-.24,.054),.011,m.CREAM)
 m.rod(Vector3(.673,-.039,-.035),Vector3(.373,-.24,.054),.01,m.CREAM)
 m.pad(.139,-.245,0.,.652,.032,.473,.015,m.RUBBER)
 m.b(.139,-.263,0.,.623,.012,.451,m.CREAM)
 m.b(.408,-.271,0.,.082,.01,.452,m.SUN)
 m.tube(.409,-.277,.05,.027,.014,m.INK)
 for i in 19:
  m.b(-.117+.024*i,-.271,-.169,.008+.008*sin(.91+i*18.),.006,.049,m.INK)

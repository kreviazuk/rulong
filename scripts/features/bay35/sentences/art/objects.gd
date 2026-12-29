extends "res://scripts/features/bay35/sentences/art/atelier.gd"

# Surface, outside rim and lid elevations are shared with the actor's path.
const DEPTH = .051
const TOP = .39
const LID = .46
const LIFT = .68
const HOME = Vector3(.74,TABLE,.21)
const FLAT = ["card","fork","spoon","eraser","pencil","pen","chalk","seashell","starfish","ruler","key","letter","notebook","textbook","rock"]

func container(parent,kind):
 if kind == "box":
  soft(0,.024,0,1.33,.046,.94,"c07747")
  for s in [-1,1]:
   soft(.637*s,.205,0,.058,.37,.94,"e7a05f")
   soft(0,.205,.442*s,1.22,.37,.056,"f2b772")
   for i in [-1,1]:
    soft(.618*i,.19,.456*s,.089,.36,.046,"ab633e")
    for y in [.08,.31]:oval(.618*i,y,.485*s,.019,.019,.009,"ffe6a1")
  soft(0,.19,.481,.28,.11,.047,TEAK)
  soft(0,.193,.51,.21,.05,.022,SUN)
 else:
  soft(0,.026,0,1.32,.05,.93,"a2663a")
  for row in 5:
   var color = ["b16b39","e3a35d","ffcc7d","de9151","ffc97b"][row]
   for s in [-1,1]:
    soft(.63*s,.068+row*.069,0,.056,.063,.9,color)
    soft(0,.068+row*.069,.437*s,1.3,.063,.053,color)
    for i in 8:
     b(i*.16-.56,.068+row*.069,.467*s,.068,.061,.014,"f9dc9f" if (i+row)%2 else "c98951")
  for s in [-1,1]:
   ring(.657*s,.328,0,.115,.165,.16,TEAK,90)
   soft(0,.362,s*.446,1.34,.065,.078,"659785")
   soft(.637*s,.362,0,.077,.064,.87,"659785")
 var base = part(kind,parent)
 base.position = HOME
 soft(-.66,.035,.47,1.39,.072,.994,"248d91" if kind=="box" else "5a917d")
 soft(-.66,.039,.96,1.37,.032,.035,"8fd7bd")
 if kind=="box":soft(-.66,.015,.981,.183,.11,.034,SUN)
 else:
  for i in 10:b(-1.265+i*.134,.073,.473,.082,.008,.846,"8dc4a6")
 var lid = part("Lid",base)
 lid.position = Vector3(.66,TOP,-.47)
 # Keep both sides open along the slide path for “under”.
 for s in [-1,1]:
  for t in [-1,1]:
   soft(s*.606,.33,t*.452,.094,.66,.103,SEA)
   soft(s*.606,.055,t*.452,.106,.07,.12,DARK)
 soft(0,.641,0,1.43,.076,1.02,"52b5b3")
 var rack = part("Riser",parent)
 rack.position = HOME
 var patch = shadow(parent,1.93,1.45)
 patch.position = HOME+Vector3.UP*.003
 return [base,lid,rack,patch]

func _drink(kind):
 var mug = kind=="mug"
 var glass = kind=="glass"
 var glaze = "83c9e4" if glass else ("517eca" if mug else ROSE)
 var h = .48 if glass else (.435 if mug else .366)
 var r = .152 if glass else .209
 var foot = .11 if glass else (.192 if mug else .144)
 lathe(0,0,0,[[0,0],[foot,0],[foot,.026],[foot+.017,.048],[r,h-.074],[r+.006,h-.021,MILK],
  [r,h,MILK],[r-.023,h,MILK],[r-.025,h-.04,MILK],[foot-.01,.06,"f1cdbc"],[0,.06,"e8b9a7"]],glaze)
 if glass:
  lathe(0,0,0,[[r+.001,.064],[r+.005,.32],[0,.32,"ffca75"]],"f99033")
  b(-.035,.43,0,.026,.44,.025,ROSE,19)
  ring(r,.454,0,.096,.096,.096,SUN,0,0,90)
 else:
  # Open C grip. Its ends meet the outside glaze, with no handle
  # geometry poking through the inner wall of the cup.
  var last = Vector3(.179,h*.55-.105,0)
  for i in 13:
   var theta = -PI*.5+i*PI/12
   var pos = Vector3(.19+.135*cos(theta),h*.55+.108*sin(theta),0)
   rod(last,pos,.023,glaze)
   oval(pos.x,pos.y,0,.023,.023,.023,glaze)
   last = pos
  for s in [-1,1]:
   if mug:
    for i in range(-2,3):ball(i*.067,.168,s*(.202-i*i*.012),.017,.091,.017,MILK)
   else:
    for i in 6:oval(.052*cos(i*TAU/6),.169+.051*sin(i*TAU/6),s*.181,.029,.032,.015,MILK)
    ball(0,.169,s*.191,.034,.034,.013,SUN)

func _fruit(kind):
 var tone = {"apple":"df202d","pear":"acc83c","orange":"ff8522","lemon":"ffd728","tomato":"ed4533"}[kind]
 if kind=="pear":
  ball(0,.154,0,.186,.165,.183,tone)
  ball(0,.292,0,.129,.181,.129,tone)
 elif kind=="apple" or kind=="tomato":
  for i in 5:
   var dir = Vector2.from_angle(i*TAU/5)
   ball(dir.x*.06,.18,dir.y*.06,.141,.18,.145,tone)
 elif kind=="orange":ball(0,.197,0,.202,.2,.202,tone)
 else:ball(0,.172,0,.222,.171,.164,tone,11)
 var h = .45 if kind=="pear" else (.394 if kind=="orange" else .34)
 tube(.01,h+.031,0,.016,.118,BARK,-15)
 for i in (5 if kind=="tomato" else 1):
  var dir = Vector2.from_angle(i*TAU/5)
  oval(dir.x*-.075,h+.059,dir.y*.075,.105,.027,.046,MOSS,-21,i*72)
 ball(.056,.247,.157,.043,.021,.009,"ffc99c" if kind in ["apple","tomato"] else "ffe6a9",-37,14)

func _stationery(kind):
 match kind:
  "textbook","notebook":
   var h = .12 if kind=="textbook" else .067
   var col = "595fc6" if kind=="textbook" else ROSE
   soft(0,h*.5,0,.375,h*.91,.494,MILK)
   soft(-.198,h*.5,0,.045,h,.525,col)
   for y in [.01,h]:soft(0,y,0,.411,.02,.525,col)
   soft(0,h+.011,-.071,.27,.012,.163,FLOUR)
   for i in 3:b(0,h+.02,-.116+i*.045,.19,.006,.015,SLATE)
   if kind=="notebook":
    for i in 6:ring(-.211,h*.5,-.19+i*.078,.051,.077,.051,DARK,0,0,90)
  "eraser":
   soft(0,.055,0,.354,.11,.16,"f58f91")
   soft(.068,.055,0,.143,.118,.168,SEA)
   b(.068,.116,0,.081,.006,.092,MILK)
  "chalk":
   tube(0,.058,0,.058,.378,"f5f6ef",90)
   tube(.126,.058,0,.059,.089,"ffd877",90)
  "pen","pencil":
   var pen = kind=="pen"
   tube(0,.051,0,.05,.45,"2970c8" if pen else SUN,90)
   tube(.21,.051,0,.051,.051,"a0bace",90)
   tube(.266,.051,0,.046,.074,DARK if pen else ROSE,90)
   if pen:
    tube(-.18,.051,0,.055,.16,DARK,90)
    soft(-.147,.112,0,.174,.025,.026,MILK)
   else:
    for i in 5:
     tube(-.235-i*.018,.051,0,.046-i*.009,.022,"ffc195" if i<3 else DARK,90)
  "ruler":
   soft(0,.028,0,.632,.056,.143,"ffba45")
   for i in 19:b(-.286+i*.032,.057,-.035,.009,.005,.065 if i%3==0 else .033,BARK)
  "key":
   ring(-.146,.043,0,.094,.161,.094,SUN)
   soft(.058,.044,0,.342,.046,.059,"ee9235")
   for x in [.108,.195]:soft(x,.044,.044,.046,.046,.083,SUN)
  "letter":
   soft(0,.021,0,.557,.042,.363,FLOUR)
   for s in [-1.,1.]:b(.131*s,.044,-.056,.327,.007,.016,TEAK,0,s*34)
   tube(0,.054,.029,.051,.019,ROSE)

# A laminated word card, with the actual term printed on its face. The
# label rides with the mesh, including wrong placements and replay.
func flashcard(parent,text:String):
 soft(0,.022,0,.654,.044,.405,SEA)
 soft(0,.05,0,.614,.014,.36,MILK,.007)
 b(0,.059,-.136,.558,.004,.017,SUN)
 for i in 3:tube(-.23+.045*i,.06,.131,.012,.004,ROSE if i==0 else SAGE)
 var card = part("WordCard",parent)
 var lettering = Label3D.new()
 lettering.font = preload("res://assets/maple.ttf")
 lettering.font_size = 42
 lettering.outline_size = 0
 lettering.modulate = Color(DARK)
 lettering.text = text
 lettering.rotation.x = -PI*.5
 lettering.position.y = .067
 var width = lettering.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,42).x
 lettering.pixel_size = minf(.0029,.566/maxf(1.,width))
 card.add_child(lettering)
 return card

func prop(kind,parent):
 match kind:
  "cup","mug","glass":_drink(kind)
  "apple","orange","pear","tomato","lemon":_fruit(kind)
  "carrot":
   for i in 10:tube(.18-i*.045,.111,0,.108-.009*i,.051,"fc7727",90)
   for i in range(-1,2):oval(.243,.112,.048*i,.105,.039,.038,MOSS if i else SAGE,i*24)
  "spoon","fork":
   tube(.087,.033,0,.031,.421,"afc7cf",90)
   tube(.141,.034,0,.034,.282,SEA,90)
   if kind=="spoon":ball(-.177,.044,0,.126,.043,.088,"bfd1dd")
   else:
    soft(-.133,.039,0,.095,.048,.168,"b9d2dc")
    for i in 4:soft(-.231,.041,i*.049-.074,.131,.029,.023,"c6d5df")
  "bowl":
   lathe(0,0,0,[[0,0],[.133,0],[.133,.037],[.201,.081],[.257,.181],[.276,.267],
    [.249,.267,MILK],[.231,.181,"ffdba7"],[.178,.095,FLOUR],[0,.066,FLOUR]],"329cad")
   ring(0,.203,0,.235,.091,.235,MILK)
  "ball":
   ball(0,.211,0,.21,.21,.21,ROSE)
   for i in 4:ring(0,.211,0,.198,.184,.198,SUN,0,45*i,90)
   for s in [-1.,1.]:tube(0,.207+s*.2,0,.069,.022,MILK)
  "seashell":
   for i in range(-4,5):
    oval(.034*i,.073,.008*i*i,.039,.076-.007*abs(i),.179,"f08a62" if i%2 else "ffbb93",0,-12*i)
   ball(0,.051,.156,.077,.05,.066,MILK)
  "starfish":
   for i in 5:
    var dir = Vector2.from_angle(TAU*i/5)
    ball(dir.x*.102,.071,dir.y*.102,.167,.071,.056,"fc6b45",0,-72*i)
    for s in [.088,.151,.206]:oval(dir.x*s,.135,dir.y*s,.015,.014,.016,"ffc078")
  "hat":
   ball(0,.043,0,.304,.044,.286,"f2b857")
   ball(0,.088,0,.186,.191,.173,"ffcd73")
   tube(0,.115,0,.186,.068,ROSE)
  "bottle":
   lathe(0,0,0,[[0,0],[.148,0],[.151,.129],[.152,.349,FLOUR],[.148,.395],[.081,.472],
    [.068,.481],[.068,.525],[.078,.525,ROSE],[.078,.581,ROSE],[0,.581,ROSE]],SEA)
   ball(0,.239,.149,.071,.075,.01,SUN)
  "rock":
   ball(0,.136,0,.204,.138,.155,"84929e",8)
   ball(.065,.16,-.031,.126,.117,.142,"aabaaf",-25)
  _:_stationery(kind)
 return part(kind,parent)

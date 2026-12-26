extends RefCounted

# The inset unfolds over the town sheet. Doorways and the player share
# one projection, with extra space between the four south-side signs.
const Passport=preload("res://scripts/features/quay/passport.gd")
const TAB=Rect2(147,380,226,62)
const INK=Color("174954")
const TEAL=Color("136d67")
const IVORY=Color("fff9e6")
const SEA=Color("79c9cb")
const PAINT=["cd5539","704b95","247895","955177","be5630","428061","1c7983","9f493a"]

static func _paper(p):
 var x=141.+(p.x+63.)*21.5
 if p.x< -63.:x=141.+(p.x+63.)*7.
 elif p.x> -29.:x=809.+(p.x+29.)*6.35
 elif p.x> -44.:x=549.5+(p.x+44.)*17.3
 return Vector2(x,219.+(p.y-29.)*(5. if p.y<29. else 7.6))

static func _line(g,a,b,c,w=2.):
 g.ui.draw_line(g.origin+a,g.origin+b,c,w,true)

static func _dot(g,p,r,c):
 g.ui.draw_circle(g.origin+p,r,c,true,-1,true)

static func _ring(g,p,r,c,w=2.):
 g.ui.draw_circle(g.origin+p,r,c,false,w,true)

static func _star(g,p,r,c):
 var points=PackedVector2Array()
 for i in 10:
  points.append(g.origin+p+Vector2.from_angle(-PI*.5+i*PI*.2)*r*(1. if i%2==0 else .48))
 g.ui.draw_colored_polygon(points,c)

static func _illustration(g,p,index,c):
 match index:
  0:
   for dx in [-5,5]:
    var peg=p+Vector2(dx,-dx*.6)
    _line(g,peg+Vector2(0,8),peg+Vector2(0,-7),INK,3.)
    _ring(g,peg,6.,c,3.)
  1:
   _star(g,p,14.,c)
   _star(g,p,6.,g.GOLD)
  2:
   var a=g.origin+p
   g.ui.draw_colored_polygon(PackedVector2Array([a+Vector2(-13,-2),a+Vector2(14,-4),a+Vector2(6,4),a+Vector2(-10,4)]),c)
   _line(g,p+Vector2(-5,-4),p+Vector2(0,-10),INK)
   _line(g,p+Vector2(0,-10),p+Vector2(6,-4),INK)
   _line(g,p+Vector2(-11,8),p+Vector2(9,8),c)
  3:
   for dx in [-6,1]:
    _line(g,p+Vector2(dx,-9),p+Vector2(dx,8),c,4.)
    _dot(g,p+Vector2(dx,-9),3.,c)
    _dot(g,p+Vector2(dx,4),4.7,c)
    _line(g,p+Vector2(dx-2,-4),p+Vector2(dx+2,-4),g.GOLD)
   _dot(g,p+Vector2(6,6),6.,INK)
   _dot(g,p+Vector2(4,4),1.,IVORY)
   _dot(g,p+Vector2(7,3),1.,IVORY)
  4:
   _ring(g,p,11.,c,2.5)
   _line(g,p+Vector2(-11,0),p+Vector2(11,0),c)
   _line(g,p+Vector2(0,-11),p+Vector2(0,11),c)
   for k in [-1,1]:
    g.ui.draw_arc(g.origin+p+Vector2(17*k,0),11.,-1.+PI*(1+k)*.5,1.+PI*(1+k)*.5,14,c,2.,true)
  5:
   _dot(g,p,10.,c)
   for dx in [-4,4]:_dot(g,p+Vector2(dx,-2),1.65,IVORY)
   _dot(g,p+Vector2(0,2),3.,g.GOLD)
   _line(g,p+Vector2(-13,8),p+Vector2(13,8),INK,3.)
  6:
   for dx in [-7,7]:_line(g,p+Vector2(dx,13),p+Vector2(0,-1),INK)
   _ring(g,p+Vector2(0,-2),10.,c)
   for i in 8:
    var tip=p+Vector2(0,-2)+Vector2.from_angle(i*PI*.25)*10.
    _line(g,p+Vector2(0,-2),tip,c,1.)
    _dot(g,tip,2.7,g.CORAL if i%2 else g.GOLD)
   _dot(g,p+Vector2(0,-2),3.,c)
  7:
   _line(g,p+Vector2(0,7),p+Vector2(0,14),g.CORAL,3.)
   _dot(g,p,10.,c)
   _line(g,p+Vector2(0,-8),p+Vector2(0,8),g.GOLD,4.)
   for y in [-10,10]:_line(g,p+Vector2(-6,y),p+Vector2(6,y),INK,3.)

static func tab(g,guide):
 var box=Rect2(g.origin+TAB.position,TAB.size)
 g.card(box,INK,19,4,IVORY,2)
 var p=TAB.position+Vector2(31,31)
 _dot(g,p,20.,IVORY)
 _illustration(g,p,6,TEAL)
 g.txt("Lantern Quay",p.x+31,p.y-10,19,IVORY,0,130)
 g.txt("8 stops  ·  Passport",p.x+31,p.y+12,14,g.GOLD,0,132)
 for dy in [-7,7]:_line(g,p+Vector2(169,dy),p+Vector2(176,0),IVORY,3.)
 g.hit(box,guide.C+"quay_map")

static func _island(g,quay,doors):
 g.card(g.rect(15,62,940,392),SEA,17,0)
 for p in [Vector2(76,105),Vector2(436,90),Vector2(651,109),Vector2(922,275),Vector2(63,431),Vector2(458,435),Vector2(874,428)]:
  for k in 3:g.ui.draw_arc(g.origin+p+Vector2(9*k,0),5.,.38,PI-.38,10,Color("bdf1de"),2.,true)
 for polygon in quay.polygons:
  var rim=PackedVector2Array()
  for point in polygon:rim.append(g.origin+_paper(point))
  if rim.size()<3:continue
  g.ui.draw_colored_polygon(rim,Color("b4d78b"))
  rim.append(rim[0])
  g.ui.draw_polyline(rim,Color("ffedb8"),8.,true)
 # A promenade joins the signs. Both bridge decks use the real endpoints.
 var walk=PackedVector2Array()
 for i in [0,1,2,5,4,6,3,0]:walk.append(g.origin+doors[i])
 g.ui.draw_polyline(walk,Color("dfbb77"),17.,true)
 g.ui.draw_polyline(walk,IVORY,13.,true)
 _line(g,Vector2(doors[6].x,doors[0].y),doors[6],IVORY,12.)
 _line(g,Vector2(doors[7].x,doors[1].y),Vector2(doors[7].x,doors[4].y),IVORY,12.)
 for span in quay.SPANS:
  var a=_paper(span[0])
  var b=_paper(span[1])
  var n=(b-a).normalized().orthogonal()
  _line(g,a,b,Color("a3543b"),18.)
  _line(g,a,b,Color("ffdc99"),12.)
  for i in 8:
   var tie=a.lerp(b,(i+.5)/8.)
   _line(g,tie-n*6.,tie+n*6.,Color("de9c5a"),1.25)
  for end in [a,b]:
   for sign_x in [-1,1]:_dot(g,end+n*8.*sign_x,3.,INK)
 g.txt("Lighthouse Island",239,94,16,INK,1,157)
 g.txt("Coast Avenue",840,92,16,INK,1,148)
 for p in [Vector2(100,279),Vector2(182,256),Vector2(304,177),Vector2(389,290),Vector2(493,251),Vector2(594,303),Vector2(665,384)]:
  for off in [Vector2(-9,4),Vector2(0,-5),Vector2(9,5)]:
   _dot(g,p+off+Vector2.DOWN*3.,9.,Color("40846a"))
   _dot(g,p+off,9.,Color("65aa68") if off.y>0. else Color("80bd65"))

static func _sign(g,guide,i,door,record):
 var id=guide.FIRST_QUAY+i
 var shift=Vector2(110,0) if i==7 else Vector2(0,-48 if i<3 else 48)
 # Keep the angled approach from Coast Avenue clear of the north signs.
 if i==2:shift.x=-66.
 var center=door+shift
 var box=g.rect(center.x-91,center.y-31,182,62)
 var c=Color(PAINT[i])
 _line(g,door,Vector2(door.x,center.y) if i==2 else center,c,4.)
 _dot(g,door,8.,c)
 _dot(g,door,4.,IVORY)
 g.card(box,g.PAPER,15,3,c,2)
 var seal=center-Vector2(61,0)
 _dot(g,seal,22.,IVORY)
 _ring(g,seal,21.,c if record.stamps else g.PALE,2.5)
 _illustration(g,seal,i,c)
 if record.stamps:
  var corner=seal+Vector2(15,14)
  _dot(g,corner,10.,TEAL)
  _star(g,corner,7.,g.GOLD)
 g.txt(guide.NAMES[id],center.x+23,center.y-11,18,INK,1,124)
 var caption="Best %d"%record.best if record.plays else "No score yet"
 if i==7:caption+="  ·  %d/%d"%[record.stamps,record.total]
 g.txt(caption,center.x+23,center.y+11,15,TEAL if record.plays else g.SLATE,1,122)
 g.hit(box.expand(g.origin+door-shift.normalized()*10.),guide.C+"route:"+str(id))
 return box

static func draw(g,f,guide,quay):
 var doors=[]
 for goal in quay.GOALS:doors.append(_paper(goal))
 _island(g,quay,doors)
 g.button(16,10,144,43,"Town Map",guide.C+"back",g.TEAL,"map",18)
 g.txt("Lantern Quay",179,30,24,INK,0,173)
 g.txt("Tap a stop to walk there.",365,31,16,g.SLATE,0,217)
 var stamped=0
 var total=0
 var marker=g.origin+_paper(f.point)
 var visible=g.rect(25,72,920,372).has_point(marker)
 for i in doors.size():
  var record=Passport.station(g.s,guide.FIRST_QUAY+i)
  stamped+=record.stamps
  total+=record.total
  var sign_box=_sign(g,guide,i,doors[i],record)
  # Keep the marker on the side of a sign nearest its doorstep.
  if sign_box.grow(9.).has_point(marker):marker=g.origin+doors[i]
 g.card(g.rect(594,13,158,38),g.CREAM,18,0)
 _star(g,Vector2(614,32),11.,g.CORAL)
 g.txt("Stamps %d / %d"%[stamped,total],685,31,16,INK,1,119)
 _dot(g,Vector2(779,32),6.5,g.CORAL)
 g.txt(f.stage.district.name_at(f.point),794,31,16,TEAL,0,158)
 if visible:
  g.ui.draw_circle(marker,10.,g.WHITE,true,-1,true)
  g.ui.draw_circle(marker,7.,g.CORAL,true,-1,true)

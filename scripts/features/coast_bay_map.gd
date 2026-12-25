extends RefCounted

# A folded tourist map. The harbour uses a slightly smaller horizontal
# scale to leave finger-sized labels on the denser shopping streets.
const Bay=preload("res://scripts/features/coast_bay.gd")
const SEA=Color("79c9cb")
const WHITE=Color("fff9df")
const DEEP=Color("216564")
const PATH=Color("fff9e8")

static func paper(p):
 return Vector2(342.+p.x*(2.38 if p.x<0. else 3.12),344.+p.y*2.43)

static func _project(g,points):
 var area=PackedVector2Array()
 for p in points:area.append(g.origin+paper(p))
 return area

static func _land(g,polygon,base):
 var pts=_project(g,polygon)
 var boundary=pts.duplicate()
 boundary.append(pts[0])
 g.ui.draw_polyline(boundary,Color("afdfd3"),9.,true)
 g.ui.draw_polyline(boundary,Color("fff1c4"),4.,true)
 g.ui.draw_colored_polygon(pts,base)

static func _street(g,a,b,r):
 var points=PackedVector2Array()
 var steps=maxi(1,ceili(absf(a.x-b.x)/3.))
 for i in steps+1:points.append(g.origin+paper(Bay.along(a.lerp(b,float(i)/steps))))
 g.ui.draw_polyline(points,Color("d6c399"),r+2.,true)
 g.ui.draw_polyline(points,PATH,r,true)

static func _grove(g,at):
 for off in [Vector2(-5,0),Vector2(0,-4),Vector2(5,1)]:
  var pos=g.origin+paper(at)+off
  g.ui.draw_circle(pos+Vector2.DOWN*1.8,4.1,Color("478665"),true,-1,true)
  g.ui.draw_circle(pos,4.1,Color("6eb178" if off.x<1. else "86bf70"),true,-1,true)

static func _boat(g,p,scale_by):
 var ctr=g.origin+p
 var boat=PackedVector2Array()
 for point in [Vector2(-12,3),Vector2(13,3),Vector2(8,8),Vector2(-8,8)]:boat.append(ctr+point*scale_by)
 g.ui.draw_colored_polygon(boat,Color("c76e47"))
 g.ui.draw_colored_polygon(PackedVector2Array([ctr+Vector2(-10,1)*scale_by,ctr+Vector2(-1,-13)*scale_by,ctr+Vector2(-1,1)*scale_by]),WHITE)
 g.ui.draw_colored_polygon(PackedVector2Array([ctr+Vector2(1,1)*scale_by,ctr+Vector2(1,-9)*scale_by,ctr+Vector2(9,1)*scale_by]),Color("ffd26f"))

static func _icon(g,pos,index):
 var ctr=g.origin+pos
 g.ui.draw_circle(ctr,15.,Color("1b534e"),true,-1,true)
 g.ui.draw_circle(ctr,13.5,WHITE,true,-1,true)
 if index==19:
  var plane=PackedVector2Array()
  for p in [[0,-11],[2,-8],[2,-3],[10,2],[10,4],[2,2],[1,7],[4,9],[4,10],[-4,10],[-4,9],[-1,7],[-2,2],[-10,4],[-10,2],[-2,-3],[-2,-8]]:
   plane.append(ctr+Vector2(p[0],p[1]).rotated(.73))
  g.ui.draw_colored_polygon(plane,DEEP)
 elif index==18:
  for i in 4:
   var w=3.+i*.7
   g.ui.draw_rect(Rect2(ctr+Vector2(-w,-5.+3.4*i),Vector2(w*2.,3.4)),Color("dc6448") if i%2 else DEEP)
  g.ui.draw_circle(ctr+Vector2(0,-8),2.6,Color("f9a53c"),true,-1,true)
 elif index==16:
  g.ui.draw_line(ctr+Vector2(-4,8),ctr+Vector2(1,-5),DEEP,2.,true)
  g.ui.draw_arc(ctr+Vector2(0,2),6.,-2.9,-.02,18,Color("ef7552"),6.,true)
 else:
  g.ui.draw_line(ctr+Vector2(0,8),ctr,DEEP,2.5,true)
  for off in [Vector2(5,0),Vector2(-5,0),Vector2(0,-5)]:g.ui.draw_circle(ctr+off,5.,Color("519e65"),true,-1,true)

static func draw(g,f,guide):
 var d=f.stage.district
 var bay=d.bay
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("102c3896"))
 g.origin=((g.view-Vector2(882,456))*.5).round()
 g.card(g.rect(0,0,882,456),g.PAPER,26,5)
 g.pic("map",38,35,33)
 g.txt("枫叶湾",63,34,24)
 g.txt("点选地点开始带路，拨动摇杆可随时接手",192,35,16,g.SLATE)
 g.ui.draw_circle(g.origin+Vector2(655,35),6,g.CORAL,true,-1,true)
 g.txt(d.name_at(f.point),671,34,18,g.TEAL)
 g.close_btn(822,14,guide.C+"back")
 g.card(g.rect(15,68,852,372),SEA,17,0)
 for pos in [Vector2(42,134),Vector2(114,179),Vector2(206,103),Vector2(292,151),Vector2(155,277),Vector2(64,379),Vector2(279,384),Vector2(792,418)]:
  for i in 3:g.ui.draw_arc(g.origin+pos+Vector2(10*i,0),6.,.56,2.58,10,Color("c0f2e5"),1.6,true)
 _boat(g,Vector2(121,124),1.1)
 _boat(g,Vector2(137,387),.83)
 _boat(g,Vector2(269,291),.72)
 var peninsula=bay.peninsula.duplicate()
 # Clip the two continuing ends of the coast road to the sheet.
 for k in peninsula.size():peninsula[k]=Vector2(peninsula[k].x,clampf(peninsula[k].y,-110.,36.))
 _land(g,peninsula,Color("c0d995"))
 for i in bay.shores.size():_land(g,bay.shores[i],[Color("f5d08c"),Color("8cc680"),Color("f9d482"),Color("accd99")][i])
 # Blocks follow the same curves as the street setts in the scene.
 for ix in 4:
  for iz in 3:
   var strip=PackedVector2Array()
   for side in [0,1]:
    for i in 13:
     var t=float(i if side==0 else 12-i)/12.
     strip.append(Bay.along(Vector2(lerpf(d.XS[ix],d.XS[ix+1],t),d.ZS[iz+side])))
   var tone="e9c28d" if iz==0 else "d6dfab"
   if ix==2 and iz==1:tone="8cc47c"
   g.ui.draw_colored_polygon(_project(g,strip),Color(tone))
 g.ui.draw_rect(g.rect(320,72,55,364),Color("f2dda3"))
 g.ui.draw_rect(g.rect(364,72,24,364),Color("c0d995"))
 g.ui.draw_line(g.origin+paper(Vector2(0,-112)),g.origin+paper(Vector2(0,38)),Color("97a493"),16.)
 for i in 6:g.ui.draw_line(g.origin+paper(Vector2(-6.2+i*2.45,-31.)),g.origin+paper(Vector2(-6.2+i*2.45,-27.)),WHITE,3.)
 for x in d.XS:_street(g,Vector2(x,-84),Vector2(x,18),7.8)
 for z in d.ZS:_street(g,Vector2(9,z),Vector2(145,z),8.3)
 for pos in [Vector2(32,-91),Vector2(56,-64),Vector2(69,21),Vector2(88,22),Vector2(127,-92),Vector2(152,-23),Vector2(119,8),Vector2(19,-59),Vector2(93,-74),Vector2(99,-10),Vector2(-69,-72),Vector2(-58,-2),Vector2(-105,-54)]:
  _grove(g,pos)
 # Runway, apron and connected bridge landings.
 g.ui.draw_line(g.origin+paper(Vector2(-120,-62)),g.origin+paper(Vector2(-120,-5)),Color("687d76"),12.)
 for z in range(-60,-4,6):g.ui.draw_line(g.origin+paper(Vector2(-120,z)),g.origin+paper(Vector2(-120,z+2.8)),WHITE,1.6)
 var hubs=[d.BEACH,bay.GOALS[0],bay.GOALS[1],bay.GOALS[2]]
 for i in bay.SPANS.size():
  var span=bay.SPANS[i]
  var a=g.origin+paper(span[0])
  var b=g.origin+paper(span[1])
  var links=[[0,1],[0,2],[1,3],[2,3]][i]
  g.ui.draw_line(g.origin+paper(hubs[links[0]]),a,WHITE,5.,true)
  g.ui.draw_line(g.origin+paper(hubs[links[1]]),b,WHITE,5.,true)
  var col=Color(["ba503e","946440","307e8b","a97741"][i])
  g.ui.draw_line(a,b,col,10.,true)
  g.ui.draw_line(a,b,WHITE,5.5,true)
  for t in [.15,.85]:
   var n=(b-a).normalized().orthogonal()*6.
   g.ui.draw_line(a.lerp(b,t)-n,a.lerp(b,t)+n,col,3.,true)
 g.ui.draw_line(g.origin+paper(d.BEACH),g.origin+paper(Vector2(-7.5,-48)),WHITE,6.,true)
 for entry in [[413,190,"住宅区"],[712,311,"商业街"],[748,184,"车站区"]]:
  g.txt(entry[2],entry[0],entry[1],13,Color("456e58"),1,76)
 g.txt("北",49,88,12,DEEP,1,24)
 var n=g.origin+Vector2(49,103)
 g.ui.draw_colored_polygon(PackedVector2Array([n+Vector2(0,-7),n+Vector2(-6,7),n+Vector2(0,4),n+Vector2(6,7)]),DEEP)
 for id in guide.NAMES.size():
  var p=paper(guide.goal(d,id))
  var outdoor=id>=guide.PARK
  if id==0:p+=Vector2(42.,-6.)
  elif id==guide.PARK:p=paper(d.PARK)
  elif outdoor:
   p=[Vector2(279,221),Vector2(191,194),Vector2(216,329),Vector2(83,258)][id-guide.BEACH]
   _icon(g,p+Vector2(0,-17),id)
   p.y+=11.
  else:
   p.y+=d.ENTRIES[id][2]*10.
   if id in [1,4,11]:p.x-=9.
   if id in [2,5,7]:p.x+=9.
  var w=guide.NAMES[id].length()*15+14
  var box=g.rect(p.x-w*.5,p.y-15,w,30)
  g.card(box,DEEP if outdoor else g.PAPER,10,2)
  g.txt(guide.NAMES[id],p.x,p.y-1,15,g.PAPER if outdoor else g.INK,1,w-3)
  g.hit(box.grow_individual(2.,27. if id>=guide.BEACH else 2.,2.,2.),guide.C+"route:"+str(id))
 var marker=g.origin+paper(f.point)
 for box in g.hitboxes:
  if box[1].begins_with(guide.C+"route:") and box[0].grow(7.).has_point(marker):
   marker.y=box[0].end.y+7. if marker.y>box[0].get_center().y else box[0].position.y-7.
   break
 g.ui.draw_circle(marker,9.,g.WHITE,true,-1,true)
 g.ui.draw_circle(marker,6.5,g.CORAL,true,-1,true)

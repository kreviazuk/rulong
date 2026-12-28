extends RefCounted

# A folded tourist map. Give the shop entrances and the four small islands
# more room than the northern range. The marker uses this same projection.
const Bay=preload("res://scripts/features/coast_bay.gd")
const HarborMap=preload("res://scripts/features/harbor/map.gd")
const QuayMap=preload("res://scripts/features/quay/map.gd")
const SHEET=Vector2(970,470)
const SEA=Color("79c9cb")
const WHITE=Color("fff9df")
const DEEP=Color("216564")
const PATH=Color("fff9e8")

static func paper(p):
 var town=Vector2(429.+p.x*3.12,356.+p.y*2.49)
 if p.x>=0.:return town
 var scale_x=lerpf(2.,2.9,clampf((p.y+107.)/33.,0.,1.))
 var north=maxf(-29.-p.y,0.)
 var harbour=Vector2(429.+p.x*scale_x,town.y+1.2*north+.43*maxf(north-71.,0.))
 return harbour.lerp(town,smoothstep(-7.,0.,p.x))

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

static func _peak(g,ctr,r):
 var top=ctr+Vector2(0,-r)
 var foot=ctr+Vector2(0,r*.71)
 var left=foot+Vector2(-r*1.2,0)
 var right=foot+Vector2(r*1.2,0)
 g.ui.draw_colored_polygon(PackedVector2Array([left,top,right]),Color("467b77"))
 g.ui.draw_colored_polygon(PackedVector2Array([top,foot+Vector2(-r*.24,0),right]),Color("285b65"))
 g.ui.draw_colored_polygon(PackedVector2Array([top,top.lerp(left,.47),ctr+Vector2(-.18,-.35)*r,ctr+Vector2(.02,-.08)*r,ctr+Vector2(.24,-.4)*r,top.lerp(right,.46)]),WHITE)

static func _highlands(g,hills):
 _land(g,hills.shore,Color("98c477"))
 # Two overlapping washes follow the cool ridge and the sandstone basin.
 for patch in [[Vector2(-131,-176),Vector2(58,49),"6aaa7c"],[Vector2(-56,-160),Vector2(34,42),"edbd73"],[Vector2(-56,-160),Vector2(26,34),"ffda8b"]]:
  var rim=PackedVector2Array()
  for i in 28:
   var a=TAU*i/28.
   rim.append(patch[0]+Vector2.from_angle(a)*patch[1]*(1.+.082*sin(a*5.)))
  for part in Geometry2D.intersect_polygons(hills.shore,rim):
   g.ui.draw_colored_polygon(_project(g,part),Color(patch[2]))
 for at in [Vector2(-177,-166),Vector2(-123,-195),Vector2(-96,-195),Vector2(-109,-132),Vector2(-84,-127)]:
  _grove(g,at)
 for ridge in [[-173,-180,10.],[-164,-190,15.],[-112,-203,14.],[-103,-199,9.],[-86,-203,9.],[-79,-207,12.]]:
  _peak(g,g.origin+paper(Vector2(ridge[0],ridge[1])),ridge[2])
 for trail in hills.TRAILS:
  var route=_project(g,trail)
  g.ui.draw_polyline(route,Color("b68c59"),5.3,true)
  g.ui.draw_polyline(route,PATH,3.,true)

static func _wheel(g,pos):
 var hub=g.origin+pos
 g.ui.draw_circle(hub,15.,DEEP,true,-1,true)
 g.ui.draw_circle(hub,13.5,WHITE,true,-1,true)
 hub.y-=2.
 for sign_x in [-1,1]:g.ui.draw_line(hub,hub+Vector2(5*sign_x,11),DEEP,2.,true)
 g.ui.draw_arc(hub,7.9,0.,TAU,24,DEEP,1.3,true)
 for i in 8:
  var end=hub+Vector2.from_angle(TAU*i/8.)*8.
  g.ui.draw_line(hub,end,DEEP,1.,true)
  g.ui.draw_circle(end,2.35,Color("ee744b" if i%2 else "eca329"),true,-1,true)
 g.ui.draw_circle(hub,2.5,DEEP,true,-1,true)

static func _icon(g,pos,index):
 var ctr=g.origin+pos
 g.ui.draw_circle(ctr,15.,Color("1b534e"),true,-1,true)
 g.ui.draw_circle(ctr,13.5,WHITE,true,-1,true)
 if index==21:
  var top=ctr+Vector2(0,-7)
  var base=ctr+Vector2(3,8)
  g.ui.draw_circle(ctr+Vector2(5,-5),4.,Color("f4b03e"),true,-1,true)
  g.ui.draw_colored_polygon(PackedVector2Array([ctr+Vector2(-11,6),top,base]),Color("e99434"))
  g.ui.draw_colored_polygon(PackedVector2Array([base,top,ctr+Vector2(11,5)]),Color("a15433"))
 elif index==20:
  _peak(g,ctr,9.1)
 elif index==19:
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
 g.origin=((g.view-SHEET)*.5).round()
 g.card(g.rect(0,0,SHEET.x,SHEET.y),g.PAPER,26,5)
 var quay=guide.quay(d)
 if guide.harbor_page:
  HarborMap.draw(g,f,guide)
  return
 if quay!=null and guide.quay_page:
  QuayMap.draw(g,f,guide,quay)
  return
 g.pic("map",38,32,33)
 g.txt("Maple Bay",63,31,24)
 var sun=g.venues.sun.destination(g) if g.venues.get("sun") else -1
 if sun>=0:
  g.card(g.rect(260,13,224,38),g.MINT,18,1)
  g.txt("Postcards  ·  "+guide.NAMES[sun],372,31,16,g.INK,1,209)
  g.hit(g.rect(260,10,224,44),guide.C+"route:"+str(sun))
 else:g.txt("Tap to go. Steer to take over.",216,32,16,g.SLATE,0,269)
 var clue=g.venues.dawn.destination(g) if g.venues.get("dawn") else -1
 if clue>=0:
  g.card(g.rect(502,13,211,38),g.GOLD,18,1)
  g.txt("Mystery Neighbor  ·  "+guide.NAMES[clue],607,31,16,g.INK,1,191)
  g.hit(g.rect(502,10,211,44),guide.C+"route:"+str(clue))
 g.ui.draw_circle(g.origin+Vector2(743,32),6,g.CORAL,true,-1,true)
 g.txt(d.name_at(f.point),759,31,18,g.TEAL,0,142)
 g.close_btn(910,11,guide.C+"back")
 g.card(g.rect(15,62,940,392),SEA,17,0)
 for pos in [Vector2(43,181),Vector2(168,213),Vector2(335,213),Vector2(175,299),Vector2(98,396),Vector2(331,408),Vector2(880,429)]:
  for i in 3:g.ui.draw_arc(g.origin+pos+Vector2(10*i,0),6.,.56,2.58,10,Color("c0f2e5"),1.6,true)
 _boat(g,Vector2(115,206),1.1)
 if quay==null:_boat(g,Vector2(219,411),.83)
 _boat(g,Vector2(358,307),.72)
 var peninsula=bay.peninsula.duplicate()
 # Clip the two continuing ends of the coast road to the sheet.
 for k in peninsula.size():peninsula[k]=Vector2(peninsula[k].x,clampf(peninsula[k].y,-115.,37.5))
 _land(g,peninsula,Color("c0d995"))
 for i in bay.shores.size():_land(g,bay.shores[i],[Color("f5d08c"),Color("8cc680"),Color("f9d482"),Color("accd99")][i])
 _highlands(g,bay.highlands)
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
 g.ui.draw_rect(g.rect(401,66,61,384),Color("f2dda3"))
 g.ui.draw_rect(g.rect(451,66,24,384),Color("c0d995"))
 g.ui.draw_line(g.origin+paper(Vector2(0,-116)),g.origin+paper(Vector2(0,37.5)),Color("97a493"),16.)
 for i in 6:g.ui.draw_line(g.origin+paper(Vector2(-6.2+i*2.45,-31.)),g.origin+paper(Vector2(-6.2+i*2.45,-27.)),WHITE,3.)
 for x in d.XS:_street(g,Vector2(x,-84),Vector2(x,18),7.8)
 for z in d.ZS:_street(g,Vector2(9,z),Vector2(145,z),8.3)
 for pos in [Vector2(32,-91),Vector2(56,-64),Vector2(69,21),Vector2(88,22),Vector2(127,-92),Vector2(152,-23),Vector2(119,8),Vector2(19,-59),Vector2(93,-74),Vector2(99,-10),Vector2(-69,-72),Vector2(-58,-2),Vector2(-105,-54)]:
  _grove(g,pos)
 # Runway, apron and connected bridge landings.
 g.ui.draw_line(g.origin+paper(Vector2(-120,-62)),g.origin+paper(Vector2(-120,-5)),Color("687d76"),12.)
 for z in range(-60,-4,6):g.ui.draw_line(g.origin+paper(Vector2(-120,z)),g.origin+paper(Vector2(-120,z+2.8)),WHITE,1.6)
 var hubs=[d.BEACH,bay.GOALS[0],bay.GOALS[1],bay.GOALS[2],bay.highlands.LANDING]
 for i in bay.SPANS.size():
  var span=bay.SPANS[i]
  var a=g.origin+paper(span[0])
  var b=g.origin+paper(span[1])
  var links=[[0,1],[0,2],[1,3],[2,3],[1,4]][i]
  g.ui.draw_line(g.origin+paper(hubs[links[0]]),a,WHITE,5.,true)
  if hubs[links[1]]!=span[1]:g.ui.draw_line(g.origin+paper(hubs[links[1]]),b,WHITE,5.,true)
  var col=Color(["ba503e","946440","307e8b","a97741","9a5240"][i])
  g.ui.draw_line(a,b,col,10.,true)
  g.ui.draw_line(a,b,WHITE,5.5,true)
  for t in [.15,.85]:
   var n=(b-a).normalized().orthogonal()*6.
   g.ui.draw_line(a.lerp(b,t)-n,a.lerp(b,t)+n,col,3.,true)
 g.ui.draw_line(g.origin+paper(d.BEACH),g.origin+paper(Vector2(-7.5,-48)),WHITE,6.,true)
 for entry in [[500,196,"Homes"],[874,321,"Shops"],[868,228,"Station"]]:
  g.txt(entry[2],entry[0],entry[1],13,Color("456e58"),1,76)
 g.txt("N",39,80,12,DEEP,1,24)
 var n=g.origin+Vector2(39,95)
 g.ui.draw_colored_polygon(PackedVector2Array([n+Vector2(0,-7),n+Vector2(-6,7),n+Vector2(0,4),n+Vector2(6,7)]),DEEP)
 var camp=g.venues.camp.Book.pending(g.s).get("site",-1) if g.venues.get("camp") else -1
 for id in guide.FIRST_QUAY:
  var p=paper(guide.goal(d,id))
  var outdoor=id>=guide.PARK and id not in d.ENTRIES
  if id==0:p+=Vector2(40.,-6.)
  elif id==guide.PARK:p=paper(d.PARK)
  elif id==guide.WORD_PARK:
   p.y-=8.
   _wheel(g,p+Vector2(0,-28))
  elif outdoor:
   # Leave the mountain switchbacks and the mouth of the new span visible.
   p+=[Vector2(0,11),Vector2(-5,17),Vector2(-11,14),Vector2(-14,11),Vector2(0,-22),Vector2(0,-32)][id-guide.BEACH]
   _icon(g,p+Vector2(0,-28),id)
  else:
   p.y+=d.ENTRIES[id][2]*10.
   if id in [1,4,11]:p.x-=9.
   if id in [2,5,7]:p.x+=9.
   if id==10:p.x-=4.
   if id==2:p.x+=4.
   if id==13:p.y+=4.
   if id==guide.ARCADE:p.x+=30.
  # Adjacent shops share a block. Keep the hit zones separate even on long names.
  var label={1:"Apts",12:"Post",17:"Flower Is.",18:"Lighthouse",19:"Airport",22:"Donki"}.get(id,guide.NAMES[id])
  var limit=[59,44,44,44,59,44,44,44,44,59,44,44,44,59,59,44,82,74,70,74,67,89,74,89,74][id]
  var w=clampf(g.FONT.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+14,44,limit)
  var box=g.rect(p.x-w*.5,p.y-15,w,30)
  var closed=f.night_walk.Book.closed(g,id)!=""
  var background=DEEP if outdoor else (Color("dadee1") if closed else g.PAPER)
  g.card(box,g.GOLD if id==camp else background,10,2)
  if id in f.night_walk.Book.HOURS:
   g.ui.draw_circle(box.position+Vector2(4,3),4.,g.SLATE if closed else g.TEAL,true,-1,true)
  g.txt(label,p.x,p.y-1,15,g.PAPER if outdoor and id!=camp else g.INK,1,w-3)
  g.hit(box.grow_individual(2.,27. if outdoor and id>=guide.BEACH else 2.,2.,2.),guide.C+"route:"+str(id))
 var marker=paper(f.point)
 HarborMap.tab(g,guide,d.harbor.available(g,f))
 if d.harbor.contains(f.point):
  # The town sheet compresses the three approaches to leave the full
  # east bridge visible beside the tab. Keep the pin on its own bridge.
  marker.y=lerpf(397.,436.,clampf((f.point.y-16.)/16.,0.,1.))
  marker.x=minf(marker.x,HarborMap.TAB.position.x-10.)
 if quay!=null:
  # The southern island is beyond the edge of this sheet. Mark its tab
  # while there and show the precise position on the unfolded inset.
  QuayMap.tab(g,guide)
  if marker.y>444. or QuayMap.TAB.grow(9.).has_point(marker):
   marker=QuayMap.TAB.position+Vector2(8,7)
 marker+=g.origin
 for box in g.hitboxes:
  if box[1].begins_with(guide.C+"route:") and box[0].grow(7.).has_point(marker):
   marker.y=box[0].end.y+7. if marker.y>box[0].get_center().y else box[0].position.y-7.
   break
 g.ui.draw_circle(marker,9.,g.WHITE,true,-1,true)
 g.ui.draw_circle(marker,6.5,g.CORAL,true,-1,true)

extends RefCounted

# A second fold of the same paper map. Enlarge the last two streets so
# opposite sides of the road have separate, finger-sized hit areas.
const Bay=preload("res://scripts/features/coast_bay.gd")
const TAB=Rect2(789,395,159,50)
const INK=Color("194d54")
const DEEP=Color("196c68")
const FOAM=Color("fff9e8")
const SEA=Color("7acacc")
const OAK=Color("b2734b")
const SHOPS={
 "ranch":[255,96],"drive":[409,96],"metro":[750,113],"cinema":[860,181],
 "cases":[250,197],"hearth":[396,269],"build":[553,197],"journal":[670,269]}
const PIER_X={"festival":104,"foodtruck":256,"grooming":408,"camp":560,"craft":712,"islet":864}

static func _line(g,a,b,col,w):
 g.ui.draw_line(g.origin+a,g.origin+b,col,w,true)

static func _dot(g,p,col,r):
 g.ui.draw_circle(g.origin+p,r,col,true,-1,true)

static func tab(g,guide,active):
 # The far end of the deck is just below the original sheet.
 for x in [529,641,753]:
  _line(g,Vector2(x,397),Vector2(x,437),OAK,10.)
  _line(g,Vector2(x,397),Vector2(x,437),FOAM,6.)
 _line(g,Vector2(491,436),Vector2(790,436),OAK,18.)
 _line(g,Vector2(491,436),Vector2(790,436),Color("f5c482"),14.)
 for i in 19:_line(g,Vector2(498+i*16,429),Vector2(498+i*16,443),OAK,1.)
 if not active:return
 var box=Rect2(TAB.position+g.origin,TAB.size)
 g.card(box,INK,17,3,FOAM,2)
 g.txt("Shops & activities",861,419,17,FOAM,1,130)
 for y in [-6,6]:_line(g,Vector2(930,420+y),Vector2(936,420),FOAM,3.)
 g.hit(box,guide.C+"harbor_map")

static func _point(p):
 if p.y>=32.5:
  return Vector2(45.+(p.x-20.)*9.16,374.+(p.y-40.)*4.)
 var z=p.y-Bay.bend(p.x)
 var street=Vector2(40.+(p.x-9.)*6.79,231.+(z-12.)*1.52)
 if p.y<16.:return street
 return street.lerp(Vector2(45.+(p.x-20.)*9.16,344.),smoothstep(16.,34.,p.y))

static func _label(g,guide,area,key,center,width,paint):
 var rect=g.rect(center.x-width*.5,center.y-20,width,40)
 g.card(rect,paint,14,2,FOAM,1)
 g.txt(area.LABELS[key],center.x,center.y-1,17,INK if paint==FOAM else FOAM,1,width-13)
 g.hit(rect.grow(2.),guide.C+"walk_to:"+key)

static func draw(g,f,guide):
 var area=f.stage.district.harbor
 g.pic("compass",38,32,33)
 g.txt("Shops & activities",64,31,23,INK,0,263)
 g.txt("Walk to the door. Steer to take over.",345,32,16,g.SLATE,0,410)
 g.txt("Town Map",895,32,17,DEEP,2,118)
 g.close_btn(910,11,guide.C+"back")
 g.card(g.rect(15,62,940,392),SEA,18,0)
 g.card(g.rect(15,62,940,228),Color("c4dc9d"),18,0)
 for i in 4:
  for j in 3:
   var base=Vector2(40.+6.79*([9,32,68,104][i]-9.),94.2+j*45.6)
   g.card(g.rect(base.x+5,base.y+5,([156,244,244,244][i]-10),36),Color("d7e1ad" if j<2 else "ecc594"),7,0)
 for x in [9.]+area.LINKS+[140.]:
  var a=_point(Bay.along(Vector2(x,-88)))
  var b=_point(Bay.along(Vector2(x,12)))
  _line(g,a,b,FOAM,8.)
  if x in area.LINKS:
   var end=_point(Vector2(x,39))
   _line(g,b,end,OAK,17.)
   _line(g,b,end,Color("ffe7af"),13.)
 for z in [-78,-48,-18,12]:
  var points=PackedVector2Array()
  for x in range(9,142,3):points.append(g.origin+_point(Bay.along(Vector2(x,z))))
  g.ui.draw_polyline(points,FOAM,9.,true)
 for x in [95,499,900]:
  for j in 3:
   _dot(g,Vector2(x+11*j,134.+5.*cos(3.*j)),Color("528568"),8.)
   _dot(g,Vector2(x+11*j,131.+5.*cos(3.*j)),Color("83bc71"),8.)
 for item in [["North Oak St",112,92],["South Harbor St",113,265],["Park",563,144]]:
  g.txt(item[0],item[1],item[2],15,DEEP,1,132)
 # Join labels to the exact doorway on the curved streets.
 for key in SHOPS:
  var at=_point(area.doors[key])
  var label=Vector2(SHOPS[key][0],SHOPS[key][1])
  _line(g,at,label,DEEP,3.)
  _dot(g,at,DEEP,5.)
  _label(g,guide,area,key,label,139,FOAM)
 g.card(g.rect(29,310,912,100),Color("af7452"),14,3,FOAM,2)
 g.card(g.rect(34,316,902,88),Color("eab880"),11,0)
 for j in 54:
  var x=41.+j*16.5
  _line(g,Vector2(x,317),Vector2(x,404),Color("cc925e"),1.)
 _line(g,Vector2(34,374),Vector2(936,374),FOAM,13.)
 for key in area.PIER:
  var stop=area.PIER[key]
  var north=PIER_X.has(key)
  var x=PIER_X.get(key,_point(stop).x)
  var target=Vector2(x,338 if north else 415)
  _line(g,Vector2(x,374),target,INK,2.)
  _dot(g,Vector2(x,374),INK,4.)
  _label(g,guide,area,key,target,141 if north else 157,DEEP if north else INK)
 g.txt(area.NAME,321,426,17,INK,1,126)
 var marker=_point(f.point)
 if f.point.x>=6.5 and Rect2(24,70,921,370).has_point(marker):
  for hit in g.hitboxes:
   if hit[0].grow(7.).has_point(g.origin+marker):
    marker.y=hit[0].end.y-g.origin.y+8. if marker.y>=hit[0].get_center().y-g.origin.y else hit[0].position.y-g.origin.y-8.
    break
  _dot(g,marker,g.WHITE,9.)
  _dot(g,marker,g.CORAL,6.5)

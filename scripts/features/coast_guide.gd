extends RefCounted

# The map and walking assistance share exact doorstep coordinates with the
# player and the neighbourhood timetable. Never move the player directly.
const C="screen/coast/"
const River=preload("res://scripts/features/coast_river.gd")
const District=preload("res://scripts/features/coast_district.gd")
const PLACES=["咖啡馆","公寓","超市","旅舍","面包房","诊所","学校","车行","银行","图书馆","花店","餐厅","邮局","美术馆","车站",District.PARK_NAME,"沙滩"]+River.NAMES
const STREET=24 # Reserve 0..23 for the original doorsteps and river stops.
const NAMES=PLACES+District.STREETS+River.STREETS+[District.COAST]+District.SIDES+River.SIDES
const STOPS=District.STOPS+River.STOPS+[Vector2(District.XS[0],-63.)]+District.SIDE_STOPS+River.SIDE_STOPS
const COAST=35 # End of the original street list. New stops follow it.
const SIDE=COAST+1
const PARK=15
const BEACH=16
const RIVER=BEACH+1
const STEP=.5
const CROSS=Vector2(8.35,-29.)
var streets=false
var zone=0
var grid:AStarGrid2D
var path=PackedVector2Array()
var cursor=0
var destination=-1
var enter_on_arrival=false
var arrival=-1
var crossing=false
var stuck=0.
var dismount=0.

func clear():
 path.clear()
 cursor=0
 destination=-1
 enter_on_arrival=false
 arrival=-1
 crossing=false
 stuck=0.
 dismount=0.

func goal(d,id):
 if id==PARK:return d.PARK+Vector2(0,7.)
 if id==BEACH:return d.BEACH
 if id>=STREET:return STOPS[id-STREET]
 if id>=RIVER:return d.river.goal(id-RIVER)
 return d.door(id)

func _wall(box,solid=true):
 var lo=Vector2i((box.position/STEP).ceil())
 var hi=Vector2i((box.end/STEP).floor())
 var area=Rect2i(lo,hi-lo+Vector2i.ONE).intersection(grid.region)
 if area.has_area():grid.fill_solid_region(area,solid)

func _build(stage):
 var d=stage.district
 grid=AStarGrid2D.new()
 var top=ceili((River.LIMIT+.25)/STEP)
 grid.region=Rect2i(-75,top,365,36-top)
 grid.cell_size=Vector2.ONE*STEP
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.update()
 # Separate banks force every crossing through the actual signal.
 _wall(Rect2(-39,-85,46,104))
 _wall(Rect2(-9,-85,2.5,104),false)
 _wall(d.SAND.grow(-.35),false)
 _wall(Rect2(-10.5,-62,1.42,26))
 _wall(d.CROSSING.grow_individual(.5,-.32,0.,-.32),false)
 _wall(Rect2(11.68,-85,7.31,105))
 for z in d.ZS:_wall(Rect2(11.68,z-3.5,7.31,7.),false)
 # Block the shore and the western road beyond Oak Street. The river
 # and bridge rails use the same clip boxes as the joystick.
 _wall(Rect2(-39.,River.LIMIT,39.+River.LEFT,d.BOUNDS.position.y-River.LIMIT))
 for box in stage.clip_boxes:_wall(box.grow(.23))
 for obs in stage.obstacles:
  var extent=Vector2.ONE*(sqrt(obs[1])+.12)
  _wall(Rect2(obs[0]-extent,extent*2.))

func _nearest(p):
 var cell=Vector2i((p/STEP).round())
 var best=INF
 var found=cell
 for x in range(cell.x-3,cell.x+4):
  for y in range(cell.y-3,cell.y+4):
   var test=Vector2i(x,y)
   if not grid.is_in_boundsv(test) or grid.is_point_solid(test):continue
   var gap=(Vector2(test)*STEP).distance_squared_to(p)
   if gap<best:
    best=gap
    found=test
 return found

func start(g,f,id,enter_room=false):
 if id<0 or id>=NAMES.size():return
 clear()
 if absf(f.point.x)<6.5:
  g.notice("走到人行道上再看路线吧")
  return
 if not grid:_build(f.stage)
 var target=goal(f.stage.district,id)
 crossing=target.x*f.point.x<0.
 if crossing:target=Vector2(signf(f.point.x)*CROSS.x,CROSS.y)
 var origin=_nearest(f.point)
 if not grid.is_in_boundsv(origin) or grid.is_point_solid(origin):
  g.notice("先往街口走两步吧")
  return
 path=grid.get_point_path(origin,_nearest(target))
 if path.is_empty():
  g.notice("这里太挤了，换个位置再试吧")
  return
 path.append(target)
 destination=id
 enter_on_arrival=enter_room and id<PARK
 f.show(g,"walk")
 f.stage.zoom=6.8
 f.stage.elevation=.31

func advance(g,f,dt):
 dismount=maxf(0.,dismount-dt)
 if crossing and f.point.x*goal(f.stage.district,destination).x>0.:
  start(g,f,destination,enter_on_arrival)
  return Vector2.ZERO
 while cursor<path.size() and path[cursor].distance_squared_to(f.point)<.0625:cursor+=1
 if cursor>=path.size():
  if crossing and f.town.curb(f):
   f.town.command(g,f,"cross")
  else:
   if destination==0:f.reset_lens(0)
   elif destination==PARK:f.stage.orbit=.09
   elif destination==BEACH:f.stage.orbit=1.37
   elif destination>=STREET:
    # Look along the street, or up through the entrance at 招福町.
    var label=NAMES[destination]
    var along_x=label in District.ROWS or label in [River.STREETS[0],River.STREETS[1],District.SIDES[1]]
    f.stage.orbit=(-1.46 if f.point.x<85. else 1.46) if along_x else 0.
    f.stage.elevation=.1
    f.stage.zoom=6.6 if label==River.STREETS[2] else 7.6
    if label==District.SIDES[0]:
     f.stage.orbit=.4
     f.stage.elevation=-.045
     f.stage.zoom=9.
    elif label==River.SIDES[0]:f.stage.zoom=6.5
   elif destination>=RIVER:
    var local_id=destination-RIVER
    f.stage.orbit=f.stage.district.river.bearing(local_id)
    var bridge=local_id<River.BRIDGES.size()
    f.stage.elevation=.21 if bridge else .11
    f.stage.zoom=7.9 if bridge else 9.
   elif destination>0:
    f.stage.orbit=.0 if f.stage.district.ENTRIES[destination][2]<0. else PI
    f.stage.elevation=.19
    f.stage.zoom=8.85
   var room=destination if enter_on_arrival else -1
   clear()
   arrival=room
  return Vector2.ZERO
 var delta=path[cursor]-f.point
 var look=path[mini(cursor+6,path.size()-1)]-f.point
 f.stage.orbit=lerp_angle(f.stage.orbit,atan2(-look.x,-look.y),1.-exp(-dt*4.))
 return delta.normalized().rotated(f.stage.angle)

func progress(g,moved,dt):
 if destination<0:return
 stuck=0. if moved else stuck+dt
 if stuck>1.:
  clear()
  g.notice("前面有障碍，拨动摇杆绕开吧")

func paper(p):
 if zone==1:return Vector2(37.+(p.x-9.)*5.81,356.+p.y*3.06)
 if zone==2:return Vector2(41.+(p.x-19.)*6.27,99.+(p.y+154.)*4.55)
 return Vector2(191.+p.x*4.47,386.+p.y*1.925)

func draw(g,f):
 var d=f.stage.district
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("102c3896"))
 g.origin=((g.view-Vector2(882,456))*.5).round()
 g.card(g.rect(0,0,882,456),g.PAPER,26,5)
 g.pic("map",38,35,33)
 g.txt("枫叶湾",63,34,24)
 g.card(g.rect(174,13,164,44),Color("ebf1e6"),15,0)
 for i in 2:
  var x=177+i*79
  var active=streets==(i==1)
  if active:g.card(g.rect(x,16,79,38),g.TEAL,13,1)
  g.txt("地点" if i==0 else "街道",x+39,34,17,g.PAPER if active else g.SLATE,1,74)
  g.hit(g.rect(x,13,79,44),C+("places" if i==0 else "streets"))
 g.card(g.rect(350,13,219,44),Color("ebf1e6"),15,0)
 var tabs=["全域",d.AREA,River.AREA]
 for i in tabs.size():
  var x=353+i*71
  if zone==i:g.card(g.rect(x,16,71,38),g.TEAL,13,1)
  g.txt(tabs[i],x+35,34,16,g.PAPER if zone==i else g.SLATE,1,67)
  g.hit(g.rect(x,13,71,44),C+"area"+str(i))
 var area=d.area_at(f.point)
 var loc=("" if area=="" else area+" · ")+d.name_at(f.point)
 var size=16 if loc.length()>12 else 18
 var width=g.FONT.get_string_size(loc,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 g.ui.draw_circle(g.origin+Vector2(796.-width,35),6,g.CORAL,true,-1,true)
 g.txt(loc,810,34,size,g.TEAL,2,256)
 g.close_btn(822,14,C+"back")
 if zone==0:_overview(g,d)
 else:_detail(g,d)
 var here=zone==0 or (zone==1 and area==d.AREA) or (zone==2 and area==River.AREA)
 if streets and here:_highlight(g,d,f.point)
 for id in NAMES.size():
  if not _pin_in_zone(id):continue
  var bridge=id>=RIVER and id<RIVER+River.BRIDGES.size()
  if streets and id<STREET and not bridge and id not in [PARK,BEACH]:continue
  if not streets and id>=STREET:continue
  var p=paper(goal(d,id))
  if id==PARK:p=paper(d.PARK)
  elif id==0:p+=Vector2(46.,-14.)
  elif id>=RIVER+River.BRIDGES.size() and id<STREET:p.y+=River.SHOPS[id-RIVER-River.BRIDGES.size()][2]*11.
  elif id>0 and id<PARK:p.y+=d.ENTRIES[id][2]*(1. if id==3 else 12.)
  if id in [1,4,11,8]:p.x-=6.
  if id in [2,5,7,13]:p.x+=6.
  if id==6:p.x-=26.
  if zone==1:
   if id==6:p.y=96.
   if id==3:p.y=409.
   if id in [1,5]:p.y+=17.
  if zone==2 and id==NAMES.size()-1:p.x-=24.
  var w=19+15*NAMES[id].length()
  var box=g.rect(p.x-w*.5,p.y-17,w,34)
  var bg=g.TEAL if id in [PARK,BEACH] or bridge else g.PAPER
  g.card(box,bg,11,2)
  g.txt(NAMES[id],p.x,p.y-1,15,g.PAPER if bg==g.TEAL else g.INK,1,w-5)
  g.hit(box.grow(2.),C+"route:"+str(id))
 if not here or not Rect2(24,77,834,354).has_point(paper(f.point)):return
 var marker=g.origin+paper(f.point)
 for box in g.hitboxes:
  if box[1].begins_with(C+"route:") and box[0].grow(7.).has_point(marker):
   # Keep the dot beside its pin even where two rows are close.
   var pin=box[0]
   var nearest=marker
   var candidates=[Vector2(pin.position.x-8.,marker.y),Vector2(pin.end.x+8.,marker.y),
    Vector2(marker.x,pin.position.y-8.),Vector2(marker.x,pin.end.y+8.)]
   # Stay on the highlighted street when the marker is under its name.
   var road=d.name_at(f.point)
   var horizontal=road in District.ROWS or f.point.y<River.NORTH or (f.point.y>River.SOUTH and f.point.y<d.BOUNDS.position.y)
   var best=INF
   for at in candidates:
    if not g.rect(24,77,834,354).has_point(at):continue
    if g.hitboxes.any(func(hit):return hit[0].grow(7.).has_point(at)):continue
    var gap=marker.distance_squared_to(at)
    if streets and horizontal!=(at.y==marker.y):gap+=4000.
    if gap<best:
     best=gap
     nearest=at
   marker=nearest
   break
 g.ui.draw_circle(marker,9.,g.WHITE,true,-1,true)
 g.ui.draw_circle(marker,6.5,g.CORAL,true,-1,true)

# Both neighbourhoods use the very same world coordinates as walking and
# collision. Clip the buildings along the outer edge of the paper.
func _block(g,box,tint,radius=4):
 var a=paper(box.position)
 var rect=Rect2(a,paper(box.end)-a).intersection(Rect2(20,73,842,362))
 if rect.size.x<4. or rect.size.y<4.:return
 g.card(Rect2(g.origin+rect.position,rect.size),Color(tint),minf(radius,minf(rect.size.x,rect.size.y)*.5),0)

func _stroke(g,a,b,width,tint):
 g.ui.draw_line(g.origin+paper(a),g.origin+paper(b),tint,width,true)

func _detail(g,d):
 var city=zone==1
 var r=d.river
 g.card(g.rect(15,68,852,372),Color("e6e6c0" if city else "f4d9ad"),17,0)
 if city:
  _block(g,Rect2(71,-45,30,24),"94ca8e",16)
  _block(g,Rect2(36,-68,28,9),"f5bc81",8)
  for col in d.XS:_stroke(g,Vector2(col,-90),Vector2(col,24),19.,g.PAPER)
  for row in d.ZS:_stroke(g,Vector2(9,row),Vector2(149,row),15.,g.PAPER)
  for side in [-1.,1.]:
   for j in 5:
    var pt=Vector2(75.+j*5.5,-33+side*(7.+sin(j)*1.35))
    var at=g.origin+paper(pt)
    g.ui.draw_circle(at,6.,Color("64a274"),true,-1,true)
    g.ui.draw_circle(at-Vector2(1,2),4.,Color("bedf8d"),true,-1,true)
 else:
  _block(g,Rect2(16,r.NORTH-1.3,131,r.SOUTH-r.NORTH+2.6),"efd090")
  _block(g,Rect2(16,r.NORTH,131,r.SOUTH-r.NORTH),"7dcad0")
  for j in 16:
   var at=g.origin+paper(Vector2(23.+j*7.8,r.MID+sin(j*2.)*5.))
   for k in 3:g.ui.draw_arc(at+Vector2(k*8.,0.),4.3,.43,2.72,8,Color("c6f2df"),1.6,true)
  for z in [-154.,-139.,-113.,-98.]:
   _stroke(g,Vector2(17.,z),Vector2(147.,z),18.,g.PAPER)
  for x in [32.,57.5,133.]:_stroke(g,Vector2(x,-154.),Vector2(x,-139.),14.,g.PAPER)
  for x in d.XS.slice(1):_stroke(g,Vector2(x,-113.),Vector2(x,-81.),17.,g.PAPER)
  for span in r.BRIDGES:
   var bridge=Rect2(span[0]-span[1]*.5,-139.,span[1],26.)
   _block(g,bridge,"b36e4b")
   _block(g,bridge.grow_individual(-.68,0.,-.68,0.),"fff3d2")
   for z in [-135.,-117.]:
    for side in [-1.,1.]:
     g.ui.draw_circle(g.origin+paper(Vector2(span[0]+side*span[1]*.5,z)),4.,Color("d99854"),true,-1,true)
 for lane in (d.LANES if city else r.LANES):_stroke(g,lane[0],lane[1],9.,g.PAPER)
 for row in d.buildings:
  var bounds=row[0]
  var middle=bounds.get_center()
  if city!=(middle.z>=-90.):continue
  var footprint=Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z)
  var shop=row.size()>2
  var tint=("da9372" if shop else "d0b38c") if city else ("d67e61" if shop else "deaa7b")
  if bounds.size.x>16.:tint="c97561"
  _block(g,footprint,tint)
  _block(g,footprint.grow(-.46),"fbcca1" if shop else ("edc89d" if city else "f4be8a"))
 if city:
  var plaza=g.origin+paper(Vector2(50,-63))
  g.ui.draw_circle(plaza,11.,Color("ffe5aa"),true,-1,true)
  g.ui.draw_arc(plaza,8.,0.,TAU,20,Color("d6905f"),2.,true)
  if not streets:
   g.txt(d.SIDES[0],plaza.x-g.origin.x,plaza.y-g.origin.y,14,g.TEAL,1,88)
   g.txt(d.SIDES[1],paper(Vector2(126,-33)).x,paper(Vector2(126,-33)).y,15,g.TEAL,1,78)
 elif not streets:
  for i in 3:
   var at=paper(r.STOPS[i])
   g.txt(r.STREETS[i],at.x,at.y,15,g.TEAL,1,108)

func _pin_in_zone(id):
 if zone==0:return id<SIDE
 if zone==1:
  return (id>0 and id<=PARK) or (id>=STREET and id<STREET+District.STREETS.size()) or (id>=SIDE and id<SIDE+District.SIDES.size())
 return (id>=RIVER and id<STREET) or (id>=STREET+District.STREETS.size() and id<COAST) or id>=SIDE+District.SIDES.size()

func _overview(g,d):
 g.card(g.rect(15,68,852,372),Color("9eddd9"),17,0)
 g.card(g.rect(132,68,735,372),Color("f8e3ae"),16,0)
 g.card(g.rect(153,68,714,372),Color("dedfb0"),14,0)
 g.card(g.rect(24,256,142,77),Color("f9dda0"),32,0)
 _draw_river(g,d.river)
 for i in 5:
  var wave=Vector2(50+(i*37)%58,100+72*i)
  if i in [2,3]:continue
  for j in 3:g.ui.draw_arc(g.origin+wave+Vector2(j*13,0),8.,.58,2.55,9,Color("e3ffef"),2.,true)
 for col in range(4):
  for row in range(3):
   var a=paper(Vector2(d.XS[col],d.ZS[row+1]))
   var b=paper(Vector2(d.XS[col+1],d.ZS[row]))
   var park=col==2 and row==1
   g.card(Rect2(g.origin+a+Vector2(6,6),b-a-Vector2(12,12)),Color("86c68b" if park else ("eac38e" if row==0 else "cee3a8")),12,0)
   for j in 3:
    var p=a+Vector2(17+j*15.,14+(j%2)*6.)
    g.ui.draw_circle(g.origin+p,5.,Color("639e6b"),true,-1,true)
 for x in d.XS:
  g.ui.draw_line(g.origin+paper(Vector2(x,-84)),g.origin+paper(Vector2(x,24)),g.PAPER,9.,true)
 for z in d.ZS:
  g.ui.draw_line(g.origin+paper(Vector2(9,z)),g.origin+paper(Vector2(148,z)),g.PAPER,9.,true)
 g.ui.draw_line(g.origin+paper(Vector2(0,-84)),g.origin+paper(Vector2(0,24)),Color("98a799"),18.)
 for j in 6:g.ui.draw_line(g.origin+Vector2(175+j*6,324),g.origin+Vector2(175+j*6,336),g.PAPER,3.)
 g.txt(d.AREA,274,209,17,g.TEAL,1,89)
 for lane in d.LANES+River.LANES:_stroke(g,lane[0],lane[1],4.,g.PAPER)
 if not streets:
  for item in [[287,269,d.ROWS[2]],[738,382,d.ROWS[0]],[390,103,River.STREETS[0]],[567,186,River.STREETS[2]],[66,357,d.COAST]]:
   g.txt(item[2],item[0],item[1],14,Color("456e58"),1,78)

func _highlight(g,d,point):
 var road=d.name_at(point)
 var row=d.ROWS.find(road)
 var col=d.COLUMNS.find(road)
 var a:Vector2
 var b:Vector2
 if road in d.SIDES or road in River.SIDES:
  var spans=[]
  if road in d.SIDES:
   var j=d.SIDES.find(road)
   spans=[d.LANES[j]]
   if j==1:spans.append_array(d.LANES.slice(4))
  else:spans=[River.LANES[River.SIDES.find(road)]]
  for span in spans:_stroke(g,span[0],span[1],3.,g.CORAL)
  return
 if row>=0:
  a=Vector2(d.XS[0],d.ZS[row])
  b=Vector2(148,d.ZS[row])
 elif col>=0 or road==d.COAST:
  var x=d.XS[col+1]
  a=Vector2(x,-84)
  b=Vector2(x,24)
 elif road.begins_with(River.STREETS[0]) or road.begins_with(River.STREETS[1]) or road.begins_with(River.STREETS[2]):
  var z=-139. if point.y<River.MID else -113.
  if road.begins_with(River.STREETS[0]):z=-154.
  if road.begins_with(River.STREETS[2]):z=-98.
  a=Vector2(River.LEFT,z)
  b=Vector2(River.RIGHT,z)
 else:return
 g.ui.draw_line(g.origin+paper(a),g.origin+paper(b),g.CORAL,3.,true)

func _draw_river(g,r):
 var left=paper(Vector2(r.LEFT,r.NORTH)).x
 var right=paper(Vector2(r.RIGHT,r.NORTH)).x
 var mid=paper(Vector2(0,r.MID)).y
 var blue=Color("76c8ce")
 g.card(g.rect(left-8,77,right-left+16,125),Color("efc897"),13,0)
 for x in [32.,68.,104.,140.]:
  g.ui.draw_line(g.origin+paper(Vector2(x,-78.)),g.origin+paper(Vector2(x,-113.)),g.PAPER,8.,true)
 for z in [-154.,-139.,-113.,-98.]:
  g.ui.draw_line(g.origin+paper(Vector2(r.LEFT,z)),g.origin+paper(Vector2(r.RIGHT,z)),g.PAPER,6.,true)
 for x in [32.,57.5,133.]:
  g.ui.draw_line(g.origin+paper(Vector2(x,-154.)),g.origin+paper(Vector2(x,-139.)),g.PAPER,6.,true)
 g.card(g.rect(left-8,mid-17,right-left+16,34),blue,7,0)
 for span in r.BRIDGES:
  var x=paper(Vector2(span[0],r.MID)).x
  g.card(g.rect(x-10,mid-28,20,56),Color("c77955"),4,0)
  g.card(g.rect(x-6,mid-28,12,56),g.PAPER,3,0)
 for x in [47.,70.,102.,121.]:
  var p=g.origin+paper(Vector2(x,r.MID))
  for j in 3:g.ui.draw_arc(p+Vector2(9*j-9,-2),5.,.48,2.66,9,g.PAPER,1.5,true)
 g.txt(r.AREA,207,mid-10.,17,g.TEAL,1,90)
 g.txt("四家新店筹备中" if not streets else "河畔街区",207,mid+12.,13,Color("456e58"),1,109)

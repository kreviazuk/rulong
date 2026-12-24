extends RefCounted

# The map and walking assistance share exact doorstep coordinates with the
# player and the neighbourhood timetable. Never move the player directly.
const C="screen/coast/"
const NAMES=["咖啡馆","公寓","超市","旅舍","面包房","诊所","学校","车行","银行","图书馆","花店","餐厅","邮局","美术馆","车站","公园","沙滩"]
const PARK=15
const BEACH=16
const STEP=.5
const CROSS=Vector2(8.35,-29.)
var grid:AStarGrid2D
var path=PackedVector2Array()
var cursor=0
var destination=-1
var crossing=false
var stuck=0.
var dismount=0.

func clear():
 path.clear()
 cursor=0
 destination=-1
 crossing=false
 stuck=0.
 dismount=0.

func goal(d,id):
 if id==PARK:return d.PARK+Vector2(0,7.)
 if id==BEACH:return d.BEACH
 return d.door(id)

func _wall(box,solid=true):
 var lo=Vector2i((box.position/STEP).ceil())
 var hi=Vector2i((box.end/STEP).floor())
 var area=Rect2i(lo,hi-lo+Vector2i.ONE).intersection(grid.region)
 if area.has_area():grid.fill_solid_region(area,solid)

func _build(stage):
 var d=stage.district
 grid=AStarGrid2D.new()
 grid.region=Rect2i(-75,-167,365,203)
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

func start(g,f,id):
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
 f.show(g,"walk")
 f.stage.zoom=6.8
 f.stage.elevation=.31

func advance(g,f,dt):
 dismount=maxf(0.,dismount-dt)
 if crossing and f.point.x*goal(f.stage.district,destination).x>0.:
  start(g,f,destination)
  return Vector2.ZERO
 while cursor<path.size() and path[cursor].distance_squared_to(f.point)<.0625:cursor+=1
 if cursor>=path.size():
  if crossing and f.town.curb(f):
   f.town.command(g,f,"cross")
  else:
   if destination==0:f.reset_lens(0)
   elif destination==PARK:f.stage.orbit=.09
   elif destination==BEACH:f.stage.orbit=1.37
   elif destination>0:
    f.stage.orbit=.0 if f.stage.district.ENTRIES[destination][2]<0. else PI
    f.stage.elevation=.19
    f.stage.zoom=8.85
   clear()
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
 return Vector2(191.+p.x*4.47,354.+p.y*3.1)

func draw(g,f):
 var d=f.stage.district
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("102c3896"))
 g.origin=((g.view-Vector2(882,456))*.5).round()
 g.card(g.rect(0,0,882,456),g.PAPER,26,5)
 g.pic("map",38,35,33)
 g.txt("枫叶湾",63,34,24)
 g.txt("轻点地点沿街前往，拨动摇杆可随时接手",196,35,16,g.SLATE)
 g.ui.draw_circle(g.origin+Vector2(655,35),6,g.CORAL,true,-1,true)
 g.txt(d.name_at(f.point),671,34,18,g.TEAL)
 g.close_btn(822,14,C+"back")
 g.card(g.rect(15,68,852,372),Color("9eddd9"),17,0)
 g.card(g.rect(132,68,735,372),Color("f8e3ae"),16,0)
 g.card(g.rect(153,68,714,372),Color("dedfb0"),14,0)
 g.card(g.rect(24,160,142,94),Color("f9dda0"),37,0)
 for i in 5:
  var wave=Vector2(50+(i*37)%58,100+72*i)
  if i in [1,2]:continue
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
  g.ui.draw_line(g.origin+paper(Vector2(x,-88)),g.origin+paper(Vector2(x,24)),g.PAPER,9.,true)
 for z in d.ZS:
  g.ui.draw_line(g.origin+paper(Vector2(9,z)),g.origin+paper(Vector2(148,z)),g.PAPER,9.,true)
 g.ui.draw_line(g.origin+paper(Vector2(0,-88)),g.origin+paper(Vector2(0,24)),Color("98a799"),18.)
 for j in 6:g.ui.draw_line(g.origin+Vector2(175+j*6,259),g.origin+Vector2(175+j*6,270),g.PAPER,3.)
 for item in [[286,161,"住宅区"],[733,341,"商业街"],[727,85,"车站区"],[62,308,"海岸大道"]]:
  g.txt(item[2],item[0],item[1],14,Color("456e58"),1,78)
 for id in NAMES.size():
  var p=paper(goal(d,id))
  if id==PARK:p=paper(d.PARK)
  elif id==0:p+=Vector2(46.,-2.)
  elif id!=BEACH:p.y+=d.ENTRIES[id][2]*9.
  if id in [1,4,11]:p.x-=6.
  if id in [2,5,7]:p.x+=6.
  var w=64 if NAMES[id].length()>2 else 49
  var box=g.rect(p.x-w*.5,p.y-17,w,34)
  var bg=g.TEAL if id in [PARK,BEACH] else g.PAPER
  g.card(box,bg,11,2)
  g.txt(NAMES[id],p.x,p.y-1,15,g.PAPER if bg==g.TEAL else g.INK,1,w-5)
  g.hit(box.grow(2.),C+"route:"+str(id))
 var marker=g.origin+paper(f.point)
 for box in g.hitboxes:
  if box[1].begins_with(C+"route:") and box[0].grow(7.).has_point(marker):
   marker.y=box[0].end.y+7. if marker.y>box[0].get_center().y else box[0].position.y-7.
   break
 g.ui.draw_circle(marker,9.,g.WHITE,true,-1,true)
 g.ui.draw_circle(marker,6.5,g.CORAL,true,-1,true)

extends RefCounted

# A label may move to clear its neighbours, its pin stays on the entrance.
const ROOT="screen/coast/"
const INK=Color("184947")
const SEA=Color("23665f")
const PAPER=Color("fffdf3")
const OFFSETS={
 "route:20":Vector2(-84,-19),"route:21":Vector2(55,-18),"woods":Vector2(101,-42),
 "route:19":Vector2(-96,0),"route:17":Vector2(-118,-28),"route:18":Vector2(-91,8),
 "route:16":Vector2(-18,-59),"route:14":Vector2(88,-12),"route:0":Vector2(58,-12),
 "route:23":Vector2(-32,-34),"area:town":Vector2(0,-18),"area:shops":Vector2(93,4),
 "quay_map":Vector2(-105,5),"harbor_map":Vector2(128,4)}
const GROUPS={
 "quay":Vector2(-46,36),"pier":Vector2(88,39),"town":Vector2(76,-39),"shops":Vector2(128,-13)}
const OVERVIEW=["quay_map","harbor_map","route:16","woods","route:20","route:21","route:19","route:17","route:18","area:town","area:shops","route:14","route:0","route:23"]
const Quay=preload("res://scripts/features/quay/map.gd")
const Harbor=preload("res://scripts/features/harbor/map.gd")
var _occupied=[]
var _labels=[]
var _frame=Rect2()
var _player=Vector2.ZERO
var _pins=[]
var _done={}
var _hints={}

func _room(box:Rect2):
 if not _frame.encloses(box):return false
 for old in _occupied:
  if old.intersects(box):return false
 return true

func _plan(g,atlas,op,point,title,key,priority,region=false):
 if op in _done or not _frame.grow(-2.).has_point(point):return
 _done[op]=true
 var col=atlas.directory.color(key)
 var special=op in _hints
 var size=16 if priority else 14
 var extra=20. if region else 0.
 var measure=g.FONT.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 var w=clampf(measure+20.+extra,52.,179.)
 var h=33. if priority else 29.
 var hit=Vector2(w+3.,40. if priority else 37.)
 var offsets=[]
 if priority and op=="area:shops" and not g.language.chinese:offsets.append(Vector2(82,0))
 if priority and op in OFFSETS:offsets.append(OFFSETS[op])
 var sign_x=-1 if point.x<_frame.get_center().x else 1
 var sign_y=-1 if point.y<_frame.get_center().y else 1
 var dx=w*.5+12.
 if op=="woods" and not priority:offsets.append(Vector2(dx+38,16))
 if op.begins_with("walk_to:") and key=="pier":
  var preferred=Harbor.OFFSETS.get(op.get_slice(":",1),Vector2(0,-38))
  sign_y=signf(preferred.y)
  offsets.append(preferred)
 if key=="quay" and not region:
  var id=int(op.get_slice(":",1))
  offsets.append(Quay.OFFSETS[id-25])
 for side in [sign_y,-sign_y]:
  offsets.append(Vector2(0,side*29.))
  offsets.append(Vector2(sign_x*dx,side*6.))
  offsets.append(Vector2(-sign_x*dx,side*6.))
  offsets.append(Vector2(sign_x*dx,side*32.))
  offsets.append(Vector2(-sign_x*dx,side*32.))
 if priority or key==atlas.area:
  for side in [sign_y,-sign_y]:
   for n in [0.,-dx,dx]:offsets.append(Vector2(n,side*62.))
 for offset in offsets:
  var center=(point+offset).round()
  var box=Rect2(center-hit*.5,hit)
  if not _room(box):continue
  _occupied.append(box.grow(1.))
  _labels.append([op,point,center,Vector2(w,h),title,size,col,priority,region,special,box])
  return
 if not region:_pins.append([op,point,col])

func _point(g,atlas,op,priority):
 var data=atlas.directory.places.get(op)
 if data==null:return
 var title=data.get("short",data.title) if priority else data.title
 if op=="route:16":title=g.language.display("White Beach")
 if op=="route:18" and (not priority or g.language.chinese):title=g.language.display("Lighthouse Island")
 if op=="woods":title="松溪马厩" if g.language.chinese else "Pine Creek"
 _plan(g,atlas,op,atlas.view.screen(data.at),title,data.area,priority)

func _region(g,atlas,key):
 var book=atlas.directory
 if not key in book.regions:return
 _plan(g,atlas,book.command(key),atlas.view.screen(GROUPS[key]),book.title(g,key),key,true,true)

func _bridge(g,view,span,offset,caption):
 var start=view.screen(span[0])
 var end=view.screen(span[1])
 var p=(start+end)*.5
 var w=78. if g.language.chinese else 105.
 var c=(p+offset).round()
 var box=Rect2(c-Vector2(w*.5,12),Vector2(w,24))
 if not _room(box) or not _frame.has_point(p):return
 _occupied.append(box.grow(1.))
 g.ui.draw_line(p,c,INK,1.15,true)
 g.card(box,Color("fff6cee8"),10,0)
 g.raw_txt(caption,c.x,c.y,13,INK,1,w-6.)

func _show(g):
 for item in _labels:
  var p=item[1]
  var c=item[2]
  var col=item[6]
  g.ui.draw_line(p,c,Color("fffdf3cf"),3.3,true)
  g.ui.draw_line(p,c,col,1.65,true)
  g.ui.draw_circle(p,4.5,PAPER,true,-1,true)
  g.ui.draw_circle(p,3.,col,true,-1,true)
 for item in _pins:
  var p=item[1]
  if not _room(Rect2(p-Vector2(6,6),Vector2(12,12))):continue
  var box=Rect2(p-Vector2(16,16),Vector2(32,32))
  if not _room(box):continue
  _occupied.append(box)
  g.ui.draw_circle(p,5.4,PAPER,true,-1,true)
  g.ui.draw_circle(p,3.85,item[2],true,-1,true)
  g.hit(box,ROOT+item[0])
 for item in _labels:
  var c=item[2]
  var size=item[3]
  var col=item[6]
  var major=item[7]
  var group=item[8]
  var special=item[9]
  var bg=g.GOLD if special else (col if major else PAPER)
  var ink=INK if special or not major else g.WHITE
  var box=Rect2(c-size*.5,size)
  g.card(box,bg,12,2,PAPER if major else col,1)
  g.raw_txt(item[4],c.x-(8 if group else 0),c.y,item[5],ink,1,size.x-(27 if group else 10))
  if group:
   var at=Vector2(box.end.x-12,c.y)
   g.ui.draw_polyline(PackedVector2Array([at+Vector2(-5,-5),at,at+Vector2(-5,5)]),ink,2.2,true)
  g.hit(item[10],ROOT+item[0])

func draw(g,f,guide,atlas,reserved,hints):
 var view=atlas.view
 var book=atlas.directory
 _occupied=reserved.duplicate()
 _labels.clear()
 _done.clear()
 _pins.clear()
 _hints=hints
 _frame=view.bounds.grow(-4.)
 _player=view.screen(f.point)
 _occupied.append(Rect2(_player-Vector2(13,13),Vector2(26,26)))
 var overview=view.scale<view.minimum*1.56
 if not overview:
  if view.scale>=4. and atlas.area=="pier":Harbor.reserve(view,f.stage.district.harbor,_occupied)
  var quay=guide.quay(f.stage.district)
  if quay!=null and view.scale>=3.3:
   _bridge(g,view,quay.SPANS[0],Vector2(-62,0),"花灯桥" if g.language.chinese else "Lantern Bridge")
   _bridge(g,view,quay.SPANS[1],Vector2(4,-25),"彩带栈桥" if g.language.chinese else "Ribbon Pier")
 for op in hints:_point(g,atlas,op,true)
 if overview:
  for op in OVERVIEW:
   var key=book.region_for(op)
   if key!="":_region(g,atlas,key)
   else:_point(g,atlas,op,true)
 else:
  if atlas.area!="":
   for op in book.regions.get(atlas.area,[]):_point(g,atlas,op,false)
  if view.scale<=3.65:
   for key in ["quay","pier","town","shops"]:
    if key!=atlas.area:_region(g,atlas,key)
  for op in book.places:_point(g,atlas,op,false)
 _show(g)
 if _frame.grow(-8.).has_point(_player):
  g.ui.draw_circle(_player,12.,Color("cf493846"),true,-1,true)
  g.ui.draw_circle(_player,8.5,PAPER,true,-1,true)
  g.ui.draw_circle(_player,6.25,g.CORAL,true,-1,true)
  g.ui.draw_circle(_player,2.3,PAPER,true,-1,true)

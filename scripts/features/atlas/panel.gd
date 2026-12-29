extends RefCounted

const Quay=preload("res://scripts/features/quay/map.gd")
const Passport=preload("res://scripts/features/quay/passport.gd")
const ROOT="screen/coast/"
const INK=Color("183f44")
const DEEP=Color("155b55")
const SOFT=Color("516d68")
const LINE=Color("dfdfcb")
const SHEET=Color("fffdf4")
const HEIGHT=58.
const ROW=46.
var left=0.
var width=0.
var records=[]
var stamps=0
var total=0

func _bar(g,a,b,c=LINE,w=1.):
 g.ui.draw_line(a,b,c,w,true)

func _arrow(g,at,col,side=1):
 g.ui.draw_polyline(PackedVector2Array([at+Vector2(-3*side,-5),at+Vector2(2*side,0),at+Vector2(-3*side,5)]),col,2.2,true)

func refresh(g,guide):
 records.clear()
 stamps=0
 total=0
 for i in guide.QUAY_COUNT:
  var record=Passport.station(g.s,guide.FIRST_QUAY+i)
  records.append(record)
  stamps+=record.stamps
  total+=record.total

func layout(g,atlas):
 width=clampf(g.view.x*.24,242.,282.)
 left=g.view.x-width-g.margin+15.
 var rect=Rect2(0,HEIGHT,left,g.view.y-HEIGHT)
 atlas.view.layout(rect)
 var count=atlas.directory.regions.get(atlas.area,[]).size()
 var room=rect.size.y-51.
 var footer=46. if count>floori(room/ROW) else 0.
 atlas.rows=maxi(1,floori((room-footer)/ROW))
 atlas.list_rect=Rect2(left,HEIGHT+50.,width-12.,room-footer)
 atlas.scroll_by(0.)

func _row(g,atlas,key,box):
 var book=atlas.directory
 var y=box.get_center().y
 var col=book.color(key)
 var icon=book.REGIONS[key][2]
 var x=box.position.x+18.
 g.card(g.rect(x-17,y-17,34,34),col.lerp(SHEET,.85),12,0)
 if key=="quay":Quay._illustration(g,Vector2(x,y),6,col)
 else:g.pic(icon,x,y,27)
 g.raw_txt(book.title(g,key),x+27,y,17,INK,0,box.size.x-110.)
 g.raw_txt(str(book.regions[key].size()),box.end.x-28,y,15,SOFT,2,29)
 _arrow(g,Vector2(box.end.x-10,y),col)
 g.hit(box,ROOT+book.command(key))

func _place(g,f,atlas,op,box):
 var data=atlas.directory.places[op]
 var x=box.position.x+17.
 var y=box.get_center().y
 var right=box.end.x-8.
 var col=atlas.directory.color(data.area)
 var width_=box.size.x-49.
 var title=data.title
 if data.area=="quay":
  var i=int(op.get_slice(":",1))-25
  var record=records[i]
  Quay._illustration(g,Vector2(x,y),i,Color(Quay.PAINT[i]))
  var caption=g.language.display("Best %d"%record.best if record.plays else "No score yet")
  if i==7:caption+=" · %d/%d"%[record.stamps,record.total]
  if record.stamps:Quay._star(g,Vector2(right-15,y),7.,g.GOLD)
  g.raw_txt(title,x+25,y-9,16,INK,0,width_-20.)
  g.raw_txt(caption,x+25,y+9,12,SOFT,0,width_-20.)
 else:
  var dist=roundi(f.point.distance_to(data.at))
  var closed=op.begins_with("route:") and f.night_walk.Book.closed(g,int(op.get_slice(":",1)))!=""
  if closed:
   g.pic("moon",x,y,19)
  else:
   g.ui.draw_circle(Vector2(x,y),6.,col,true,-1,true)
   g.ui.draw_circle(Vector2(x,y),2.35,SHEET,true,-1,true)
  g.raw_txt(title,x+17,y,16,SOFT if closed else INK,0,width_-56.)
  g.raw_txt("%d m"%dist,right-13,y,13,SOFT,2,48.)
 _arrow(g,Vector2(right,y),col)
 g.hit(box,ROOT+op)

func sidebar(g,f,atlas):
 var zh=g.language.chinese
 var book=atlas.directory
 var area=atlas.area
 var home=area==""
 var items=book.regions.keys() if home else book.regions[area]
 var rect=atlas.list_rect
 var start=rect.position.x+13.
 var end=rect.end.x-7.
 var y=HEIGHT+25.
 g.ui.draw_rect(Rect2(left-3.,HEIGHT,3.,g.view.y-HEIGHT),Color("1746402d"))
 g.ui.draw_rect(Rect2(left,HEIGHT,g.view.x-left,g.view.y-HEIGHT),SHEET)
 if home:
  g.raw_txt("探索区域" if zh else "Explore",start+4,y,20,INK,0,width-118)
  var count=("%d 个地点" if zh else "%d places")%book.places.size()
  g.raw_txt(count,end-3,y,14,SOFT,2,103.)
 else:
  _arrow(g,Vector2(start+9,y),DEEP,-1)
  g.raw_txt(book.title(g,area),start+25,y,17,INK,0,end-start-92.)
  g.hit(Rect2(left+5.,HEIGHT+2.,end-left-4.,46.),ROOT+"back")
  if area=="quay":
   Quay._star(g,Vector2(end-58,y),7.5,g.CORAL)
   g.raw_txt("%d/%d"%[stamps,total],end-3,y,14,SOFT,2,44.)
  else:g.raw_txt("直线距离" if zh else "Direct",end-3,y,12,SOFT,2,62.)
 _bar(g,Vector2(start,y+24),Vector2(end,y+24))
 var first=atlas.first()
 var stride=minf(62. if home else 51.,rect.size.y/maxi(1,mini(atlas.rows,items.size())))
 for i in mini(items.size()-first,atlas.rows):
  var top=roundf(rect.position.y+i*stride)
  var row=Rect2(start,top,end-start,roundf(rect.position.y+(i+1)*stride)-top)
  if home:_row(g,atlas,items[i],row)
  else:_place(g,f,atlas,items[first+i],row)
  _bar(g,Vector2(start+1,row.end.y),row.end,Color("e9e9db"))
 if items.size()>atlas.rows:
  var thumb=rect.size.y*atlas.rows/items.size()
  g.card(g.rect(end+4.,rect.position.y+(rect.size.y-thumb)*first/(items.size()-atlas.rows),3,thumb),Color("85aa98"),1,0)
  y=g.view.y-23.
  var mid=(start+end)*.5
  g.raw_txt("%d – %d  /  %d"%[first+1,first+atlas.rows,items.size()],mid,y,14,SOFT,1,102.)
  for side in [-1,1]:
   var active=first>0 if side<0 else first+atlas.rows<items.size()
   var x=start+27 if side<0 else end-27
   g.card(g.rect(x-23,y-16,46,32),Color("e0efe2") if active else Color("f1efe4"),12,0)
   _arrow(g,Vector2(x,y),DEEP if active else Color("b3bbae"),side)
   if active:g.hit(g.rect(x-26,y-21,52,42),ROOT+("atlas_prev" if side<0 else "atlas_next"))

func header(g,f,atlas,hints):
 var zh=g.language.chinese
 var x=g.margin
 var cy=HEIGHT*.5
 g.ui.draw_rect(Rect2(0,0,g.view.x,HEIGHT),SHEET)
 _bar(g,Vector2(0,HEIGHT-1),Vector2(g.view.x,HEIGHT-1))
 g.pic("map",x+18,cy,34)
 g.txt("Maple Bay",x+45,cy,23,INK,0,138.)
 var name="White Beach" if f.stage.swim.wet(f.point) else f.stage.district.name_at(f.point)
 _bar(g,Vector2(x+190,15),Vector2(x+190,43))
 g.ui.draw_circle(Vector2(x+209,cy),5.3,g.CORAL,true,-1,true)
 g.txt(name,x+222,cy,16,DEEP,0,141.)
 var end=g.view.x-g.margin-55.
 if hints.is_empty():
  var help="拖动地图 · 双指缩放 · 点地点步行前往" if zh else "Drag to pan · Pinch to zoom · Tap a place to walk"
  g.raw_txt(help,end-7,cy,15,SOFT,2,end-x-383.)
 else:
  var w=minf(208.,(end-x-376.)/hints.size()-6.)
  for op in hints:
   var box=g.rect(end-w,cy-18,w,36)
   g.card(box,Color("ffe19a"),14,1)
   g.raw_txt(hints[op],end-w*.5,cy,15,INK,1,w-16)
   g.hit(box.grow(2.),ROOT+op)
   end-=w+6.
 g.close_btn(g.view.x-g.margin-42.,8,ROOT+("back" if atlas.area=="" else "atlas_close"))

func _tool(g,center,key,enabled=true):
 var c=center
 var ink=DEEP if enabled else Color("9bb3a7")
 g.card(g.rect(c.x-21,c.y-21,42,42),SHEET,14,2)
 match key:
  "in","out":
   _bar(g,c+Vector2(-9,0),c+Vector2(9,0),ink,2.6)
   if key=="in":_bar(g,c+Vector2(0,-9),c+Vector2(0,9),ink,2.6)
  "locate":
   g.ui.draw_circle(c,8.,ink,false,2.,true)
   g.ui.draw_circle(c,3.,g.CORAL,true,-1,true)
   for v in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:_bar(g,c+v*8.,c+v*12.,ink,2.)
  "fit":
   for x in [-1,1]:
    for y in [-1,1]:
     var p=c+Vector2(x,y)*9
     g.ui.draw_polyline(PackedVector2Array([p-Vector2(x*6,0),p,p-Vector2(0,y*6)]),ink,2.3,true)
 g.hit(Rect2(c-Vector2(22,22),Vector2(44,44)),ROOT+"atlas_"+key)

func controls(g,atlas):
 var view=atlas.view
 var x=g.margin+22.
 var z=view.scale
 var top=HEIGHT+30.
 var c=Vector2(x,top+11)
 g.raw_txt("N",x,top-12,13,INK,1,28)
 g.ui.draw_colored_polygon(PackedVector2Array([c+Vector2.UP*15,c+Vector2(8,8),c+Vector2(0,4),c+Vector2(-8,8)]),INK)
 g.ui.draw_colored_polygon(PackedVector2Array([c+Vector2.UP*15,c+Vector2(8,8),c+Vector2(0,4)]),SHEET)
 var base=g.view.y-79.
 _tool(g,Vector2(x,base-153),"in",z<view.DETAIL-.01)
 _tool(g,Vector2(x,base-105),"out",z>view.minimum+.01)
 _tool(g,Vector2(x,base-48),"locate")
 _tool(g,Vector2(x,base),"fit")
 var unit=5 if z>9.5 else (10 if z>4.8 else (20 if z>2.3 else 50))
 var p=Vector2(g.margin+1.,g.view.y-17.)
 var b=p+Vector2(unit*z,0)
 g.card(g.rect(p.x-6,p.y-22,unit*z+12,32),Color("fffdf4e6"),8,0)
 g.raw_txt("%d m"%unit,(p.x+b.x)*.5,p.y-12,12,INK,1,unit*z+3)
 g.ui.draw_polyline(PackedVector2Array([p+Vector2.UP*5.,p,b,b+Vector2.UP*5.]),INK,1.6,true)

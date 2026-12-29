extends RefCounted

# Metres throughout. Keep the same shores, door coordinates and landing points as
# the pedestrian graph. The only screen-space measurements are ink and trim.
const Bay=preload("res://scripts/features/coast_bay.gd")
const PAPER=Color("fff9df")
const SEA=Color("86cfce")
const TIMBER=Color("995437")
const SUN=Color("ffca65")
const TEAL=Color("216664")
const RED=Color("cc503a")
const GREEN=Color("458b68")
var _ui
var _scale=1.
var _transform:Transform2D
var _window:Rect2
var _contours=[]
var _streets=[]
var _blocks=[]

func draw(g,f,guide,view):
 _ui=g.ui
 _scale=view.scale
 _transform=Transform2D(0.,Vector2.ONE*_scale,0.,view.screen(Vector2.ZERO))
 _window=_transform.affine_inverse()*view.bounds.grow(23.)
 var d=f.stage.district
 var bay=d.bay
 var quay=guide.quay(d)
 if _streets.is_empty():_prepare(d)
 _water()
 if _window.intersects(Rect2(-201,-239,187,144)):_highlands(bay.highlands)
 if _window.intersects(Rect2(-12,-125,185,181)):_town(d)
 if is_instance_valid(d.forest.root) and _window.intersects(Rect2(36,-175,112,96)):_forest(d.forest)
 if _window.intersects(Rect2(-133,-110,130,128)):_islands(g,d,f)
 if quay!=null and _window.intersects(Rect2(-75,-2,72,60)):_lantern(quay)
 if _window.intersects(Rect2(17,8,103,44)):_south(d.harbor)
 _ui=null

func _prepare(d):
 var hills=d.bay.highlands
 for patch in [[-132,-174,60,51,"85be80"],[-130,-175,51,42,"68ab78"],[-127,-177,38,30,"5a9771"],[-56,-162,38,48,"efbc74"],[-56,-162,28,37,"ffda8e"]]:
  var rim=PackedVector2Array()
  for i in 48:
   var a=TAU*i/48.
   rim.append(Vector2(patch[0],patch[1])+Vector2.from_angle(a)*Vector2(patch[2],patch[3])*(1.+.065*sin(a*5.)))
  for part in Geometry2D.intersect_polygons(hills.shore,rim):
   _contours.append([part,Color(patch[4])])
 for x in d.XS:
  _streets.append(PackedVector2Array([Bay.along(Vector2(x,-83)),Bay.along(Vector2(x,17))]))
 for z in d.ZS:
  var strip=PackedVector2Array()
  for x in range(9,145,2):strip.append(Bay.along(Vector2(x,z)))
  _streets.append(strip)
 for i in 4:
  for j in 3:
   var block=PackedVector2Array()
   for side in 2:
    for k in 15:
     var t=(14-k if side else k)/14.
     block.append(Bay.along(Vector2(lerpf(d.XS[i],d.XS[i+1],t),d.ZS[j+side])))
   var color=["f1c48d","eed9a7","d8dda0"][j]
   _blocks.append([block,Color("8cc57d" if i==2 and j==1 else color)])

func _line(a,b,c,w):
 _ui.draw_line(_transform*a,_transform*b,c,w,true)

func _stroke(points,c,w):
 _ui.draw_polyline(_transform*PackedVector2Array(points),c,w,true)

func _fill(points,c):
 _ui.draw_colored_polygon(_transform*PackedVector2Array(points),c)

func _disk(p,r,c):
 _ui.draw_circle(_transform*p,r*_scale,c,true,-1,true)

func _land(points,c):
 var rim:PackedVector2Array=_transform*points
 var edge=rim.duplicate()
 edge.append(edge[0])
 _ui.draw_polyline(edge,Color("a2ded5"),clampf(5.8*_scale,8.,22.),true)
 _ui.draw_polyline(edge,Color("f8ebba"),clampf(3.1*_scale,4.,13.),true)
 _ui.draw_colored_polygon(rim,c)

func _water():
 for p in [Vector2(-166,-77),Vector2(-153,3),Vector2(-96,32),Vector2(-103,-90),Vector2(-43,-109),Vector2(-27,-215),Vector2(22,-182),Vector2(109,-195),Vector2(158,-138),Vector2(153,38),Vector2(189,-74),Vector2(-224,-125),Vector2(-198,-22),Vector2(-200,41),Vector2(197,9),Vector2(18,-217)]:
  if not _window.has_point(p):continue
  var r=clampf(2.3*_scale,3.,8.)
  for i in [-1,0,1]:
   _ui.draw_arc(_transform*p+Vector2(i*r*1.79,0),r,.45,PI-.45,9,Color("bceae0"),1.45,true)
 for p in [Vector2(-135,19),Vector2(-12,-153),Vector2(-162,-48),Vector2(166,-185),Vector2(187,-9)]:
  if not _window.has_point(p):continue
  var a=_transform*p
  var r=clampf(_scale*.6,.82,1.8)
  _ui.draw_colored_polygon(PackedVector2Array([a+Vector2(-11,2)*r,a+Vector2(12,2)*r,a+Vector2(7,7)*r,a+Vector2(-7,7)*r]),RED)
  _ui.draw_colored_polygon(PackedVector2Array([a+Vector2(-10,0)*r,a+Vector2(-1,-14)*r,a+Vector2(-1,0)*r]),PAPER)
  _ui.draw_colored_polygon(PackedVector2Array([a+Vector2(1,0)*r,a+Vector2(1,-10)*r,a+Vector2(9,0)*r]),SUN)

func _grove(x,z,r=1.):
 var p=Vector2(x,z)
 if not _window.has_point(p):return
 for offset in [Vector2(-2.7,.2),Vector2(2.6,1.),Vector2(.3,-2.3)]:
  var at=p+offset*r
  _disk(at+Vector2(0,.96)*r,r*2.26,GREEN)
  _disk(at,r*2.23,Color("8ac869" if offset.x>1. else "659f56"))

func _highlands(h):
 _land(h.shore,Color("a9cf83"))
 for patch in _contours:_fill(patch[0],patch[1])
 for t in h.TRAILS:
  _stroke(t,Color("a5754d"),2.8*_scale+1.5)
  _stroke(t,PAPER,2.8*_scale)
 for p in [[-171,-162],[-156,-191],[-110,-202],[-91,-179],[-175,-147],[-119,-129],[-142,-117],[-99,-124],[-114,-162],[-85,-205]]:
  _grove(p[0],p[1],1.4)
 for pair in [[-157,-197,9.],[-144,-207,12.],[-129,-202,9.],[-104,-211,7.],[-93,-212,9.],[-82,-207,6.],[-168,-178,6.]]:
  var p=Vector2(pair[0],pair[1])
  var r=pair[2]
  var top=p+Vector2.UP*r
  var a=p+Vector2(-1.17,.72)*r
  var b=p+Vector2(1.17,.72)*r
  _fill([a,top,b],Color("446f65"))
  _fill([top,p+Vector2(-.36,.72)*r,b],Color("31585b"))
  _fill([top,top.lerp(a,.45),p+Vector2(-.2,-.42)*r,p+Vector2(0,-.17)*r,p+Vector2(.21,-.4)*r,top.lerp(b,.45)],PAPER)
 var q=h.PYRAMID
 _fill([q+Vector2(-16,8),q+Vector2(1,-14),q+Vector2(16,8)],Color("ec9545"))
 _fill([q+Vector2(1,-14),q+Vector2(16,8),q+Vector2(4,8)],Color("b0643b"))

# The roofs follow the actual plots, including the empty residential lots.
# Keep cot and stair details out of the overview, where a block is only 35 px.
func _roof(p,w,h,c):
 if not _window.grow(w).has_point(p):return
 var rect=Rect2(p-Vector2(w,h)*.5,Vector2(w,h))
 _ui.draw_rect(_transform*Rect2(rect.position+Vector2(.42,.7),rect.size),Color("6c633857"))
 _ui.draw_rect(_transform*rect,c)
 if _scale>2.:
  _ui.draw_rect(_transform*Rect2(rect.position,Vector2(w,h*.48)),Color("fff7c846"))
  _ui.draw_rect(_transform*Rect2(rect.position+Vector2(0,h*.45),Vector2(w,.27)),Color("ffebc9"))
 if _scale>4.:
  _ui.draw_rect(_transform*Rect2(rect.position+Vector2(w*.12,h*.61),Vector2(.9,1.)),Color("763f3c77"))

func _wheel(p):
 if not _window.has_point(p):return
 var center=_transform*p
 var r=clampf(3.68*_scale,5.,31.)
 for dir in [-1,1]:
  _ui.draw_line(center,center+Vector2(.65*dir,1.23)*r,TEAL,r*.17,true)
 _ui.draw_circle(center,r,Color("fff6c9ce"),true,-1,true)
 _ui.draw_circle(center,r,TEAL,false,r*.12,true)
 for i in 8:
  var tip=center+Vector2.from_angle(i*PI*.25)*r
  _ui.draw_line(center,tip,TEAL,r*.09,true)
  _ui.draw_circle(tip,r*.196,RED if i%2 else SUN,true,-1,true)
 _ui.draw_circle(center,r*.23,TEAL,true,-1,true)

func _town(d):
 _land(d.bay.peninsula,Color("b5d394"))
 _ui.draw_rect(_transform*Rect2(-9.75,-123.,23.5,173.),Color("f5e7be"))
 _ui.draw_rect(_transform*Rect2(-6.4,-123,12.8,173),Color("879994"))
 for j in range(-120,48,7):
  if j!=-29:_line(Vector2(0,j),Vector2(0,j+3),PAPER,maxf(.95,.34*_scale))
 for i in 6:
  var a=Vector2(-6.2+i*2.45,-31.)
  _line(a,a+Vector2(0,4),PAPER,1.1*_scale)
 for b in _blocks:_fill(b[0],b[1])
 for s in _streets:_stroke(s,Color("cdad7c"),4.*_scale+1.4)
 for s in _streets:_stroke(s,PAPER,4.*_scale)
 if _scale>1.8:
  for lot in d.plots:
   var commercial=lot.id>=0 or d.harbor.PLOTS.has(lot.address)
   if commercial or _scale>3.1:
    var color=Color("de926a") if commercial else Color("c6aa85")
    if lot.address.y< -18.:color=Color("6ca39a") if commercial else Color("9db07e")
    _roof(lot.position,7.5 if commercial else 6.5,6.2,color)
 _wheel(Vector2(65.68,-89.85))
 for p in [[24,-99],[60,-86],[86,-88],[117,-91],[153,-54],[147,-70],[151,-28],[147,4],[83,-40],[94,-29],[79,-30],[26,-62]]:
  _grove(p[0],p[1])

func _forest(wood):
 _land(wood.shore,Color("80b976"))
 var river=PackedVector2Array()
 for z in range(wood.NORTH,wood.SOUTH+1):river.append(Vector2(wood._stream(z),z))
 _stroke(river,Color("b4db9a"),8.2*_scale)
 _stroke(river,Color("55b5bb"),6.2*_scale)
 _stroke(wood.route,GREEN,4.*_scale+1.5)
 _stroke(wood.route,PAPER,4.*_scale)
 _line(wood.route[0],wood.GATE+Vector2.DOWN*5,PAPER,4.*_scale)
 var barn=wood.HOUSE
 _roof(barn.get_center(),barn.size.x,barn.size.y,Color("c06842"))
 if _scale>2.:
  for pt in wood._trees:
   if pt[1]<.53 or not _window.has_point(pt[0]):continue
   var p=pt[0]
   var r=clampf(pt[1]*1.65,.84,1.85)
   _disk(p+Vector2.DOWN*r*.53,r,Color("44835d"))
   _disk(p,r,Color("609d58" if p.x<wood.RIVER else "6baa60"))
 for p in [[62,-166],[92,-165],[105,-166],[125,-164],[136,-151],[53,-157],[65,-147],[61,-129],[92,-128],[106,-139],[119,-147],[119,-127],[129,-113],[87,-107],[47,-121],[68,-106]]:
  _grove(p[0],p[1])
 for z in wood.BRIDGES:_bridge(Vector2(74.6,z),Vector2(85.4,z),TIMBER,3.3)
 for p in wood.LOGS:_line(p+Vector2.UP*2.3,p+Vector2.DOWN*2.3,TIMBER,maxf(1.5,_scale*.54))

func _islands(g,d,f):
 var bay=d.bay
 var swim=f.stage.swim
 if swim.enabled:
  _fill(swim.PERIMETER,Color("55b9bb"))
  _stroke(swim.PERIMETER,PAPER,maxf(1.,_scale*.24))
 for i in bay.shores.size():
  _land(bay.shores[i],Color(["ffdc94","9cc678","f6ca81","b4d38f"][i]))
 _line(Vector2(-120,-61),Vector2(-120,-6),Color("687d76"),8.*_scale)
 for z in range(-60,-6,7):_line(Vector2(-120,z),Vector2(-120,z+3),PAPER,maxf(1.,_scale*.51))
 var hubs=[d.BEACH,bay.GOALS[0],bay.GOALS[1],bay.GOALS[2],bay.highlands.LANDING]
 _line(d.BEACH,Vector2(-7.5,-48),PAPER,3.1*_scale)
 for i in bay.SPANS.size():
  var span=bay.SPANS[i]
  var links=[[0,1],[0,2],[1,3],[2,3],[1,4]][i]
  _line(hubs[links[0]],span[0],PAPER,2.65*_scale)
  if hubs[links[1]]!=span[1]:_line(hubs[links[1]],span[1],PAPER,2.65*_scale)
  _bridge(span[0],span[1],TIMBER)
 _grove(-68,-68)
 _grove(-54,-56,.78)
 _grove(-105,-19)
 _grove(-61,-14,.76)
 _roof(Vector2(-104,-34),7.8,15.,Color("539499"))
 _roof(Vector2(-63,-67),4.7,3.9,RED)
 _lighthouse(Vector2(-55,-9))
 if _scale>2.:
  for side in [-1,1]:
   for z in [-59.,-64.,-68.]:
    var at=Vector2(-63.+side*6.,z)
    _disk(at,2.15,Color("72a15f"))
    _disk(at,1.32,Color("ffe6b3" if z< -63. else "e7776c"))
  for t in range(-123,-116,2):
   for z in [-4.,-59.]:_line(Vector2(t,z),Vector2(t,z-2),PAPER,maxf(1.,_scale*.6))
 if swim.enabled:_patrol(g,f.patrol)

func _patrol(g,site):
 if _scale<2.8:
  for p in [site.SPAR,site.launch,site.FLOAT]:
   _disk(p,1.6,TEAL)
   _disk(p,1.03,SUN)
 else:
  # The two striped sides leave a clear gap where the swimmer enters.
  for x in [-30.62,-26.26,-22.95,-19.93]:
   var p=Vector2(x,-62.5+(x+30.6)*.065)
   var side=-1. if x in [-30.62,-22.95] else 1.
   _line(p,p+Vector2.UP*2.3,TEAL,maxf(1.,_scale*.2))
   _fill([p+Vector2.UP*2.6,p+Vector2(side*1.64,-2.1),p+Vector2.UP*1.46],RED)
  # A north-up miniature of the current launch and its live heading.
  var at=_transform*site.launch
  var forward=Vector2.UP.rotated(-site.yaw)*maxf(_scale,3.55)
  var side=forward.orthogonal()*.96
  var hull=PackedVector2Array([at+forward*2.61,at+side+forward*.92,at+side-forward*1.88,at-side-forward*1.88,at-side+forward*.92])
  _ui.draw_colored_polygon(hull,PAPER)
  hull.append(hull[0])
  _ui.draw_polyline(hull,TEAL,maxf(1.15,.21*_scale),true)
  _ui.draw_line(at-forward*1.09,at+forward*.89,RED,_scale*1.06,true)
  _ui.draw_line(at-side*.77+forward*.69,at+side*.77+forward*.69,TEAL,_scale*.51,true)
  for sign_x in [-1.,1.]:
   var slip=site.FLOAT+Vector2.RIGHT*.92*sign_x
   _line(slip+Vector2.UP*1.26,slip+Vector2.DOWN*1.26,TEAL,maxf(1.,_scale*.68))
  _disk(site.FLOAT,1.21,SUN)
  _disk(site.FLOAT,.56,TEAL)
  _disk(site.SPAR,.97,PAPER)
  _disk(site.SPAR,.62,RED)
 if site.tracking(g):
  var p=_transform*site.target
  _ui.draw_circle(p,8.,PAPER,false,1.6,true)
  _ui.draw_circle(p,5.4,Color("e44f32"),true,-1,true)

func _lighthouse(p):
 if not _window.has_point(p):return
 var base=_transform*p
 var r=clampf(_scale*.94,1.35,6.)
 _ui.draw_circle(base,r*3.2,Color("ac6a466a"),true,-1,true)
 for i in 4:
  var a=base+Vector2.UP*i*r*2.
  var low=Vector2.RIGHT*(2.43-.31*i)*r
  var high=Vector2.RIGHT*(2.13-.31*i)*r
  var b=a+Vector2.UP*2.02*r
  _ui.draw_colored_polygon(PackedVector2Array([a-low,a+low,b+high,b-high]),RED if i%2 else PAPER)
 var top=base+Vector2.UP*8.75*r
 _ui.draw_circle(top,2.*r,TEAL,true,-1,true)
 _ui.draw_circle(top,1.23*r,SUN,true,-1,true)

func _lantern(q):
 _land(q.polygons[0],Color("b2d27c"))
 var a=q.SPANS[0][1]
 var b=q.SPANS[1][1]
 var posts=q.GOALS
 _stroke([a,Vector2(a.x,posts[6].y)],PAPER,3.*_scale)
 _stroke([b,Vector2(b.x,41.5),Vector2(-25.8,44),posts[3],posts[0],Vector2(b.x,29)],PAPER,3.*_scale)
 _line(posts[7],Vector2(posts[7].x,44),PAPER,2.7*_scale)
 _stroke([q.SPANS[0][0],Vector2(-50,-1.5),Vector2(-48,-9)],PAPER,2.65*_scale)
 _bridge(q.SPANS[0][0],a,RED)
 _bridge(q.SPANS[1][0],b,TEAL)
 _grove(-67,22,.57)
 _grove(-41,21,.7)
 _grove(-36,49,.5)
 if _scale>2.:
  for i in [0,1,2,3,4,5]:
   var booth=posts[i]+Vector2(0,-4.5 if i<3 else 4.5)
   _roof(booth,5.7,3.4,Color(["d9654d","896baa","468c9f","a26688","dd824a","448d69"][i]))
  _roof(posts[7]+Vector2(0,-2.),5.3,3.5,RED)
 _wheel(posts[6]+Vector2(0,3.8))

func _south(area):
 var pier=area.WALK
 for x in area.LINKS:_bridge(Vector2(x,16.),Vector2(x,33.),TIMBER)
 _ui.draw_rect(_transform*pier,TIMBER)
 _ui.draw_rect(_transform*pier.grow(-.72),Color("edb673"))
 for i in range(23,114,4):_line(Vector2(i,33.5),Vector2(i,43.5),Color("c48752"),maxf(.85,.24*_scale))
 _line(Vector2(21.,39.),Vector2(115.,39.),PAPER,2.67*_scale)
 for x in area.LINKS:_line(Vector2(x,31.),Vector2(x,39.),PAPER,2.9*_scale)
 if _scale>2.:
  for key in area.PIER:
   var spot=area.PIER[key]
   if spot.y==39.:_roof(spot+Vector2(0,-4.),5.6,2.55,TEAL)
   else:_disk(spot+Vector2(0,1.),1.12,Color("9e633e"))
  for x in [45.5,59.5,83.5,95.5,114.5]:_disk(Vector2(x,43.86),.92,GREEN)

func _bridge(a,b,color,width=4.5):
 var v=(b-a).normalized().orthogonal()
 var r=maxf(width*_scale,4.)
 _line(a,b,color,r+maxf(2.,_scale*.62))
 _line(a,b,Color("ffca79"),r)
 if _scale>2.:
  var n=ceili(a.distance_to(b)/1.85)
  for i in n:
   var p=a.lerp(b,(i+.5)/n)
   _line(p-v*width*.5,p+v*width*.5,Color("ce8d4a"),maxf(.8,.14*_scale))
 _line(a,b,PAPER,r*.5)
 for end in [a,b]:_line(end-v*width*.7,end+v*width*.7,color,maxf(1.45,.51*_scale))

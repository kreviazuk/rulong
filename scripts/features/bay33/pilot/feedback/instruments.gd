extends RefCounted

const Bay=preload("res://scripts/features/coast_bay.gd")
const Course=preload("../course.gd")
const Flight=preload("../rules/flight.gd")
const INK=Color("102f3b")
const PAPER=Color("fff8e7")
const MINT=Color("86efd0")
const GOLD=Color("ffca52")
const SEA=Color("102f3bdf")
const CENTER=Vector2(-88,37)
const ZOOM=[.29,.19,.11]
const RADIUS=55.
var _shores=[]
var _zoom=0

func _init():
 # Clip the actual coast just once per scale. Keep the map north-up so
 # the two circuits and a drift across the runway are easy to compare.
 var bay=Bay.new()
 var coast=bay.shores+[bay.quay.polygons[0],bay.peninsula,bay.highlands.shore]
 var rim=PackedVector2Array()
 for i in 64:rim.append(Vector2.from_angle(i*TAU/64.)*(RADIUS-3.))
 for zoom in ZOOM:
  var islands=[]
  for shape in coast:
   var edge=PackedVector2Array()
   for i in range(0,shape.size(),4):
    edge.append((shape[i]-CENTER)*zoom)
   islands.append_array(Geometry2D.intersect_polygons(edge,rim))
  _shores.append(islands)

func draw(ui:Control,s:Dictionary,stage,field:Rect2,pad:float):
 var c=field.position+Vector2(pad+60.,139.)
 if s.guided:
  _chart(ui,c,s)
  if not s.approach:_cue(ui,stage,s,field,pad)
 if s.approach:_glide(ui,c+Vector2(0,119) if s.guided else c,s)

static func _xz(v:Vector3)->Vector2:
 return Vector2(v.x,v.z)

func _chart(ui,c,s):
 var radial=_xz(s.position)-CENTER
 # Hysteresis keeps the map steady when circling near a zoom threshold.
 while _zoom<ZOOM.size()-1 and radial.length()*ZOOM[_zoom]>46.:_zoom+=1
 while _zoom>0 and radial.length()*ZOOM[_zoom-1]<40.:_zoom-=1
 var zoom:float=ZOOM[_zoom]
 var origin=c-CENTER*zoom
 var plane=c+radial*zoom
 var goal=origin+_xz(s.target)*zoom
 var threshold=origin+Vector2(Flight.X,Flight.THRESHOLD)*zoom
 var tower=origin+_xz(Course.TOWER)*zoom
 var bridge=origin+_xz(Course.BRIDGE)*zoom
 ui.draw_circle(c,RADIUS,SEA,true,-1.,true)
 for island in _shores[_zoom]:
  ui.draw_colored_polygon(Transform2D(0.,c)*island,Color("467d77"))
 ui.draw_circle(c,RADIUS-1.,Color("fff8e7aa"),false,1.3,true)
 for i in 12:
  var axis=Vector2.UP.rotated(TAU*i/12.)
  ui.draw_line(c+axis*48.,c+axis*52.,PAPER if i%3==0 else Color("fff8e755"),1.5,true)
 ui.draw_colored_polygon(PackedVector2Array([c+Vector2(0,-54),c+Vector2(-4,-46),c+Vector2(4,-46)]),GOLD)
 var span=Vector2.RIGHT.rotated(deg_to_rad(7.))*70.*zoom
 ui.draw_line(bridge-span,bridge+span,Color("cfddc8"),2.,true)
 ui.draw_dashed_line(threshold,origin+_xz(Course.BASE)*zoom,MINT,1.5,3.)
 ui.draw_line(threshold,origin+Vector2(Flight.X,Flight.END)*zoom,PAPER,3.5,true)
 if plane.distance_to(goal)>6.:ui.draw_dashed_line(plane,goal,GOLD,1.65,4.)
 for i in 2:
  var p=tower if i==0 else bridge
  var done=(s.seen&(1<<i))!=0
  ui.draw_circle(p,4.,MINT if done else PAPER,true,-1.,true)
  if done:
   ui.draw_polyline(PackedVector2Array([p+Vector2(-2,0),p+Vector2(0,2),p+Vector2(2,-2)]),INK,1.5,true)
  else:ui.draw_circle(p,2.,INK)
 ui.draw_circle(goal,6.,GOLD,false,2.,true)
 var tip=Vector2.UP.rotated(s.heading)
 var wing=tip.orthogonal()
 var arrow=PackedVector2Array([plane+tip*8.,plane-tip*5.+wing*5.,plane-tip*2.,plane-tip*5.-wing*5.,plane+tip*8.])
 ui.draw_polyline(arrow,INK,3.,true)
 ui.draw_colored_polygon(arrow.slice(0,4),PAPER)

func _cue(ui,stage,s,field,pad):
 var camera:Camera3D=stage.camera
 if not is_instance_valid(camera) or not camera.is_inside_tree():return
 var center=field.get_center()
 var safe=field.grow_individual(-pad-145.,-145.,-pad-181.,-135.)
 # Pin the two sightings to their roofs instead of the nominal cruising
 # altitude, which is usually above the top of the chase camera's frame.
 var target:Vector3=s.target
 if s.goal=="tower":target.y=12.
 if s.goal=="bridge":target.y=9.09
 if not camera.is_position_behind(target):
  var mark=field.position+camera.unproject_position(target)*field.size/Vector2(stage.viewport.size)
  var on_plane=not s.cockpit and absf(mark.x-center.x)<120. and mark.y>center.y-8.
  if safe.has_point(mark) and not on_plane:
   _diamond(ui,mark,10.,GOLD)
   return
 # A point behind the camera projects to the opposite side of the screen.
 # Use the aircraft heading, not the lagging chase camera, for turn cues.
 var route=_xz(s.target-s.position)
 var turn=angle_difference(s.heading,atan2(route.x,-route.y))
 if absf(turn)<.12:return
 var dir=Vector2.RIGHT*signf(turn)
 var p=center+dir*(field.size.x*.5-pad-155.)
 ui.draw_circle(p,16.,SEA,true,-1.,true)
 for d in [-4.,3.]:
  var b=p+dir*d
  ui.draw_polyline(PackedVector2Array([b-dir*3.+Vector2.UP*6.,b+dir*3.,b-dir*3.+Vector2.DOWN*6.]),GOLD,2.6,true)

func _diamond(ui,p,r,color):
 var points=PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r,p+Vector2.UP*r])
 ui.draw_polyline(points,INK,4.,true)
 ui.draw_polyline(points,color,2.,true)

func _glide(ui,c,s):
 # Fly towards the diamond: left if the runway is to port, down if
 # currently too high. The central wings stay level even during a bank.
 ui.draw_circle(c,48.,SEA,true,-1.,true)
 ui.draw_circle(c,47.,Color("fff8e779"),false,1.,true)
 for i in [-3,-2,-1,1,2,3]:
  for axis in [Vector2.RIGHT,Vector2.UP]:
   ui.draw_circle(c+axis*i*11.,1.7,Color("fff8e7bc"),true,-1.,true)
 for side in [-1.,1.]:
  var wing=Vector2.RIGHT*side
  ui.draw_line(c+wing*4.,c+wing*15.,PAPER,2.,true)
 ui.draw_line(c,c+Vector2.UP*5.,PAPER,2.,true)
 var error=Vector2(-s.offset,s.glide)
 var color=MINT if error.length()<1. else GOLD
 _diamond(ui,c+(error*3.).limit_length(37.),6.5,color)

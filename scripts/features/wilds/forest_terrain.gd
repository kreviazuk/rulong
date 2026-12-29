extends RefCounted

# Metres on the town grid. The entrance follows the avenue north of the station.
# Geometry, the riding surface, pathfinding and the folded map share this layout.
const GATE=Vector2(104,-83)
const SIGN=Vector2(106.,-117.1)
const STABLE=Vector2(104,-106)
const CENTER=Vector2(92,-137)
const NORTH=-173
const SOUTH=-102
const RIVER=80.
const BRIDGES=[-114.,-157.]
const LOGS=[Vector2(117,-114),Vector2(64,-157)]
const LOG=Vector2(117,-114)
const HOUSE=Rect2(108.,-110.8,7.7,7.65)
const LOOP=[
 Vector2(104,-114),Vector2(121,-114),Vector2(130,-124),Vector2(134,-135),
 Vector2(130,-146),Vector2(116,-157),Vector2(95,-157),Vector2(72,-157),
 Vector2(60,-157),Vector2(52,-143),Vector2(54,-130),Vector2(63,-114),
 Vector2(86,-114),Vector2(104,-114)]
var route=PackedVector2Array()
var shore=PackedVector2Array()
var _west=PackedFloat32Array()
var _east=PackedFloat32Array()
var _blocks={}
var _trees=[]

func _init():
 # Straight approaches on the bridges. Round just the bends of the loop.
 route.append(LOOP[0])
 for i in range(1,LOOP.size()-1):
  var c=LOOP[i]
  var a=c.move_toward(LOOP[i-1],3.9)
  var b=c.move_toward(LOOP[i+1],3.9)
  for j in 5:
   var t=j*.25
   route.append(a.lerp(c,t).lerp(c.lerp(b,t),t))
 route.append(LOOP[-1])
 for z in range(NORTH,SOUTH+1):
  var cut=13.*pow(absf((z+137.5)/35.5),4.)
  _west.append(40.+cut+1.67*sin(z*.23)+1.1*sin(z*.57))
  _east.append(144.-cut+1.28*sin(z*.33)+1.7*cos(z*.19))
  if z%4==0 or z in [NORTH,SOUTH]:shore.append(Vector2(_west[-1],z))
 shore.append_array(PackedVector2Array([Vector2(100,SOUTH),GATE+Vector2.LEFT*2, GATE+Vector2.RIGHT*2,Vector2(108,SOUTH)]))
 for z in range(SOUTH,NORTH-1,-1):
  if z%4==0 or z in [NORTH,SOUTH]:shore.append(Vector2(_east[z-NORTH],z))

func _span(values,z):
 var i=clampi(floori(z)-NORTH,0,values.size()-2)
 return lerpf(values[i],values[i+1],clampf(z-NORTH-i,0.,1.))

func _stream(z):
 var bend=sin((z+114.)*.19)*2.75
 for at in BRIDGES:bend*=smoothstep(4.,11.,absf(z-at))
 return RIVER+bend

func _bank(x,z):
 var width=3.45+.42*sin(.53*z)
 return absf(x-_stream(z))-width

func _mouth(z):
 return 2.12+1.88*smoothstep(89.,102.,-z)

func _in_land(p,pad=0.):
 if p.y>GATE.y+1. or p.y<NORTH+.86+pad:return false
 if p.y>SOUTH-.86-pad:
  return absf(p.x-GATE.x)<_mouth(p.y)-.56-pad
 if p.x<_span(_west,p.y)+1.+pad or p.x>_span(_east,p.y)-1.-pad:return false
 if _bank(p.x,p.y)<.85+pad:
  for z in BRIDGES:
   if absf(p.y-z)<1.73-pad:return true
  return false
 return true

func _cell(p):
 return Vector2i(floori(p.x/6.),floori(p.y/6.))

func _tree(p,r):
 var item=[p,r]
 _trees.append(item)
 var min_cell=_cell(p-Vector2.ONE*(r+.65))
 var max_cell=_cell(p+Vector2.ONE*(r+.65))
 for x in range(min_cell.x,max_cell.x+1):
  for z in range(min_cell.y,max_cell.y+1):
   _blocks.get_or_add(Vector2i(x,z),[]).append(item)

func _clear(p,pad=0.):
 if not _in_land(p,pad) or HOUSE.grow(pad).has_point(p):return false
 if p.distance_squared_to(SIGN)<(.45+pad)*(.45+pad):return false
 for t in _blocks.get(_cell(p),[]):
  if p.distance_squared_to(t[0])<(t[1]+pad)*(t[1]+pad):return false
 return true

func _over_log(p,pad=0.):
 for at in LOGS:
  if absf(at.x-p.x)<.46+pad and absf(at.y-p.y)<2.38+pad:return true
 return false

func contains(p):
 return _clear(p) and not _over_log(p)

# A grid is optional in background previews. Only open cells on the new land.
# Leave both entrance trees to the town's existing obstacle pass.
func open_grid(grid,step):
 var area=Rect2i(Vector2i(36./step,(NORTH+1)/step),Vector2i(110./step,(GATE.y-NORTH)/step)).intersection(grid.region)
 if not area.has_area():return
 for row in range(area.position.y,area.end.y):
  var z=row*step
  var left=GATE.x-_mouth(z) if z>SOUTH-1 else _span(_west,z)
  var right=GATE.x+_mouth(z) if z>SOUTH-1 else _span(_east,z)
  for x in range(maxi(area.position.x,ceili(left/step)),mini(area.end.x,ceili(right/step))):
   var p=Vector2(x*step,z)
   if _clear(p,.21) and not _over_log(p,.21):
    grid.set_point_solid(Vector2i(x,row),false)

func height(p):
 # Flat stable floor, gentle rolling meadow, a high wooded ridge and two
 # flush timber decks where the trail crosses the brook.
 var x=p.x
 var z=p.y
 if z>SOUTH:return .15+.31*smoothstep(84.,102.,-z)
 var ridge=3.64*exp(-p.distance_squared_to(Vector2(59,-143))*.0046)
 ridge+=2.92*exp(-p.distance_squared_to(Vector2(116,-151))*.004)
 var slope=.86+.41*sin(x*.168+z*.047)*cos(z*.21)+.33*sin(z*.144+x*.021)
 var ease=smoothstep(103.,121.,-z)*smoothstep(4.,16.,absf(x-RIVER))
 return .46+ease*(slope+ridge)

func _trail_distance(p):
 var dist=p.distance_squared_to(Vector2(104,clampf(p.y,-114.,-83.)))
 for i in range(1,route.size()):
  var a=route[i-1]
  var b=route[i]
  if absf(p.y-a.y)>5. and absf(p.y-b.y)>5. and (p.y-a.y)*(p.y-b.y)>0.:continue
  var t=Geometry2D.get_closest_point_to_segment(p,a,b)
  dist=minf(dist,p.distance_squared_to(t))
 return sqrt(dist)

func _tint(p):
 var grain=sin(p.x*17.73+p.y*21.577)*.049
 var forest=Color("579c56").lerp(Color("a1c962"),.51+.21*sin(p.y*.65)+.18*sin(p.x*.46)+grain)
 var clay=Color("edbf7e").lerp(Color("d6a160"),.45+.29*cos(p.x*2.2+p.y)+grain)
 var gap=_trail_distance(p)
 if p.y>-113. and p.x>103. and p.x<116.:gap=minf(gap,absf(p.y+106.)*.46)
 var dirt=1.-smoothstep(1.45+grain*4.,2.86+grain*6.,gap)
 var rim=1.-smoothstep(.04,1.02,_bank(p.x,p.y))
 return forest.lerp(clay,dirt).lerp(Color("a6b981"),rim).srgb_to_linear()

func _row_span(z,side):
 if z>SOUTH:return Vector2(104.-_mouth(z),104.+_mouth(z))
 var river=_stream(z)
 var half=3.45+.42*sin(.53*z)
 if side<0:return Vector2(_span(_west,z),river-half)
 return Vector2(river+half,_span(_east,z))

func _patch(surface,side,start,end,count):
 var previous=PackedVector3Array()
 var previous_color=PackedColorArray()
 for z in range(start,end+1):
  var bounds=_row_span(z,side) if side!=0 else Vector2(104.-_mouth(z),104.+_mouth(z))
  var row=PackedVector3Array()
  var tints=PackedColorArray()
  for i in range(count+1):
   var p=Vector2(lerpf(bounds.x,bounds.y,float(i)/count),z)
   row.append(Vector3(p.x,height(p),p.y))
   tints.append(_tint(p))
  if z!=start:
   for i in count:
    _quad(surface,previous[i],previous[i+1],row[i+1],row[i],
     previous_color[i],previous_color[i+1],tints[i+1],tints[i])
   _bank_wall(surface,previous[0],row[0],Vector3.LEFT)
   _bank_wall(surface,row[-1],previous[-1],Vector3.RIGHT)
  if z in [start,end]:
   for i in count:
    if z==start and side==0:continue
    var dir=Vector3.FORWARD if z==start else Vector3.BACK
    _bank_wall(surface,row[i],row[i+1],dir)
  previous=row
  previous_color=tints

func _bank_wall(surface,a,b,dir):
 var aa=a+dir*.58
 var bb=b+dir*.58
 aa.y=-1.4
 bb.y=-1.4
 var upper=Color("9c885b").srgb_to_linear()
 var lower=Color("425c50").srgb_to_linear()
 _quad(surface,a,b,bb,aa,upper,upper,lower,lower)

func _quad(surface,a,b,c,d,ca,cb,cc,cd):
 var axis=(d-a).cross(b-a).normalized()
 if axis.y<0:axis=-axis
 surface.set_normal(axis)
 surface.set_color(ca)
 surface.add_vertex(a)
 surface.set_color(cb)
 surface.add_vertex(b)
 surface.set_color(cc)
 surface.add_vertex(c)
 surface.set_color(ca)
 surface.add_vertex(a)
 surface.set_color(cc)
 surface.add_vertex(c)
 surface.set_color(cd)
 surface.add_vertex(d)

func ground(s,root):
 var surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 _patch(surface,-1,NORTH,SOUTH,43)
 _patch(surface,1,NORTH,SOUTH,64)
 _patch(surface,0,SOUTH,-84,8)
 var ground_mesh=MeshInstance3D.new()
 ground_mesh.name="PineCreekBanks"
 ground_mesh.mesh=surface.commit()
 ground_mesh.material_override=s.mat(2)
 ground_mesh.layers=2
 ground_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 root.add_child(ground_mesh)

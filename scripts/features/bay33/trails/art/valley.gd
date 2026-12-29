extends RefCounted

const Brush=preload("brush.gd")
const Pony=preload("res://scripts/features/lights/models/ranch.gd")
const GOLD="ffcd60"
const WHITE="fff2cb"
const PINE="205456"
const BARK="814837"
const CREAM="ffd498"

var route
var root:Node3D
var quality:int
var rng=RandomNumberGenerator.new()
var ramp:MeshInstance3D
var log_rail:MeshInstance3D
var shimmer:MeshInstance3D
var start_flags:MeshInstance3D
var time_flags:MeshInstance3D

func build(parent,track,detail):
 root=parent
 route=track
 quality=detail
 rng.seed=160333
 var p=Brush.new()
 _road(p)
 _flag_lanes(p)
 _timber(p)
 _crossing(p)
 _signs(p)
 _camp(p)
 _hills(p)
 preload("grove.gd").new().build(root,route,quality)
 p.camera.free()
 p.free()

func _point(s:float,x:float=0.,y:float=0.,branch:int=0)->Vector3:
 var sample=route.sample(s,branch)
 return sample.pos+sample.right*x+Vector3.UP*y

func _strip(p,a,b,left,right,tint:Color,y:=0.):
 var up=Vector3.UP*y
 p.quad(a.pos+a.right*left+up,b.pos+b.right*left+up,b.pos+b.right*right+up,a.pos+a.right*right+up,tint)

# The ends of adjacent strips must share vertices, including where the
# trail narrows onto the bridge. Sample both edges at each station.
func _section(a,side,inside):
 var start=a.pos+a.right*side*(a.width+.15)-Vector3.UP*.008
 var grass=start+a.right*side*(.65 if inside else 8.25)-Vector3.UP*(.16 if inside else .11)
 var edge=grass+a.right*side*(.34 if inside else 1.9)-Vector3.UP*(.42 if inside else .72)
 var bottom=edge+a.right*side*(.29 if inside else 1.8)
 bottom.y=-2.3
 return [start,grass,edge,bottom]

func _road(p):
 var baked=[Color("e6b779"),Color("e5b677"),Color("e4b578"),Color("e1b176")]
 for s in int(route.LENGTH):
  if s>=route.BRIDGE_START and s<route.BRIDGE_END:continue
  var fork=s>=route.SPLIT and s<route.JOIN
  for branch in [-1,1] if fork else [0]:
   var a=route.sample(s,branch)
   var b=route.sample(s+1,branch)
   var mid=(a.pos+b.pos)*.5
   var tint=baked[rng.randi_range(0,3)]
   var wa=a.right*(a.width+.18)
   var wb=b.right*(b.width+.18)
   p.quad(a.pos-wa,b.pos-wb,b.pos+wb,a.pos+wa,tint)
   for side in [-1.,1.]:
    var inside=branch==-side
    var start=_section(a,side,inside)
    var end=_section(b,side,inside)
    var turf=Color("99b55a").lerp(Color("72a051"),.5+.46*sin(s*.23))
    for j in 3:
     var tone=[turf,Color("6f984b"),Color("8d674d")][j]
     var normal=Vector3.UP.lerp(a.right*side,[0.,.48,.91][j]).normalized()
     p.quad(start[j],end[j],end[j+1],start[j+1],tone,normal)
    # Exposed mineral shelves and moss on the banks between the paths.
    if inside and s>165 and s<199:
     var at=start[2]
     if s%4==0:
      var water=at+a.right*side*.58
      p.oval(water.x,-1.43,water.z,.92,.63,.86,"647275")
      p.oval(water.x,-1.359,water.z,1.4,.023,1.18,"85cdd3")
     p.oval(at.x,at.y-.52,at.z,.89,1.04,1.11,["817165","887364","756e5c"][s%3])
     if s%2==1:
      p.oval(at.x,at.y+.21,at.z,.79,.38,.637,"6e9a4c")
    if s==route.BRIDGE_END or s+1==route.BRIDGE_START:
     var rim=start if s==route.BRIDGE_END else end
     var bank=a if s==route.BRIDGE_END else b
     var from=bank.pos
     var down=Vector3.DOWN*3.
     var normal=Vector3.FORWARD if s==route.BRIDGE_END else Vector3.BACK
     for to in rim:
      p.quad(from,to,to+down,from+down,Color("755a45"),normal)
      from=to
    var up=Vector3.UP*.004
    var outside_a=a.pos+wa*side+up
    var outside_b=b.pos+wb*side+up
    p.quad(outside_a,outside_b,outside_b-b.right*side*.16,outside_a-a.right*side*.16,Color("b68455"))
    var lane=side*(a.width+b.width)*.5
    if not inside or (s>=166 and s<=198):
     _strip(p,a,b,lane*.37,lane*.37+side*.14,Color("d49c67"),.005)
     if s%3==1:_strip(p,a,b,lane*.92,lane*.92+side*.054,Color("fff1c8"),.007)
    if quality>0:
     for i in 2:
      var chip=mid+a.right*side*rng.randf_range(.2,a.width)
      p.b(chip.x,chip.y+.007,chip.z,.08+rng.randf()*.147,.014,.045,"c78c56",0,s*147.)
 var surface=p.put(root)
 var material=p.mat.duplicate()
 material.cull_mode=BaseMaterial3D.CULL_DISABLED
 surface.material_override=material

# A single batch for the timed pony lap. The target stripe on each
# branch has the exact width and offset checked by the stopwatch.
func _flag_lanes(p):
 for i in route.FLAGS.size():
  var s=route.FLAGS[i]
  for branch in [-1,1] if s>route.SPLIT and s<route.JOIN else [0]:
   var side=route.flag_side(i,branch)
   var x=route.FLAG_X*side
   var a=route.sample(s-.29,branch)
   var b=route.sample(s+.29,branch)
   _strip(p,a,b,x-route.FLAG_RADIUS,x+route.FLAG_RADIUS,Color(PINE),.047)
   _strip(p,route.sample(s-.17,branch),route.sample(s+.17,branch),
    x-route.FLAG_RADIUS+.06,x+route.FLAG_RADIUS-.06,Color(GOLD),.062)
   for dir in [-1,1]:
    for j in 4:
     var start=s-4.8+1.13*j
     p.plank(_point(start,x+dir*.44,.044,branch),_point(start+.35,x,.044,branch),.127,.025,WHITE)
   var anchor=_point(s,side*2.85,0.,branch)
   p.rod(anchor-Vector3.UP*.18,anchor+Vector3.UP*2.35,.053,PINE)
   p.oval(anchor.x,anchor.y+2.38,anchor.z,.09,.09,.09,GOLD)
   var aft=-route.sample(s,branch).right*side
   for j in 6:
    var centre=anchor+Vector3.UP*1.92+aft*(.075+j*.13)
    p.plank(centre-aft*.073,centre+aft*.073,.046,.704-j*.104,PINE if j==1 else GOLD)
 time_flags=p.put(root)
 time_flags.visible=false

func _timber(p):
 var at=route.sample(route.LOG)
 var basis=Basis(at.right,at.right.cross(at.forward),-at.forward)
 p.tube(0,.261,0,.228,5.42,"955236",90)
 for side in [-1.,1.]:
  p.tube(side*2.718,.261,0,.186,.014,CREAM,90)
  p.tube(side*2.73,.261,0,.102,.018,"ce8b47",90)
  for band in [.58,1.91]:
   p.tube(side*band,.261,0,.233,.15,WHITE,90)
   p.tube(side*(band+.15),.261,0,.233,.15,"ec6640",90)
 log_rail=p.put(root,at.pos)
 log_rail.basis=basis
 for side in [-1.,1.]:
  for j in 8:
   var along=(j+.5)*1.32/8.
   var height=.491*(1.-along/1.32)
   p.b(0,height-.04,side*along,5.39,.08,.175,["c57737","df9e50","e6ad67"][j%3],0,0,side*20.4)
   for x in [-2.3,2.3]:
    p.b(x,height+.008,side*along,.155,.015,.175,WHITE,0,0,side*20.4)
  p.b(0,.213,side*.35,5.13,.38,.72,BARK)
 ramp=p.put(root,at.pos)
 ramp.basis=basis
 for side in [-1.,1.]:
  for j in 4:
   var s=route.LOG-5.+j
   p.plank(_point(s,.46*side,.022),_point(s+.27,0.,.022),.128,.027,WHITE)

func _crossing(p):
 var center=_point((route.BRIDGE_START+route.BRIDGE_END)*.5)
 var z=center.z
 for plank in 64:
  p.b(center.x,.314,z-10.+(plank+.5)*.3125,4.136,.172,.305,["c18350","d39057","e8aa69","dda263"][plank%4])
  for side in [-1.,1.]:
   if plank%2==0:p.tube(center.x+side*1.543,.404,z-10.+(plank+.5)*.3125,.031,.012,BARK)
 for side in [-1.,1.]:
  var x=center.x+1.951*side
  p.b(x,.123,z,.191,.41,20.5,BARK)
  p.b(x,.495,z,.142,.188,20.14,"99573d")
  p.b(x,.84,z,.064,.069,20.14,"e4bc80")
  p.b(x,1.235,z,.139,.113,20.14,"a5603b")
  for j in range(-10,11,2):
   p.b(x,.05,z+j,.193,2.64,.19,"865034")
   p.b(x,1.345,z+j,.222,.094,.222,CREAM)
   p.b(x,1.406,z+j,.213,.028,.213,PINE)
   if j%5==0:p.oval(x,1.49,z+j,.077,.093,.077,GOLD)
 p.put(root)
 p.b(22,-1.45,0,298,.179,294,"409ca9")
 for side in [-1.,1.]:
  for i in range(-11,12):
   if absi(i)<=2:continue
   var x=center.x+i
   var y=rng.randf_range(-1.,-.63)
   var bank=z+side*rng.randf_range(9.35,10.2)
   p.oval(x,y,bank,1.35,1.09,1.135,["776557","827367","69736a"][absi(i)%3])
   if i%2==0:p.oval(x,y+.99,bank+.32*side,1.3,.32,1.07,"70a247")
   if i%3==0:
    for j in 3:
     p.oval(x+j*.13,y+.71,bank-.61*side,.066,.6,.063,"94b74d",j*21-17.)
     p.oval(x+j*.13,y+1.19,bank-.61*side,.055,.14,.057,"ae662f")
 # A narrow waterfall enters the pool beyond the bridge.
 for i in 30:
  var x=rng.randf_range(12.,35.)
  p.oval(x,.1+rng.randf(),z+rng.randf_range(-4.,4.),3.6,3.5,2.5,["657578","758483","566369"][i%3])
  p.oval(x,3.34+rng.randf(),z+rng.randf_range(-2.,2.),2.98,1.08,2.14,"74aa54")
 for j in 12:
  p.b(37.6+.26*sin(j),.923,z-3.6+j*.63,.31,4.84,.7,["b1ecf1","8adbe5","6cccd9"][j%3])
  p.oval(38.,-1.282,z-3.6+j*.63,1.3,.36,.702,"ecfff6")
 for j in 65:
  var x=rng.randf_range(38.,92.)
  var sign_x=1 if j%2 else -1
  var off=rng.randf_range(6.2,10.9)*sign_x
  p.oval(x,-1.25,z+off,1.21,.3+.8*rng.randf(),.76,"7c8981")
 p.put(root)
 for j in 130:
  p.oval(rng.randf_range(36.,74.),-1.347,z+rng.randf_range(-9.,9.),.24+.92*rng.randf(),.008,.059,"95e2dc")
 shimmer=p.put(root)

func _sign(p,s,x,caption,branch=0,arrow=0):
 var at=route.sample(s,branch)
 var basis=Basis(at.right,Vector3.UP,at.right.cross(Vector3.UP))
 var origin=at.pos+at.right*x
 var size_x=maxf(.86,caption.length()*.166)
 var paint=PINE if arrow<=0 else "217a88"
 p.b(0,1.,0,.14,2.,.142,BARK)
 p.b(0,1.73,0,size_x+.24,.584,.114,"995431")
 p.b(0,1.73,.062,size_x+.14,.486,.026,paint)
 for side in [-1.,1.]:
  p.oval(side*size_x*.5,1.91,.084,.026,.026,.018,GOLD)
  p.oval(side*size_x*.5,1.55,.084,.026,.026,.018,GOLD)
 if arrow!=0:
  for side in [-1.,1.]:
   p.b(arrow*(size_x*.5+.26),1.73+.103*side,0.,.327,.145,.09,GOLD,-side*arrow*43.)
 var board=p.put(root,origin)
 board.basis=basis
 var label=Label3D.new()
 label.text=caption
 label.font_size=56
 label.outline_size=0
 label.pixel_size=.0046
 label.modulate=Color(WHITE)
 label.position=Vector3(0,1.73,.086)
 label.double_sided=false
 board.add_child(label)

func _signs(p):
 _sign(p,16,-3.31,"Pine Trail")
 _sign(p,32,3.2,"Log")
 _sign(p,62,-3.3,"Downhill")
 _sign(p,97,3.03,"Bridge")
 _sign(p,152,-3.2,"Ridge",0,-1)
 _sign(p,152,3.2,"Creek",0,1)
 _sign(p,222,3.4,"Camp")
 for i in range(77,93,3):
  var a=route.sample(i)
  var at=a.pos-a.right*3.
  p.b(at.x,at.y+.6,at.z,.09,1.21,.09,BARK)
  var yaw=rad_to_deg(atan2(-a.forward.x,-a.forward.z))
  p.b(at.x,at.y+1.07,at.z,.643,.673,.083,PINE,0,yaw)
  var pos=at-a.forward*.054
  for side in [-1.,1.]:p.b(pos.x,pos.y+1.07+.093*side,pos.z,.339,.097,.036,GOLD,-side*40,yaw)
 p.put(root)
 for s in route.CHECKPOINTS:
  for side in [-1.,1.]:
   var base=_point(s,side*(route.sample(s).width+.295))
   p.tube(base.x,base.y+.71,base.z,.065,1.53,"845346")
   p.tube(base.x,base.y+1.36,base.z,.07,.135,WHITE)
   p.oval(base.x,base.y+1.52,base.z,.1,.104,.107,GOLD)
   var f=route.sample(s).forward
   for j in 4:
    var flag=base+f*(.07+j*.122)
    p.b(flag.x,flag.y+1.218,flag.z,.048,.376-j*.076,.137,"eb604b" if j!=1 else WHITE,0,rad_to_deg(atan2(f.x,f.z)))
  if s==0.:start_flags=p.put(root)
 for i in 16:
  for j in 2:
   p.b((i-7.5)*.325,2.603,j*.3,.325,.012,.3,WHITE if (i+j)%2 else PINE)
 p.put(root)

func _camp(p):
 Pony.barn(p)
 var barn=p.put(root,Vector3(-7.,2.53,-6.3))
 barn.rotation.y=PI*.44
 barn.scale=Vector3.ONE*1.57
 for side in [-1.,1.]:
  for z in [-10.,-8.,-6.,-4.,-2.,0.,2.,4.,6.,8.,10.]:
   p.b(side*3.91,3.04,z,.157,1.092,.157,"995d3b")
   p.b(side*3.91,3.556,z,.185,.104,.185,WHITE)
  for height in [2.892,3.316]:
   p.b(side*3.91,height,0.,.1,.12,20.,CREAM)
  for i in 4:
   var x=side*(4.58+.4*i)
   p.tube(x,3.,5.+i*.3,.518,.84,"dba047")
   p.tube(x,3.19,5.+i*.3,.526,.053,"946649")
 p.put(root)

func _hills(p):
 # Distant ridges stay outside the road envelope. All trunks intersect
 # their own hill, even at the lowest quality.
 var cone=CylinderMesh.new()
 cone.top_radius=.07
 cone.bottom_radius=1.15
 cone.radial_segments=7
 cone.height=3.9
 cone.rings=0
 var shape=p.shapes.size()
 p.shapes.append(cone.surface_get_arrays(0))
 for i in 42:
  var theta=i*TAU/42.
  var ray=Vector3(cos(theta),0,sin(theta))
  var near=ray*rng.randf_range(74.,82.)+Vector3.RIGHT*26.
  var high=rng.randf_range(9.,18.)
  p.oval(near.x,-3.,near.z,17.,high,17.,["579151","68975c","519a68"][i%3])
  for j in (2 if quality==0 else 5):
   var offset=Vector3(rng.randf_range(-7.,7.),0.,rng.randf_range(-7.,7.))
   var pos=near+offset
   pos.y=high*sqrt(1.-offset.length_squared()/289.)-3.9
   var size=rng.randf_range(1.,1.73)
   p.stamp(shape,pos+Vector3.UP*1.9*size,Vector3.ONE*size,["376f53","428061"][j%2],Vector3.ZERO)
  var far=ray*rng.randf_range(98.,121.)+Vector3.RIGHT*26.
  p.oval(far.x,-5.,far.z,24.,rng.randf_range(19.,41.),28.,["739fa3","638d90","6b939d"][i%3])
  if i%3==0:
   p.oval(far.x,26.+sin(i)*8.,far.z,11.,2.555,8.,"fffbea")
   p.oval(far.x+4.,28.+sin(i)*8.,far.z,6.,3.,6.,"fffbea")
 p.put(root).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

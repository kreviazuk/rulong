extends "res://scripts/features/lights/live_stage.gd"

const GOLD="e2b86d"
const IVORY="ffecca"
const GREEN="209070"
const RED="dd4338"
const BLACK="182632"
const S=.0089

func _piece(p,lo,hi,start,end,tone,z):
 # Flat sisal facets sit between raised lengths of wire. Use the same mm
 # radii as the scoring routine, with +Y at the top of the physical board.
 var col=Color(tone).srgb_to_linear()
 var base=p.vertices.size()
 for a in [start,end]:
  for r in [lo,hi]:
   p.vertices.append(Vector3(sin(a)*r*S,cos(a)*r*S,z))
   p.normals.append(Vector3.BACK)
   p.colors.append(col)
 for j in [0,1,2,2,1,3]:p.indices.append(base+j)

func _dart(p,tone,trim):
 p.tube(0,.258,0,.014,.516,"b7c4cf")
 p.tube(0,.176,0,.034,.202,GOLD)
 for i in 5:p.tube(0,.092+i*.039,0,.036,.009,BLACK)
 p.tube(0,.325,0,.018,.117,trim)
 for a in [0,90]:
  p.b(0,.48,0,.206,.14,.013,tone,0,a)
  p.b(0,.556,0,.211,.023,.014,trim,0,a)
  p.b(0,.391,0,.129,.056,.012,trim,0,a)
 p.tube(0,.487,0,.013,.172,IVORY)

func build(b):
 ortho(3.84,Vector3(0,0,9.))
 var p=painter()
 for i in 23:
  var x=(i-11)*.219
  p.b(x,0,-.34,.215,4.,.14,["22565a","24595b","25595f"][i%3])
 for side in [-1,1]:
  p.b(2.338*side,0,-.24,.053,3.63,.046,GOLD)
  p.b(0,1.82*side,-.24,4.722,.051,.049,GOLD)
  for y in [-1,1]:p.oval(2.17*side,1.65*y,-.19,.059,.059,.058,GOLD)
 var original=p.shapes[1]
 var cylinder=CylinderMesh.new()
 cylinder.height=1.
 cylinder.top_radius=1.
 cylinder.bottom_radius=1.
 cylinder.radial_segments=96
 cylinder.rings=0
 p.shapes[1]=cylinder.surface_get_arrays(0)
 for part in [[1.856,-.206,"64382b"],[1.83,-.139,GOLD],[1.797,-.08,"132737"]]:
  p.tube(0,0,part[1],part[0],.084,part[2],0,90)
 p.shapes[1]=original
 var bands=[b.Art.BULL,b.Art.GREEN,b.Art.TRIPLE,b.Art.TRIPLE_OUT,b.Art.DOUBLE,b.Art.OUTER]
 for i in 20:
  var a=(i-.5)*TAU/20.
  for k in 8:
   var start=a+k*TAU/160.
   var end=start+TAU/160.
   var lo=0.
   for j in bands.size():
    var hi=bands[j]
    var tone=RED if j==0 else (GREEN if j==1 else (BLACK if i%2==0 else IVORY))
    if j in [3,5]:tone=RED if i%2==0 else GREEN
    _piece(p,lo,hi,start,end,tone,.006)
    _piece(p,hi-.6,hi+.6,start,end,"ecd3a4",.014)
    lo=hi
  var mid=(bands[1]+bands[5])*.5*S
  p.tube(sin(a)*mid,cos(a)*mid,.018,.0056,(bands[5]-bands[1])*S,"dfc294",-rad_to_deg(a))
 p.mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 put("target",p)
 _dart(p,"ffbd27","c86c15")
 put(0,p)
 _dart(p,"64dbfc","1c79bb")
 put(1,p)
 for i in range(2,6):copy(i,i%2)
 finish(p)
 for child in room.get_children():
  if child is DirectionalLight3D:
   child.light_energy=.69
   child.rotation_degrees=Vector3(-32.,-21.,0)
   child.shadow_enabled=true
   child.shadow_opacity=.47
   child.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
   child.directional_shadow_max_distance=12.

func draw(g,b):
 if not host:mount(g)
 if begin("darts",Rect2(20,63,492,384),"1c454f"):build(b)
 var airborne=b.phase in [b.PLAYER,b.RIVAL]
 for i in 6:
  var dart=nodes[i]
  var flying=airborne and i==b.hits.size()
  dart.visible=i<b.hits.size() or flying
  if not dart.visible:continue
  var spot=b.target if flying else b.hits[i]
  var side=-1. if i%2==0 else 1.
  var tip=Vector3(spot.x*S,-spot.y*S,.023)
  var t=clampf(b.clock/b.AIR_TIME,0.,1.) if flying else 1.
  var base=Vector3(-side*2.09,-1.31,4.9)
  dart.position=base.lerp(tip,t)+Vector3.UP*(1.94*t*(1.-t))
  dart.rotation=Vector3(.68,-side*.31,side*(.42+i*.037))
  dart.scale=Vector3.ONE*lerpf(1.48,.94,t)
  if not flying and (b.pointer!=-1 or i<b.hits.size()-1):dart.scale*=.54
 g.ui.draw_texture_rect(view.get_texture(),Rect2(g.origin+rect.position,rect.size),false)
 view.render_target_update_mode=SubViewport.UPDATE_ONCE

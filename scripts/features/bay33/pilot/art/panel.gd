extends RefCounted

# Camera-local trainer cockpit. Each independently moving part is one
# coloured mesh. The panel stays legible under both daylight and night light.
const NIGHT=Color("10212e")
const DASH=Color("234752")
const TRIM=Color("619793")
const IVORY=Color("fff1cc")
const BRASS=Color("e8a952")
const CORAL=Color("ff6949")
const MINT=Color("81ebbf")
const GLASS=Color("70c2e8")
const UP=Vector3.UP
const FRONT=Vector3.BACK
const RIGHT=Vector3.RIGHT
const ZERO=Vector3.ZERO
const ARC=PI*.76
const LEFT_DIAL=Vector3(-177,1,0)
const RIGHT_DIAL=Vector3(177,1,0)
const HALF_VIEW=.56577 # tan(59 degrees / 2), vertical FOV
var _root:Node3D
var _dash:Node3D
var _frame:MeshInstance3D
var _ball:MeshInstance3D
var _speed:MeshInstance3D
var _height:MeshInstance3D
var _yoke:MeshInstance3D
var _power:MeshInstance3D
var _paint=StandardMaterial3D.new()
var _surface=SurfaceTool.new()

func build(camera:Camera3D):
 _root=Node3D.new()
 _root.name="InstrumentPanel"
 _root.visible=false
 camera.add_child(_root)
 _dash=null

func _assemble():
 _paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 _paint.vertex_color_use_as_albedo=true
 _paint.vertex_color_is_srgb=true
 _paint.cull_mode=BaseMaterial3D.CULL_DISABLED
 _dash=Node3D.new()
 _dash.name="Dashboard"
 _root.add_child(_dash)
 _surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 _windscreen()
 _frame=_finish(_root,"Windshield")
 _housing()
 _dial(LEFT_DIAL,true)
 _dial(RIGHT_DIAL,false)
 _attitude()
 _finish(_dash,"Console")
 _globe()
 _ball=_finish(_dash,"ArtificialHorizon")
 _speed=_needle(LEFT_DIAL,"Airspeed")
 _height=_needle(RIGHT_DIAL,"Altimeter")
 _wheel()
 _yoke=_finish(_dash,"ControlYoke")
 _disc(ZERO,15.,CORAL)
 _disc(UP*3.+FRONT,11.,Color("ffae72"))
 _power=_finish(_dash,"Throttle")
 _surface.clear()

func update(s):
 _root.visible=s.cockpit
 if not s.cockpit:return
 if not _dash:_assemble()
 var size=_root.get_viewport().size
 var aspect=float(size.x)/size.y
 # Keep round faces round. Move the entire cluster lower on 4:3 while
 # extending just the windshield struts out to the new edge of the lens.
 var k=minf(1.,aspect/2.07)
 var y=-HALF_VIEW+.155*k
 _dash.position=Vector3(0,y,-1.)*.62
 _dash.rotation.x=atan(y)
 _dash.scale=Vector3.ONE*.00062*k
 _frame.scale=Vector3(aspect,1.,1.)*.00078
 _frame.position.z=-.78
 _ball.basis=Basis(FRONT,s.bank)*Basis(RIGHT,s.pitch)
 _speed.rotation.z=lerpf(ARC,-ARC,clampf(s.speed/24.,0.,1.))
 _height.rotation.z=lerpf(ARC,-ARC,clampf((s.position.y-.184)/90.,0.,1.))
 _power.position=Vector3(302.,lerpf(-90.,20.,s.throttle),23.)
 _yoke.rotation.z=-s.stick.x*.31
 _yoke.position=Vector3(0,-103.+s.stick.y*7.,97.+s.stick.y*23.)

func _finish(parent,label):
 var part=MeshInstance3D.new()
 part.name=label
 part.mesh=_surface.commit()
 part.material_override=_paint
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 part.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
 parent.add_child(part)
 _surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 return part

func _tri(a,b,c,tint):
 _surface.set_color(tint)
 _surface.add_vertex(a)
 _surface.add_vertex(b)
 _surface.add_vertex(c)

func _quad(a,b,c,d,tint):
 _tri(a,b,c,tint)
 _tri(a,c,d,tint)

# Painted gradients are baked into the same static batch as the dials.
func _shade(a,b,c,d,top,bottom):
 for edge in [a,b,c,a,c,d]:
  _surface.set_color(top if edge==a or edge==b else bottom)
  _surface.add_vertex(edge)

func _bar(a,b,width,tint):
 var off=FRONT.cross(b-a).normalized()*width*.5
 _quad(a+off,b+off,b-off,a-off,tint)

func _rad(angle):
 return Vector3(sin(angle),cos(angle),0.)

func _arc(c,r1,r2,start,end,ink,steps=48,rise=0.):
 var v=_rad(start)
 for j in steps:
  var w=_rad(lerpf(start,end,float(j+1)/steps))
  var color=ink if rise==0. else ink.darkened((1.-v.y)*.175)
  if r1==0.:_tri(c,c+v*r2,c+w*r2,color)
  else:_quad(c+v*r1,c+w*r1,c+w*r2+FRONT*rise,c+v*r2+FRONT*rise,color)
  v=w

func _disc(c,r,ink):
 _arc(c,0.,r,0.,TAU,ink,16 if r<18. else 48)

func _stud(p):
 _disc(p,5.,NIGHT)
 _disc(p+FRONT,4.,IVORY)
 _bar(p+FRONT*2.-Vector3(2,2,0),p+FRONT*2.+Vector3(2,2,0),1.8,DASH)

func _windscreen():
 # Tapered posts mirror the ivory and sea-green trim on the Skipper.
 for side in [-1.,1.]:
  var a=Vector3(side*610,-290,0)
  var b=Vector3(side*428,587,0)
  _bar(a,b,28.,NIGHT)
  _bar(a+FRONT,b+FRONT,23.,TRIM)
  _bar(a+FRONT*2.,b+FRONT*2.,17.,DASH)
  var rim=Vector3(side*11,0,3)
  _bar(a-rim+FRONT*6.,b-rim+FRONT*6.,2.5,IVORY)
  for t in [.34,.39,.76,.81]:
   _stud(a.lerp(b,t)+FRONT*5.)
  var foot=Vector3(side*211,-506,0)
  var edge=Vector3(side*620,-341,0)
  _shade(foot,edge,edge-UP*128.,foot-UP*128.,Color("416974"),DASH)
  _quad(foot-UP*128.,edge-UP*128.,edge-UP*260.,foot-UP*260.,NIGHT)
  _bar(foot-UP*24.+FRONT,edge-UP*24.+FRONT,6.,NIGHT)
  _bar(foot-UP*31.+FRONT,edge-UP*31.+FRONT,3.,TRIM)
  _bar(foot+FRONT*2.,edge+FRONT*2.,16.,TRIM)
  _bar(foot+FRONT*4.,edge+FRONT*4.,8.,IVORY)

func _housing():
 # Rolled coaming, recessed fascia and a thin brass piping along the lip.
 for i in 48:
  var a=Vector3(-620.+i*1240./48.,0,0)
  var b=a+RIGHT*(1240./48.)
  a.y=121.-pow(absf(a.x)/620.,2.)*164.
  b.y=121.-pow(absf(b.x)/620.,2.)*164.
  var lip=UP*7.+FRONT*12.
  var base=FRONT*17.-UP*12.
  _shade(a,b,b-UP*250.,a-UP*250.,Color("486575"),Color("193442"))
  _quad(a-UP*250.,b-UP*250.,b-UP*360.,a-UP*360.,NIGHT)
  _quad(a+lip,b+lip,b+UP*2.-FRONT*47.,a+UP*2.-FRONT*47.,TRIM)
  _shade(a+lip,b+lip,b+base,a+base,Color("516772"),NIGHT)
  _quad(a+base,b+base,b+base-UP*4.,a+base-UP*4.,BRASS)
 for side in [-1.,1.]:
  for dx in [95.,278.,345.]:
   _stud(Vector3(side*dx,98.-dx*.16,3))
  for j in 4:
   var vent=Vector3(side*388.,5.-j*15.,4.)
   var end=vent+RIGHT*side*(60.+j*8.)
   _bar(vent,end,9.,NIGHT)
   _bar(vent-UP*4.+FRONT,end-UP*4.+FRONT,2.,TRIM)
  _stud(Vector3(side*360.,-71.,4.))
 var rail=Vector3(302,-90,5)
 _bar(rail,rail+UP*110.,14.,NIGHT)
 for n in 6:
  var p=rail+UP*n*22.+RIGHT*13.
  _bar(p,p+RIGHT*(12. if n in [0,5] else 6.),3.,IVORY)
 for i in 3:
  var p=Vector3(-308,-8.-i*37.,5.)
  _disc(p,14.,NIGHT)
  _disc(p+FRONT*2.,10.,[MINT,BRASS,IVORY][i])
  _disc(p+UP*3.+FRONT*3.,4.,IVORY)

func _rim(c,r):
 _arc(c,r+5.,r+14.,0.,TAU,NIGHT,48,-7.)
 _arc(c+FRONT*11.,r,r+7.,0.,TAU,BRASS,48,-7.)
 _arc(c+FRONT*12.,r-5.,r,0.,TAU,IVORY,48,-2.)

func _dial(c,airspeed):
 _disc(c+FRONT*3.,81.,NIGHT)
 _rim(c,72.)
 var face=c+FRONT*9.
 var units=24 if airspeed else 18
 for i in units+1:
  var v=_rad(lerpf(-ARC,ARC,float(i)/units))
  var major=i%3==0
  _bar(face+v*(45. if major else 54.),face+v*61.,4. if major else 2.3,IVORY)
 if airspeed:
  _arc(face,61.,66.,-ARC,-ARC*.34,CORAL,14)
  _arc(face,61.,66.,-ARC*.25,ARC*.21,MINT,14)
 else:
  _arc(face,61.,66.,-ARC*.29,-ARC*.11,MINT,10)
 # Wing and chevron pictograms distinguish speed from altitude.
 for side in [-1.,1.]:
  var a=face-UP*35.
  var b=a+Vector3(13.*side,-6.,0)
  _bar(a,b,4.,TRIM)
  if airspeed:_bar(b,b+RIGHT*side*13.,4.,TRIM)
  else:_bar(a-UP*10.,b-UP*10.,4.,TRIM)

func _needle(c,label):
 _tri(Vector3(-5,-15,0),Vector3(5,-15,0),UP*56.,CORAL)
 _bar(UP*32.+FRONT,UP*54.+FRONT,3.,IVORY)
 _disc(FRONT*2.,9.,BRASS)
 _disc(FRONT*3.,5.,IVORY)
 var part=_finish(_dash,label)
 part.position=c+FRONT*18.
 return part

func _attitude():
 _disc(FRONT,94.,NIGHT)
 _rim(ZERO,85.)
 for k in range(-4,5):
  var v=_rad(k*PI/12.)
  _bar(v*69.+FRONT*13.,v*77.+FRONT*13.,3.,IVORY)
 for side in [-1.,1.]:
  var v=RIGHT*side
  var p=FRONT*72.+v*16.
  _bar(p,p+v*25.,5.,BRASS)
  _bar(p,p-UP*8.,5.,BRASS)
 _disc(FRONT*72.,4.,BRASS)

func _globe():
 # A physical horizon ball, with the sky/earth join at its equator.
 for j in 24:
  var a=PI*(float(j)/24.-.5)
  var b=a+PI/24.
  var ink=GLASS if j>=12 else Color("ba6a42")
  ink=ink.darkened(.24*absf(sin(a)))
  for i in 24:
   var u=_rad(i*TAU/24.).rotated(RIGHT,PI*.5)
   var v=u.rotated(UP,TAU/24.)
   _quad((UP*sin(a)+u*cos(a))*66.,(UP*sin(b)+u*cos(b))*66.,
    (UP*sin(b)+v*cos(b))*66.,(UP*sin(a)+v*cos(a))*66.,ink)
 for j in range(-2,3):
  var y=j*14.
  var w=61. if j==0 else (16. if absi(j)==1 else 24.)
  for i in 20:
   var x=lerpf(-w,w,float(i)/20.)
   var t=x+w*.1
   _bar(Vector3(x,y,sqrt(67.*67.-x*x-y*y)),Vector3(t,y,sqrt(67.*67.-t*t-y*y)),3.,IVORY)

func _wheel():
 for side in [-1.,1.]:
  var elbow=Vector3(side*77,3,0)
  var grip=elbow+Vector3(side*13,53,10)
  _bar(ZERO,elbow,25.,NIGHT)
  _bar(FRONT*2.,elbow+FRONT*2.,15.,TRIM)
  _bar(elbow+FRONT*3.,grip+FRONT*3.,28.,NIGHT)
  _disc(elbow+FRONT*4.,14.,NIGHT)
  _disc(grip+FRONT*4.,14.,NIGHT)
  _bar(elbow+FRONT*5.,grip+FRONT*5.,19.,Color("88462f"))
  _bar(elbow+FRONT*6.-RIGHT*6.,grip+FRONT*6.-RIGHT*6.,4.,Color("cf885b"))
  _disc(grip+FRONT*7.,9.,CORAL if side<0. else IVORY)
 _disc(FRONT*4.,28.,NIGHT)
 _disc(FRONT*5.,23.,BRASS)
 _disc(FRONT*6.,19.,DASH)
 var nose=FRONT*7.+UP*12.
 _bar(nose,nose-UP*24.,5.,IVORY)
 for side in [-1.,1.]:
  _bar(nose-UP*7.,nose-UP*13.+RIGHT*side*13.,4.,IVORY)
  _bar(nose-UP*19.,nose-UP*22.+RIGHT*side*6.,3.,IVORY)

extends RefCounted

# The cabinet and the home use exactly the same toy, with its origin at
# the soles. Bake the seams, highlights and scarf into a single draw call.
const Painter=preload("res://scripts/features/decor_room.gd")
const FUR="f88032"
const CREAM="fff2d5"
const DARK="3d2732"
const SCARF="0e998b"

static func fox():
 var p=Painter.new()
 p._primitives()
 var ball=SphereMesh.new()
 ball.radius=1.
 ball.height=2.
 ball.radial_segments=18
 ball.rings=10
 p.shapes[2]=ball.surface_get_arrays(0)
 var ear=CylinderMesh.new()
 ear.radial_segments=16
 ear.rings=0
 ear.top_radius=.16
 ear.bottom_radius=1.
 ear.height=1.
 p.shapes.append(ear.surface_get_arrays(0))
 p.oval(.225,.23,-.151,.134,.248,.125,FUR,-36)
 p.oval(.35,.409,-.15,.092,.114,.094,CREAM,-26)
 p.oval(0,.253,0,.238,.246,.207,FUR)
 p.oval(0,.247,.102,.172,.194,.129,CREAM)
 for k in [-1.,1.]:
  p.oval(.143*k,.102,.142,.119,.106,.142,"ba492c",0,k*8)
  p.oval(.143*k,.104,.247,.078,.062,.04,"ffd0a6")
  p.oval(.207*k,.265,.109,.073,.133,.085,FUR,-k*21)
  p.oval(.172*k,.199,.153,.068,.077,.077,"993c28")
  p.stamp(4,Vector3(.245*k,.853,-.008),Vector3(.128,.27,.109),FUR,Vector3(-8,0,-k*19))
  p.stamp(4,Vector3(.246*k,.842,.035),Vector3(.085,.198,.088),"ae472c",Vector3(-8,0,-k*19))
 p.oval(0,.407,0,.265,.079,.236,SCARF)
 p.oval(-.093,.331,.217,.058,.116,.03,SCARF,-32)
 p.oval(-.068,.388,.217,.049,.046,.044,"ffc34c")
 p.oval(0,.65,0,.353,.265,.292,FUR)
 for k in [-1.,1.]:
  p.oval(.167*k,.576,.105,.194,.127,.157,CREAM,k*17)
  p.oval(.135*k,.665,.266,.041,.057,.03,DARK,k*3)
  p.oval(.135*k-.012,.685,.294,.014,.017,.007,"ffffff")
  p.oval(.21*k,.599,.254,.045,.023,.014,"fb9d81",k*6)
  p.oval(.139*k,.748,.212,.042,.014,.02,CREAM,-k*12)
  p.oval(.06*k,.53,.258,.093,.063,.058,CREAM)
  p.oval(.021*k,.546,.313,.027,.007,.006,DARK,k*13)
 p.oval(0,.578,.294,.118,.072,.063,CREAM)
 p.oval(0,.591,.354,.042,.026,.023,DARK)
 p.oval(-.009,.602,.373,.01,.004,.004,"fff8e7")
 var toy=MeshInstance3D.new()
 toy.mesh=p._mesh()
 p.camera.free()
 p.free()
 return toy

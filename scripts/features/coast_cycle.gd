extends Node3D

# Shared with art/bicycle.py --coast. The original parked bike faces +Z,
# while Alex and the two moving pedals below face -Z.
const HUB=Vector3(0.,.247,-.189)
const CRANK=.056
const RADIUS=.266
const WIDTH=.133
const GRIP=Vector3(.268,.956,-.350)
var wheels:Array[MeshInstance3D]=[]
var arms:Array[MeshInstance3D]=[]
var pedals:Array[MeshInstance3D]=[]
var roll:=0.

func _piece(mesh:Mesh,material:Material)->MeshInstance3D:
 var part:=MeshInstance3D.new()
 part.mesh=mesh
 part.material_override=material
 add_child(part)
 return part

func build(stage):
 name="City bike"
 stage.add_child(self)
 # Never use stage.model here, as it registers parked bikes as obstacles.
 _piece(stage.mesh_for("rider_frame"),stage.mat(0)).rotation.y=PI
 for z in [.46,-.55]:
  var wheel:=_piece(stage.mesh_for("wheel"),stage.mat(0))
  wheel.position=Vector3(0,RADIUS,z)
  wheels.append(wheel)
 var bar:=BoxMesh.new()
 bar.size=Vector3(.023,CRANK,.023)
 var pedal:=BoxMesh.new()
 pedal.size=Vector3(.116,.034,.084)
 for i in 2:
  arms.append(_piece(bar,stage.pigment("b2c9c3")))
  pedals.append(_piece(pedal,stage.pigment("242d3d")))

func advance(rider:Node3D,distance:float):
 transform=rider.transform
 # Three wheel turns per crank turn. Coasting to a stop freezes both feet.
 roll=fposmod(roll-distance/RADIUS,TAU*3.)
 for wheel in wheels:wheel.rotation.x=roll
 for i in 2:
  var side:=-1. if i==0 else 1.
  var phase:=roll/3.+i*PI
  var offset:=Vector3.UP.rotated(Vector3.RIGHT,phase)*CRANK
  arms[i].rotation.x=phase
  arms[i].position=HUB+offset*.5+Vector3.RIGHT*(.086*side)
  pedals[i].position=HUB+offset+Vector3.RIGHT*(WIDTH*side)

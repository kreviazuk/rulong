@tool
extends Node3D

# All facings of a product share one mesh and one draw batch. Quantities here
# describe the display only. They are independent of player inventory.
const ROOT := "res://assets/venues/donki/products/"
const CATALOG := "res://data/donki.json"
const PLACEMENT := "res://data/donki_display.json"

static func instance_pose(pose: Array) -> Transform3D:
 var orientation := Basis(Vector3.UP, pose[4]).scaled(Vector3.ONE * pose[3])
 return Transform3D(orientation, Vector3(pose[0],pose[1],pose[2]))

func _ready() -> void:
 if get_child_count() > 0:
  return
 var placement: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PLACEMENT))
 var departments: Array = JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
 for department in departments:
  for product in department.items:
   var id: String = product.id
   var source: PackedScene = load(ROOT + department.id + "/" + id + ".glb")
   var model := source.instantiate()
   var part: MeshInstance3D = model if model is MeshInstance3D else model.find_children("*","MeshInstance3D",true,false)[0]
   var batch := MultiMesh.new()
   batch.transform_format = MultiMesh.TRANSFORM_3D
   batch.mesh = part.mesh
   model.free()
   var poses: Array = placement[id]
   batch.instance_count = poses.size()
   for i in poses.size():
    batch.set_instance_transform(i, instance_pose(poses[i]))
   var display := MultiMeshInstance3D.new()
   display.name = id
   display.multimesh = batch
   display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   add_child(display)

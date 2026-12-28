extends SceneTree

# Regenerate only large rigid groups. Materials are supplied per watch at runtime.
const Forms = preload("res://scripts/features/bay35/beacon/art/forms.gd")
const Tower = preload("res://scripts/features/bay35/beacon/art/tower.gd")
const Bay = preload("res://scripts/features/bay35/beacon/art/bay.gd")

func _initialize():
	var forms = Forms.new()
	var tower = Tower.new()
	var bay = Bay.new()
	var stage := Node3D.new()
	var result := 0
	var sources = {"stairs":tower._staircase, "gallery":tower._lantern_room, "shore":bay._shore}
	for key in sources:
		sources[key].call(forms)
		var part := forms.finish(stage,key)
		var mesh := part.mesh
		mesh.surface_set_material(0,null)
		var path: String = Forms.ART + key + ".res"
		var err := ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)
		print(key, " vertices=",mesh.surface_get_array_len(0)," status=",err)
		if err != OK:
			result = 1
	stage.free()
	quit(result)

extends SceneTree
## Read only the two reference silhouettes from Godot's actual imported vertices.
const VISUALS := preload("res://resources/coffee/visuals.tres")


func _initialize() -> void:
	var data := {}
	for key: String in ["coffee1", "foam1"]:
		var source := load("res://assets/materials/" + key + ".glb") as PackedScene
		var root_node := source.instantiate()
		var mesh: Mesh = root_node.get_child(0).mesh
		root_node.free()
		var box := mesh.get_aabb()
		var rim: PackedVector2Array = VISUALS._top_rim(mesh)
		assert(rim.size() == 128)
		var xy: Array = []
		for v: Vector2 in rim:
			xy.append([v.x, v.y])
		var bounds := Rect2(rim[0], Vector2.ZERO)
		for v: Vector2 in rim:
			bounds = bounds.expand(v)
		print(key, " ", box, " rim ", bounds, " areas ", VISUALS._top_area(rim))
		data[key] = {"rim": xy, "min": [box.position.x, box.position.y, box.position.z],
			"max": [box.end.x, box.end.y, box.end.z]}
	var file := FileAccess.open("res://art_source/scripts/rims.json", FileAccess.WRITE)
	file.store_line(JSON.stringify(data, "", true, true))
	file.close()
	quit()

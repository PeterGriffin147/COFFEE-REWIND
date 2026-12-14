extends SceneTree
## Recreate the original contact data for cafe.py from the archived project meshes.


func _initialize() -> void:
	var data := {}
	for key: String in ["coffee1", "coffee2", "coffee3", "coffee4", "coffee5", "coffee6", "coffee7", "foam1", "foam2"]:
		var source := load("res://assets/materials/" + key + ".glb") as PackedScene
		var root_node := source.instantiate()
		var mesh: Mesh = root_node.get_child(0).mesh
		root_node.free()
		var box := mesh.get_aabb()
		var rim: PackedVector2Array = _top_rim(mesh)
		assert(rim.size() == 128)
		var xy: Array = []
		for v: Vector2 in rim:
			xy.append([v.x, v.y])
		data[key] = {"rim": xy, "pos": [box.position.x, box.position.y, box.position.z],
			"size": [box.size.x, box.size.y, box.size.z]}
	var file := FileAccess.open("res://art_source/scripts/footprints.json", FileAccess.WRITE)
	file.store_line(JSON.stringify(data, "", true, true))
	file.close()
	quit()


# 顶盖内部边在相邻三角形中方向相反。抵消后沿单侧边走一圈，保留所有凹口。
func _top_rim(mesh: Mesh) -> PackedVector2Array:
	var top := mesh.get_aabb().end.y
	# get_faces() 经 TriangleMesh 量化，直接使用渲染顶点以免边界偏移。
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var faces := PackedVector3Array()
	for index in indices:
		faces.append(vertices[index])
	var edges := {}
	for i in range(0, faces.size(), 3):
		if minf(faces[i].y, minf(faces[i+1].y, faces[i+2].y)) < top - 0.00001:
			continue
		for j in 3:
			var a := faces[i+j]
			var b := faces[i+(j+1)%3]
			if not edges.erase([b,a]):
				edges[[a,b]] = true
	var links := {}
	for pair in edges:
		links[pair[0]] = pair[1]
	var ring := PackedVector2Array()
	if links.size() >= 3 and links.size() == edges.size():
		var start: Vector3 = links.keys()[0]
		var current := start
		while links.has(current):
			ring.append(Vector2(current.x,current.z))
			var next: Vector3 = links[current]
			links.erase(current)
			current = next
		if current == start and links.is_empty() and not Geometry2D.triangulate_polygon(ring).is_empty():
			if Geometry2D.is_polygon_clockwise(ring):
				ring.reverse()
			return ring
	push_error("Expected one closed flat coffee top: " + mesh.resource_path)
	return PackedVector2Array()

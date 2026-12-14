extends Node
## Run on the preserved source and the candidate. Compare fingerprints of every
## ordered local footprint, including its actual return scale, with no rounding.
const LEVEL := preload("res://scenes/main.tscn")
const VIS := preload("res://resources/coffee/visuals.tres")
const ORACLE := "res://tests/art_shapes.json"
var _hashes: Dictionary = {}
var _failures := 0
var _max_error := 0.0
var _total := 0
var _record := false


func _measure(phase: String, world: Node3D) -> void:
	var pads := get_tree().get_nodes_in_group("coffee_surface")
	assert(pads.size() == 58)
	var counts := {}
	var signature := {}
	for pad: CoffeePuddle in pads:
		var ring := pad.get_outline()
		assert(ring.size() == 128)
		var model := pad.model_instance
		var mesh := model.mesh
		var key := mesh.resource_path.get_file().get_slice("::", 0) if mesh.resource_path else mesh.resource_name
		counts[key] = counts.get(key, 0) + 1
		var hash_ctx := HashingContext.new()
		hash_ctx.start(HashingContext.HASH_SHA256)
		hash_ctx.update(ring.to_byte_array())
		signature[str(pad.name)] = hash_ctx.finish().hex_encode()
		_total += 1
		if not _record:
			assert(key.begins_with("espresso") or key.begins_with("crema"))
			# Every crest point must match a visible corner within 0.1 mm, independently
			# of vertex order, normals, sidewalls, UV seams and generated collision.
			var corners := PackedVector2Array()
			var top := mesh.get_aabb().end.y
			for vertex: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				if vertex.y >= top - 0.00001:
					var local: Vector3 = model.transform * vertex
					corners.append(Vector2(local.x, local.z))
			assert(corners.size() == ring.size())
			for p in ring:
				var nearest := INF
				for q in corners:
					nearest = minf(nearest, p.distance_to(q))
				_max_error = maxf(_max_error, nearest)
	var id := str(world.get("shape_seed"), "/", phase)
	if _record:
		_hashes[id] = signature
	else:
		assert(counts.has("espresso.glb") and counts.has("crema.glb"))
		for name: String in signature:
			if _hashes[id][name] != signature[name]:
				print("DIFF ", id, " ", name)
				_failures += 1
	print("ART_SHAPES ", id, " ", counts)


func _ready() -> void:
	_record = "--record" in OS.get_cmdline_user_args()
	if _record:
		assert(not FileAccess.file_exists(ORACLE))
	else:
		_hashes = JSON.parse_string(FileAccess.get_file_as_string(ORACLE))
	for s: int in [3, 4, 7]:
		var world := LEVEL.instantiate()
		world.set("shape_seed", s)
		add_child(world)
		var phase := world.get_node("GamePhase")
		for i in 10:
			await get_tree().physics_frame
		_measure("out", world)
		phase.player.global_position = phase.checkpoint.global_position
		for i in 214:
			await get_tree().physics_frame
		assert(phase.stage_name() == "RETURN")
		_measure("return", world)
		world.queue_free()
		await get_tree().process_frame
	if _record:
		var file := FileAccess.open(ORACLE, FileAccess.WRITE)
		file.store_line(JSON.stringify(_hashes, "\t"))
		file.close()
	print("ART_SHAPES total=", _total, " changed=", _failures, " max_m=", _max_error)
	get_tree().quit(int(_failures > 0 or _max_error > .0001 or _total != 348))

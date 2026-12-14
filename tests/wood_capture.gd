extends Node3D
## Desktop comparison only. Run at fixed 60 Hz with VSync disabled.
const VIEWS := {
	"spawn": [Vector3(-2, 3.5, 0), Vector3(6.8, 0, -2.5)],
	"flat": [Vector3(28, 7, 13), Vector3(40, 0, 6)],
	"slope": [Vector3(89, 4, -1), Vector3(104, -7, -0.8)],
	"base": [Vector3(115, -6, 10), Vector3(126, -17, 0)],
	"edge": [Vector3(64, 2, -17), Vector3(78, -0.1, -12)],
	"return": [Vector3(61, 11, 2), Vector3(45, 4, 0)],
}

func _ready() -> void:
	var tag := OS.get_environment("WOOD_SHOT")
	if tag.is_empty():
		tag = "preview"
	if tag not in ["before", "after", "preview"]:
		get_tree().quit(1)
		return
	var main := preload("res://scenes/main.tscn").instantiate()
	add_child(main)
	if tag == "before":
		push_error("Use the jam snapshot for original captures.")
		get_tree().quit(1)
		return
	_check_decks(main)
	main.get_node("FlatLevel/DebugHud").set_process(false)
	main.get_node("FlatLevel/DebugHud").hide()
	main.get_node("FlatLevel/CaffeineHud").hide()
	var phase := main.get_node("GamePhase")
	phase.get_node("Overlay").hide()
	var player: Player = main.get_node("FlatLevel/Player")
	get_window().content_scale_size = Vector2i.ZERO
	var camera := Camera3D.new()
	add_child(camera)
	camera.fov = 62
	camera.make_current()
	for i in 110:
		await get_tree().physics_frame
	for view: String in VIEWS:
		if view == "return":
			main.process_mode = Node.PROCESS_MODE_INHERIT
			player.position = phase.checkpoint.position
			for i in 405:
				await get_tree().physics_frame
			assert(phase.stage_name() == "RETURN")
			if tag != "before":
				_check_decks(main)
		main.process_mode = Node.PROCESS_MODE_DISABLED
		camera.position = VIEWS[view][0]
		camera.look_at(VIEWS[view][1])
		for i in 35:
			await RenderingServer.frame_post_draw
		var shot := get_viewport().get_texture().get_image()
		var dir := "user://" if tag == "preview" else "res://docs/wood/"
		var error := shot.save_jpg(dir + "wood_%s_%s.jpg" % [view, tag], 0.91)
		assert(error == OK)
		var samples: Array[float] = []
		if view in ["flat", "slope", "return"] and tag != "preview":
			for batch in 3:
				var start := Time.get_ticks_usec()
				for i in 120:
					await RenderingServer.frame_post_draw
				samples.append((Time.get_ticks_usec() - start) / 120000.0)
			samples.sort()
		print("WOOD ", tag, " ", view, " ", shot.get_size(), " ", phase.stage_name(),
			" ms=", samples, " draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			" textureMiB=", Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0)
	get_tree().quit()

func _check_decks(main: Node) -> void:
	var flat: MeshInstance3D = main.get_node("FlatLevel/Table/MapleDeck/Maple")
	var ramp: MeshInstance3D = main.get_node("SlopeLevel/SlopeSurface/MapleDeck/Maple")
	var base := flat.get_active_material(0) as StandardMaterial3D
	assert(base == ramp.get_active_material(0))
	assert(base.texture_repeat and base.texture_filter == BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC)
	assert(base.normal_enabled)
	for texture: Texture2D in [base.albedo_texture, base.normal_texture]:
		assert(texture.get_size() == Vector2(1024, 1024))
		assert(texture.get_image().has_mipmaps())
	# Each top station must meet the collision surface and keep the same longitudinal UV phase.
	var stations := [Vector3(0, 0, 0), Vector3(80, 0, 80), Vector3(91.817693, -2.0837781, 92),
			Vector3(108.73216, -8.24014, 110), Vector3(126.05267, -18.24014, 130), Vector3(136.05267, -18.24014, 140)]
	for deck: MeshInstance3D in [flat, ramp]:
		var arrays := deck.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var shift := Vector3(40, -0.25, 0) if deck == flat else Vector3.ZERO
		for station: Vector3 in (stations.slice(0, 2) if deck == flat else stations.slice(1)):
			var hits := 0
			for i in verts.size():
				var p := verts[i] + shift
				if absf(p.x - station.x) < 0.0001 and absf(p.y - station.y) < 0.0001 and absf(uv[i].x * 18.0 - station.z) < 0.001:
					hits += 1
			assert(hits >= 2, str(station))
	print("WOOD five spans, UV continuity, shared baked texture and normal OK")

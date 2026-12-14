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
		# Only allow reference captures in a checkout with the original prototype table.
		var table: MeshInstance3D = main.get_node("FlatLevel/Table/Mesh")
		if table.material_override.albedo_texture != null:
			push_error("Refusing to overwrite the prototype reference with textured footage.")
			get_tree().quit(1)
			return
	else:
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
	var flat: MeshInstance3D = main.get_node("FlatLevel/Table/Mesh")
	var decks: Array[MeshInstance3D] = [flat]
	for segment in ["F", "G", "H", "Base"]:
		decks.append(main.get_node("SlopeLevel/SlopeSurface/" + segment))
	var base: StandardMaterial3D = flat.material_override
	var phase := 0.0
	for deck in decks:
		var material: StandardMaterial3D = deck.material_override
		var box: BoxMesh = deck.mesh
		assert(material.uv1_triplanar and not material.uv1_world_triplanar)
		assert(material.uv1_scale.is_equal_approx(Vector3.ONE * 0.2))
		assert(material.texture_repeat and material.texture_filter == BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC)
		assert(material.normal_enabled and material.normal_texture == base.normal_texture)
		assert(material.albedo_texture == base.albedo_texture and material.roughness_texture == base.roughness_texture)
		# The left end of the next local X axis must meet the previous tile phase modulo 1.
		var half_span := box.size.x * material.uv1_scale.x * 0.5
		var gap := material.uv1_offset.x - half_span - phase
		assert(absf(gap - roundf(gap)) < 0.00001)
		phase = material.uv1_offset.x + half_span
	for texture: Texture2D in [base.albedo_texture, base.normal_texture, base.roughness_texture]:
		assert(texture.get_size() == Vector2(1024, 1024))
		assert(texture.get_image().has_mipmaps())
	print("WOOD five decks, tile phases, shared maps and mipmaps OK")

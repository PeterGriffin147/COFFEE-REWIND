extends Node3D

func _ready() -> void:
	var main := preload("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.get_node("FlatLevel/DebugHud").set_process(false)
	main.get_node("FlatLevel/DebugHud").hide()
	main.get_node("FlatLevel/CaffeineHud").hide()
	var player: Player = main.get_node("FlatLevel/Player")
	var camera := Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = 150
	camera.make_current()
	get_window().content_scale_size = Vector2i.ZERO
	var phase := main.get_node("GamePhase")
	for state in ["before", "after"]:
		if state == "after":
			player.position = phase.checkpoint.position
			for i in 205:
				await get_tree().physics_frame
		for view in ["top", "side"]:
			camera.position = Vector3(68, 105, 0) if view == "top" else Vector3(68, -5, 115)
			camera.rotation_degrees = Vector3(-90, 0, 0) if view == "top" else Vector3.ZERO
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var path := "res://docs/return_%s_%s.png" % [state, view]
			print(path, " ", get_viewport().get_texture().get_image().save_png(path))
	get_tree().quit()

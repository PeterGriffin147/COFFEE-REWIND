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
	phase.get_node("Overlay").hide()
	for i in 8:
		await get_tree().physics_frame
	var sample: CoffeePuddle = main.get_node("FlatLevel/D4_Checkpoint")
	for view in ["ground", "floating", "return", "side", "finish", "drop", "profile"]:
		if view == "floating":
			player.position = phase.checkpoint.position
			for i in 205:
				await get_tree().physics_frame
		main.process_mode = Node.PROCESS_MODE_DISABLED
		var pads := get_tree().get_nodes_in_group("coffee_surface")
		var counts := {}
		var materials := {}
		for pad in pads:
			assert(pad._liquid != null)
			var mesh: Mesh = pad.model_instance.mesh
			var asset := mesh.resource_path.get_file() if not mesh.resource_path.is_empty() else mesh.resource_name
			counts[asset] = counts.get(asset,0)+1
			# 只统计 GLB 基础材质，存档色和消失预警使用实例覆盖。
			materials[pad.model_instance.mesh.surface_get_material(0)] = true
			assert(pad.visual_root.find_children("*","MeshInstance3D",true,false).size() == 1)
		assert(pads.size() == 58 and materials.size() == 3)
		print(view, counts, " materials ", materials.size(), " stage ", phase.stage_name())
		var target: Vector3 = main.get_node("FlatLevel/B5_Checkpoint").position if view == "flat" else Vector3(118,-13,0)
		if view == "floating":
			target = Vector3(74,2,0)
		if view == "finish":
			target = Vector3(6,6,0)
		camera.size = 24 if view != "slope" else 34
		camera.position = target + Vector3(0,40,19)
		if view == "basin":
			target = phase.trigger.global_position
			camera.position = target + Vector3(-6,20,3)
			camera.size = 25
		if view == "side":
			target = Vector3(72,3.1,-2)
			camera.size = 13
			camera.position = target + Vector3(3,3,12)
		if view == "spawn":
			target = Vector3(5,0,0)
			camera.position = target + Vector3(-4,8,8)
			camera.size = 16
		if view in ["outbound","return"]:
			camera.size = 145
			target = Vector3(68,0,0)
		if view in ["ground","drop","profile"]:
			target = sample.global_position
			camera.size = 8.5
			camera.position = target + (Vector3(0,1,12) if view == "profile" else Vector3(4,6,9))
		if view not in ["side","ground","drop","profile"]:
			camera.position = target + Vector3.UP * 100
			camera.rotation_degrees = Vector3(-90,0,0)
		else:
			camera.look_at(target)
		for debug in [false,true]:
			if debug and OS.get_environment("COFFEE_SHOT") == "before":
				continue
			for pad in pads:
				pad.set_debug_boundaries(debug, player.coffee_edge_buffer)
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var suffix := OS.get_environment("COFFEE_SHOT")
			if suffix.is_empty():
				suffix = "after"
			var path := "res://docs/droplet_%s_%s.png" % [view, "bounds" if debug else suffix]
			print(path, get_viewport().get_texture().get_image().save_png(path), " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		if view in ["floating","finish"]:
			# 直接显示支撑形状的投影，独立于咖啡的边界调试线。
			var overlays: Array[Node] = []
			var material := StandardMaterial3D.new()
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.albedo_color = Color(1.0,0.47,0.06,0.52)
			for pad in pads:
				if not pad.support:
					continue
				pad.set_debug_boundaries(true,0)
				var collider: CollisionShape3D = pad.support.get_node("Support")
				var debug_mesh := MeshInstance3D.new()
				debug_mesh.mesh = collider.shape.get_debug_mesh()
				debug_mesh.material_override = material
				collider.add_child(debug_mesh)
				debug_mesh.position.y = 0.015
				overlays.append(debug_mesh)
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var path := "res://docs/droplet_%s_support.png" % view
			print(path,get_viewport().get_texture().get_image().save_png(path))
			for overlay in overlays:
				overlay.free()
		main.process_mode = Node.PROCESS_MODE_INHERIT
	get_tree().quit()

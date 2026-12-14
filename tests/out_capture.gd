extends Node

const LAYOUT := preload("res://scripts/levels/outbound_branches.gd")
var camera := Camera3D.new()
var labels := CanvasLayer.new()


func shot(id: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	assert(picture.save_png("res://docs/out_%s.png" % id) == OK)


func _ready() -> void:
	var shell := preload("res://scenes/ui/main_menu.tscn").instantiate()
	shell.settings_path = "user://capture.cfg"
	add_child(shell)
	shell.start_game()
	var phase: Node = shell.phase
	for i in 110:
		await get_tree().physics_frame
	shell.world.process_mode = PROCESS_MODE_DISABLED
	shell.world.get_node("FlatLevel/CaffeineHud").hide()
	add_child(camera)
	add_child(labels)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.make_current()
	for view in 6:
		var bounds := Rect2(0,-14,136,28)
		var paths := []
		for i in LAYOUT.ROUTES.size():
			if view and i+1 != view:
				continue
			var base := "FlatLevel/" if i < 3 else "SlopeLevel/"
			var start: String = ["A2","B3","D1_Foam3","F_Flow3","H_Start"][i]
			var end: String = ["B1","B4","D4_Checkpoint","G_Flow5","H_EndFixed"][i]
			var path := PackedVector3Array([shell.world.get_node(base+start).position])
			for j in LAYOUT.ROUTES[i][3].size():
				var pad: CoffeePuddle = phase.branches.get_node("Side%d_%d" % [i+1,j+1])
				assert(pad.visible)
				path.append(pad.position)
			path.append(shell.world.get_node(base+end).position)
			paths.append(path)
			if view:
				bounds = Rect2(Vector2(path[0].x,path[0].z),Vector2.ZERO)
				for v in path:
					bounds = bounds.expand(Vector2(v.x,v.z))
		var mid := bounds.get_center()
		camera.position = Vector3(mid.x,100,mid.y)
		camera.rotation.x = -PI/2
		camera.size = maxf(bounds.size.x+10,(bounds.size.y+8)*1.78)
		await get_tree().process_frame
		for j in paths.size():
			var path: PackedVector3Array = paths[j]
			for k in path.size():
				var title := str(k)
				if k == 0:
					title = "IN"
				elif k == path.size()-1:
					title = "OUT"
				elif k == path.size()-2:
					title = "BEAN %d" % (view if view else j+1)
				elif not view:
					continue
				if not view and not title.begins_with("BEAN"):
					continue
				var label := Label.new()
				label.text = title
				label.add_theme_color_override("font_color",Color("ffd35a") if title.begins_with("BEAN") else Color.WHITE)
				label.add_theme_constant_override("outline_size",6)
				label.add_theme_font_size_override("font_size",19)
				labels.add_child(label)
				label.position = camera.unproject_position(path[k]) + (Vector2(0,-47) if not view else Vector2(-12,-61))
		await shot(str(view))
		for child in labels.get_children():
			child.queue_free()
	shell.show_menu()
	await get_tree().process_frame
	get_tree().quit()

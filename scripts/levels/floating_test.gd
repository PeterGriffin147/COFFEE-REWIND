extends Node3D

# 仅在测量场中标出净间距和高度差，标签不参与判定。
func _ready() -> void:
	for body in $Platforms.get_children():
		var label := Label3D.new()
		var id := str(body.name)
		if id.begins_with("Gap"):
			id = id.trim_prefix("Gap") + " m"
		elif id.begins_with("Up"):
			id = "+" + id.trim_prefix("Up") + " m"
		elif id == "Down2":
			id = "-2 m"
		label.text = id if id.ends_with(" m") else id.to_upper()
		if id == "Start":
			label.position.x = 2.0
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color("fff1da")
		label.font_size = 40
		label.pixel_size = 0.014
		label.outline_size = 9
		label.position.y = 0.55
		body.add_child(label)
	if "--capture" in OS.get_cmdline_user_args():
		_capture()


func _capture() -> void:
	get_window().content_scale_size = Vector2i.ZERO
	$DebugHud.hide()
	$CaffeineHud.hide()
	var camera := Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = 54.0
	camera.position = Vector3(-36, 44, 0)
	camera.look_at(Vector3(8, 0, 0))
	camera.make_current()
	for i in 28:
		await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	var result := get_viewport().get_texture().get_image().save_png("res://docs/floating_test.png")
	get_tree().quit(result)

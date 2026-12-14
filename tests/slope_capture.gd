extends Node3D

# 单独渲染正式场景，标注只存在于文档截图。
var cam := Camera3D.new()
var overlay := CanvasLayer.new()
var slope: Node3D
const GOLD := Color("ffbc66")
const INK := Color("fff0d5")
const MINT := Color("88dfc1")


func _ready() -> void:
	get_window().content_scale_size = Vector2i.ZERO
	RenderingServer.set_default_clear_color(Color("171818"))
	slope = preload("res://scenes/levels/slope_level.tscn").instantiate()
	add_child(slope)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-67, -36, 0)
	sun.light_energy = 1.25
	add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("171818")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.54
	add_child(world)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = 64
	add_child(cam)
	add_child(overlay)
	for i in 215:
		await get_tree().physics_frame
	slope.process_mode = Node.PROCESS_MODE_DISABLED
	for side in [false,true]:
		await _capture(side)
	get_tree().quit()


func _label(at: Vector2, value: String, font: int, color: Color) -> void:
	var label := Label.new()
	label.text = value
	label.position = at.round()
	label.add_theme_font_size_override("font_size",font)
	label.add_theme_color_override("font_color",color)
	label.add_theme_color_override("font_outline_color",Color("191714"))
	label.add_theme_constant_override("outline_size",5)
	overlay.add_child(label)


func _line(a: Vector2,b: Vector2,color: Color) -> void:
	var line := Line2D.new()
	line.points = PackedVector2Array([a,b])
	line.width = 2
	line.default_color = color
	overlay.add_child(line)


func _capture(side: bool) -> void:
	for child in overlay.get_children():
		child.queue_free()
	cam.position = Vector3(107,-9,90) if side else Vector3(107,80,0)
	cam.rotation_degrees.x = 0 if side else -90
	await get_tree().process_frame
	var screen := get_viewport().get_visible_rect().size
	print("viewport ", screen)
	_label(Vector2(64,30),"COFFEE REWIND    /    " + ("SIDE ELEVATION" if side else "TOP VIEW"),30,INK)
	_label(Vector2(screen.x-424,37),"50 m DESCENT     /     28 m WIDE",20,GOLD)
	var points := [Vector3(80,0,0),Vector3(91.8177,-2.0838,0),Vector3(108.732,-8.24,0),Vector3(126.053,-18.24,0),Vector3(136.053,-18.24,0)]
	for i in 4:
		var a := cam.unproject_position(points[i])
		var b := cam.unproject_position(points[i+1])
		var y := a.y-128 if side else 108.0
		_line(Vector2(a.x,y),Vector2(b.x-8,y),GOLD)
		_label(Vector2(a.x+2,y-33),["F    12 m    10°","G    18 m    20°","H    20 m    30°","BASE    10 m"][i],20,GOLD)
		if side:
			_line(Vector2(a.x,y),a,Color("70644e"))
	for pad in get_tree().get_nodes_in_group("coffee_surface"):
		if not pad.has_node("CoffeeMover"):
			continue
		var tag := str(pad.name).replace("_Flow","").replace("_Foam","*")
		var pos := cam.unproject_position(pad.position)
		if side:
			var end := pos + Vector2(-20 if tag in ["H*2", "F2", "G4"] else 0, 70+int(tag.right(1))%2*45)
			_line(pos,end,Color("bd9470"))
			_label(end-Vector2(12,0),tag,18,INK)
		else:
			_label(pos-Vector2(13,14),tag,18,INK)
	_label(Vector2(64,screen.y-66),"FLOW  →  +X          /          *  FOAM",20,INK)
	_label(Vector2(screen.x-335,screen.y-66),"GODOT   4.7.2    /    60 Hz",19,MINT)
	await RenderingServer.frame_post_draw
	var path := "res://docs/slope_sideview.png" if side else "res://docs/slope_topview.png"
	print("SAVE ",path," ",get_viewport().get_texture().get_image().save_png(path))

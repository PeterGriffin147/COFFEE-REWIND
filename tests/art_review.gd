extends Node3D
## A fixed-seed view of the actual level. Only this review scene moves the player/camera.
const LEVEL := preload("res://scenes/main.tscn")
const FOLDER := "res://art_source/renders/"
var _label := "cafe/after"
signal next_view
var _manual := false
var _bench := false
var _camera := Camera3D.new()
var _world: Node3D
var _player: Player


func _unhandled_key_input(event: InputEvent) -> void:
	if not _manual or not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("pause"):
		get_tree().quit()
	elif event.is_action_pressed("jump"):
		next_view.emit()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _shot(key: String, benchmark: bool = false) -> void:
	await RenderingServer.frame_post_draw
	if _manual:
		print("Review ", key, "    Space / next    Esc / close")
		await next_view
		return
	if _bench:
		if benchmark:
			for i in 90:
				await RenderingServer.frame_post_draw
			var start := Time.get_ticks_usec()
			for i in 600:
				await RenderingServer.frame_post_draw
			var ms := float(Time.get_ticks_usec() - start) / 600000.0
			print("ART_METRIC ", key, " ms=", ms, " fps=", 1000.0 / ms,
					" bytes=", Performance.get_monitor(Performance.MEMORY_STATIC),
					" tex=", Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),
					" draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
					" primitives=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		return
	var image := get_viewport().get_texture().get_image()
	var path := FOLDER + _label + "_" + key + ".png"
	var error := image.save_png(path)
	assert(error == OK)
	print("ART_SCREEN ", path, " ", image.get_size())


func _view(key: String, at: Vector3, offset: Vector3, fov: float, benchmark: bool = false) -> void:
	_camera.make_current()
	_camera.position = at + offset
	_camera.look_at(at)
	_camera.fov = fov
	await _shot(key, benchmark)


func _place(pad: CoffeePuddle) -> void:
	_player.global_position = pad.global_position + Vector3.UP * 0.54
	_player.clear_motion()
	await _frames(12)
	assert(_player.get_current_coffee_surface() == pad)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_bench = "--bench" in args
	_manual = not (_bench or "--before" in args or "--after" in args)
	if "--before" in OS.get_cmdline_user_args():
		_label = "before"
	_world = LEVEL.instantiate()
	_world.set("shape_seed", 3)
	add_child(_world)
	add_child(_camera)
	var phase: Node = _world.get_node("GamePhase")
	_player = phase.player
	var flat := _world.get_node("FlatLevel")
	var foam: CoffeePuddle = flat.get_node("C1_Foam5")
	var coffee: CoffeePuddle = flat.get_node("D4_Checkpoint")
	var game_camera: Camera3D = _player.get_node("CameraPivot/SpringArm3D/Camera3D")
	await _frames(20)
	assert(game_camera.is_current())
	_world.process_mode = Node.PROCESS_MODE_DISABLED
	await _shot("spawn", true)
	flat.get_node("DebugHud").hide()
	flat.get_node("CaffeineHud").hide()
	phase.get_node("Overlay").hide()
	await _view("cup", Vector3(1.9, 0.94, 1.85), Vector3(3.55, 2.35, -5.4), 35.0)
	await _view("face", Vector3(2, 0.32, 0), Vector3(0.65, 0.48, -2.12), 29.0)
	var decor := _world.get_node("CafeDecor")
	for group: String in ["MorningTea", "ButterCroissant", "HoneyAndSpoon", "MilkBreak", "GlazedRing", "BiscuitPair"]:
		var cluster: Node3D = decor.get_node(group)
		var focus := cluster.global_position + Vector3.UP * 0.65
		if group in ["MorningTea", "GlazedRing", "MilkBreak"]:
			focus.z += 0.65
		await _view(group.to_snake_case(), focus, Vector3(2.1, 4.2, 6.2), 41.0)
	_world.process_mode = Node.PROCESS_MODE_INHERIT
	await _place(coffee)
	_world.process_mode = Node.PROCESS_MODE_DISABLED
	await _view("coffee", coffee.global_position + Vector3.UP * 0.13, Vector3(1.25, 4.5, -4.75), 36.0, true)
	await _view("back", coffee.global_position + Vector3.UP * 0.30, Vector3(0.52, 0.86, 2.12), 31.0)
	_world.process_mode = Node.PROCESS_MODE_INHERIT
	await _place(foam)
	_world.process_mode = Node.PROCESS_MODE_DISABLED
	await _view("foam", foam.global_position + Vector3.UP * 0.12, Vector3(-0.35, 3.15, -3.0), 36.0, true)
	_world.process_mode = Node.PROCESS_MODE_INHERIT
	await _frames(180)
	_world.process_mode = Node.PROCESS_MODE_DISABLED
	await _shot("warning")
	_world.process_mode = Node.PROCESS_MODE_INHERIT
	_player.global_position = phase.checkpoint.global_position
	_player.clear_motion()
	await _frames(215)
	assert(phase.stage_name() == "RETURN")
	_world.process_mode = Node.PROCESS_MODE_DISABLED
	await _view("return", coffee.global_position + Vector3.DOWN * 0.25, Vector3(2.6, 1.7, -5.3), 32.0, true)
	await _view("float_foam", foam.global_position + Vector3.DOWN * 0.25, Vector3(1.4, 1.75, -3.1), 32.0)
	print("ART_REVIEW PASS ", _label)
	get_tree().quit()

extends SceneTree

## Run with a real window: godot --fixed-fps 60 --script res://tests/camera_pitch_test.gd
var player: Player
var pivot: ThirdPersonCamera
var camera: Camera3D
var failures := 0


func _initialize() -> void:
	change_scene_to_file("res://scenes/levels/floating_test.tscn")
	_run.call_deferred()


func _wait(count: int) -> void:
	for i in count:
		await physics_frame


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _look(x: float, y: float) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = Vector2(x, y)
	event.screen_relative = event.relative
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await _wait(4)


func _angle(expected: float) -> void:
	var actual := rad_to_deg(asin(-camera.global_basis.z.y))
	_check(absf(actual - expected) < 0.01 and camera.global_basis.y.y > 0.0,
		"Expected %.2f degrees, got %.2f" % [expected, actual])


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Run this test with a window for captured mouse input.")
		quit(2)
		return
	await _wait(20)
	player = current_scene.get_node("Player")
	pivot = player.camera_pivot
	camera = pivot.spring_arm.get_node("Camera3D")
	_check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Requires captured mouse")
	_angle(-30.0)
	await _look(100, -100)
	_angle(-30.0 + rad_to_deg(0.25))
	var yaw := pivot.global_rotation.y
	_check(is_equal_approx(yaw, -PI / 2 - 0.25), "Horizontal sensitivity")
	pivot.invert_y = true
	await _look(0, -100)
	_angle(-30.0)
	pivot.invert_y = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _look(0, -200)
	_angle(-30.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	var directions := { "move_forward": Vector3.FORWARD, "move_back": Vector3.BACK,
		"move_right": Vector3.RIGHT, "move_left": Vector3.LEFT }
	for limit in [80.0, -80.0]:
		await _look(0, -limit * 20.0)
		_angle(limit)
		_check(is_equal_approx(pivot.global_rotation.y, yaw), "Pitch changed yaw")
		if limit > 0:
			_check(camera.global_position.y > camera.near and camera.global_position.y < 0.5,
				"Camera must remain above floating support")
		for action: String in directions:
			Input.action_press(action)
			await _wait(14)
			var start := player.global_position
			await _wait(3)
			var expected: Vector3 = directions[action].rotated(Vector3.UP, yaw) * player.move_speed
			var velocity := (player.global_position - start) * Engine.physics_ticks_per_second / 3.0
			print("PITCH ", limit, " ", action, " velocity=", velocity, " speed=", velocity.length())
			_check(velocity.distance_to(expected) < 0.001 and player.is_on_floor(), action)
			Input.action_release(action)
			await _wait(14)

	await _look(-100, 0)
	Input.action_press("jump")
	await _wait(4)
	Input.action_release("jump")
	await _look(0, -1500)
	_angle(80)
	_check(player.velocity.y > 0 and is_equal_approx(player.gravity, 5.4), "Rising")
	await _wait(90)
	await _look(0, 1500)
	_angle(-80)
	_check(player.velocity.y < 0 and camera.is_position_in_frustum(current_scene.get_node("Platforms/Start").global_position), "Looking down")
	await _wait(100)
	_check(player.is_on_coffee(), "Landed")

	# Walk off the side of Start and look up at the underside of Up5.
	Input.action_press("move_right")
	await _wait(216)
	Input.action_release("move_right")
	await _wait(12)
	await _look(0, -1500)
	Input.action_press("move_forward")
	await _wait(111)
	Input.action_release("move_forward")
	_angle(80)
	var target: Node3D = current_scene.get_node("Platforms/Up5")
	var offset := target.global_position - player.global_position
	print("OVERHEAD relative=", offset, " camera=", camera.global_position)
	_check(offset.normalized().dot(Vector3.UP) > 0.98 and camera.is_position_in_frustum(target.global_position), "Up5 overhead")
	await _wait(210)
	_check(player.death_count == 1 and player.is_on_coffee(), "Fall and respawn")
	await _look(0, 1500)
	_angle(-80)
	print("CAMERA failures=", failures)
	quit(int(failures > 0))

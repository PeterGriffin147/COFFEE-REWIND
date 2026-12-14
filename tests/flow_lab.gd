extends Node3D

var player: Player
var pad: CoffeePuddle
var target: CoffeePuddle
var ramp: StaticBody3D
var respawns := 0
var failures := 0
var command := ""
var trace := OS.get_environment("FLOW_TRACE") == "1"


func _physics_process(_delta: float) -> void:
	if command != "":
		Input.action_press(command)
		command = ""


func _floor_box(length: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(length, 1, 14)
	collision.shape = box
	body.add_child(collision)
	add_child(body)
	return body


func _flow(start: float, speed: float) -> CoffeePuddle:
	var coffee := preload("res://scenes/coffee/coffee_flow.tscn").instantiate() as CoffeePuddle
	coffee.rotation = ramp.rotation
	coffee.size = Vector2(4, 5)
	var mover := coffee.get_node("CoffeeMover") as CoffeeMover
	mover.start_position = ramp.basis * Vector3(start, 0.01, 0)
	mover.end_position = ramp.basis * Vector3(36, 0.01, 0)
	mover.speed = speed
	add_child(coffee)
	return coffee


func _setup(angle: float, speed: float) -> void:
	if player:
		player.free()
		pad.free()
		target.free()
	ramp.rotation_degrees.z = -angle
	ramp.position = ramp.basis * Vector3(20, -0.5, 0)
	pad = _flow(5, speed)
	target = _flow(10, 1)
	player = preload("res://scenes/player/player.tscn").instantiate() as Player
	player.position = pad.position + Vector3.UP * 0.6
	player.require_coffee_surface = true
	add_child(player)
	player.respawned.connect(func() -> void: respawns += 1)
	await _frames(20)


func _frames(count: int) -> void:
	for i in count:
		var previous := player.position
		await get_tree().physics_frame
		if trace:
			var carry := player.get_carry_velocity()
			print("f=", Engine.get_physics_frames(), " input=", Input.get_vector("move_left", "move_right", "move_forward", "move_back"),
				" jump=", Input.is_action_pressed("jump"), " p=", player.position, " coffee=", pad.position,
				" rel=", player.position - pad.position, " active=", player.get_active_velocity(),
				" ground=", player.get_ride_velocity(), " air=", Vector3.ZERO if player.is_on_floor() else carry,
				" pre=", player.before_slide, " post=", player.after_slide, " dp=", player.position - previous,
				" floor=", player.is_on_floor(), " safe=", player.is_on_coffee(), " caffeine=", player.caffeine_meter.get_caffeine(),
				" deaths=", player.death_count, " respawns=", respawns)


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", label)


func _ready() -> void:
	_floor_box(6).position = Vector3(-3, -0.5, 0)
	var start := preload("res://scenes/coffee/coffee_puddle.tscn").instantiate() as CoffeePuddle
	start.position = Vector3(-3, 0, 0)
	start.size = Vector2(6, 5)
	add_child(start)
	ramp = _floor_box(40)
	await get_tree().physics_frame
	await _test_slide()
	await _test_jumps()
	await _test_directions()
	await _test_transfer()
	await _test_overlap_and_buffer()
	print("FAILURES=", failures, " RESPAWNS=", respawns)
	get_tree().quit(int(failures > 0))


func _test_slide() -> void:
	for angle in [10, 20, 30]:
		for speed in [1, 2, 3]:
			await _setup(angle, speed)
			var a := player.position
			var b := pad.position
			var error := 0.0
			var safe := true
			player.caffeine_meter.clear()
			for tick in 120:
				await _frames(1)
				error = maxf(error, ((player.position - a) - (pad.position - b)).length())
				safe = safe and player.is_on_floor() and player.is_on_coffee()
			var gain := player.caffeine_meter.get_caffeine()
			_check(safe and error <= 0.05 and absf(gain - 50) < 0.01 and respawns == 0
				and absf(b.distance_to(pad.position) - speed * 2) < 0.001,
				"%d° %d coffee=%.6f player=%.6f max=%.6f gain=%.2f" % [angle, speed, b.distance_to(pad.position), a.distance_to(player.position), error, gain])


func _test_jumps() -> void:
	for charge in [0, 50, 100]:
		await _setup(20, 2)
		command = "jump"
		await _frames(1)
		player.caffeine_meter.set_caffeine(charge)
		await _frames(1)
		Input.action_release("jump")
		_check(not player.is_on_floor() and absf(player.velocity.y - 4 - charge * 0.04) < 0.001 and player.caffeine_meter.get_caffeine() == 0,
			"jump %d v=%s" % [charge, player.velocity])
		var inherited := 2.0 * cos(deg_to_rad(20))
		pad.get_node("CoffeeMover").speed = 3.0
		var stable := true
		for i in 12:
			await _frames(1)
			stable = stable and absf(player.velocity.x - inherited) < 0.001 and player.get_ride_velocity().is_zero_approx()
		_check(stable, "air vx=%.6f after source changed" % player.velocity.x)


func _test_directions() -> void:
	for action in ["move_left", "move_right", "move_forward"]:
		await _setup(30, 2)
		var relative := player.position - pad.position
		Input.action_press(action)
		var grounded := true
		for i in 14:
			await _frames(1)
			grounded = grounded and player.is_on_floor()
		Input.action_release(action)
		await _frames(15)
		var stopped := player.position - pad.position
		var travel := stopped - relative
		var direction: Vector3 = {"move_left": -ramp.basis.x, "move_right": ramp.basis.x, "move_forward": Vector3.FORWARD}[action]
		await _frames(60)
		_check(grounded and travel.dot(direction) > 0.6 and player.is_on_coffee() and player.get_active_speed() < 0.001
			and stopped.distance_to(player.position - pad.position) < 0.05 and player.death_count == 0,
			"%s relative=%s grounded=%s" % [action, travel, grounded])


func _test_transfer() -> void:
	await _setup(20, 2)
	command = "jump"
	await _frames(1)
	player.caffeine_meter.set_caffeine(100)
	await _frames(1)
	Input.action_release("jump")
	Input.action_press("move_right")
	await _frames(43)
	Input.action_release("move_right")
	var controlled := player.velocity.x > 6.0
	for i in 60:
		await _frames(1)
		if player.is_on_floor():
			break
	var landed := player.get_current_coffee_surface() == target
	await _frames(20)
	_check(controlled and landed and player.death_count == 0 and player.get_current_coffee_surface() == target
		and absf(player.get_ride_velocity().length() - 1) < 0.001,
		"transfer 2 -> 1 m/s relative=%s" % (player.position - target.position))


func _test_overlap_and_buffer() -> void:
	await _setup(20, 2)
	var second := target.get_node("CoffeeMover") as CoffeeMover
	second.start_position = pad.position
	second.reset_motion()
	move_child(target, 0)
	await _frames(15)
	_check(player.get_current_coffee_surface() == pad and is_equal_approx(player.get_ride_velocity().length(), 2.0),
		"overlap keeps current flow")
	target.free()
	var mover := pad.get_node("CoffeeMover") as CoffeeMover
	mover.start_position.z = 2.69
	mover.end_position.z = 2.69
	await _frames(30)
	_check(player.is_in_coffee_buffer() and absf(player.get_distance_to_coffee_edge() - 0.19) < 0.001
		and player.death_count == 0, "0.19 m moving buffer")
	mover.start_position.z = 2.71
	mover.end_position.z = 2.71
	await _frames(1)
	_check(player.death_count == 1 and respawns == 1 and player.get_carry_velocity().is_zero_approx()
		and player.caffeine_meter.get_caffeine() == 0, "0.21 m dry death clears motion and charge")

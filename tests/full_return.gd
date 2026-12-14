extends Node

var player: Player
var phase: Node
var main: Node3D
var index := 0
var ticks := 0
var launch := 0
var start_delay := int(OS.get_environment("BEAN_DELAY_FRAMES"))
var pending := false
var flight := false
var started := false
var reset_verified := false
var launch_point: Vector3
var charge: float
var shift := int(OS.get_environment("RETURN_CHARGE_SHIFT"))
var checkpoint := int(OS.get_environment("RETURN_CP"))
const LAYOUT := preload("res://scripts/levels/return_layout.gd")

var external_main: Node3D
var external_run := false

var route: Array = LAYOUT.ROUTE.duplicate(true)
var expected: Array[StringName] = []
const CHARGES := [[70,75,84],[80,94,80,94],[83,96,89,91],[84,86,52,44,93],[93,95,35,93,65,96]]

func _ready() -> void:
	var selection := OS.get_environment("BEAN_ROUTE")
	for i in LAYOUT.BRANCHES.size():
		if selection != "all" and selection != str(i+1):
			continue
		var branch: Dictionary = LAYOUT.BRANCHES[i]
		expected.append(branch.id)
		var first := route.find_custom(func(r: Array) -> bool: return r[0] == branch.entry) + 1
		route.remove_at(first)
		assert(route[first][0] == branch.merge)
		route[first][3] = CHARGES[i].back()
		for j in branch.pads.size():
			var pad: Array = branch.pads[j]
			route.insert(first+j,[pad[0],pad[1],0,CHARGES[i][j]])
	main = external_main
	if not main:
		main = preload("res://scenes/main.tscn").instantiate()
		add_child(main)
	phase = main.get_node("GamePhase")
	player = phase.player
	if not external_run:
		player.position = phase.checkpoint.position
	player.died.connect(func(reason: String) -> void:
		print("DIED ",index," ",player.position," ",reason))

func _physics_process(_delta: float) -> void:
	ticks += 1
	for action in ["move_forward","move_back","move_left","move_right","jump"]:
		Input.action_release(action)
	if ticks > 16000 or player.death_count > int(checkpoint > 0):
		print("FAIL ",index)
		get_tree().quit(1)
		return
	if phase.stage_name() == "TRANSITION" or phase.is_outbound():
		return
	if not started:
		started = true
		var surfaces := get_tree().get_nodes_in_group("coffee_surface")
		if phase.platforms.get_child_count() != 57 or surfaces.size() != 58:
			print("FAIL incomplete conversion")
			get_tree().quit(1)
			return
		var counts := [0, 0, 0, 0]
		for pad in surfaces:
			if pad == phase.trigger:
				continue
			var kind := int(pad is CoffeeFoam) + (2 if pad.has_node("CoffeeMover") else 0)
			counts[kind] += 1
		print("COUNT ", counts)
	if start_delay > 0 and player.caffeine_meter.get_caffeine() >= route[0][3]:
		start_delay -= 1
		return
	if player.recovering():
		return
	var row: Array = route[index]
	var target: Node3D = phase.platforms.get_node(str(row[0]))
	var support := player.get_current_coffee_surface() as CoffeePuddle
	if flight and ticks > launch and player.is_on_floor():
		if support != target.coffee:
			print("MISS ",index," ",player.position," target ",target.position," ",support," support world ",support.global_position if support else Vector3.ZERO," parent ",support.get_parent().position if support else Vector3.ZERO)
			if support:
				print("DIST ",support.distance_to_edge_global(player.get_foot_position())," outline ",support.get_outline()," transform ",support.global_transform)
			get_tree().quit(1)
			return
		print("LAND ",index," ",target.name," C=",charge," delta=",player.position-launch_point," air=",(ticks-launch)/60.0)
		flight = false
		index += 1
		if checkpoint > 0 and row[2] == checkpoint and player.death_count == 0:
			player.die("checkpoint test")
			await player.respawned
			reset_verified = player.position.distance_to(target.home + Vector3.UP * 0.55) < 0.01
			reset_verified = reset_verified and is_equal_approx(player.gravity, 5.4) and phase.stage == phase.Stage.RETURN
			reset_verified = reset_verified and player.velocity.is_zero_approx() and player.caffeine_meter.get_caffeine() == 0
			for platform in phase.platforms.get_children():
				reset_verified = reset_verified and platform.position.is_equal_approx(platform.home)
				if platform.coffee is CoffeeFoam:
					reset_verified = reset_verified and platform.coffee.state == CoffeeFoam.State.IDLE
			print("RESET ",player.position," ",reset_verified)
		if index == route.size():
			var ok: bool = phase.stage == phase.Stage.COMPLETED and (checkpoint == 0 or reset_verified)
			print("BEANS ",phase.stats.beans.keys())
			ok = ok and phase.stats.beans.keys().filter(func(id): return phase.stats.beans[id] == phase.Stage.RETURN) == expected
			print("PASS" if ok else "FAIL finish")
			if external_run and ok:
				set_physics_process(false)
			else:
				get_tree().quit(int(not ok))
		return
	var center: Vector3 = target.position
	if flight:
		var remaining := maxf(0.0, (player.velocity.y + sqrt(maxf(0.0, player.velocity.y ** 2 + 2 * player.gravity * (player.get_foot_position().y-center.y)))) / player.gravity)
		center += target.get_velocity() * minf(remaining,0.3) - player.get_carry_velocity().slide(Vector3.UP) * remaining
	elif pending:
		pending = false
		flight = true
		launch = ticks
		launch_point = player.position
		charge = player.caffeine_meter.get_caffeine()
	elif player.is_on_floor() and support:
		var minimum: float = clampf(row[3] + shift, 0, 99)
		if support and support.name in [&"H_Foam2", &"D2_Foam3"]:
			minimum = minf(minimum, (49.0 if support.name == "H_Foam2" else 31.0) + shift)
		if player.caffeine_meter.get_caffeine() >= minimum:
			pending = true
			Input.action_press("jump")
		else:
			center = support.global_position
	else:
		return
	var diff := (center - player.position).slide(Vector3.UP)
	if diff.length() < maxf(0.07, player.get_active_speed() ** 2 / (30.0 if flight else 60.0)):
		return
	var direction := diff.normalized()
	Input.action_press("move_forward" if direction.x > 0 else "move_back", absf(direction.x))
	Input.action_press("move_right" if direction.z > 0 else "move_left", absf(direction.z))

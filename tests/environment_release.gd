extends Node3D

## --fixed-fps 60，RELEASE_CAPTURE=1 时用窗口渲染截图。
var shell := preload("res://scenes/ui/main_menu.tscn").instantiate()
var capture := OS.get_environment("RELEASE_CAPTURE") == "1"
var failures := 0
var checks := 0
var views := Camera3D.new()
var game: Node
var motion: Node
var player: Player
var decks: Array[StaticBody3D]
var poses := {}
var deck_starts: Array[Vector3] = []
var events := 0


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", label)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func view(key: String, eye := Vector3.ZERO, focus := Vector3.ZERO) -> void:
	if not capture:
		return
	var hero: Camera3D = player.get_node("CameraPivot/SpringArm3D/Camera3D")
	var wide := eye != Vector3.ZERO
	if wide:
		views.position = eye
		views.look_at(focus)
		views.make_current()
		game.get_node("Overlay").hide()
		shell.world.get_node("FlatLevel/CaffeineHud").hide()
	await RenderingServer.frame_post_draw
	var shot := get_viewport().get_texture().get_image()
	check(shot.save_jpg("res://docs/release/" + key + ".jpg", 0.95) == OK, key)
	if wide:
		hero.make_current()
		game.get_node("Overlay").show()
		shell.world.get_node("FlatLevel/CaffeineHud").show()


func ray(center: Vector3, layer: int) -> Object:
	var query := PhysicsRayQueryParameters3D.create(center + Vector3.UP, center + Vector3.DOWN, layer)
	return get_world_3d().direct_space_state.intersect_ray(query).get("collider")


func pause_check() -> void:
	var frozen := {}
	for prop in motion.props:
		frozen[prop.node] = prop.node.global_transform
	var t: float = game._elapsed
	var flat_y := decks[0].position.y
	var pad: Node3D = game.platforms.get_node("G_Flow4").coffee
	var pose := pad.global_transform
	shell.pause_run()
	await get_tree().create_timer(0.25).timeout
	check(t == game._elapsed and flat_y == decks[0].position.y and pose == pad.global_transform, "frozen timeline")
	for node in frozen:
		check(frozen[node] == node.global_transform, "frozen " + node.name)
	shell.resume()


func begin_game() -> void:
	shell.start_game()
	game = shell.phase
	game.stage_changed.connect(func(stage: int) -> void:
		if stage == game.Stage.TRANSITION:
			events += 1)
	motion = game.environment_motion
	player = game.player
	decks = [motion.flat.get_node("Table"), motion.slope.get_node("SlopeSurface")]
	await frames(12)
	check(game.is_outbound() and motion.props.is_empty(), "new environment")
	for i in decks.size():
		if deck_starts.size() == i:
			deck_starts.append(decks[i].global_position)
		check(decks[i].global_position == deck_starts[i] and not decks[i].get_node("CollisionShape3D").disabled, "new deck")
	for group in motion.decor.get_children():
		for node in group.get_children():
			verify_origin(node)
	verify_origin(motion.landmark)
	check(poses.size() == 41, "41 origins")
	check(ray(Vector3(30,0,12),1) == decks[0] and ray(game.trigger.global_position,1) == decks[1], "outbound collision")
	check(game.trigger.support == null and game.return_gravity == 5.4, "new anchor")


func verify_origin(node: Node3D) -> void:
	var key: NodePath = shell.world.get_path_to(node)
	if not poses.has(key):
		poses[key] = node.global_transform
	check(node.global_transform.is_equal_approx(poses[key]), str(key))


func _ready() -> void:
	add_child(shell)
	add_child(views)
	views.fov = 61
	await begin_game()
	var eye := Vector3(146, 0, 21)
	var focus := Vector3(121,-16,0)
	await view("before", eye, focus)
	var pivot := player.camera_pivot
	var arm: SpringArm3D = pivot.get_node("SpringArm3D")
	var pitch := arm.rotation.x
	var yaw := pivot.rotation.y
	var length := arm.spring_length
	player.global_position = game.checkpoint.global_position
	player.clear_motion()
	await game.stage_changed
	var start := player.position
	check(game.controls_locked() and game.stage_name() == "TRANSITION", "transition")
	check(motion.props.size() == 41 and game.trigger.support != null, "anchor and props")
	await frames(6)
	check(ray(game.trigger.global_position, 8) == game.trigger.support, "independent support")
	await frames(22)
	check(decks[0].global_position == deck_starts[0], "initial hold")
	await view("start")
	await frames(55)
	check(decks[0].position.y < -4.0, "fall started")
	await pause_check()
	await frames(4)
	await view("player")
	await view("during", eye, focus)
	await view("split", Vector3(94,4,51), Vector3(75,-5,0))
	await frames(30)
	await view("drop", Vector3(149,-2,31), Vector3(115,-19,0))
	check(player.global_position == start and player.death_count == 0, "locked on base")
	await game.stage_changed
	await frames(8)
	check(game.stage_name() == "RETURN" and events == 1 and player.death_count == 0, "one transition")
	check(is_equal_approx(arm.rotation.x,pitch) and pivot.rotation.y == yaw and arm.spring_length == length, "camera restored")
	check(player.is_on_floor() and player.get_current_coffee_surface() == game.trigger, "standing on anchor")
	check(game.platforms.get_child_count() == 57 and get_tree().get_nodes_in_group("coffee_surface").size() == 58, "coffee count")
	for i in decks.size():
		check(decks[i].position.is_equal_approx(deck_starts[i]+Vector3.DOWN*40), "deck drop")
		check(decks[i].get_node("CollisionShape3D").disabled, "disabled")
	for point in [Vector3(40,0,1),Vector3(85,-0.88,0),Vector3(100,-5,0),Vector3(115,-11.86,0),game.trigger.global_position]:
		check(ray(point,1) == null and ray(point+Vector3.DOWN*40,1) == null, "no residual collider " + str(point))
	var starts := {}
	for prop in motion.props:
		starts[prop.node] = prop.node.global_transform
		check(prop.node.global_position.y > prop.start.origin.y+1 and not prop.node.is_in_group("coffee_surface")
			and prop.node.find_children("*","CollisionObject3D",true,false).is_empty(), "floating " + prop.node.name)
	await view("after", eye, focus)
	await view("return", Vector3(94,14,42), Vector3(62,2,0))
	pivot.rotation.y = deg_to_rad(105)
	await frames(25)
	await view("first")
	await pause_check()
	for node in starts:
		check(not starts[node].basis.is_equal_approx(node.global_basis), "rotating " + node.name)
	var point: Vector3 = game.platforms.get_node("E3_Finish").home
	player.global_position = point + Vector3.UP * 0.55
	player.clear_motion()
	await frames(15)
	await view("mid")
	player.position = Vector3(44, -6, 8)
	player.clear_motion()
	await frames(6)
	check(not player.recovering() and not player.is_on_floor(), "past old flat detector")
	await player.died
	check(player.position.y < game.fall_height, "return kill height")
	await player.recovery_finished
	await frames(12)
	check(player.death_count == 1 and player.position.distance_to(point)<0.6, "return checkpoint")
	Input.action_press("respawn")
	await frames(3)
	Input.action_release("respawn")
	await player.recovery_finished
	await frames(15)
	check(player.position.distance_to(point)<0.6 and is_equal_approx(player.gravity,5.4) and game.stats.restarts==1, "manual restart")
	check(events == 1 and motion.props.size() == 41 and decks[0].position.y < -39, "persistent environment")
	player.clear_motion()
	player.global_position = game.platforms.get_node("A2").home + Vector3.UP*0.55
	pivot.rotation.y = deg_to_rad(121)
	await frames(12)
	await view("finish")
	await view("landmark", Vector3(10,10.5,9), Vector3(1,7,2))
	await begin_game()
	player.global_position = game.checkpoint.position
	await frames(215)
	check(events == 2 and game.stage_name() == "RETURN" and motion.props.size() == 41 and player.is_on_coffee(), "second transition")
	print("ENV events=",events," CHECKS=",checks," FAILURES=",failures)
	get_tree().quit(int(failures > 0))

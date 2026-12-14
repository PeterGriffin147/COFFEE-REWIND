extends Node

var shell := preload("res://scenes/ui/main_menu.tscn").instantiate()
var player: Player
var phase: Node
var pool: MeshInstance3D
var slime: SlimeVisual
var mask: ColorRect
var previous_pool: Mesh
var teleports := 0
var failure_tick := 0
var capture := OS.get_environment("DEATH_CAPTURE") == "1"


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func shot(id: String) -> void:
	if not capture:
		return
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	if id == "black":
		for x in range(0,picture.get_width(),8):
			for y in range(0,picture.get_height(),8):
				assert(picture.get_pixel(x,y).v < 0.01)
	if OS.get_environment("CHECK_MASK_ONLY") == "1":
		if id == "black":
			print("PASS mask ",picture.get_size())
		return
	assert(picture.save_png("res://docs/death_%s.png" % id) == OK)


func place(point: Vector3) -> void:
	player.clear_motion()
	player.position = point
	player.reset_physics_interpolation()


func on_reset() -> void:
	assert(mask.visible and mask.color.a == 1 and player.life == Player.Life.RESPAWNING)
	assert(player.position.is_equal_approx(player._spawn_transform.origin))
	assert(player.caffeine_meter.get_caffeine() == 0 and player.velocity.is_zero_approx())
	assert(not pool.visible and slime.visible and slime.transform == slime._rest)
	teleports += 1


func verify(id: String, angle: float = 0.0) -> void:
	for i in 480:
		if player.recovering():
			break
		await frames(1)
	assert(player.life == Player.Life.MELTING)
	var body := slime.get_node("Slime").find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	assert(pool.mesh != null and pool.mesh != previous_pool)
	previous_pool = pool.mesh
	assert(pool.get_active_material(0) == body.get_active_material(0))
	assert(pool.get_active_material(0) != null)
	print("MELT ", id, " ", pool.mesh.resource_path.get_file(), " ", pool.get_active_material(0).albedo_color)
	var tick := failure_tick
	var start := player.global_position
	var charge := player.caffeine_meter.get_caffeine()
	var count := player.death_count
	var resets := teleports
	var manual: int = phase.stats.restarts
	var jumps: int = phase.stats.jumps
	var spent: float = phase.stats.outbound + phase.stats.returning
	var view := player.camera_pivot.rotation
	var shape: CapsuleShape3D = player.get_node("CollisionShape3D").shape
	var surfaces := get_tree().get_nodes_in_group("coffee_surface").size()
	Input.action_press("move_forward")
	Input.action_press("jump")
	player.die("duplicate")
	player.restart_checkpoint()
	player.respawn()
	await frames(9)
	assert(player.velocity.is_zero_approx() and player.get_carry_velocity().is_zero_approx())
	assert(player.caffeine_meter.get_caffeine() == charge and player.position == start)
	assert(pool.visible and slime.visible and slime.scale.y < 0.8)
	if id == "flat":
		await shot("collapse")
		var pause_start := Engine.get_physics_frames()
		shell.pause_run()
		var pose := slime.transform
		var time: float = phase.stats.outbound
		await get_tree().create_timer(0.25).timeout
		assert(slime.transform == pose and phase.stats.outbound == time)
		shell.resume()
		tick += Engine.get_physics_frames()-pause_start
	await frames(10)
	assert(not slime.visible and pool.visible and pool.mesh == previous_pool)
	assert(pool.global_basis.y.normalized().dot(Vector3.UP.rotated(Vector3.BACK,-deg_to_rad(angle))) > 0.9999)
	assert(not pool.is_in_group("coffee_surface") and pool.get_child_count() == 0)
	assert(get_tree().get_nodes_in_group("coffee_surface").size() == surfaces)
	assert(absf(pool.global_position.y - player.get_foot_position().y) < 0.06)
	if id in ["flat","slope","fall"]:
		await shot(id)
	Input.action_release("move_forward")
	Input.action_release("jump")
	while player.life == Player.Life.FADE_OUT:
		assert(player.position == start and player.camera_pivot.rotation == view)
		await frames(1)
	assert(player.position == start and mask.color.a == 1)
	if id == "flat":
		await shot("black")
	if teleports == resets:
		await player.respawned
	assert(teleports == resets+1)
	await player.recovery_finished
	assert(not mask.visible and not player.recovering())
	assert(shape.radius == 0.25 and shape.height == 1.0 and player.scale == Vector3.ONE)
	assert(player.death_count == count and phase.stats.deaths == count and phase.stats.jumps == jumps)
	assert(phase.stats.restarts == manual and teleports == resets+1)
	var cost: float = phase.stats.outbound + phase.stats.returning - spent
	assert(cost >= 0.96 and cost < 1.06)
	print("PASS ",id," frames=",Engine.get_physics_frames()-tick," time=",cost," deaths=",count)
	await frames(22)
	assert(player.is_on_coffee() and player.camera_pivot.is_processing_unhandled_input())


func _ready() -> void:
	shell.settings_path = "user://transition_test.cfg"
	add_child(shell)
	shell.start_game()
	phase = shell.phase
	player = phase.player
	mask = player.get_node("DeathOverlay/Black")
	slime = player.get_node("VisualRoot/SlimeVisual")
	pool = player.get_node("MeltPool")
	player.respawned.connect(on_reset)
	player.died.connect(func(_reason: String): failure_tick = Engine.get_physics_frames())
	await frames(30)
	place(Vector3(7,0.65,6))
	await verify("flat")
	place(Vector3(12,0.65,7))
	await verify("repeat")
	place(phase.branches.get_node("Side1_3").position + Vector3.UP*0.6)
	await frames(20)
	assert(phase.stats.beans.size() == 1)
	Input.action_press("move_forward")
	await verify("branch")
	Input.action_release("move_forward")
	assert(phase.stats.beans.size() == 1)
	var foam: CoffeeFoam = shell.world.get_node("FlatLevel/C1_Foam5")
	place(foam.position + Vector3.UP*0.6)
	await frames(50)
	assert(foam.state == CoffeeFoam.State.DISSOLVING)
	await verify("foam")
	assert(foam.state == CoffeeFoam.State.IDLE)
	place(Vector3(99.33,-4,11))
	await verify("slope",20)
	var flow: CoffeePuddle = shell.world.get_node("SlopeLevel/F_Flow1")
	while not flow.visible or flow.get_remaining_distance() < 1.2:
		await frames(1)
	place(flow.position + Vector3.UP*0.6)
	await frames(15)
	assert(player.get_current_coffee_surface() == flow and player.get_ride_velocity().length() > 0)
	await verify("recycle",10)
	var deaths := player.death_count
	player.checkpoint_restarted.connect(func(): failure_tick = Engine.get_physics_frames())
	Input.action_press("respawn")
	await frames(2)
	Input.action_release("respawn")
	assert(player.life == Player.Life.FADE_OUT and not pool.visible and pool.mesh == previous_pool)
	player.restart_checkpoint()
	player.die("blocked")
	await player.recovery_finished
	assert(player.death_count == deaths and phase.stats.restarts == 1)
	print("PASS R frames=",Engine.get_physics_frames()-failure_tick)
	place(phase.checkpoint.position)
	await frames(35)
	assert(phase.stage_name() == "TRANSITION")
	player.die("blocked")
	player.restart_checkpoint()
	await frames(180)
	assert(phase.stage_name() == "RETURN" and player.death_count == deaths)
	var floating: Node3D = phase.platforms.get_node("D2_Foam3")
	place(floating.position + Vector3.UP*0.6)
	await frames(30)
	assert(floating.coffee.state == CoffeeFoam.State.DISSOLVING)
	await verify("return_foam")
	assert(floating.coffee.is_solid() and floating.get_node("Support").shape != null)
	place(Vector3(40,2,18))
	await verify("fall")
	assert(is_equal_approx(player.gravity,5.4) and phase.stage_name() == "RETURN")
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	assert(player.velocity.y > 0)
	var lift: Node3D = phase.platforms.get_node("G_Flow4")
	while lift.get_velocity().y < 0.35:
		await frames(1)
	place(lift.position + Vector3.UP*0.54)
	await frames(6)
	assert(player.get_current_coffee_surface() == lift.coffee)
	var frozen := player.position
	player.die("exit")
	await frames(12)
	assert(player.position == frozen and player.velocity == Vector3.ZERO)
	print("PASS lift cannot push melting player")
	await frames(22)
	shell.pause_run()
	shell.show_menu()
	await frames(3)
	assert(not is_instance_valid(player))
	shell.start_game()
	await frames(20)
	assert(not shell.phase.player.recovering() and shell.phase.stats.deaths == 0)
	assert(not shell.phase.player.get_node("DeathOverlay/Black").visible)
	print("PASS gravity lock, jump, quit mid-transition and new game")
	get_tree().quit()

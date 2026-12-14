extends Node3D

const MAIN := preload("res://scenes/main.tscn")
const GOLD := Color("D99B48")
const ORANGE := Color("B86B36")
var world: Node3D
var phase: Node
var player: Player
var label: Label
var camera := Camera3D.new()
var checks := 0
var failed := 0


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		print("FAIL ", message)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func load_level() -> void:
	if world:
		world.free()
	world = MAIN.instantiate()
	add_child(world)
	phase = world.get_node("GamePhase")
	player = phase.player
	label = phase.get_node("Overlay/CheckpointSaved")
	world.get_node("FlatLevel/DebugHud").set_process(false)
	world.get_node("FlatLevel/DebugHud").hide()
	camera.make_current()
	await frames(10)
	check(not label.visible and label.text == "CHECKPOINT SAVED", "silent spawn")
	for level in ["FlatLevel", "SlopeLevel"]:
		var root := world.get_node(level + "/Checkpoints")
		for area in root.get_children():
			check(area.has_node("Spawn") and area.has_node("CollisionShape3D") and area.find_children("*","MeshInstance3D").is_empty(), "no old pad")
	check_color(world.get_node("FlatLevel/A0_Spawn"), GOLD)
	check_color(world.get_node("FlatLevel/C2"), ORANGE)
	check_color(phase.trigger, ORANGE)


func check_color(pad: CoffeePuddle, color: Color) -> void:
	var mat := pad.model_instance.get_active_material(0) as StandardMaterial3D
	check(mat.albedo_color.is_equal_approx(color), str(pad.name, " expected ",color," saw ",mat.albedo_color))
	check(mat != pad.model_instance.mesh.surface_get_material(0), "isolated material")


func place(at: Vector3) -> void:
	player.clear_motion()
	player.global_position = at
	await frames(8)


func shot(file: String, pad: CoffeePuddle, offset: Vector3) -> void:
	if OS.get_environment("CHECKPOINT_CAPTURE") != "1":
		return
	camera.position = pad.global_position + offset
	camera.look_at(pad.global_position + Vector3.UP * 0.32)
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	check(image.save_jpg("res://docs/checkpoints/" + file + ".jpg", 0.93) == OK, file)


func check_palette(expected: int) -> void:
	var materials := {}
	var pending := 0
	var active := 0
	for pad: CoffeePuddle in get_tree().get_nodes_in_group("coffee_surface"):
		var model := pad.model_instance
		materials[model.mesh.surface_get_material(0)] = true
		var mat := model.get_active_material(0) as StandardMaterial3D
		pending += int(mat.albedo_color.is_equal_approx(ORANGE))
		active += int(mat.albedo_color.is_equal_approx(GOLD))
	check(materials.size() == 3, "three base materials")
	check(active == 1 and pending == expected - 1, "one current checkpoint and correct pending count")


func recovery(pad: CoffeePuddle) -> void:
	player.die("checkpoint visual test")
	await player.recovery_finished
	await frames(6)
	check(player.is_on_coffee() and player.get_current_coffee_surface() == pad, "death on " + str(pad.name))
	check_color(pad, GOLD)
	Input.action_press("respawn")
	await frames(2)
	Input.action_release("respawn")
	await frames(45)
	check(not player.recovering() and player.get_current_coffee_surface() == pad, "restart on " + str(pad.name))
	check_color(pad, GOLD)
	check(not label.visible, "respawn silent")


func _ready() -> void:
	add_child(camera)
	camera.fov = 55
	await load_level()
	var regular: CoffeePuddle = world.get_node("FlatLevel/B5_Checkpoint")
	var original := regular.model_instance.get_active_material(0)
	var spawn: CoffeePuddle = world.get_node("FlatLevel/A0_Spawn")
	check_palette(6)
	await shot("spawn", spawn, Vector3(-5,4,2))
	var previous := spawn
	for level_name in ["FlatLevel", "SlopeLevel"]:
		var level := world.get_node(level_name)
		for i in range(1 if level_name == "FlatLevel" else 0, level.checkpoints_root.get_child_count()):
			var pad: CoffeePuddle = level.checkpoint_coffees[i]
			var marker: Marker3D = level.checkpoints_root.get_child(i).get_node("Spawn")
			var view := Vector3(-4,5,4) if level_name == "FlatLevel" else Vector3(1,6,4)
			check_color(pad, ORANGE)
			if level_name == "FlatLevel" and i == 1:
				await shot("pending", pad, view)
			await place(marker.global_position)
			check(level.get_active_checkpoint_index() == i and label.visible, "activated " + str(pad.name))
			check(player.get_current_coffee_surface() == pad, "matches marker " + str(pad.name))
			check_color(previous, ORANGE)
			check_color(pad, GOLD)
			check(regular.model_instance.get_active_material(0) == original and not regular.model_instance.get_surface_override_material(0), "ordinary coffee unaffected")
			print("SAVE ", pad.name, " at ", player.get_spawn_foot_position(), " total ", get_tree().get_nodes_in_group("coffee_surface").size())
			await shot(str(pad.name), pad, view)
			if level_name == "FlatLevel" and i == 1:
				get_tree().paused = true
				await frames(110)
				check(label.visible and is_equal_approx(label.modulate.a,1.0), "pause holds label")
				get_tree().paused = false
				await frames(78)
				check(label.visible and is_equal_approx(label.modulate.a,1.0), "initial hold")
				await frames(12)
				check(label.modulate.a > 0.0 and label.modulate.a < 1.0, "fading")
				await frames(18)
				check(not label.visible, "fade finished")
				await place(spawn.global_position + Vector3.UP * 0.55)
				await place(marker.global_position)
				check(not label.visible, "re-entry silent")
				await recovery(pad)
				check(phase.stats.restarts == 1 and phase.stats.deaths == 1, "outbound stats")
			previous = pad
			await frames(115)
	await place(phase.checkpoint.position)
	check(phase.stage_name() == "TRANSITION" and label.visible, "basin activates")
	check_color(phase.trigger, GOLD)
	check(not previous.model_instance.get_surface_override_material(0) and not spawn.model_instance.get_surface_override_material(0), "outbound tint cleared")
	var first: CoffeePuddle = phase.platforms.get_node("G_Flow5").coffee
	check_color(first, ORANGE)
	await shot("transition", phase.trigger, Vector3(6,7,6))
	await frames(380)
	check(phase.stage_name() == "RETURN" and not label.visible, "return silent")
	check_color(phase.trigger, GOLD)
	check_palette(5)
	previous = phase.trigger
	var return_count := 0
	for row in phase.platforms.ROUTE:
		if row[2] == 0 or row[2] == 5:
			continue
		var support: Node = phase.platforms.get_node(NodePath(row[0]))
		var pad: CoffeePuddle = support.coffee
		check_color(pad, ORANGE)
		await place(support.home + Vector3.UP * 0.55)
		check(phase._return_index == row[2] and label.visible, "return saved " + str(pad.name))
		check_color(previous, ORANGE)
		check_color(pad, GOLD)
		print("SAVE RETURN ", pad.name, " gravity=", player.gravity)
		if row[2] == 1:
			await shot("return", pad, Vector3(8,5,4))
		await frames(115)
		check(not label.visible, "no repeated timer")
		if row[2] == 2:
			await recovery(pad)
			check(phase.stats.restarts == 2 and phase.stats.deaths == 2 and is_equal_approx(player.gravity,5.4), "return stats")
			await shot("respawn", pad, Vector3(8,5,4))
		previous = pad
		return_count += 1
	check_palette(5)
	check(return_count == 4 and not spawn.model_instance.get_surface_override_material(0), "finish is not a checkpoint")
	await load_level()
	print("CHECKS=", checks, " FAILURES=", failed)
	get_tree().quit(1 if failed else 0)

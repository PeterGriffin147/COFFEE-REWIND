extends Node3D

const WORLD := preload("res://scenes/main.tscn")
const Distribution := preload("res://scripts/levels/coffee_distribution.gd")
const VISUALS := preload("res://resources/coffee/visuals.tres")
var capture := OS.get_environment("SHAPE_CAPTURE") == "1"
var failures := 0
var camera := Camera3D.new()
var maximum_error := 0.0


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", label)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func shot(key: String, center: Vector3, width: float) -> void:
	if not capture:
		return
	camera.make_current()
	camera.size = width
	camera.position = center + Vector3.UP * 45.0
	camera.rotation_degrees = Vector3(-90,0,0)
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	check(image.save_jpg("res://docs/shapes/" + key + ".jpg", 0.96) == OK, key)


func verify(pads: Dictionary) -> void:
	var base: Mesh = VISUALS.mesh_for_scene(VISUALS.COFFEE)
	for pad: CoffeePuddle in pads:
		check(pad.model_instance.mesh == pads[pad], "changed mesh " + str(pad.name))
		if pad is CoffeeFoam:
			check(pads[pad] in [VISUALS.mesh_for_scene(VISUALS.CREAM), VISUALS.mesh_for_scene(VISUALS.MILK)], "foam")
			continue
		check(pads[pad].surface_get_material(0) == base.surface_get_material(0), "changed coffee material")
		var original := VISUALS.outline(base, VISUALS.pose(pad.name, base, pad.size))
		var ratio := pad._return_xz
		var expected := VISUALS._top_area(original) * ratio.x * ratio.y
		var error := absf(VISUALS._top_area(pad.get_outline()) / expected - 1)
		maximum_error = maxf(error, maximum_error)
		check(error < 0.00001, "area " + str(pad.name))


func _ready() -> void:
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	var seen := []
	for value in Distribution.SEEDS:
		var world := WORLD.instantiate()
		world.shape_seed = value
		add_child(world)
		var phase: Node = world.get_node("GamePhase")
		var player: Player = phase.player
		var pads := {}
		var counts := {}
		var signature := []
		for pad: CoffeePuddle in get_tree().get_nodes_in_group("coffee_surface"):
			var mesh := pad.model_instance.mesh
			pads[pad] = mesh
			if pad is CoffeeFoam:
				continue
			var id := VISUALS.VARIANTS.find_custom(func(scene: PackedScene) -> bool:
				return VISUALS.mesh_for_scene(scene) == mesh) + 1
			counts[id] = counts.get(id,0)+1
			signature.append(id)
			check(id > 0 and pad._shape_seed == value, "seed or model " + str(pad.name))
		check(pads.size() == 58 and counts.size() == 7 and not seen.has(signature), "distribution")
		seen.append(signature)
		print("SHAPES ", value, " ", counts)
		world.get_node("FlatLevel/DebugHud").hide()
		world.get_node("FlatLevel/CaffeineHud").hide()
		phase.get_node("Overlay").hide()
		await frames(25)
		verify(pads)
		await shot("flat_%d" % value, Vector3(19,0,0), 38)
		await shot("slope_%d" % value, Vector3(104,0,0), 49)
		await frames(400)
		verify(pads)
		player.restart_checkpoint()
		await player.recovery_finished
		verify(pads)
		player.global_position = phase.checkpoint.global_position
		await frames(210)
		check(phase.stage_name()=="RETURN", "return")
		verify(pads)
		await shot("return_%d" % value, Vector3(95,0,0), 62)
		player.die("shape reset")
		await player.recovery_finished
		verify(pads)
		world.queue_free()
		await frames(2)
	if not OS.has_environment("COFFEE_SHAPE_SEED"):
		var rolls := []
		for i in 6:
			var fresh := WORLD.instantiate()
			add_child(fresh)
			var seed_value: int = fresh.shape_seed
			check(seed_value in Distribution.SEEDS and (rolls.is_empty() or rolls.back() != seed_value), "new game")
			rolls.append(seed_value)
			fresh.queue_free()
			await frames(2)
		print("SHAPES new games ", rolls)
	print("SHAPES max relative area error=", maximum_error, " failures=", failures)
	get_tree().quit(int(failures > 0))

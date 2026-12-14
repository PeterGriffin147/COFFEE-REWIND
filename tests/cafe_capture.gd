extends Node3D

const Bounds := preload("res://tests/decor_bounds.gd")

## Set CAFE_CAPTURE=1 for Compatibility screenshots and fixed-view timings.
var world: Node3D
var phase: Node
var player: Player
var camera: Camera3D
var decor: Node3D
var capture := OS.get_environment("CAFE_CAPTURE") == "1"
var failures := 0
var props: Array[AABB] = []
var names: Array[String] = []
var initial: Dictionary[MeshInstance3D, Transform3D] = {}


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", message)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func view(key: String, bench := false) -> void:
	if not capture:
		return
	world.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 45:
		await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if decor:
		check(image.save_jpg("res://docs/cafe/" + key + ".jpg", 0.93) == OK, "capture " + key)
	if bench:
		var batches: Array[float] = []
		for b in 5:
			var start := Time.get_ticks_usec()
			for i in 180:
				await RenderingServer.frame_post_draw
			batches.append((Time.get_ticks_usec() - start) / 180000.0)
		batches.sort()
		print("CAFE ", key, " ", image.get_size(), " ms=", snappedf(batches[2],0.001),
			" draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			" texMiB=", snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.001),
			" videoMiB=", snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.001))
	world.process_mode = Node.PROCESS_MODE_INHERIT


func player_view(key: String, pad: CoffeePuddle, yaw: float, bench := false) -> void:
	player.clear_motion()
	player.global_position = pad.global_position + Vector3.UP * 0.55
	player.camera_pivot.rotation.y = deg_to_rad(yaw)
	await frames(10)
	check(player.get_current_coffee_surface() == pad, key + " not grounded")
	await view(key, bench)


# Compare conservative world-space bounds, including both endpoints for linear flows
# and both extrema for floating motion. The buffer extends 20 cm past the outline.
func inspect_decor() -> void:
	check(decor.find_children("*", "CollisionObject3D", true, false).is_empty(), "decor collision")
	check(decor.get_child_count() == 19, "cluster count")
	var materials := {}
	var triangles := 0
	for mesh: MeshInstance3D in decor.find_children("*", "MeshInstance3D", true, false):
		initial[mesh] = mesh.global_transform
		materials[mesh.get_active_material(0)] = true
		triangles += mesh.mesh.surface_get_array_index_len(0) / 3
		var bounds := AABB(mesh.global_position, Vector3.ZERO)
		for pt: Vector3 in mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			bounds = bounds.expand(mesh.to_global(pt))
		props.append(bounds)
		names.append(str(mesh.get_parent().get_parent().name))
		check(bounds.position.x >= 0 and bounds.end.x <= 136.053 and bounds.position.z >= -14 and bounds.end.z <= 14, "table edge " + str(mesh.get_path()))
	var expected := [
		preload("res://assets/materials/post_jam/demitasse.tres"),
		preload("res://assets/materials/post_jam/porcelain.tres"),
		preload("res://assets/materials/post_jam/pastry.tres"),
		preload("res://assets/materials/post_jam/brass.tres"),
	]
	check(props.size() == 40 and materials.size() == expected.size(), "shared tableware")
	for mat in expected:
		check(materials.has(mat), mat.resource_path)
	print("CAFE props=", props.size(), " materials=", materials.size(), " triangles=", triangles)


func check_clearance(returning: bool) -> void:
	var nearest := INF
	var pair := ""
	var moving := 0
	var pads := get_tree().get_nodes_in_group("coffee_surface")
	check(pads.size() == 58, "coffee count")
	for pad: CoffeePuddle in pads:
		var mover := pad.get_node_or_null("CoffeeMover") as CoffeeMover
		var start := pad.global_position
		var end := start
		if returning and pad.support:
			start = pad.support.home - pad.support.amplitude
			end = pad.support.home + pad.support.amplitude
		elif not returning and mover:
			start = pad.get_parent_node_3d().to_global(mover.start_position)
			end = pad.get_parent_node_3d().to_global(mover.end_position)
		moving += int(start != end)
		var sweep := AABB(start, Vector3.ZERO)
		for pt in pad.get_outline():
			var d := pad.global_basis * Vector3(pt.x, 0, pt.y)
			sweep = sweep.expand(start + d).expand(end + d)
		sweep = sweep.grow(0.2)
		if returning:
			sweep.position.y -= 0.66
			sweep.size.y += 0.66
		for i in props.size():
			var gap := (sweep.position - props[i].end).max(props[i].position - sweep.end).max(Vector3.ZERO).length()
			if gap < nearest:
				nearest = gap
				pair = str(pad.name, " / ", names[i])
			check(gap > 0, "overlap " + str(pad.name, " / ", names[i]))
	print("CAFE ", phase.stage_name(), " moving=", moving, " clearance=", nearest, " ", pair)


func _ready() -> void:
	world = preload("res://scenes/main.tscn").instantiate()
	add_child(world)
	phase = world.get_node("GamePhase")
	player = phase.player
	world.get_node("FlatLevel/DebugHud").set_process(false)
	world.get_node("FlatLevel/DebugHud").hide()
	decor = world.get_node_or_null("CafeDecor")
	if not decor and not capture:
		check(false, "missing CafeDecor")
	if decor:
		inspect_decor()
		check_clearance(false)
	await frames(15)
	await view("spawn")
	await player_view("flat", world.get_node("FlatLevel/B2"), -118, true)
	player.camera_pivot.rotation.y = deg_to_rad(-85)
	await frames(3)
	await view("breakfast")
	await player_view("pastry", world.get_node("FlatLevel/C2"), -73)
	await player_view("slope", world.get_node("SlopeLevel/F_Start"), -90, true)
	player.camera_pivot.rotation.y = deg_to_rad(-60)
	await frames(3)
	await view("gentle")
	camera = Camera3D.new()
	add_child(camera)
	camera.make_current()
	var hud := world.get_node("FlatLevel/CaffeineHud")
	hud.hide()
	phase.get_node("Overlay").hide()
	camera.fov = 65
	camera.position = Vector3(105, -0.5, -3)
	camera.look_at(Vector3(118, -13, 0))
	await view("steep")
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 200
	camera.position = Vector3(68, 100, 0)
	camera.rotation_degrees = Vector3(-90, 0, 0)
	camera.size = 80
	await view("map")
	camera.size = 34
	camera.position.x = 24
	await view("west")
	camera.position.x = 62
	await view("east")
	player.global_position = phase.checkpoint.position
	player.clear_motion()
	var lift_hits := {}
	for frame in 385:
		await get_tree().physics_frame
		if decor and phase.stage_name() == "TRANSITION":
			Bounds.update(phase, props, names)
			for support in phase.platforms.get_children():
				var model: MeshInstance3D = support.coffee.model_instance
				var box := Bounds.model_box(model)
				var mover := support.coffee.get_node_or_null("CoffeeMover") as CoffeeMover
				if mover:
					# A different arrival time can start the lift anywhere along this linear track.
					var weight := smoothstep(0.0, phase.duration, phase._elapsed)
					var delta_origin: Vector3 = support._origin.origin
					var a := box
					var b := box
					a.position += (mover.start_position - delta_origin) * (1.0 - weight)
					b.position += (mover.end_position - delta_origin) * (1.0 - weight)
					box = a.merge(b)
				for i in props.size():
					if Bounds.crosses(props[i], names[i], box, support, phase._elapsed):
						lift_hits[str(support.name, " / ", names[i])] = true
	check(lift_hits.is_empty(), "lift " + str(lift_hits))
	check(phase.stage_name() == "RETURN", "no return")
	if decor:
		Bounds.update(phase, props, names)
		check_clearance(true)
		for i in props.size():
			for j in i:
				check(not props[i].intersects(props[j]), "drift " + names[i] + " / " + names[j])
		for mesh in initial:
			check(mesh.global_position.distance_to(initial[mesh].origin) > 1, "decor did not lift")
	camera.size = 80
	camera.position.x = 68
	await view("return_map")
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.position = Vector3(69, 15, 9)
	camera.look_at(Vector3(49, 2, -1))
	await view("high")
	hud.show()
	phase.get_node("Overlay").show()
	player.get_node("CameraPivot/SpringArm3D/Camera3D").make_current()
	await player_view("return", phase.platforms.get_node("E3_Finish").coffee, 122, true)
	print("CAFE failures=", failures)
	get_tree().quit(1 if failures else 0)

extends Node3D

const MAIN := preload("res://scenes/main.tscn")
var checks := 0
var failures := 0
var capture := OS.get_environment("CUP_CAPTURE") == "1"


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", message)


func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func shot(view: String) -> void:
	if not capture:
		return
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	check(image.save_jpg("res://docs/cup/" + view + ".jpg", 0.92) == OK, view)


func _ready() -> void:
	var world := MAIN.instantiate()
	add_child(world)
	var cup: Node3D = world.get_node("TippedCup")
	var mesh: MeshInstance3D = cup.get_node("cup")
	var initial := cup.global_transform
	var phase := world.get_node("GamePhase")
	var player: Player = phase.player
	var pivot: Node3D = player.get_node("CameraPivot")
	var camera: Camera3D = pivot.get_node("SpringArm3D/Camera3D")
	var spawn: CoffeePuddle = world.get_node("FlatLevel/A0_Spawn")
	var first: CoffeePuddle = world.get_node("FlatLevel/A1")
	var slime: MeshInstance3D = player.get_node("VisualRoot/SlimeVisual/Slime").find_children("*", "MeshInstance3D", true, false)[0]
	var player_height := (slime.global_transform * slime.get_aabb()).size.y
	var verts: PackedVector3Array = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var bounds := AABB(mesh.to_global(verts[0]), Vector3.ZERO)
	var contacts := PackedVector3Array()
	var lip := PackedVector3Array()
	for vertex in verts:
		var point := mesh.to_global(vertex)
		bounds = bounds.expand(point)
		if absf(point.y) < 0.001 and not contacts.has(point):
			contacts.append(point)
			if vertex.y > 0.19:
				lip.append(point)
	print("CUP ", initial.origin, " euler ", cup.rotation_degrees, " scale ", cup.scale)
	print("CUP bounds ", bounds, " contacts ", contacts, " player ", player_height, " ratio ", bounds.size.y / player_height)
	check(bounds.size.y / player_height >= 4.0 and bounds.size.y / player_height <= 5.0, "height")
	check(absf(bounds.position.y) < 0.001 and contacts.size() >= 4, "rim and foot on table")
	check(bounds.position.x > 0 and bounds.end.x < 80 and bounds.position.z > -14 and bounds.end.z < 14, "inside deck")
	check(lip.size() >= 2 and spawn.contains_global_point(lip[0].lerp(lip[1], 0.5)), "coffee meets lip")
	var axis := cup.global_basis.y.slide(Vector3.UP).normalized()
	var toward := (first.global_position - cup.global_position).slide(Vector3.UP).normalized()
	check(axis.dot(toward) > 0.999, "aimed at A1")
	check(cup.find_children("*", "CollisionObject3D", true, false).is_empty(), "no physics")
	check(not cup.is_in_group("coffee_surface") and not mesh.is_in_group("coffee_surface"), "no coffee")
	check(get_tree().get_nodes_in_group("coffee_surface").size() == 58, "same pads")
	await frames(12)
	check(camera.is_current() and player.get_current_coffee_surface() == spawn, "real spawn")
	print("CAMERA ", camera.global_position, " distance=",camera.global_position.distance_to(player.global_position))
	check(absf(camera.global_position.distance_to(player.global_position) - 5.0) < 0.001, "original spring length")
	check(not bounds.intersects_segment(camera.global_position, player.global_position), "spawn clear")
	check(not bounds.intersects_segment(camera.global_position, first.global_position), "A1 clear")
	await shot("spawn")
	var yaw := pivot.rotation.y
	pivot.rotation.y = deg_to_rad(-11.0)
	await frames(5)
	check(absf(camera.global_position.distance_to(player.global_position) - 5.0) < 0.001, "orbit spring length")
	await shot("orbit")
	pivot.rotation.y = yaw
	var hud := world.get_node("FlatLevel/CaffeineHud")
	hud.hide()
	phase.get_node("Overlay").hide()
	var overview := Camera3D.new()
	add_child(overview)
	overview.make_current()
	overview.fov = 53
	overview.position = Vector3(3.1, 3.1, -4.5)
	overview.look_at(Vector3(2, 0.95, 2))
	await shot("detail")
	overview.projection = Camera3D.PROJECTION_ORTHOGONAL
	overview.position = Vector3(7, 45, -0.5)
	overview.rotation_degrees = Vector3(-90, 0, 0)
	overview.size = 14
	await shot("top")
	overview.position = Vector3(68, 90, 0)
	overview.far = 180
	overview.size = 80
	await shot("map")
	hud.show()
	phase.get_node("Overlay").show()
	camera.make_current()
	player.global_position = phase.checkpoint.global_position
	player.clear_motion()
	await frames(60)
	check(phase.stage_name() == "TRANSITION" and cup.global_position.y > initial.origin.y, "cup lifts")
	await frames(335)
	var destination: Vector3 = phase.environment_motion.landmark_center
	check(phase.stage_name() == "RETURN" and mesh.to_global(mesh.get_aabb().get_center()).distance_to(destination) <= 0.501, "cup by finish")
	check(cup.get_parent() == world and get_tree().get_nodes_in_group("coffee_surface").size() == 58, "separate from route")
	var penultimate := phase.platforms.get_node("A2") as Node3D
	player.global_position = penultimate.global_position + Vector3.UP * 0.55
	player.clear_motion()
	pivot.rotation.y = deg_to_rad(96.0)
	await frames(10)
	check(player.get_current_coffee_surface() == penultimate.get("coffee"), "on A2")
	await shot("return")
	overview.projection = Camera3D.PROJECTION_PERSPECTIVE
	overview.fov = 62
	overview.position = Vector3(10.5,8,4.2)
	overview.look_at(Vector3(2,3.8,1.2))
	overview.make_current()
	hud.hide()
	phase.get_node("Overlay").hide()
	await shot("landmark")
	hud.show()
	phase.get_node("Overlay").show()
	camera.make_current()
	player.global_position = spawn.global_position + Vector3.UP * 0.55
	player.clear_motion()
	await frames(12)
	var finished := cup.global_transform
	await frames(10)
	check(phase.stage_name() == "COMPLETED" and finished.is_equal_approx(cup.global_transform), "finish stops drift")
	print("CHECKS=", checks, " FAILURES=", failures)
	get_tree().quit(1 if failures else 0)

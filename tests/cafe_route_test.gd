extends "res://tests/game_loop.gd"

const Bounds := preload("res://tests/decor_bounds.gd")

## Observe the existing end-to-end input replay. No inputs or camera transforms are set here.
var bounds: Array[AABB] = []
var names: Array[String] = []
var hits := {}
var closest := INF
var nearest := ""
var samples := 0
var bean_views := 0
var observed := {}
var camera: Camera3D
var observed_world: Node
var checked_return := false
var targets: Array[Node3D] = []


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not is_instance_valid(phase) or phase.stage == phase.Stage.COMPLETED:
		return
	if not camera:
		observed_world = shell.world
		var props := observed_world.get_node("CafeDecor")
		for part: MeshInstance3D in props.find_children("*", "MeshInstance3D", true, false):
			var box := AABB(part.global_position, Vector3.ZERO)
			for v: Vector3 in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				box = box.expand(part.to_global(v))
			bounds.append(box)
			names.append(str(part.get_parent().get_parent().name, "/", part.name))
		camera = player.get_node("CameraPivot/SpringArm3D/Camera3D")
	if shell.world != observed_world or player.recovering():
		return
	if not phase.is_outbound() and not checked_return:
		Bounds.update(phase, bounds, names)
		if phase.stage == phase.Stage.RETURN:
			checked_return = true
			for row in phase.platforms.ROUTE:
				targets.append(phase.platforms.get_node(str(row[0])))
			for branch in phase.platforms.BRANCHES:
				for row in branch.pads:
					targets.append(phase.platforms.get_node(str(row[0])))
	var p := player.global_position
	var eye := camera.global_position
	var beans: Dictionary = phase.branches.beans if phase.is_outbound() else phase.platforms.beans
	samples += 1
	for i in bounds.size():
		var box := bounds[i]
		# Conservative envelope around the one-metre player body, including visual width.
		var gap := (box.position - p).max(p - box.end).max(Vector3.ZERO).length()
		if gap < closest:
			closest = gap
			nearest = str(names[i], " ", p)
		if box.grow(0.55).has_point(p):
			hits["player " + names[i]] = p
		if box.grow(0.1).intersects_segment(eye, p) != null:
			hits["camera " + names[i]] = eye
	if phase.stage == phase.Stage.TRANSITION:
		for support in phase.platforms.get_children():
			var model: MeshInstance3D = support.coffee.model_instance
			var swept := Bounds.model_box(model)
			for i in bounds.size():
				if Bounds.crosses(bounds[i], names[i], swept, support, phase._elapsed):
					hits["lift " + names[i] + " " + str(support.name)] = swept.position
		return
	for landing in targets:
		var target := landing.global_position
		if p.distance_to(target) > 14 or p.distance_to(target) < 1.0:
			continue
		var facing := p - (target - p).slide(Vector3.UP).normalized() * 4.33 + Vector3.UP * 2.5
		for i in bounds.size():
			if bounds[i].intersects_segment(facing, target) != null:
				hits["landing " + names[i] + " " + str(landing.name)] = p
	for bean in beans.values():
		if not bean.is_visible_in_tree():
			continue
		var target: Vector3 = bean.global_position
		if p.distance_to(target) > 15.0:
			continue
		observed[bean.bean_id] = true
		bean_views += 1
		# Also check a view facing the reward, since the input replay can move backwards.
		var direction := (target - p).slide(Vector3.UP).normalized()
		var facing := p - direction * 4.33 + Vector3.UP * 2.5
		var in_view := camera.is_position_in_frustum(target)
		for i in bounds.size():
			if in_view and bounds[i].intersects_segment(eye, target) != null:
				hits["visible bean " + names[i] + " " + str(bean.bean_id)] = p
			if bounds[i].intersects_segment(facing, target) != null:
				hits["bean " + names[i] + " " + str(bean.bean_id)] = p


func _finish() -> void:
	print("AUDIT frames=", samples, " min=", closest, " near=", nearest, " beans=", observed.size(), " views=", bean_views)
	print("AUDIT hits=", hits)
	if not hits.is_empty() or bounds.size() != 41 or (outbound == "all" and observed.size() != 10):
		get_tree().quit(1)
		return
	await super._finish()

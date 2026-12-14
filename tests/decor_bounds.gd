extends RefCounted

## 包络每个顶点绕固定轴旋转一整圈的圆周，另计入完整的上下振幅。
static func envelope(prop) -> AABB:
	var mesh: MeshInstance3D = prop.node.get_child(0)
	var box := AABB(prop.target, Vector3.ZERO)
	for vertex: Vector3 in mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var arm: Vector3 = prop.start * (mesh.transform * vertex) - prop.center
		var along: Vector3 = arm.project(prop.axis)
		var radial := arm - along
		var perp: Vector3 = prop.axis.cross(radial)
		var r2 := radial * radial + perp * perp
		var half: Vector3 = Vector3(sqrt(r2.x), sqrt(r2.y), sqrt(r2.z)) + Vector3.UP * prop.amplitude
		box = box.expand(prop.target + along + half).expand(prop.target + along - half)
	return box


static func model_box(mesh: MeshInstance3D) -> AABB:
	var transform := mesh.global_transform
	var verts: PackedVector3Array = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var box := AABB(transform * verts[0], Vector3.ZERO)
	for v in verts:
		box = box.expand(transform * v)
	return box


static func update(phase: Node, boxes: Array[AABB], names: Array[String]) -> void:
	boxes.clear()
	names.clear()
	for prop in phase.environment_motion.props:
		var mesh: MeshInstance3D = prop.node.get_child(0)
		if phase.stage == phase.Stage.TRANSITION:
			boxes.append(model_box(mesh))
		else:
			boxes.append(envelope(prop))
		names.append(str(phase.environment_motion.get_path_to(prop.node)))

# 出生时杯口与 2 cm 厚的初始咖啡相接。只允许刚离桌时这段已有接触。
static func crosses(prop: AABB, path: String, platform: AABB, support: Node, elapsed: float) -> bool:
	if not prop.intersects(platform):
		return false
	return not (path.ends_with("/TippedCup") and support.name == &"A0_Spawn"
		and elapsed < 0.1 and platform.end.y - prop.position.y <= 0.02001)

@tool
extends Resource

const COFFEE := preload("res://assets/materials/coffee1.glb")
const VARIANTS := [
	COFFEE,
	preload("res://assets/materials/coffee2.glb"),
	preload("res://assets/materials/coffee3.glb"),
	preload("res://assets/materials/coffee4.glb"),
	preload("res://assets/materials/coffee5.glb"),
	preload("res://assets/materials/coffee6.glb"),
	preload("res://assets/materials/coffee7.glb"),
]
# 杯口、偏心重生点、短寿命泡沫后的落点、坡度接缝和坡底支撑要求固定轮廓。
const FIXED := [
	&"A0_Spawn", &"C2", &"E1", &"D4_Checkpoint",
	&"F_Lip", &"F_Start", &"G_SteepEntry", &"H_Start", &"H_EndFixed",
]
const MILK := preload("res://assets/materials/foam1.glb")
const CREAM := preload("res://assets/materials/foam2.glb")
# 仅替换两个模板的显示网格。原顶盖、水平尺寸和中心仍是所有布局的基准。
const PILOT_MESHES := {
	COFFEE: preload("res://assets/models/post_jam/espresso.glb"),
	MILK: preload("res://assets/models/post_jam/crema.glb"),
}
## 漂浮平台的基础厚度（米），再乘返程厚度倍率。
@export_range(0.02, 0.6, 0.01) var drop_depth := 0.22
## 返程局部 X、Z 尺寸倍率，检查点、坡底和终点保持原水平尺寸。
@export_custom(PROPERTY_HINT_RANGE, "0.1,2,0.01") var return_xz := Vector2(0.8, 0.8)
## 返程厚度倍率，沿本地 -Y 方向加厚。
@export_range(0.1, 8.0, 0.05) var return_depth_multiplier := 3.0
@export var coffee_material: StandardMaterial3D
@export var foam_material: StandardMaterial3D
## 按平台名覆盖模型朝向（度）及等比尺寸系数。
@export var angles: Dictionary[StringName, float] = {}
@export var factors: Dictionary[StringName, float] = {}
var _meshes: Dictionary[PackedScene, Mesh] = {}
var _rims: Dictionary[Mesh, PackedVector2Array] = {}
var _fit_boxes: Dictionary[Mesh, AABB] = {}
var _area_scale: Dictionary[Mesh, float] = {}


func model(id: StringName, foam: bool, seed_value := 4) -> Mesh:
	if foam:
		return mesh_for_scene(CREAM if id in [&"C3_Foam5", &"D3_Foam3"] else MILK)
	if id in FIXED:
		return mesh_for_scene(COFFEE)
	var index := str(seed_value, "/", id).hash() % VARIANTS.size()
	return mesh_for_scene(VARIANTS[index])


func _top_area(ring: PackedVector2Array) -> float:
	var twice := 0.0
	for i in ring.size():
		twice += ring[i - 1].cross(ring[i])
	return absf(twice) * 0.5


func mesh_for_scene(asset: PackedScene) -> Mesh:
	if not _meshes.has(asset):
		var source := asset.instantiate()
		var part := source.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var mesh := part.mesh
		if PILOT_MESHES.has(asset):
			var original := mesh.get_aabb()
			var rim := _top_rim(mesh)
			var sample: Node = PILOT_MESHES[asset].instantiate()
			var display := sample.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
			mesh = display.mesh
			sample.free()
			_rims[mesh] = rim
			# 只把新液滴的高度规格用于去程与上浮，避免倒角改变 XZ 归一化。
			var frame := mesh.get_aabb()
			original.position.y = frame.position.y
			original.size.y = frame.size.y
			_fit_boxes[mesh] = original
		elif asset in VARIANTS:
			# 每种变体只复制一次，沿用共享的咖啡底色，不改写导入资源。
			var base := mesh_for_scene(COFFEE)
			mesh = mesh.duplicate() as Mesh
			mesh.surface_set_material(0, base.surface_get_material(0))
			mesh.resource_name = asset.resource_path.get_file()
			_rims[mesh] = _top_rim(mesh)
			var box := _fit_box(base).size
			_area_scale[mesh] = sqrt(_top_area(_rims[base]) / (box.x * box.z * _top_area(_rims[mesh])))
		else:
			_rims[mesh] = _top_rim(mesh)
		_meshes[asset] = mesh
		source.free()
	return _meshes[asset]


# 顶盖内部边在相邻三角形中方向相反。抵消后沿单侧边走一圈，保留所有凹口。
func _top_rim(mesh: Mesh) -> PackedVector2Array:
	var top := mesh.get_aabb().end.y
	# get_faces() 经 TriangleMesh 量化，直接使用渲染顶点以免边界偏移。
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var faces := PackedVector3Array()
	for index in indices:
		faces.append(vertices[index])
	var edges := {}
	for i in range(0, faces.size(), 3):
		if minf(faces[i].y, minf(faces[i+1].y, faces[i+2].y)) < top - 0.00001:
			continue
		for j in 3:
			var a := faces[i+j]
			var b := faces[i+(j+1)%3]
			if not edges.erase([b,a]):
				edges[[a,b]] = true
	var links := {}
	for pair in edges:
		links[pair[0]] = pair[1]
	var ring := PackedVector2Array()
	if links.size() >= 3 and links.size() == edges.size():
		var start: Vector3 = links.keys()[0]
		var current := start
		while links.has(current):
			ring.append(Vector2(current.x,current.z))
			var next: Vector3 = links[current]
			links.erase(current)
			current = next
		if current == start and links.is_empty() and not Geometry2D.triangulate_polygon(ring).is_empty():
			if Geometry2D.is_polygon_clockwise(ring):
				ring.reverse()
			return ring
	push_error("Expected one closed flat coffee top: " + mesh.resource_path)
	return PackedVector2Array()


func _fit_box(mesh: Mesh) -> AABB:
	return _fit_boxes[mesh] if _fit_boxes.has(mesh) else mesh.get_aabb()


func pose(id: StringName, mesh: Mesh, size: Vector2) -> Transform3D:
	var box := _fit_box(mesh)
	var angle := deg_to_rad(angles.get(id, 0.0))
	var factor: float = factors.get(id, 1.1)
	var scale := sqrt(size.x * size.y / (box.size.x * box.size.z)) * factor
	# 等比缩放，保持与同规格 coffee1 的顶盖面积一致，不拉伸轮廓。
	if _area_scale.has(mesh):
		scale = sqrt(size.x * size.y) * factor * _area_scale[mesh]

	# 坡面拼接缝不能越过折线。限制沿坡长度，避免悬空。
	if id in [&"F_Lip", &"F_Start", &"G_SteepEntry", &"H_Start"]:
		angle = -PI / 2 if id in [&"F_Lip", &"G_SteepEntry"] else PI / 2
		scale = size.x / box.size.z
	var axis := Basis(Vector3.UP, angle).scaled(Vector3(scale,1.0 / box.size.y,scale))
	var center := box.get_center()
	center.y = box.end.y
	return Transform3D(axis, -(axis * center))


func outline(mesh: Mesh, transform: Transform3D) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in _rims[mesh]:
		var vertex := transform * Vector3(point.x,0,point.y)
		result.append(Vector2(vertex.x,vertex.z))
	return result

@tool
extends Resource

const COFFEE := preload("res://assets/models/post_jam/espresso.glb")
const VARIANTS := [
	COFFEE,
	preload("res://assets/models/post_jam/espresso_2.glb"),
	preload("res://assets/models/post_jam/espresso_3.glb"),
	preload("res://assets/models/post_jam/espresso_4.glb"),
	preload("res://assets/models/post_jam/espresso_5.glb"),
	preload("res://assets/models/post_jam/espresso_6.glb"),
	preload("res://assets/models/post_jam/espresso_7.glb"),
]
# 杯口、偏心重生点、短寿命泡沫后的落点、坡度接缝和坡底支撑要求固定轮廓。
const FIXED := [
	&"A0_Spawn", &"C2", &"E1", &"D4_Checkpoint",
	&"F_Lip", &"F_Start", &"G_SteepEntry", &"H_Start", &"H_EndFixed",
]
const MILK := preload("res://assets/models/post_jam/crema.glb")
const CREAM := preload("res://assets/models/post_jam/crema_2.glb")
const FOOTPRINTS := preload("res://resources/coffee/footprints.gd")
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
		# 使用参赛版存下的有序顶缘和水平基准，新模型只提供液滴高度。
		var key := asset.resource_path.get_file().get_basename()
		var data: Array = FOOTPRINTS.SHAPES[key]
		var corner: Vector2 = data[0]
		var span: Vector2 = data[1]
		var box := mesh.get_aabb()
		box.position = Vector3(corner.x, box.position.y, corner.y)
		box.size = Vector3(span.x, box.size.y, span.y)
		_fit_boxes[mesh] = box
		_rims[mesh] = PackedVector2Array(data.slice(2))
		if asset != COFFEE and asset in VARIANTS:
			var base := mesh_for_scene(COFFEE)
			var frame := _fit_box(base).size
			_area_scale[mesh] = sqrt(_top_area(_rims[base]) / (frame.x * frame.z * _top_area(_rims[mesh])))
		_meshes[asset] = mesh
		source.free()
	return _meshes[asset]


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

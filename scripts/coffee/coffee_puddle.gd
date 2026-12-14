@tool
class_name CoffeePuddle
extends Node3D

## 静态咖啡区域（非流体）。
##
## 负责三件事：形状、调试视觉、以及「点到咖啡边缘的距离」的几何计算。
## 不提供物理支撑（由桌面/平台支撑），也不做咖啡流动。
##
## 判定用的是**水平轮廓 + 很薄的垂直容差**，而不是角色碰撞体与 Area3D 的重叠：
## - `contains_global_point()`：点是否落在实际咖啡范围内；
## - `distance_to_edge_global()`：点在区域外时，到最近咖啡边缘的世界空间距离（米）。
## 正式关卡使用 GLB 顶盖边界。仅测试场景保留基础几何。
##
## 移动与高度变化直接改节点 transform 即可：轮廓在本地空间，距离最后换算回世界空间。

enum ShapeType { RECTANGLE, ELLIPSE, POLYGON }

## 仅基础几何测试场景使用。正式关卡取 GLB 顶盖。
@export var shape_type: ShapeType = ShapeType.RECTANGLE:
	set(value):
		shape_type = value
		_request_rebuild()

@export_group("尺寸")
## 标称宽深（米）。正式模型用几何平均值确定等比尺寸。
@export var size: Vector2 = Vector2(2.0, 2.0):
	set(value):
		size = value
		_request_rebuild()

## 多边形顶点（本地 XZ 平面，米），简单多边形（可凹），至少 3 个点；否则回退为矩形。
@export var polygon_points: PackedVector2Array = PackedVector2Array():
	set(value):
		polygon_points = value
		_request_rebuild()

## 椭圆的分段数，越大越圆滑（同时决定距离计算的精度）。
@export_range(8, 64) var ellipse_segments: int = 32:
	set(value):
		ellipse_segments = value
		_request_rebuild()

@export_group("外观与判定")
const Visuals := preload("res://scripts/coffee/coffee_visuals.gd")
## 共享手工模型和材质配置。留空时使用调试颜色。
@export var visuals: Visuals
var model_instance: MeshInstance3D
var _liquid: Node3D
var _use_liquid := false
var _shape_seed := 4
var _lift_weight := 0.0
var _return_xz := Vector2.ONE

## 调试颜色（临时几何体，不是正式美术）。
@export var debug_color: Color = Color(0.34, 0.18, 0.09):
	set(value):
		debug_color = value
		_request_rebuild()

## 视觉厚度（米）。只影响外观，不影响水平轮廓。
@export_range(0.005, 0.2) var thickness: float = 0.02:
	set(value):
		thickness = value
		_request_rebuild()

## 脚底判定的垂直容差（米）：脚底最多高于咖啡底面多少仍算站在该区域上。
@export_range(0.01, 1.0) var safety_height: float = 0.25

## 显示名称；留空则使用节点名。
@export var surface_name: String = ""

@export_group("消失预警")
## 是否启用消失前的闪烁预警。永久平台没有倒计时，不会闪烁。
@export var warn_enabled: bool = true
## 剩余时间大于该值时正常显示（秒）。
@export_range(0.5, 10.0, 0.1) var warn_visible_time: float = 2.0
## 慢速档上限：剩余时间 ≤ 该值进入快速档（秒）。
@export_range(0.2, 5.0, 0.1) var warn_fast_time: float = 1.0
## 快速档上限：剩余时间 ≤ 该值进入紧急档（秒）。
@export_range(0.1, 3.0, 0.1) var warn_urgent_time: float = 0.5
## 慢速档闪烁频率（Hz）。
@export_range(0.5, 10.0, 0.1) var warn_hz_slow: float = 2.0
## 快速档闪烁频率（Hz）。
@export_range(0.5, 20.0, 0.1) var warn_hz_fast: float = 4.0
## 紧急档闪烁频率（Hz）。
@export_range(0.5, 30.0, 0.1) var warn_hz_urgent: float = 6.0
## 闪烁亮度增益（自发光强度；0 = 不发光）。
@export_range(0.0, 2.0, 0.05) var warn_brightness_gain: float = 0.35

const COFFEE_LAYER := 4
const _FOOT_BELOW_TOLERANCE := 0.05
const _DEBUG_LINE_COLOR := Color(1.0, 1.0, 1.0, 0.85)
const _DEBUG_BUFFER_COLOR := Color(0.25, 0.95, 1.0, 0.95)

@onready var visual_root: Node3D = $VisualRoot
@onready var safe_area: Area3D = $SafeArea

## 当前轮廓（本地 XZ），与视觉网格、碰撞体、距离计算共用。
var support: StaticBody3D
var _outline: PackedVector2Array = PackedVector2Array()
var _bounds := Rect2()
var _outline_is_convex: bool = true

var _debug_boundaries_enabled: bool = false
var _debug_buffer_distance: float = 0.0
## 闪烁预警：每个平台独立的材质副本（避免影响共享材质）与当前亮度。
var _warn_materials: Array[StandardMaterial3D] = []
var _warn_energy: float = 0.0
var _warn_clock: float = 0.0
var _warn_hz: float = 0.0


func _ready() -> void:
	_use_liquid = get_parent().is_in_group("liquid_visuals")
	_shape_seed = get_parent().get_meta("coffee_shape_seed", 4)
	# 编辑器里组由场景文件保存，运行时再兜底加一次，避免依赖 _ready 顺序。
	if not Engine.is_editor_hint():
		add_to_group("coffee_surface")
	_rebuild()


## 世界坐标点是否落在**实际**咖啡范围内（不含边缘缓冲）。
func contains_global_point(world_point: Vector3) -> bool:
	var local_point := to_local(world_point)
	if not _is_inside_vertical_band(local_point.y * global_basis.y.length()):
		return false
	return _contains_xz(Vector2(local_point.x, local_point.z))


## 世界坐标点到最近咖啡边缘的距离（米）。
## 点在内部（或边界上）返回 0；垂直方向超出判定带时返回 INF。
## 距离在本地轮廓上取最近点，再换算回世界空间，因此位置/旋转/缩放都会被正确考虑。
func distance_to_edge_global(world_point: Vector3) -> float:
	var local_point := to_local(world_point)
	if not _is_inside_vertical_band(local_point.y * global_basis.y.length()):
		return INF

	var flat_point := Vector2(local_point.x, local_point.z)
	if _contains_xz(flat_point):
		return 0.0
	if _outline.size() < 3:
		return INF

	# 正式模型的旋转和缩放已烘入本地轮廓。若父级另有非等比缩放，在世界平面逐边求最近点。
	if not is_equal_approx(global_basis.x.length(), global_basis.z.length()):
		var best := INF
		for i in _outline.size():
			var a := _outline[i-1]
			var b := _outline[i]
			var start := to_global(Vector3(a.x,local_point.y,a.y))
			var end := to_global(Vector3(b.x,local_point.y,b.y))
			best = minf(best,world_point.distance_to(Geometry3D.get_closest_point_to_segment(world_point,start,end)))
		return best
	var closest_local := _closest_point_on_outline(flat_point)
	var closest_world := to_global(Vector3(closest_local.x, local_point.y, closest_local.y))
	return world_point.distance_to(closest_world)


# 仅快速排除远处平台。最终仍按轮廓的世界距离判断。
func within_buffer(point: Vector3, buffer: float) -> bool:
	var p := to_local(point)
	var scale_min := minf(global_basis.x.length(), global_basis.z.length())
	if not _bounds.grow(buffer / scale_min + 0.00001).has_point(Vector2(p.x,p.z)):
		return false
	return distance_to_edge_global(point) <= buffer


## 用于调试信息显示的区域名称。
func get_surface_label() -> String:
	return surface_name if not surface_name.is_empty() else name


## 缓存的本地 XZ 顶面边界，供漂浮支撑、调试与测试使用。
func get_outline() -> PackedVector2Array:
	return _outline if _use_liquid or not _outline.is_empty() else _build_outline()


## 显示/隐藏安全边界与缓冲边界（仅开发调试，正式游戏不要开）。
func set_debug_boundaries(enabled: bool, buffer_distance: float) -> void:
	_debug_boundaries_enabled = enabled
	_debug_buffer_distance = maxf(buffer_distance, 0.0)
	_refresh_debug_boundaries()


func set_visual_lift(weight: float) -> void:
	_lift_weight = weight
	if _liquid:
		# 紧贴桌面的薄液面仍接收角色阴影，离桌后才向下投影。
		# 无窗口测试使用虚拟渲染器，销毁带投影覆盖的网格时会查询不存在的材质。
		if DisplayServer.get_name() != "headless":
			model_instance.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if weight > 0.0
					else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		# 模型顶盖已对齐局部零点。坡底保留桌面上方的原顶面。
		var base_depth := visuals.drop_depth if support else thickness
		_liquid.scale.y = lerpf(thickness, base_depth * visuals.return_depth_multiplier, weight)
		_liquid.position.y = thickness * (1.0 - weight) if support else thickness


func apply_return_size(base_size: Vector2, ratio: Vector2) -> void:
	# 每次都从未缩放的模型及原返程尺寸计算，泡沫的父节点缩放独立。
	_return_xz = ratio
	size = base_size


func _request_rebuild() -> void:
	if is_inside_tree() and is_node_ready():
		_rebuild()


func _rebuild() -> void:
	if visual_root == null or safe_area == null:
		return
	# 网格会重建，旧的实例材质副本一并作废。
	_warn_materials.clear()
	_warn_energy = 0.0

	_clear_generated(visual_root)
	_clear_generated(safe_area)
	var bottom := 0.0
	var top := maxf(thickness, 0.005)
	if _use_liquid:
		_liquid = Node3D.new()
		_liquid.name = "__Liquid"
		_liquid.set_meta("coffee_generated", true)
		visual_root.add_child(_liquid)
		model_instance = MeshInstance3D.new()
		model_instance.mesh = visuals.model(name, self is CoffeeFoam, _shape_seed)
		model_instance.transform = visuals.pose(name, model_instance.mesh, size).scaled(
				Vector3(_return_xz.x, 1.0, _return_xz.y))
		model_instance.name = "SurfaceModel"
		_liquid.add_child(model_instance)
		set_visual_lift(_lift_weight)
		_outline = visuals.outline(model_instance.mesh, model_instance.transform)
	else:
		_outline = _build_outline()
	_bounds = Rect2()
	for point in _outline:
		_bounds = _bounds.expand(point)
	_outline_is_convex = _is_convex_polygon(_outline)
	var geometry := _build_geometry(_outline, bottom, top)
	if not _use_liquid:
		_build_fallback(geometry)

	var collision := CollisionShape3D.new()
	collision.name = "__CollisionShape3D"
	collision.set_meta("coffee_generated", true)
	collision.shape = _make_shape(_outline, geometry, bottom, maxf(top, 0.05))
	safe_area.add_child(collision)

	safe_area.collision_layer = COFFEE_LAYER
	safe_area.collision_mask = 0
	safe_area.monitoring = false
	safe_area.monitorable = true

	_refresh_debug_boundaries()


# ---------------------------------------------------------------- 点与距离

func _is_inside_vertical_band(local_y: float) -> bool:
	if local_y < -_FOOT_BELOW_TOLERANCE:
		return false
	return local_y <= maxf(thickness, safety_height)


func _contains_xz(point: Vector2) -> bool:
	if _outline.size() < 3:
		return false
	# 统一用轮廓判定：矩形精确、椭圆为分段近似、多边形支持凹形。
	# 这样视觉网格、实际区域与缓冲距离始终来自同一份轮廓。
	return Geometry2D.is_point_in_polygon(point, _outline)


## 点到轮廓（所有边界线段）的最近点。
func _closest_point_on_outline(point: Vector2) -> Vector2:
	var count := _outline.size()
	var best_distance_squared := INF
	var best_point := point
	for i in count:
		var a := _outline[i]
		var b := _outline[(i + 1) % count]
		var candidate := Geometry2D.get_closest_point_to_segment(point, a, b)
		var distance_squared := point.distance_squared_to(candidate)
		if distance_squared < best_distance_squared:
			best_distance_squared = distance_squared
			best_point = candidate
	return best_point


# ---------------------------------------------------------------- 轮廓

func _build_outline() -> PackedVector2Array:
	match shape_type:
		ShapeType.RECTANGLE:
			var half := size * 0.5
			return PackedVector2Array(
				[
					Vector2(-half.x, -half.y),
					Vector2(half.x, -half.y),
					Vector2(half.x, half.y),
					Vector2(-half.x, half.y),
				]
			)
		ShapeType.ELLIPSE:
			var segments := maxi(ellipse_segments, 8)
			var points := PackedVector2Array()
			for i in segments:
				var angle := TAU * float(i) / float(segments)
				points.append(Vector2(cos(angle) * size.x * 0.5, sin(angle) * size.y * 0.5))
			return points
		ShapeType.POLYGON:
			if polygon_points.size() >= 3:
				return polygon_points
	return _default_outline()


## 参数无效时的安全回退：以 size 为准的矩形。
func _default_outline() -> PackedVector2Array:
	var half := size * 0.5
	if half.x <= 0.0 or half.y <= 0.0:
		half = Vector2(1.0, 1.0)
	return PackedVector2Array(
		[
			Vector2(-half.x, -half.y),
			Vector2(half.x, -half.y),
			Vector2(half.x, half.y),
			Vector2(-half.x, half.y),
		]
	)


func _is_convex_polygon(outline: PackedVector2Array) -> bool:
	var count := outline.size()
	if count < 3:
		return false
	var has_positive := false
	var has_negative := false
	for i in count:
		var a := outline[i]
		var b := outline[(i + 1) % count]
		var c := outline[(i + 2) % count]
		var cross := (b - a).cross(c - b)
		if cross > 0.000001:
			has_positive = true
		elif cross < -0.000001:
			has_negative = true
		if has_positive and has_negative:
			return false
	return true


# ---------------------------------------------------------------- 网格与碰撞体

## 生成棱柱几何：顶面 + 底面 + 侧面。凹多边形用 Geometry2D 三角化，凸多边形同样适用。
func _build_geometry(outline: PackedVector2Array, bottom: float, top: float) -> Dictionary:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var count := outline.size()
	if count < 3:
		return {"vertices": vertices, "normals": normals, "indices": indices}

	var cap_indices := Geometry2D.triangulate_polygon(outline)
	if cap_indices.is_empty():
		cap_indices = PackedInt32Array()
		for i in range(1, count - 1):
			cap_indices.append_array([0, i, i + 1])

	var top_start := vertices.size()
	for point in outline:
		vertices.append(Vector3(point.x, top, point.y))
		normals.append(Vector3.UP)
	for index in cap_indices:
		indices.append(top_start + index)

	var bottom_start := vertices.size()
	for point in outline:
		vertices.append(Vector3(point.x, bottom, point.y))
		normals.append(Vector3.DOWN)
	for i in range(0, cap_indices.size(), 3):
		indices.append_array(
			[
				bottom_start + cap_indices[i],
				bottom_start + cap_indices[i + 2],
				bottom_start + cap_indices[i + 1],
			]
		)

	var centroid := _centroid(outline)
	for i in count:
		var a := outline[i]
		var b := outline[(i + 1) % count]
		var normal := Vector3(b.y - a.y, 0.0, -(b.x - a.x)).normalized()
		var edge_center := (a + b) * 0.5
		var outward := Vector3(edge_center.x - centroid.x, 0.0, edge_center.y - centroid.y)
		if normal.dot(outward) < 0.0:
			normal = -normal
		var start := vertices.size()
		vertices.append(Vector3(a.x, bottom, a.y))
		vertices.append(Vector3(b.x, bottom, b.y))
		vertices.append(Vector3(b.x, top, b.y))
		vertices.append(Vector3(a.x, top, a.y))
		for k in 4:
			normals.append(normal)
		indices.append_array([start, start + 1, start + 2, start, start + 2, start + 3])

	return {"vertices": vertices, "normals": normals, "indices": indices}


func _make_mesh(geometry: Dictionary) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = geometry["vertices"]
	arrays[Mesh.ARRAY_NORMAL] = geometry["normals"]
	arrays[Mesh.ARRAY_INDEX] = geometry["indices"]
	var mesh := ArrayMesh.new()
	if (geometry["indices"] as PackedInt32Array).is_empty():
		return mesh
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _make_shape(
	outline: PackedVector2Array, geometry: Dictionary, bottom: float, top: float
) -> Shape3D:
	if _outline_is_convex:
		var shape := ConvexPolygonShape3D.new()
		var points := PackedVector3Array()
		for point in outline:
			points.append(Vector3(point.x, bottom, point.y))
		for point in outline:
			points.append(Vector3(point.x, top, point.y))
		shape.points = points
		return shape

	# 凹多边形：用三角面片，避免凸包把凹口"填平"。
	var concave := ConcavePolygonShape3D.new()
	concave.set_faces(_face_list(geometry))
	return concave


func _face_list(geometry: Dictionary) -> PackedVector3Array:
	var faces := PackedVector3Array()
	var vertices: PackedVector3Array = geometry["vertices"]
	var indices: PackedInt32Array = geometry["indices"]
	for i in range(0, indices.size(), 3):
		faces.append(vertices[indices[i]])
		faces.append(vertices[indices[i + 1]])
		faces.append(vertices[indices[i + 2]])
	return faces


func _centroid(points: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for point in points:
		sum += point
	return sum / maxf(float(points.size()), 1.0)


# ---------------------------------------------------------------- 调试边界

func _refresh_debug_boundaries() -> void:
	if not is_inside_tree() or not is_node_ready() or visual_root == null:
		return

	_clear_generated(self, "coffee_debug")
	if not _debug_boundaries_enabled or _outline.size() < 3:
		return

	var line_y := maxf(thickness, 0.005) + 0.01
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	_append_loop(vertices, colors, _outline, line_y, _DEBUG_LINE_COLOR)
	if _debug_buffer_distance > 0.0:
		_append_loop(
			vertices,
			colors,
			_offset_outline(_outline, _debug_buffer_distance),
			line_y,
			_DEBUG_BUFFER_COLOR
		)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var node := MeshInstance3D.new()
	node.name = "__DebugBoundaries"
	node.set_meta("coffee_generated", true)
	node.set_meta("coffee_debug", true)
	node.mesh = mesh
	node.material_override = material
	add_child(node)


func _append_loop(
	vertices: PackedVector3Array,
	colors: PackedColorArray,
	outline: PackedVector2Array,
	y: float,
	color: Color
) -> void:
	var count := outline.size()
	for i in count:
		var a := outline[i]
		var b := outline[(i + 1) % count]
		vertices.append(Vector3(a.x, y, a.y))
		vertices.append(Vector3(b.x, y, b.y))
		colors.append(color)
		colors.append(color)


## 调试显示原轮廓的圆角外扩。
func _offset_outline(outline: PackedVector2Array, distance: float) -> PackedVector2Array:
	# 与漂浮支撑相同的圆角外扩，仅供调试绘制。
	var unit := 100.0 * global_basis.x.length()
	var points := PackedVector2Array()
	for point in outline:
		points.append(point * unit)
	var rings := Geometry2D.offset_polygon(points, distance * 100.0, Geometry2D.JOIN_ROUND)
	if rings.is_empty():
		return outline
	var result := PackedVector2Array()
	for point in rings[0]:
		result.append(point / unit)
	return result


func _clear_generated(parent: Node, meta_key: String = "coffee_generated") -> void:
	var generated: Array[Node] = []
	for child in parent.get_children():
		if child.has_meta(meta_key):
			generated.append(child)
	for child in generated:
		parent.remove_child(child)
		child.free()

## 若该咖啡带有 CoffeeMover 组件，返回其当前世界空间速度（m/s）；静态咖啡返回零。
func get_flow_velocity() -> Vector3:
	if support:
		return support.get_velocity()
	var mover := get_node_or_null("CoffeeMover")
	if mover != null and mover.has_method("get_velocity"):
		return mover.get_velocity()
	return Vector3.ZERO


## 流动咖啡距终点的剩余距离（米）；静态咖啡为 0。
func get_remaining_distance() -> float:
	var mover := get_node_or_null("CoffeeMover")
	if mover != null and mover.has_method("get_remaining_distance"):
		return mover.get_remaining_distance()
	return 0.0

func _build_fallback(geometry: Dictionary) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "__Mesh"
	mesh_instance.set_meta("coffee_generated", true)
	mesh_instance.mesh = _make_mesh(geometry)
	if visuals:
		mesh_instance.material_override = visuals.foam_material if self is CoffeeFoam else visuals.coffee_material
	if not mesh_instance.material_override:
		var material := StandardMaterial3D.new()
		material.albedo_color = debug_color
		material.roughness = 0.35
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh_instance.material_override = material
	visual_root.add_child(mesh_instance)

## 距"该平台消失"还剩多少秒；永久平台返回 INF。
## 流动咖啡按剩余路径 / 实际速度计算；泡沫重写为与破裂时间取较早者。
func get_time_until_gone() -> float:
	var mover := get_node_or_null("CoffeeMover") as CoffeeMover
	if mover != null and mover.has_method("get_time_to_end"):
		return mover.get_time_to_end()
	return INF


## 剩余时间对应的闪烁频率（Hz）。
func warning_hz_for(time_left: float) -> float:
	if time_left <= warn_urgent_time:
		return warn_hz_urgent
	if time_left <= warn_fast_time:
		return warn_hz_fast
	return warn_hz_slow


## 当前闪烁亮度（0 = 正常显示）。
func get_warning_energy() -> float:
	return _warn_energy


## 当前闪烁频率（0 = 未在预警）。
func get_warning_hz() -> float:
	return _warn_hz


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not warn_enabled:
		return
	_update_disappear_warning(delta)


func _update_disappear_warning(delta: float) -> void:
	var time_left := get_time_until_gone()
	if time_left > warn_visible_time:
		_warn_hz = 0.0
		_set_warn_energy(0.0)
		return
	if not visible:
		return
	_ensure_warn_materials()
	if _warn_materials.is_empty():
		return
	_warn_hz = warning_hz_for(time_left)
	_warn_clock = fmod(_warn_clock + delta, 3600.0)
	# 正弦脉动：始终保留轮廓，只改变自发光亮度。
	var wave := 0.5 + 0.5 * sin(_warn_clock * _warn_hz * TAU)
	_set_warn_energy(warn_brightness_gain * wave)


## 为该平台创建独立的材质副本（每个 surface 一次，不重复创建）。
func _ensure_warn_materials() -> void:
	if not _warn_materials.is_empty():
		return
	var target := model_instance
	if target == null:
		for child in visual_root.get_children():
			if child is MeshInstance3D:
				target = child
				break
	if target == null or target.mesh == null:
		return
	for index in target.mesh.get_surface_count():
		var source: Material = target.get_surface_override_material(index)
		if source == null:
			source = target.mesh.surface_get_material(index)
		var material: StandardMaterial3D
		if source is StandardMaterial3D:
			material = (source as StandardMaterial3D).duplicate() as StandardMaterial3D
		elif source == null:
			material = StandardMaterial3D.new()
			material.albedo_color = debug_color
			material.roughness = 0.35
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
		else:
			# 非 StandardMaterial3D 无法安全增亮，保持原样。
			continue
		material.emission_enabled = true
		material.emission = material.albedo_color.lerp(Color(1.0, 0.86, 0.62), 0.3)
		material.emission_energy_multiplier = 0.0
		target.set_surface_override_material(index, material)
		_warn_materials.append(material)


func _set_warn_energy(value: float) -> void:
	if is_equal_approx(_warn_energy, value):
		return
	_warn_energy = value
	for material in _warn_materials:
		material.emission_energy_multiplier = value

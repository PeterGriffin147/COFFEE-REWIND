extends StaticBody3D

## 水平漂浮支撑。物理体始终为单位缩放，泡沫仅缩放子节点。
const SUPPORT_LAYER := 8
const NORMAL := preload("res://scenes/coffee/coffee_puddle.tscn")
const FOAM := preload("res://scenes/coffee/coffee_foam.tscn")

## 可选去程咖啡，转换时移入本节点，复用原轮廓及泡沫计时器。
@export var source: CoffeePuddle
## 未指定去程咖啡时，是否实例化泡沫。
@export var foam := false
## 独立平台尺寸（米，X/Z）。
@export var size := Vector2(3, 3)
## 独立平台的可视轮廓。
@export_enum("Rectangle", "Ellipse", "Polygon") var shape_type := 0
## 独立多边形顶点（米，X/Z）。
@export var polygon_points := PackedVector2Array()
## 独立泡沫从接触到消失的秒数。
@export_range(0.1, 30.0) var lifetime := 3.0
## 相对初始世界位置的正弦振幅（米），零为静止。
@export var amplitude := Vector3.ZERO
## 往返周期（秒）。
@export_range(0.5, 60.0) var period := 6.0

var branch_scale := 0.0
var route_index := 0
var minimum_size := Vector2.ZERO
var coffee: CoffeePuddle
var home: Vector3
var _origin: Transform3D
var _return_size: Vector2
var _ratio := Vector2.ONE
var _target: Transform3D
var _time := 0.0
var _velocity := Vector3.ZERO
var _last_scale := -1.0
var _rider: Player
var _excluded := false
var _buffer: float
var _full_support: ConcavePolygonShape3D
var _full_buffer := -1.0
@onready var _collision: CollisionShape3D = $Support


func _ready() -> void:
	process_physics_priority = -1
	home = global_position
	collision_layer = 0
	collision_mask = 0
	set_physics_process(false)
	if source != null:
		hide()
		return
	coffee = (FOAM if foam else NORMAL).instantiate() as CoffeePuddle
	coffee.surface_name = name
	coffee.shape_type = shape_type
	coffee.size = size
	coffee.polygon_points = polygon_points
	if foam:
		coffee.dissolve_duration = lifetime
	add_child(coffee)
	coffee.support = self


## 固定坡底沿用原咖啡节点和轮廓。只接管支撑，不加入 57 块上浮平台的运动循环。
func support_anchor(player: Player) -> bool:
	coffee = source
	route_index = -1
	_buffer = player.coffee_edge_buffer
	_refresh_support()
	if not _collision.shape or collision_layer != SUPPORT_LAYER:
		return false
	coffee.support = self
	return true


func begin_lift() -> void:
	coffee = source
	var mover := coffee.get_node_or_null("CoffeeMover") as CoffeeMover
	if mover and not coffee.visible:
		# 等待中的移动器停放在地图外。提升从原轨迹起点开始。
		coffee.position = mover.start_position
	if coffee is CoffeeFoam:
		coffee.begin_reset(true)
	coffee.visible = true
	_origin = coffee.global_transform
	coffee.reparent(self)
	show()
	coffee.support = self
	coffee.remove_from_group("coffee_surface")
	coffee.set_physics_process(false)

	_return_size = coffee.size.max(minimum_size)
	var dimensions := _return_size / coffee.size
	var shape_scale := Vector3(dimensions.x, 1.0, dimensions.y)
	if coffee.model_instance:
		if branch_scale > 0.0:
			_ratio = Vector2.ONE * branch_scale
		elif route_index == 0:
			_ratio = coffee.visuals.return_xz
		var base := sqrt(dimensions.x * dimensions.y)
		shape_scale = Vector3(base * _ratio.x, 1.0, base * _ratio.y)
	_target = Transform3D(Basis.from_scale(shape_scale), home)


func lift(weight: float) -> void:
	coffee.global_transform = _origin.interpolate_with(_target, weight)
	coffee.set_visual_lift(weight)


func reset_platform(player: Player) -> void:
	if has_meta("finish_sign"):
		get_meta("finish_sign").show()
		get_meta("finish_marker").show()
	_rider = player
	_buffer = player.coffee_edge_buffer
	_time = 0.0
	_velocity = Vector3.ZERO
	global_position = home
	coffee.transform = Transform3D.IDENTITY
	coffee.set_visual_lift(1.0)
	# 首次落位才把形态写入模型和轮廓，重生只恢复泡沫与支撑。
	if source and _return_size != Vector2.ZERO:
		_full_support = null
		coffee.apply_return_size(_return_size, _ratio)
		_return_size = Vector2.ZERO
	if coffee is CoffeeFoam:
		coffee.begin_reset(true)
		coffee.set_physics_process(true)
	coffee.add_to_group("coffee_surface")
	_last_scale = -1
	_refresh_support()
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_time += delta
	var previous := global_position
	var next := home + amplitude * sin(TAU * _time / period)
	_refresh_support()
	# 上升面接触前先对角色做向上扫掠，避免薄面嵌入胶囊后由背面穿出。
	var foot := _rider.get_foot_position()
	var rise := next.y - foot.y
	if collision_layer and not _rider.recovering() and next.y > previous.y and rise > 0.0 and foot.y >= previous.y - 0.002:
		var point := Vector3(foot.x, previous.y, foot.z)
		if coffee.within_buffer(point, _buffer):
			_rider.move_and_collide(Vector3.UP * rise)
	global_position = next
	force_update_transform()
	_velocity = (global_position - previous) / delta


func get_velocity() -> Vector3:
	return _velocity if collision_layer != 0 else Vector3.ZERO


func _refresh_support() -> void:
	if coffee is CoffeeFoam and not coffee.is_solid():
		collision_layer = 0
		_collision.shape = null
		_last_scale = -1
		return
	var factor := coffee.scale.x
	if is_equal_approx(_last_scale, factor):
		return
	_last_scale = factor
	if factor == 1.0 and _full_support and _full_buffer == _buffer:
		_collision.shape = _full_support
		collision_layer = SUPPORT_LAYER
		return
	# 在厘米坐标中圆角外扩，避免小尺寸轮廓的圆弧精度损失。
	var outline := PackedVector2Array()
	for vertex in coffee.get_outline():
		outline.append(vertex * factor * 100.0)
	var faces := PackedVector3Array()
	for ring in Geometry2D.offset_polygon(outline, _buffer * 100.0, Geometry2D.JOIN_ROUND):
		var indices := Geometry2D.triangulate_polygon(ring)
		for index in indices:
			var point := ring[index] / 100.0
			faces.append(Vector3(point.x, 0.0, point.y))
	if faces.is_empty():
		collision_layer = 0
		_collision.shape = null
		return
	var mesh := ConcavePolygonShape3D.new()
	mesh.set_faces(faces)
	if factor == 1.0:
		_full_support = mesh
		_full_buffer = _buffer
	_collision.shape = mesh
	collision_layer = SUPPORT_LAYER


# 胶囊侧面可能挂住薄板边缘。仅接受从上方、脚底中心落在合法范围内的接触。
func filter_contact(player: Player, delta: float) -> void:
	var foot := player.get_foot_position()
	var projected := foot + player.velocity * delta
	projected.y = global_position.y
	var above := foot.y >= global_position.y - maxf(0.0, _velocity.y * delta) - 0.005
	var valid := collision_layer != 0 and above and coffee.within_buffer(projected, _buffer)
	var exclude := not valid
	if exclude == _excluded:
		return
	# Jolt 的重复例外会叠加，仅在边界变化时增删。
	_excluded = exclude
	if valid:
		player.remove_collision_exception_with(self)
	else:
		player.add_collision_exception_with(self)


# 由 Player 在实际接地后调用，避免相邻或下方的地面借用本平台的安全判定。
func accepts_foot(foot: Vector3) -> bool:
	return not _excluded and collision_layer != 0 and absf(foot.y - global_position.y) <= 0.01

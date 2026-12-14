extends Node

## 边缘缓冲机制自动化测试。
##
## 运行：
##   godot --headless --path . --fixed-fps 60 res://tests/buffer_test.tscn

const LEVEL_SCENE := preload("res://scenes/levels/buffer_test.tscn")
const SPAWN := Vector3(-5.0, 0.55, 3.0)
const ACTIONS := ["move_forward", "move_back", "move_left", "move_right", "jump", "respawn", "pause"]

var level: Node3D
var player: Player
var camera_pivot: Node3D
var rect_big: CoffeePuddle
var rect_small: CoffeePuddle
var concave: CoffeePuddle
var ellipse: CoffeePuddle

var _pending_press: Array[String] = []
var _pending_release: Array[String] = []
var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	level = LEVEL_SCENE.instantiate() as Node3D
	add_child(level)
	player = level.get_node("Player") as Player
	camera_pivot = player.get_node("CameraPivot") as Node3D
	rect_big = level.get_node("RectBig") as CoffeePuddle
	rect_small = level.get_node("RectSmall") as CoffeePuddle
	concave = level.get_node("Concave") as CoffeePuddle
	ellipse = level.get_node("Ellipse") as CoffeePuddle
	_run()


func _physics_process(_delta: float) -> void:
	for action in _pending_release:
		Input.action_release(action)
	_pending_release.clear()
	for action in _pending_press:
		Input.action_press(action)
	_pending_press.clear()


func _run() -> void:
	await _frames(20)
	print("=== 边缘缓冲机制测试 ===")

	await _test_inside()
	await _test_buffer_010()
	await _test_buffer_019()
	await _test_beyond_buffer_021()
	await _test_long_stay()
	await _test_jump_from_buffer()
	await _test_land_in_buffer()
	await _test_corners()
	await _test_size_consistency()
	await _test_overlapping_buffers()
	await _test_zero_buffer()
	await _test_debug_boundaries()
	await _test_shape_unchanged()

	print("---")
	print("CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("RESULT=%s" % ("PASS" if _failures == 0 else "FAIL"))
	await preload("res://tests/sfx_output.gd").unload_fixture(self)
	get_tree().quit(0 if _failures == 0 else 1)


# ---------------------------------------------------------------- 测试用例

func _test_inside() -> void:
	await _reset_to_spawn()
	var deaths := player.death_count
	await _place(Vector3(-5.0, 0.55, 3.0))
	var distance := player.get_distance_to_coffee_edge()
	_check(
		"1. 咖啡内部正常存活",
		player.death_count == deaths
			and player.get_coffee_state() == Player.CoffeeState.INSIDE
			and distance == 0.0,
		"deaths=%d state=%s distance=%.3f"
		% [player.death_count, _state_name(player.get_coffee_state()), distance]
	)


func _test_buffer_010() -> void:
	await _reset_to_spawn()
	var deaths := player.death_count
	await _place(Vector3(-3.40, 0.55, 3.0))
	var distance := player.get_distance_to_coffee_edge()
	_check(
		"2. 离开边缘 0.10 m 正常存活",
		player.death_count == deaths
			and player.get_coffee_state() == Player.CoffeeState.BUFFER
			and absf(distance - 0.10) < 0.005
			and player.is_on_coffee()
			and player.is_in_coffee_buffer()
			and not player.is_on_coffee_surface(),
		"deaths=%d state=%s distance=%.3f"
		% [player.death_count, _state_name(player.get_coffee_state()), distance]
	)


func _test_buffer_019() -> void:
	await _reset_to_spawn()
	var deaths := player.death_count
	await _place(Vector3(-3.31, 0.55, 3.0))
	var distance := player.get_distance_to_coffee_edge()
	_check(
		"3. 离开边缘 0.19 m 正常存活",
		player.death_count == deaths
			and player.get_coffee_state() == Player.CoffeeState.BUFFER
			and absf(distance - 0.19) < 0.005,
		"deaths=%d state=%s distance=%.3f"
		% [player.death_count, _state_name(player.get_coffee_state()), distance]
	)


func _test_beyond_buffer_021() -> void:
	await _reset_to_spawn()
	var deaths := player.death_count
	var expected := rect_big.distance_to_edge_global(Vector3(-3.29, 0.0, 3.0))
	await _place(Vector3(-3.29, 0.55, 3.0))
	_check(
		"4. 离开边缘 0.21 m 触发死亡",
		player.death_count == deaths + 1
			and player.last_death_reason.contains("干燥")
			and absf(expected - 0.21) < 0.005,
		"deaths=%d reason=%s 边缘距离=%.3f"
		% [player.death_count, player.last_death_reason, expected]
	)


func _test_long_stay() -> void:
	await _reset_to_spawn()
	var deaths := player.death_count
	await _place(Vector3(-3.40, 0.55, 3.0))
	await _frames(180)
	_check(
		"5. 缓冲区域可长期停留（3 秒）",
		player.death_count == deaths
			and player.get_coffee_state() == Player.CoffeeState.BUFFER,
		"deaths=%d state=%s"
		% [player.death_count, _state_name(player.get_coffee_state())]
	)


func _test_jump_from_buffer() -> void:
	await _reset_to_spawn()
	var deaths := player.death_count
	await _place(Vector3(-3.40, 0.55, 3.0))
	_jump_now()
	var max_vy := 0.0
	for i in 4:
		await _frames(1)
		max_vy = maxf(max_vy, player.velocity.y)
	_release("jump")
	await _frames(60)
	_check(
		"6. 可以从缓冲区域起跳",
		max_vy > 5.5
			and player.death_count == deaths
			and player.get_coffee_state() == Player.CoffeeState.BUFFER,
		"起跳 vy=%.2f deaths=%d state=%s"
		% [max_vy, player.death_count, _state_name(player.get_coffee_state())]
	)


func _test_land_in_buffer() -> void:
	await _reset_to_spawn()
	var deaths := player.death_count
	player.global_position = Vector3(-3.40, 2.5, 3.0)
	player.velocity = Vector3.ZERO
	await _frames(45)
	_check(
		"7. 可以落在缓冲区域",
		player.death_count == deaths
			and player.is_on_floor()
			and player.get_coffee_state() == Player.CoffeeState.BUFFER,
		"deaths=%d grounded=%s state=%s"
		% [
			player.death_count,
			player.is_on_floor(),
			_state_name(player.get_coffee_state()),
		]
	)


func _test_corners() -> void:
	# 凹多边形：内部、凹角外侧、凸角外侧。
	var inside_distance := concave.distance_to_edge_global(Vector3(2.5, 0.0, 3.5))
	var notch_distance := concave.distance_to_edge_global(Vector3(3.5, 0.0, 4.5))
	var notch_near_distance := concave.distance_to_edge_global(Vector3(3.1, 0.0, 4.1))
	var corner_distance := concave.distance_to_edge_global(Vector3(1.9, 0.0, 2.9))
	_check(
		"8a. 凹多边形内部与凹角距离正确",
		inside_distance == 0.0
			and absf(notch_distance - 0.5) < 0.02
			and absf(notch_near_distance - 0.1) < 0.02
			and absf(corner_distance - 0.1414) < 0.02,
		"内部=%.3f 凹角远=%.3f 凹角近=%.3f（到两条边） 凸角=%.3f（到顶点）"
		% [inside_distance, notch_distance, notch_near_distance, corner_distance]
	)

	# 凹角外侧 0.14 m（缓冲内）存活
	await _reset_to_spawn()
	var deaths := player.death_count
	await _place(Vector3(3.1, 0.55, 4.1))
	var notch_safe := player.death_count == deaths and player.get_coffee_state() == Player.CoffeeState.BUFFER
	# 凹角外侧 0.5 m（缓冲外）死亡
	await _reset_to_spawn()
	deaths = player.death_count
	await _place(Vector3(3.5, 0.55, 4.5))
	var notch_dead := player.death_count == deaths + 1
	_check(
		"8b. 凹角内外判定与缓冲一致",
		notch_safe and notch_dead,
		"凹角缓冲内安全=%s 凹角缓冲外死亡=%s" % [notch_safe, notch_dead]
	)


func _test_size_consistency() -> void:
	# 大矩形与小矩形的边缘各向外 0.19 m，几何距离应当相同（缓冲以世界米计算）。
	var big_distance := rect_big.distance_to_edge_global(Vector3(-3.31, 0.0, 3.0))
	var small_distance := rect_small.distance_to_edge_global(Vector3(-4.31, 0.0, 0.0))

	await _reset_to_spawn()
	var deaths := player.death_count
	await _place(Vector3(-4.31, 0.55, 0.0))
	var small_safe := (
		player.death_count == deaths and player.get_coffee_state() == Player.CoffeeState.BUFFER
	)

	await _reset_to_spawn()
	deaths = player.death_count
	await _place(Vector3(-4.29, 0.55, 0.0))
	var small_dead := player.death_count == deaths + 1

	_check(
		"9. 不同大小咖啡的缓冲距离一致",
		small_safe and small_dead and absf(big_distance - small_distance) < 0.005,
		"大矩形 0.31→%.3f / 小矩形 0.31→%.3f；0.19 m 外存活=%s，0.21 m 外死亡=%s"
		% [big_distance, small_distance, small_safe, small_dead]
	)

	var ellipse_distance := ellipse.distance_to_edge_global(Vector3(7.40, 0.0, 0.0))
	_check(
		"9b. 椭圆缓冲距离同样按世界米计算",
		absf(ellipse_distance - 0.15) < 0.02,
		"椭圆边缘外 0.15 m 实测 %.3f m" % ellipse_distance
	)


func _test_overlapping_buffers() -> void:
	await _reset_to_spawn()
	var deaths := player.death_count
	var distance_a := (level.get_node("BufferNearA") as CoffeePuddle).distance_to_edge_global(
		Vector3(-4.1, 0.0, -3.5)
	)
	var distance_b := (level.get_node("BufferNearB") as CoffeePuddle).distance_to_edge_global(
		Vector3(-4.1, 0.0, -3.5)
	)
	await _place(Vector3(-4.1, 0.55, -3.5))
	_check(
		"10. 缓冲区域重叠不会错误死亡",
		player.death_count == deaths
			and player.get_coffee_state() == Player.CoffeeState.BUFFER
			and absf(distance_a - 0.15) < 0.005
			and absf(distance_b - 0.15) < 0.005,
		"deaths=%d state=%s 到 A=%.3f 到 B=%.3f"
		% [
			player.death_count,
			_state_name(player.get_coffee_state()),
			distance_a,
			distance_b,
		]
	)


func _test_zero_buffer() -> void:
	player.coffee_edge_buffer = 0.0
	await _frames(3)
	await _reset_to_spawn()
	var deaths := player.death_count
	await _place(Vector3(-3.40, 0.55, 3.0))
	var died_with_zero := player.death_count == deaths + 1

	player.coffee_edge_buffer = 0.2
	await _frames(3)
	await _reset_to_spawn()
	deaths = player.death_count
	await _place(Vector3(-3.40, 0.55, 3.0))
	var safe_again := player.death_count == deaths
	_check(
		"11. 缓冲距离为 0 时恢复原始规则",
		died_with_zero and safe_again,
		"缓冲=0 时 0.10 m 外死亡=%s；恢复 0.20 后存活=%s"
		% [died_with_zero, safe_again]
	)


func _test_debug_boundaries() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_F4
	event.physical_keycode = KEY_F4
	event.pressed = true

	Input.parse_input_event(event)
	await _frames(4)
	var shown := rect_big.get_node_or_null("__DebugBoundaries") != null

	Input.parse_input_event(event)
	await _frames(4)
	var hidden := rect_big.get_node_or_null("__DebugBoundaries") == null

	_check(
		"F4 可切换安全/缓冲边界显示",
		shown and hidden,
		"按 F4 显示=%s，再按隐藏=%s" % [shown, hidden]
	)


func _test_shape_unchanged() -> void:
	# 缓冲只影响判定，不改变显示网格与实际碰撞形状。
	var mesh := rect_big.get_node_or_null("VisualRoot/__Mesh") as MeshInstance3D
	var aabb := AABB()
	if mesh != null:
		aabb = mesh.get_aabb()
	var shape := rect_big.get_node_or_null("SafeArea/__CollisionShape3D") as CollisionShape3D
	var points_count := 0
	if shape != null and shape.shape is ConvexPolygonShape3D:
		points_count = (shape.shape as ConvexPolygonShape3D).points.size()

	var point_inside := rect_big.contains_global_point(Vector3(-3.6, 0.0, 3.0))
	var point_outside := rect_big.contains_global_point(Vector3(-3.4, 0.0, 3.0))
	var distance_outside := rect_big.distance_to_edge_global(Vector3(-3.4, 0.0, 3.0))
	_check(
		"缓冲不改变实际显示与碰撞形状",
		absf(aabb.size.x - 3.0) < 0.02
			and absf(aabb.size.z - 2.0) < 0.02
			and points_count == 8
			and point_inside
			and not point_outside
			and absf(distance_outside - 0.10) < 0.005,
		"网格=%.2f×%.2f 碰撞点=%d 内部=%s 0.10m外包含=%s 距离=%.3f"
		% [aabb.size.x, aabb.size.z, points_count, point_inside, point_outside, distance_outside]
	)


# ---------------------------------------------------------------- 工具

func _reset_to_spawn() -> void:
	if player.recovering():
		await player.recovery_finished
	await _release_all()
	player.respawn()
	await _frames(20)


func _place(position: Vector3) -> void:
	if player.recovering():
		await player.recovery_finished
	await _release_all()
	player.global_position = position
	player.velocity = Vector3.ZERO
	await _frames(10)


func _press(action: String) -> void:
	_pending_press.append(action)


## 起跳前设定咖啡因（50 → 6 m/s），保持原有跳跃手感基准。
func _jump_now(caffeine: float = 50.0) -> void:
	player.get_caffeine_meter().set_caffeine(caffeine)
	_pending_press.append("jump")


func _release(action: String) -> void:
	_pending_release.append(action)


func _release_all() -> void:
	for action in ACTIONS:
		Input.action_release(action)
	_pending_press.clear()
	_pending_release.clear()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(label: String, passed: bool, detail: String) -> void:
	_checks += 1
	if passed:
		print("PASS  %s  [%s]" % [label, detail])
	else:
		_failures += 1
		print("FAIL  %s  [%s]" % [label, detail])


func _state_name(state: Player.CoffeeState) -> String:
	match state:
		Player.CoffeeState.INSIDE:
			return "内部"
		Player.CoffeeState.BUFFER:
			return "缓冲区"
		Player.CoffeeState.DANGER:
			return "危险区"
		_:
			return "空中"

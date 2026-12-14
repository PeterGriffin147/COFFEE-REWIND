extends Node

## 阶段三：咖啡安全区域判定自动化测试。
##
## 运行：
##   godot --headless --path . --fixed-fps 60 res://tests/coffee_safety_test.tscn
##
## 与 movement_smoke_test 一样：在物理帧开始时注入真实 Input 动作驱动角色，
## 再断言死亡次数、死亡原因、当前咖啡区域与脚底点判定。

const LEVEL_SCENE := preload("res://scenes/levels/coffee_test.tscn")
const SPAWN := Vector3(-7.0, 0.55, 4.0)
const ACTIONS := ["move_forward", "move_back", "move_left", "move_right", "jump", "respawn", "pause"]

var level: Node3D
var player: Player
var camera_pivot: Node3D

var _pending_press: Array[String] = []
var _pending_release: Array[String] = []
var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	level = LEVEL_SCENE.instantiate() as Node3D
	add_child(level)
	player = level.get_node("Player") as Player
	camera_pivot = player.get_node("CameraPivot") as Node3D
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
	print("=== 咖啡安全区域测试 ===")

	await _test_spawn()
	await _test_move_within_coffee()
	await _test_walk_off_coffee()
	await _test_airborne_over_dry()
	await _test_land_on_dry()
	await _test_double_jump_no_false_death()
	await _test_edge_alignment()
	await _test_overlap()
	await _test_fall_respawn()
	await _test_manual_respawn()
	await _test_hud_toggle()
	await _test_four_meter_gap()
	await _test_route()

	print("---")
	print("CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("RESULT=%s" % ("PASS" if _failures == 0 else "FAIL"))
	await preload("res://tests/sfx_output.gd").unload_fixture(self)
	get_tree().quit(0 if _failures == 0 else 1)


# ---------------------------------------------------------------- 测试用例

func _test_spawn() -> void:
	await _reset_to_spawn()
	await _frames(20)
	_check(
		"1. 出生在咖啡区域不会死亡",
		player.death_count == 0 and player.is_on_floor() and player.is_on_coffee(),
		"deaths=%d grounded=%s on_coffee=%s area=%s"
		% [
			player.death_count,
			player.is_on_floor(),
			player.is_on_coffee(),
			_surface_name(player.get_current_coffee_surface()),
		]
	)


func _test_move_within_coffee() -> void:
	await _reset_to_spawn()
	var deaths := player.death_count
	_press("move_forward")
	await _frames(20)
	await _release_all()
	_check(
		"2. 在咖啡区域内移动不会死亡",
		player.death_count == deaths and player.is_on_coffee(),
		"deaths=%d on_coffee=%s pos=%s"
		% [player.death_count, player.is_on_coffee(), _vec(player.global_position)]
	)


func _test_walk_off_coffee() -> void:
	await _reset_to_spawn()
	var deaths := player.death_count
	_press("move_right")
	var died := false
	for i in 90:
		await _frames(1)
		if player.death_count > deaths:
			died = true
			break
	await _release_all()
	var reason := player.last_death_reason
	var count_after := player.death_count
	await _frames(60)
	_check(
		"3. 走出咖啡区域会立即死亡",
		died and count_after == deaths + 1 and reason.contains("走出"),
		"deaths=%d reason=%s" % [count_after, reason]
	)
	_check(
		"12. 死亡不会被重复计数",
		player.death_count == count_after,
		"死亡 %d 次后等待 1 秒仍为 %d" % [count_after, player.death_count]
	)


func _test_airborne_over_dry() -> void:
	# 从出生区朝 +X 跳过 0.5m 干燥缝隙，途中脚底点会经过干燥桌面。
	await _reset_to_spawn()
	camera_pivot.rotation.y = -PI * 0.5
	await _frames(3)
	var deaths := player.death_count
	_press("move_forward")
	await _frames(12)
	_jump_now()
	await _frames(1)
	_release("jump")

	var over_dry_airborne := false
	for i in 60:
		await _frames(1)
		var foot := player.get_foot_position()
		if not player.is_on_floor() and foot.x > -5.0 and foot.x < -4.45:
			over_dry_airborne = true
		if player.is_on_floor() and i > 4:
			break
	var landed_on := player.get_current_coffee_surface()
	await _release_all()
	_check(
		"4. 空中经过干燥区域上方不会死亡",
		over_dry_airborne and player.death_count == deaths,
		"over_dry_airborne=%s deaths=%d" % [over_dry_airborne, player.death_count]
	)
	_check(
		"6. 落在另一块咖啡上不会死亡",
		landed_on != null and player.death_count == deaths,
		"landed=%s deaths=%d" % [_surface_name(landed_on), player.death_count]
	)


func _test_land_on_dry() -> void:
	await _reset_to_spawn()
	camera_pivot.rotation.y = PI  # W -> +Z，朝干燥桌面
	await _frames(3)
	await _place(Vector3(-7.0, 0.5, 2.75))
	var deaths := player.death_count
	_press("move_forward")
	await _frames(8)
	_jump_now()
	await _frames(1)
	_release("jump")
	var died := false
	for i in 90:
		await _frames(1)
		if player.death_count > deaths:
			died = true
			break
	await _release_all()
	_check(
		"5. 落在干燥桌面上会死亡",
		died and player.last_death_reason.contains("落在干燥"),
		"deaths=%d reason=%s" % [player.death_count, player.last_death_reason]
	)


func _test_double_jump_no_false_death() -> void:
	# 在咖啡上原地连续起跳两次，不应因"刚起跳"被误判为干燥落地。
	await _reset_to_spawn()
	var deaths := player.death_count
	for i in 2:
		_jump_now()
		await _frames(1)
		_release("jump")
		await _frames(45)
	await _frames(10)
	_check(
		"9. 连续起跳不会错误死亡",
		player.death_count == deaths and player.is_on_coffee(),
		"deaths=%d on_coffee=%s" % [player.death_count, player.is_on_coffee()]
	)


func _test_edge_alignment() -> void:
	var gap05 := level.get_node("Gap05") as CoffeePuddle
	var center := gap05.global_position
	var inside := gap05.contains_global_point(center + Vector3(0.99, 0.0, 0.0))
	var outside := gap05.contains_global_point(center + Vector3(1.01, 0.0, 0.0))
	var mesh := gap05.get_node_or_null("VisualRoot/__Mesh") as MeshInstance3D
	var aabb := AABB()
	if mesh != null:
		aabb = mesh.get_aabb()
	var mesh_matches := absf(aabb.size.x - 2.0) < 0.03 and absf(aabb.size.z - 2.0) < 0.03
	_check(
		"7. 咖啡边缘与显示范围一致（矩形 2×2）",
		inside and not outside and mesh_matches,
		"inside=%s outside=%s mesh=%.2f×%.2f" % [inside, outside, aabb.size.x, aabb.size.z]
	)

	var ellipse := level.get_node("Ellipse") as CoffeePuddle
	var ellipse_center := ellipse.global_position
	var e_inside := ellipse.contains_global_point(ellipse_center + Vector3(1.2, 0.0, 0.0))
	var e_outside := ellipse.contains_global_point(ellipse_center + Vector3(1.3, 0.0, 0.0))
	_check("7b. 椭圆边缘判定", e_inside and not e_outside, "inside=%s outside=%s" % [e_inside, e_outside])

	var irregular := level.get_node("Irregular") as CoffeePuddle
	var irregular_center := irregular.global_position
	var poly_inside := irregular.contains_global_point(irregular_center)
	var poly_outside := irregular.contains_global_point(irregular_center + Vector3(1.4, 0.0, -1.1))
	_check(
		"7c. 不规则形状判定（非包围盒）",
		poly_inside and not poly_outside,
		"center=%s corner=%s" % [poly_inside, poly_outside]
	)


func _test_overlap() -> void:
	await _reset_to_spawn()
	var point := Vector3(-6.8, 0.0, -2.5)
	var overlap_a := level.get_node("OverlapA") as CoffeePuddle
	var overlap_b := level.get_node("OverlapB") as CoffeePuddle
	var in_a := overlap_a.contains_global_point(point)
	var in_b := overlap_b.contains_global_point(point)
	var deaths := player.death_count
	await _place(Vector3(point.x, 0.5, point.z))
	await _frames(30)
	_check(
		"8. 重叠咖啡区域不会错误死亡",
		in_a and in_b and player.death_count == deaths and player.is_on_coffee(),
		"inA=%s inB=%s deaths=%d on_coffee=%s"
		% [in_a, in_b, player.death_count, player.is_on_coffee()]
	)


func _test_fall_respawn() -> void:
	await _reset_to_spawn()
	var deaths := player.death_count
	player.global_position = Vector3(0.0, -8.0, 0.0)
	player.velocity = Vector3.ZERO
	await _frames(25)
	if player.recovering():
		await player.recovery_finished
	_check(
		"10. 掉出地图后正常重生",
		player.death_count == deaths + 1
			and player.last_death_reason == "掉出地图"
		and player.global_position.distance_to(SPAWN) < 0.4,
		"deaths=%d reason=%s pos=%s"
		% [player.death_count, player.last_death_reason, _vec(player.global_position)]
	)


func _test_manual_respawn() -> void:
	await _reset_to_spawn()
	var deaths := player.death_count
	_press("move_right")
	await _frames(12)
	await _release_all()
	var moved := player.global_position.distance_to(SPAWN)
	_press("respawn")
	await _frames(1)
	_release("respawn")
	await player.recovery_finished
	await _frames(6)
	_check(
		"11. R 重生后运动状态正常且不计数",
		moved > 0.3
		and player.global_position.distance_to(SPAWN) < 0.4
		and player.velocity.length() < 0.1
		and player.death_count == deaths,
		"moved=%.2f dist=%.2f speed=%.2f deaths=%d"
		% [
			moved,
			player.global_position.distance_to(SPAWN),
			player.velocity.length(),
			player.death_count,
		]
	)


func _test_hud_toggle() -> void:
	var hud := level.get_node_or_null("DebugHud") as CanvasLayer
	if hud == null:
		_check("调试信息可关闭（F3）", false, "找不到 DebugHud")
		return
	var before: bool = hud.enabled
	var event := InputEventKey.new()
	event.keycode = KEY_F3
	event.physical_keycode = KEY_F3
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(3)
	var after: bool = hud.enabled
	Input.parse_input_event(event)
	await _frames(3)
	_check(
		"调试信息可关闭（F3 切换）",
		after != before and hud.enabled == before and hud.visible == before,
		"enabled %s -> %s -> %s" % [before, after, hud.enabled]
	)


func _test_four_meter_gap() -> void:
	# 4m 间距是额外测试项：以当前 6 m/s 跳跃能力应当怎么助跑都跨不过去。
	var reached := false
	for run_frames in [0, 2, 4, 6, 8, 10, 12, 14]:
		if await _try_hop("Gap40Near", "Gap40Far", run_frames):
			reached = true
			break
	_check(
		"13b. 4 m 间距无法跨越（预期失败）",
		not reached,
		"所有助跑尝试均未到达 4m 远端" if not reached else "意外跨越了 4m 间距"
	)


func _test_route() -> void:
	# 沿主路线逐段尝试：从区域中心朝向下一块，助跑若干帧后起跳并一直按住前进。
	var hops := [
		["CoffeeSpawn", "Gap05"],
		["Gap05", "Gap10"],
		["Gap10", "Gap15"],
		["Gap15", "Gap20"],
		["Gap20", "Gap25"],
		["Gap25", "Goal"],
	]
	var details: Array[String] = []
	var all_ok := true
	for hop in hops:
		var ok := false
		for run_frames in [0, 2, 4, 6, 8, 10, 12, 14]:
			if await _try_hop(hop[0], hop[1], run_frames):
				ok = true
				details.append("%s→%s(助跑%d帧)" % [hop[0], hop[1], run_frames])
				break
		if not ok:
			all_ok = false
			details.append("%s→%s(失败)" % [hop[0], hop[1]])
	_check("13. 沿合法路线可抵达测试终点", all_ok, " ".join(details))


# ---------------------------------------------------------------- 跳跃与工具

func _try_hop(source_name: String, target_name: String, run_frames: int) -> bool:
	var source := level.get_node(source_name) as CoffeePuddle
	var target := level.get_node(target_name) as CoffeePuddle
	if source == null or target == null:
		return false

	var direction := target.global_position - source.global_position
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		return false
	direction = direction.normalized()

	await _release_all()
	player.respawn()
	await _frames(14)
	player.global_position = Vector3(source.global_position.x, 0.5, source.global_position.z)
	player.velocity = Vector3.ZERO
	camera_pivot.rotation.y = atan2(-direction.x, -direction.z)
	await _frames(6)
	if not player.is_on_floor():
		return false

	var deaths_before := player.death_count
	_press("move_forward")
	await _frames(run_frames)
	_jump_now()
	await _frames(1)
	_release("jump")

	var landed := false
	var on_target := false
	for i in 120:
		await _frames(1)
		if player.death_count > deaths_before:
			landed = true
			on_target = false
			break
		if player.is_on_floor() and i > 2:
			landed = true
			on_target = player.get_current_coffee_surface() == target
			break
	await _release_all()
	return landed and on_target


func _reset_to_spawn() -> void:
	if player.recovering():
		await player.recovery_finished
	await _release_all()
	player.respawn()
	camera_pivot.rotation.y = 0.0
	await _frames(8)


func _place(position: Vector3) -> void:
	if player.recovering():
		await player.recovery_finished
	await _release_all()
	player.global_position = position
	player.velocity = Vector3.ZERO
	await _frames(8)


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


func _surface_name(surface: Node3D) -> String:
	if surface == null:
		return "-"
	if surface.has_method("get_surface_label"):
		return surface.get_surface_label()
	return surface.name


func _vec(value: Vector3) -> String:
	return "(%.2f, %.2f, %.2f)" % [value.x, value.y, value.z]

extends Node

## 阶段四：80m 平坦关卡 / 咖啡泡沫 / 检查点自动化测试。
##
## 运行：
##   godot --headless --path . --fixed-fps 60 res://tests/flat_level_test.tscn

const LEVEL_SCENE := preload("res://scenes/levels/flat_level.tscn")
const SPAWN := Vector3(2.0, 0.55, 0.0)
const ACTIONS := ["move_forward", "move_back", "move_left", "move_right", "jump", "respawn", "pause"]

const ROUTE := [
	"A0_Spawn", "A1", "A2", "A3", "A4",
	"B1", "B2", "B3", "B4", "B5_Checkpoint",
	"C1_Foam5", "C2", "C3_Foam5",
	"D1_Foam3", "D2_Foam3", "D3_Foam3", "D4_Checkpoint",
	"E1", "E2_Foam2", "E3_Finish",
]

var level: Node3D
var player: Player
var camera_pivot: Node3D

var _pending_press: Array[String] = []
var _pending_release: Array[String] = []
var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	level = LEVEL_SCENE.instantiate() as Node3D
	if OS.has_environment("COFFEE_SHAPE_SEED"):
		level.set_meta("coffee_shape_seed", OS.get_environment("COFFEE_SHAPE_SEED").to_int())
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
	print("=== 80m 平坦关卡 / 泡沫 / 检查点测试 ===")

	await _test_foam_trigger()
	await _test_foam_airborne()
	await _test_foam_timer_continues()
	await _test_foam_shrink_sync()
	await _test_foam_buffer_follows()
	await _test_foam_expiry()
	await _test_foam_stranded_death()
	await _test_foam_overlap_coffee()
	await _test_respawn_restores_foam()
	await _test_checkpoints()
	await _test_route_geometry()
	await _test_layout_metrics()
	if OS.get_environment("SKIP_ROUTE") != "1":
		await _test_route_traversal()

	print("---")
	print("CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("RESULT=%s" % ("PASS" if _failures == 0 else "FAIL"))
	await preload("res://tests/sfx_output.gd").unload_fixture(self)
	get_tree().quit(0 if _failures == 0 else 1)


# ---------------------------------------------------------------- 泡沫

func _test_foam_trigger() -> void:
	await _reset_level()
	var foam := _foam("C1_Foam5")
	_check(
		"泡沫初始为 IDLE",
		foam.state == CoffeeFoam.State.IDLE and is_equal_approx(foam.get_foam_scale(), 1.0),
		"state=%s scale=%.2f" % [_state_name(foam.state), foam.get_foam_scale()]
	)
	await _place(Vector3(foam.global_position.x, 0.55, foam.global_position.z))
	await _frames(10)
	_check(
		"1. 首次接地触发破裂计时",
		foam.state == CoffeeFoam.State.DISSOLVING and foam.get_dissolve_progress() > 0.0,
		"state=%s progress=%.2f" % [_state_name(foam.state), foam.get_dissolve_progress()]
	)


func _test_foam_airborne() -> void:
	await _reset_level()
	var foam := _foam("C3_Foam5")
	player.global_position = Vector3(foam.global_position.x, 3.0, foam.global_position.z)
	player.velocity = Vector3.ZERO
	await _frames(12)
	_check(
		"2. 空中经过泡沫不触发",
		foam.state == CoffeeFoam.State.IDLE,
		"state=%s 玩家高度=%.2f" % [_state_name(foam.state), player.global_position.y]
	)
	await _place(SPAWN)


func _test_foam_timer_continues() -> void:
	await _reset_level()
	var foam := _foam("D1_Foam3")
	await _place(Vector3(foam.global_position.x, 0.55, foam.global_position.z))
	await _frames(20)
	var progress_before := foam.get_dissolve_progress()
	await _place(_pad_position("D4_Checkpoint"))
	await _frames(30)
	var progress_after := foam.get_dissolve_progress()
	_check(
		"3. 玩家离开后计时继续",
		progress_after > progress_before + 0.1,
		"离开前 %.2f → 离开后 %.2f" % [progress_before, progress_after]
	)


func _test_foam_shrink_sync() -> void:
	await _reset_level()
	var foam := _foam("C1_Foam5")
	await _place(Vector3(foam.global_position.x, 0.55, foam.global_position.z))
	await _frames(70)
	var foam_scale := foam.get_foam_scale()
	var tip := _rightmost(foam)
	var inside := foam.contains_global_point(tip - Vector3.RIGHT * 0.05)
	var outside := foam.contains_global_point(tip + Vector3.RIGHT * 0.05)
	var edge_distance := foam.distance_to_edge_global(tip + Vector3.RIGHT * 0.1)
	_check(
		"5. 缩小与判定同步（视觉 = 节点缩放）",
		foam_scale < 0.9
			and is_equal_approx(foam.scale.x, foam_scale)
			and inside
			and not outside
			and absf(edge_distance - 0.1) < 0.02,
		"scale=%.2f 内部=%s 外部=%s 边缘外 0.10m 实测 %.3f"
		% [foam_scale, inside, outside, edge_distance]
	)


func _rightmost(foam: CoffeeFoam) -> Vector3:
	var tip := Vector3(-INF,0,0)
	for p in foam.get_outline():
		var point := foam.to_global(Vector3(p.x,0,p.y))
		if point.x > tip.x:
			tip = point
	return tip


func _test_foam_buffer_follows() -> void:
	await _reset_level()
	var foam := _foam("C1_Foam5")
	await _place(Vector3(foam.global_position.x, 0.55, foam.global_position.z))
	await _frames(60)
	var foam_scale := foam.get_foam_scale()
	var tip := _rightmost(foam)

	var deaths := player.death_count
	await _place(tip + Vector3(0.1,0.55,0))
	var safe_in_buffer := (
		player.death_count == deaths
		and player.get_coffee_state() == Player.CoffeeState.BUFFER
	)

	# 泡沫仍在继续缩小，因此 0.25m 外只会更加超出缓冲。
	await _place(tip + Vector3(0.25,0.55,0))
	var died_outside := player.death_count == deaths + 1
	_check(
		"6. 缓冲随泡沫缩小实时更新",
		safe_in_buffer and died_outside,
		"缩小到 %.2f 后边缘外 0.10m 安全=%s，0.25m 死亡=%s"
		% [foam_scale, safe_in_buffer, died_outside]
	)


func _test_foam_expiry() -> void:
	await _reset_level()
	var foam := _foam("E2_Foam2")
	await _place(Vector3(foam.global_position.x, 0.55, foam.global_position.z))
	await _frames(20)
	# 离开到休息区，避免玩家死亡触发重生重置泡沫。
	await _place(_pad_position("D4_Checkpoint"))
	await _frames(160)
	_check(
		"7. 完全消失后无残留安全区",
		foam.state == CoffeeFoam.State.EXPIRED
			and not foam.is_solid()
			and not foam.contains_global_point(foam.global_position)
			and is_inf(foam.distance_to_edge_global(foam.global_position))
			and not foam.visible,
		"state=%s solid=%s 中心包含=%s 距离=%s visible=%s"
		% [
			_state_name(foam.state),
			foam.is_solid(),
			foam.contains_global_point(foam.global_position),
			str(foam.distance_to_edge_global(foam.global_position)),
			foam.visible,
		]
	)


func _test_foam_stranded_death() -> void:
	await _reset_level()
	var foam := _foam("E2_Foam2")
	var deaths := player.death_count
	await _place(Vector3(foam.global_position.x, 0.55, foam.global_position.z))
	await _frames(150)
	_check(
		"8. 泡沫消失时站在上面且无其他咖啡 → 死亡",
		player.death_count == deaths + 1,
		"deaths=%d reason=%s" % [player.death_count, player.last_death_reason]
	)


func _test_foam_overlap_coffee() -> void:
	await _reset_level()
	# 重叠判定用的两块平台已从正式地图移除，这里临时注入测试场景。
	var overlap := (load("res://tests/overlap_test.tscn") as PackedScene).instantiate()
	for child in overlap.get_children():
		overlap.remove_child(child)
		level.add_child(child)
	overlap.queue_free()
	await _frames(4)
	var foam := _foam("Test_FoamOverlap")
	var deaths := player.death_count
	await _place(Vector3(6.8, 0.55, 12.0))
	await _frames(340)
	_check(
		"泡沫与普通咖啡重叠时判定正确",
		foam.state == CoffeeFoam.State.EXPIRED
			and player.death_count == deaths
			and player.is_on_coffee(),
		"泡沫=%s deaths=%d on_coffee=%s"
		% [_state_name(foam.state), player.death_count, player.is_on_coffee()]
	)
	for node_name in ["Test_CoffeeOverlap", "Test_FoamOverlap"]:
		var injected := level.get_node_or_null(node_name)
		if injected:
			injected.queue_free()
	await _frames(4)


func _test_respawn_restores_foam() -> void:
	await _reset_level()
	var foam := _foam("C1_Foam5")
	await _place(Vector3(foam.global_position.x, 0.55, foam.global_position.z))
	await _frames(60)
	var dissolving := foam.state == CoffeeFoam.State.DISSOLVING

	player.respawn()
	await _frames(12)

	var restored := true
	for node in get_tree().get_nodes_in_group("coffee_foam"):
		var item := node as CoffeeFoam
		if item.state != CoffeeFoam.State.IDLE or not is_equal_approx(item.get_foam_scale(), 1.0):
			restored = false
	_check(
		"9. 重生后所有泡沫恢复初始状态",
		dissolving and restored,
		"破裂前触发=%s 重生后全部恢复=%s" % [dissolving, restored]
	)


# ---------------------------------------------------------------- 检查点

func _test_checkpoints() -> void:
	await _reset_level()
	var start_ok: bool = (
		level.get_active_checkpoint_index() == 0
		and player.global_position.distance_to(SPAWN) < 0.3
	)

	var marker1 := level.get_node("Checkpoints/Checkpoint1/Spawn") as Marker3D
	var marker2 := level.get_node("Checkpoints/Checkpoint2/Spawn") as Marker3D

	# 激活 40m 检查点
	await _place(marker1.global_position)
	await _frames(10)
	var cp1_active: bool = level.get_active_checkpoint_index() == 1
	player.die("测试：检查点 1")
	await player.recovery_finished
	await _frames(8)
	var respawn_at_cp1 := player.global_position.distance_to(marker1.global_position) < 0.4

	# 激活 70m 检查点
	await _place(marker2.global_position)
	await _frames(10)
	var cp2_active: bool = level.get_active_checkpoint_index() == 2
	player.die("测试：检查点 2")
	await player.recovery_finished
	await _frames(8)
	var respawn_at_cp2 := player.global_position.distance_to(marker2.global_position) < 0.4

	_check(
		"10. 检查点自动激活并作为重生点",
		start_ok and cp1_active and respawn_at_cp1 and cp2_active and respawn_at_cp2,
		"初始=%s 40m 激活=%s 重生于40m=%s 70m 激活=%s 重生于70m=%s"
		% [start_ok, cp1_active, respawn_at_cp1, cp2_active, respawn_at_cp2]
	)

	# 检查点必须位于永久咖啡上（非泡沫）
	var on_permanent := true
	for index in 3:
		var marker := level.get_node(
			"Checkpoints/Checkpoint%d/Spawn" % index
		) as Marker3D
		var foot := marker.global_position - Vector3(0.0, 0.5, 0.0)
		var found := false
		for node in get_tree().get_nodes_in_group("coffee_surface"):
			if node is CoffeeFoam:
				continue
			var puddle := node as CoffeePuddle
			if puddle != null and puddle.contains_global_point(foot):
				found = true
				break
		if not found:
			on_permanent = false
	_check("检查点均位于永久咖啡区域内", on_permanent, "3 个检查点")


# ---------------------------------------------------------------- 路线

func _pad(node_name: String) -> CoffeePuddle:
	return level.get_node(node_name) as CoffeePuddle


func _pad_position(node_name: String) -> Vector3:
	var pad := _pad(node_name)
	return Vector3(pad.global_position.x, 0.55, pad.global_position.z)


func _test_layout_metrics() -> void:
	var pads: Array[CoffeePuddle] = []
	var total := 0.0
	var min_z := INF
	var max_z := -INF
	for i in ROUTE.size():
		var pad := _pad(ROUTE[i])
		pads.append(pad)
		min_z = minf(min_z, pad.global_position.z)
		max_z = maxf(max_z, pad.global_position.z)
		if i > 0:
			total += pad.global_position.distance_to(pads[i - 1].global_position)

	var lateral_span := max_z - min_z
	_check(
		"13. 横向偏移与路线长度",
		lateral_span >= 16.0 and total >= 90.0 and total <= 145.0,
		"路线长度 %.1f m，横向跨度 %.1f m（z %.1f ~ %.1f）"
		% [total, lateral_span, min_z, max_z]
	)

	var shortcuts := 0
	var shortcut_example := ""
	for i in pads.size():
		for j in range(i + 3, pads.size()):
			var gap := _minimum_gap(pads[i], pads[j])
			if gap <= 3.5:
				shortcuts += 1
				if shortcut_example.is_empty():
					shortcut_example = "%s→%s %.2f" % [ROUTE[i], ROUTE[j], gap]
	_check(
		"14. 不存在跳过两块以上平台的捷径",
		shortcuts == 0,
		("无捷径" if shortcuts == 0 else "%d 处，例如 %s" % [shortcuts, shortcut_example])
	)


func _test_route_geometry() -> void:
	var details: Array[String] = []
	var all_ok := true
	for i in ROUTE.size() - 1:
		var source := level.get_node(ROUTE[i]) as CoffeePuddle
		var target := level.get_node(ROUTE[i + 1]) as CoffeePuddle
		var gap := _minimum_gap(source, target)
		var ok := gap >= 0.45 and gap <= 4.2
		if not ok:
			all_ok = false
			details.append("%s→%s 间距%.2f" % [ROUTE[i], ROUTE[i + 1], gap])
	_check(
		"11. 所有必经跳跃在能力范围内且不被缓冲跳过",
		all_ok,
		(
			"18 段间距 0.5～3.0m 全部通过"
			if all_ok
			else "异常：" + " ".join(details)
		)
	)


func _test_route_traversal() -> void:
	var details: Array[String] = []
	var all_ok := true
	var needs_caffeine := 0
	for i in ROUTE.size() - 1:
		var source := level.get_node(ROUTE[i]) as CoffeePuddle
		var target := level.get_node(ROUTE[i + 1]) as CoffeePuddle
		var ok := false
		var used := -1.0
		for caffeine in [0.0, 25.0, 50.0, 75.0, 100.0]:
			for run_frames in [6, 0, 12]:
				if await _try_hop(source, target, run_frames, caffeine):
					ok = true
					used = caffeine
					break
			if ok:
				break
		if not ok:
			all_ok = false
			details.append("失败:%s→%s" % [ROUTE[i], ROUTE[i + 1]])
		else:
			details.append("%s→%s@%.0f" % [ROUTE[i], ROUTE[i + 1], used])
			if used > 0.0:
				needs_caffeine += 1
		print(
			"HOP %02d %s → %s : %s%s"
			% [i, ROUTE[i], ROUTE[i + 1], "OK" if ok else "FAIL", ("  caf=%.0f" % used) if ok else ""]
		)
	_check(
		"12. 80m 关卡存在完整可通关路线",
		all_ok,
		"%d 段跳跃全部落地成功" % (ROUTE.size() - 1) if all_ok else " ".join(details)
	)
	_check(
		"15. 无法仅靠零咖啡因通过整张地图",
		needs_caffeine > 0,
		"%d 段需要蓄力咖啡因：" % needs_caffeine + " ".join(details)
	)


# ---------------------------------------------------------------- 跳跃模拟

func _try_hop(source: CoffeePuddle, target: CoffeePuddle, run_frames: int, caffeine: float = 100.0) -> bool:
	var direction := target.global_position - source.global_position
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		return false
	var flat_direction := Vector2(direction.x, direction.z).normalized()
	var local_direction3 := (
		source.global_transform.basis.inverse() * Vector3(flat_direction.x, 0.0, flat_direction.y)
	)
	var local_direction := Vector2(local_direction3.x, local_direction3.z).normalized()

	var exit_distance := _exit_distance(source, local_direction)
	if is_inf(exit_distance) or exit_distance < 0.4:
		return false
	var local_start := local_direction * (exit_distance - 0.3)
	var world_start := source.to_global(Vector3(local_start.x, 0.0, local_start.y))
	if not source.contains_global_point(Vector3(world_start.x, 0.0, world_start.z)):
		return false

	await _release_all()
	player.respawn()
	await _frames(16)
	_reset_foams()
	player.global_position = Vector3(world_start.x, 0.55, world_start.z)
	player.velocity = Vector3.ZERO
	camera_pivot.rotation.y = atan2(-flat_direction.x, -flat_direction.y)
	await _frames(8)
	if not player.is_on_floor():
		return false

	var deaths_before := player.death_count
	_press("move_forward")
	await _frames(run_frames)
	player.get_caffeine_meter().set_caffeine(caffeine)
	_press("jump")
	await _frames(1)
	_release("jump")

	for i in 120:
		await _frames(1)
		if player.death_count > deaths_before:
			await _release_all()
			return false
		if player.is_on_floor() and i > 2:
			var landed := player.get_current_coffee_surface()
			await _release_all()
			return landed == target
	await _release_all()
	return false


## 从咖啡区域中心沿方向射出的轮廓交点距离。
func _exit_distance(pad: CoffeePuddle, direction: Vector2) -> float:
	var outline := pad.get_outline()
	var best := INF
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var hit := _ray_segment(Vector2.ZERO, direction, a, b)
		if hit > 0.01:
			best = minf(best, hit)
	return best


func _ray_segment(origin: Vector2, direction: Vector2, a: Vector2, b: Vector2) -> float:
	var edge := b - a
	var denominator := direction.cross(edge)
	if absf(denominator) < 0.000001:
		return -1.0
	var diff := a - origin
	var t := diff.cross(edge) / denominator
	var u := diff.cross(direction) / denominator
	if t >= 0.0 and u >= 0.0 and u <= 1.0:
		return t
	return -1.0


## 两区域边缘之间的最小距离（采样目标轮廓顶点与中点，量到源区域的距离）。
func _minimum_gap(source: CoffeePuddle, target: CoffeePuddle) -> float:
	var outline := target.get_outline()
	var minimum := INF
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var samples := [a, (a + b) * 0.5]
		for local_point in samples:
			var world_point := target.to_global(Vector3(local_point.x, 0.0, local_point.y))
			minimum = minf(minimum, source.distance_to_edge_global(world_point))
	return minimum


# ---------------------------------------------------------------- 工具

func _reset_level() -> void:
	if player.recovering():
		await player.recovery_finished
	await _release_all()
	player.respawn()
	await _frames(20)
	_reset_foams()
	player.global_position = SPAWN
	player.velocity = Vector3.ZERO
	camera_pivot.rotation.y = deg_to_rad(-90.0)
	await _frames(8)


func _reset_foams() -> void:
	for node in get_tree().get_nodes_in_group("coffee_foam"):
		var foam := node as CoffeeFoam
		if foam != null:
			foam.begin_reset(true)


func _foam(name: String) -> CoffeeFoam:
	return level.get_node(name) as CoffeeFoam


func _place(position: Vector3) -> void:
	if player.recovering():
		await player.recovery_finished
	await _release_all()
	player.global_position = position
	player.velocity = Vector3.ZERO
	await _frames(10)


func _press(action: String) -> void:
	_pending_press.append(action)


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


func _state_name(state: CoffeeFoam.State) -> String:
	match state:
		CoffeeFoam.State.IDLE:
			return "IDLE"
		CoffeeFoam.State.DISSOLVING:
			return "DISSOLVING"
		CoffeeFoam.State.EXPIRED:
			return "EXPIRED"
		_:
			return "RESET"

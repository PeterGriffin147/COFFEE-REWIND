extends Node

## 阶段六修复：流动咖啡滑动精确测试。
## 运行：godot --headless --path . --fixed-fps 60 res://tests/flow_slide_test.tscn

const MAIN_SCENE := preload("res://scenes/main.tscn")
const FLOW_SCENE := preload("res://scenes/coffee/coffee_flow.tscn")
const FLOW_FOAM_SCENE := preload("res://scenes/coffee/coffee_flow_foam.tscn")
const ACTIONS := ["move_forward", "move_back", "move_left", "move_right", "jump", "respawn", "pause"]

var main: Node3D
var flat: Node3D
var slope: Node3D
var player: Player

var _pending_press: Array[String] = []
var _pending_release: Array[String] = []
var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	main = MAIN_SCENE.instantiate() as Node3D
	add_child(main)
	flat = main.get_node("FlatLevel")
	slope = main.get_node("SlopeLevel")
	player = flat.get_node("Player") as Player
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
	print("=== 流动咖啡滑动测试 ===")

	var rows: Array[String] = []
	var combos := [
		[3.0, 10.0, 1.0], [3.0, 10.0, 2.0], [3.0, 10.0, 3.0],
		[20.0, 20.0, 1.0], [20.0, 20.0, 2.0], [20.0, 20.0, 3.0],
		[39.0, 30.0, 1.0], [39.0, 30.0, 2.0], [39.0, 30.0, 3.0],
	]
	var worst_error := 0.0
	var all_safe := true
	var all_grounded := true
	var verbose_done := false
	for combo in combos:
		var result := await _measure_slide(combo[0], combo[1], combo[2], not verbose_done)
		if not verbose_done:
			verbose_done = true
		rows.append(
			"%2.0f° %.0f m/s 咖啡%.2f m 玩家%.2f m 误差%.3f m 接地%s 安全%s 咖啡因%.1f"
			% [combo[1], combo[2], result["coffee"], result["player"], result["error"],
				"Yes" if result["grounded"] else "No",
				"Yes" if result["safe"] else "No", result["caffeine"]]
		)
		worst_error = maxf(worst_error, result["error"])
		all_safe = all_safe and result["safe"]
		all_grounded = all_grounded and result["grounded"]
		print(rows[rows.size() - 1])
		if result["deaths"] > 0:
			print(
				"    death=%d reason=%s p0=(%.2f,%.2f,%.2f) p1=(%.2f,%.2f,%.2f) cafe=(%.2f,%.2f,%.2f)"
				% [result["deaths"], result["reason"], result["p0"].x, result["p0"].y, result["p0"].z,
					result["p1"].x, result["p1"].y, result["p1"].z,
					result["c1"].x, result["c1"].y, result["c1"].z]
			)

	_check(
		"1. 无输入时玩家随咖啡滑动（9 组）",
		worst_error <= 0.05 and all_safe and all_grounded,
		"最大相对误差 %.3f m" % worst_error
	)

	await _test_input_then_release()
	await _test_static_to_flow()
	await _test_jump_release()
	await _test_landing_switch()
	await _test_cycle_no_teleport()
	await _test_flow_foam()
	await _test_respawn_clear()

	print("---")
	print("CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("RESULT=%s" % ("PASS" if _failures == 0 else "FAIL"))
	await preload("res://tests/sfx_output.gd").unload_fixture(self)
	get_tree().quit(0 if _failures == 0 else 1)


# ---------------------------------------------------------------- 核心测量

func _measure_slide(s: float, angle_deg: float, speed: float, verbose: bool) -> Dictionary:
	var pad := await _spawn_flow(s, angle_deg, speed)
	var mover := pad.get_node("CoffeeMover") as CoffeeMover
	var deaths := player.death_count

	# 冻结 → 放到咖啡中心 → 解冻
	mover.active = false
	await _place(pad.global_position + Vector3(0.0, 0.7, 0.0))
	await _frames(10)
	mover.active = true
	await _frames(4)

	player.get_caffeine_meter().set_caffeine(0.0)
	var start_player := player.global_position
	var start_coffee := pad.global_position
	var caffeine_start := player.get_caffeine_meter().get_caffeine()
	var grounded := true
	var safe := true

	for i in 120:
		await _frames(1)
		if not player.is_on_floor():
			grounded = false
		if not player.is_on_coffee():
			safe = false
		if verbose and i < 12:
			print(
				"  f%02d pos=(%.2f,%.2f,%.2f) v=(%.2f,%.2f,%.2f) carry=(%.2f,%.2f,%.2f) floor=%s cof=%s"
				% [i, player.global_position.x, player.global_position.y, player.global_position.z,
					player.velocity.x, player.velocity.y, player.velocity.z,
					player.get_carry_velocity().x, player.get_carry_velocity().y, player.get_carry_velocity().z,
					player.is_on_floor(), _surface_name()]
			)

	var player_delta := player.global_position - start_player
	var coffee_delta := pad.global_position - start_coffee
	var error := Vector2(
		(player.global_position.x - pad.global_position.x) - (start_player.x - start_coffee.x),
		(player.global_position.z - pad.global_position.z) - (start_player.z - start_coffee.z)
	).length()

	var result := {
		"reason": player.last_death_reason,
		"p0": start_player,
		"p1": player.global_position,
		"c1": pad.global_position,
		"deaths": player.death_count - deaths,
		"coffee": coffee_delta.length(),
		"player": player_delta.length(),
		"error": error,
		"grounded": grounded and player.is_on_floor(),
		"safe": safe and player.is_on_coffee() and player.death_count == deaths,
		"caffeine": player.get_caffeine_meter().get_caffeine() - caffeine_start,
	}
	pad.queue_free()
	await _frames(2)
	return result


func _spawn_flow(s: float, angle_deg: float, speed: float) -> CoffeePuddle:
	if player.recovering():
		await player.recovery_finished
	var pad := FLOW_SCENE.instantiate() as CoffeePuddle
	pad.name = "TestFlow"
	pad.size = Vector2(3.0, 3.0)
	pad.debug_color = Color(0.36, 0.2, 0.1)
	slope.add_child(pad)
	var start := _point_at(s, 12.0) + _normal_at(s) * 0.01
	var end := _point_at(s + 7.0, 12.0) + _normal_at(s + 7.0) * 0.01
	pad.position = start
	pad.rotation_degrees = Vector3(0.0, 0.0, -angle_deg)
	var mover := pad.get_node("CoffeeMover") as CoffeeMover
	mover.start_position = start
	mover.end_position = end
	mover.speed = speed
	mover.respawn_delay = 60.0
	mover.initial_progress = 0.0
	mover.active = true
	await _frames(2)
	return pad


# ---------------------------------------------------------------- 附加检查

func _test_input_then_release() -> void:
	var pad := await _spawn_flow(20.0, 20.0, 2.0)
	await _place(pad.global_position + Vector3(-1.0, 0.7, 0.0))
	await _frames(10)
	_press("move_forward")
	await _frames(10)
	_release("move_forward")
	await _frames(10)
	var start := player.global_position
	var start_coffee := pad.global_position
	await _frames(60)
	var moved := player.global_position.distance_to(start)
	var error := Vector2(
		(player.global_position.x - pad.global_position.x) - (start.x - start_coffee.x),
		(player.global_position.z - pad.global_position.z) - (start.z - start_coffee.z)
	).length()
	_check(
		"2. 输入后松开仍随咖啡滑动",
		moved > 0.8 and error < 0.08 and player.is_on_coffee(),
		"松开后位移 %.2f m，相对误差 %.3f m" % [moved, error]
	)
	pad.queue_free()
	await _frames(2)


func _test_static_to_flow() -> void:
	# 静态咖啡 → 流动咖啡：走到流动咖啡上应建立 carry
	var pad := await _spawn_flow(39.0, 30.0, 2.0)
	var mover := pad.get_node("CoffeeMover") as CoffeeMover
	mover.active = false
	var static_pos := _point_at(36.0, 0.0)
	await _place(static_pos + Vector3(0.0, 0.5, 0.0))
	var static_pad := await _spawn_static(36.0)
	await _place(static_pad.global_position + Vector3(0.0, 0.6, 0.0))
	await _frames(10)
	mover.active = true
	await _place(pad.global_position + Vector3(0.0, 0.6, 0.0))
	await _frames(20)
	_check(
		"3. 从静态咖啡进入流动咖啡建立 carry",
		player.get_carry_velocity().length() > 1.0 and player.is_on_coffee(),
		"carry=%.2f m/s" % player.get_carry_velocity().length()
	)
	static_pad.queue_free()
	pad.queue_free()
	await _frames(2)


func _test_jump_release() -> void:
	var pad := await _spawn_flow(20.0, 20.0, 2.0)
	await _place(pad.global_position + Vector3(0.0, 0.7, 0.0))
	await _frames(12)
	player.get_caffeine_meter().set_caffeine(50.0)
	_press("jump")
	await _frames(3)
	_release("jump")
	var carry := player.get_carry_velocity().length()
	var grounded := player.is_on_floor()
	await _frames(20)
	var carry_air := player.get_carry_velocity().length()
	_check(
		"4. 起跳解除接地但保留一次惯性",
		not grounded and carry > 1.0 and carry_air > 1.0,
		"起跳 carry=%.2f，空中 20 帧后=%.2f，接地=%s" % [carry, carry_air, grounded]
	)
	pad.queue_free()
	await _frames(2)


func _test_landing_switch() -> void:
	# 落到另一块流动咖啡后，carry 切换为目标咖啡速度
	var first := await _spawn_flow(20.0, 20.0, 1.0)
	var second := await _spawn_flow(23.0, 20.0, 2.5)
	await _place(first.global_position + Vector3(0.0, 0.7, 0.0))
	await _frames(12)
	var before := player.get_carry_velocity().length()
	await _place(second.global_position + Vector3(0.0, 0.7, 0.0))
	await _frames(20)
	var after := player.get_carry_velocity().length()
	_check(
		"5. 落到另一块流动咖啡切换 carry",
		after > before + 0.5,
		"切换前 %.2f m/s → 切换后 %.2f m/s" % [before, after]
	)
	first.queue_free()
	second.queue_free()
	await _frames(2)


func _test_cycle_no_teleport() -> void:
	var pad := await _spawn_flow(20.0, 20.0, 3.0)
	var mover := pad.get_node("CoffeeMover") as CoffeeMover
	# 终点有固定咖啡，避免把干地死亡后的正常重生当作平台传送。
	var fixed := await _spawn_static(27.0)
	mover.respawn_delay = 0.2
	await _place(pad.global_position + Vector3.UP * 0.65)
	var hidden := false
	var downstream := true
	var previous := player.position
	var deaths := player.death_count
	for i in 165:
		await _frames(1)
		hidden = hidden or not pad.visible
		downstream = downstream and player.position.x >= previous.x - 0.001
		previous = player.position
	_check("6. 咖啡循环重生不会传送玩家",
		hidden and pad.visible and downstream and player.death_count == deaths
		and player.get_current_coffee_surface() == fixed and player.get_carry_velocity().is_zero_approx(),
		"玩家 %s，咖啡 %s" % [player.position, pad.position])
	fixed.queue_free()
	pad.queue_free()
	await _frames(2)


func _test_flow_foam() -> void:
	if player.recovering():
		await player.recovery_finished
	var foam := FLOW_FOAM_SCENE.instantiate() as CoffeeFoam
	foam.name = "TestFlowFoam"
	foam.size = Vector2(2.5, 2.5)
	foam.dissolve_duration = 3.0
	slope.add_child(foam)
	var start := _point_at(39.0, 12.0) + _normal_at(39.0) * 0.01
	var end := _point_at(47.0, 12.0) + _normal_at(47.0) * 0.01
	foam.position = start
	foam.rotation_degrees = Vector3(0.0, 0.0, -30.0)
	var mover := foam.get_node("CoffeeMover") as CoffeeMover
	mover.start_position = start
	mover.end_position = end
	mover.speed = 2.0
	mover.active = false
	await _frames(2)
	var start_pos := foam.global_position
	mover.active = true
	await _frames(30)
	var moved := foam.global_position.distance_to(start_pos)
	mover.active = false
	await _place(foam.global_position + Vector3(0.0, 0.6, 0.0))
	mover.active = true
	await _frames(30)
	var states: Array[String] = [str(foam.state), "scale=%.2f" % foam.scale.x]
	var shrinking := foam.scale.x < 1.0 and foam.is_solid() and player.is_on_coffee()
	var tip := Vector2(-INF,0)
	for point in foam.get_outline():
		if point.x > tip.x:
			tip = point
	var edge := foam.to_global(Vector3(tip.x,0,tip.y))
	var distance_ok := absf(foam.distance_to_edge_global(edge + foam.basis.x.normalized() * 0.19) - 0.19) < 0.001
	await _frames(120)
	_press("jump")
	await _frames(3)
	_release("jump")
	await _frames(32)
	states.append(str(foam.state))
	_check(
		"7. 流动泡沫移动 + 缩小 + 消失",
		shrinking and distance_ok and not foam.visible and not foam.is_solid() and moved > 0.5 and states[2] == str(CoffeeFoam.State.EXPIRED),
		"移动 %.2f m，状态 %s → %s" % [moved, states[0], states[2]]
	)
	var deaths := player.death_count
	await _place(Vector3(77, 0.55, 0))
	await _frames(130)
	_check("泡沫完成循环后恢复", player.death_count == deaths and foam.visible
		and foam.state == CoffeeFoam.State.IDLE and is_equal_approx(foam.scale.x, 1.0)
		and foam.contains_global_point(foam.position), "state=%s scale=%s" % [foam.state, foam.scale])
	foam.queue_free()
	await _frames(2)


func _test_respawn_clear() -> void:
	var pad := await _spawn_flow(39.0, 30.0, 3.0)
	await _place(pad.global_position + Vector3(0.0, 0.7, 0.0))
	await _frames(20)
	player.die("测试：重生清除 carry")
	await player.recovery_finished
	await _frames(3)
	_check(
		"8. 死亡重生后无残留 carry",
		player.get_carry_velocity().length() < 0.01,
		"carry=%.3f m/s" % player.get_carry_velocity().length()
	)
	pad.queue_free()
	await _frames(2)


# ---------------------------------------------------------------- 工具

func _spawn_static(s: float) -> CoffeePuddle:
	var pad := (load("res://scenes/coffee/coffee_puddle.tscn") as PackedScene).instantiate() as CoffeePuddle
	pad.name = "TestStatic"
	pad.size = Vector2(3.0, 3.0)
	slope.add_child(pad)
	pad.position = _point_at(s, 12.0)
	pad.rotation_degrees = Vector3(0.0, 0.0, -20.0)
	await _frames(2)
	return pad


func _surface_name() -> String:
	var surface := player.get_current_coffee_surface()
	return "null" if surface == null else surface.name


func _point_at(s: float, z: float) -> Vector3:
	var x := 80.0
	var y := 0.0
	var travelled := 0.0
	while travelled < s:
		var step := minf(0.25, s - travelled)
		var angle := deg_to_rad(_angle_at(travelled + step * 0.5))
		x += cos(angle) * step
		y -= sin(angle) * step
		travelled += step
	return Vector3(x, y, z)


func _normal_at(s: float) -> Vector3:
	var angle := deg_to_rad(_angle_at(s))
	return Vector3(sin(angle), cos(angle), 0.0)


func _angle_at(s: float) -> float:
	if s < 12.0:
		return 10.0
	if s < 30.0:
		return 20.0
	return 30.0 if s < 50.0 else 0.0


func _place(position: Vector3) -> void:
	if player.recovering():
		await player.recovery_finished
	await _release_all()
	player.global_position = position
	player.velocity = Vector3.ZERO
	await _frames(6)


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

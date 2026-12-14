extends Node

## 消失预警：频率分档、实际剩余时间、材质隔离、重置与兼容性测试。
## 运行：godot --headless --path . --fixed-fps 60 res://tests/disappear_warning_test.tscn

const MAIN := preload("res://scenes/main.tscn")

var main: Node3D
var player: Player
var flat: Node3D
var slope: Node3D
var _checks := 0
var _failures := 0


func _ready() -> void:
	main = MAIN.instantiate() as Node3D
	add_child(main)
	flat = main.get_node("FlatLevel")
	slope = main.get_node("SlopeLevel")
	player = flat.get_node("Player") as Player
	_run()


func _run() -> void:
	await _frames(20)
	print("=== 消失预警测试 ===")

	await _test_frequency_bands()
	await _test_permanent_no_warning()
	await _test_flow_time_matches_motion()
	await _test_warning_ignores_player_location()
	await _test_foam_bands_and_isolation()
	await _test_foam_and_flow_takes_earlier()
	await _test_reset_clears_warning()

	print("---")
	print("CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("RESULT=%s" % ("PASS" if _failures == 0 else "FAIL"))
	# 快进时落地音效可能尚在混音。等测试场景和播放器释放后再退出。
	await preload("res://tests/sfx_output.gd").unload_fixture(self)
	get_tree().quit(0 if _failures == 0 else 1)


func _test_frequency_bands() -> void:
	var pad := flat.get_node("A2") as CoffeePuddle
	var slow := pad.warning_hz_for(1.5)
	var fast := pad.warning_hz_for(0.75)
	var urgent := pad.warning_hz_for(0.25)
	_check(
		"1. 频率分档 2Hz / 4Hz / 6Hz",
		is_equal_approx(slow, 2.0) and is_equal_approx(fast, 4.0) and is_equal_approx(urgent, 6.0),
		"1.5s→%.0fHz, 0.75s→%.0fHz, 0.25s→%.0fHz" % [slow, fast, urgent]
	)


func _test_permanent_no_warning() -> void:
	var pad := flat.get_node("A2") as CoffeePuddle
	await _frames(10)
	var time_left := pad.get_time_until_gone()
	var energy := pad.get_warning_energy()
	var override_material := _surface_override(pad)
	_check(
		"2. 永久平台不预警且材质未被改动",
		time_left == INF and energy == 0.0 and override_material == null,
		"time=%s energy=%.2f override=%s" % [str(time_left), energy, str(override_material)]
	)


func _test_flow_time_matches_motion() -> void:
	var coffee := slope.get_node("F_Flow1") as CoffeePuddle
	var mover := coffee.get_node("CoffeeMover") as CoffeeMover
	var expected := mover.get_remaining_distance() / mover.speed
	var actual := coffee.get_time_until_gone()
	var matches := absf(expected - actual) < 0.05
	# 强制接近终点，确认预警打开
	mover.set("_progress", 0.97)
	await _frames(4)
	var near := coffee.get_time_until_gone()
	var energy_now := coffee.get_warning_energy()
	var hz_now := coffee.get_warning_hz()
	_check(
		"3. 流动咖啡按剩余路径/速度计算并在临近终点时闪烁",
		matches and near < 2.0 and hz_now > 0.5 and energy_now > 0.0,
		"剩余 %.2fs（期望 %.2fs），97%% 处剩余 %.2fs，Hz=%.1f，亮度=%.2f"
		% [actual, expected, near, hz_now, energy_now]
	)
	mover.reset_motion()
	await _frames(4)


func _test_warning_ignores_player_location() -> void:
	var coffee := slope.get_node("F_Flow2") as CoffeePuddle
	var mover := coffee.get_node("CoffeeMover") as CoffeeMover
	player.global_position = Vector3(2.0, 0.6, 0.0)  # 远离该平台
	mover.reset_motion()
	await _frames(6)
	mover.set("_progress", 0.9)
	await _frames(6)
	var energy := coffee.get_warning_energy()
	_check(
		"4. 玩家不在平台上也会显示预警",
		energy > 0.0,
		"玩家距离 %.0f m，闪烁亮度=%.2f" % [player.global_position.distance_to(coffee.global_position), energy]
	)
	mover.reset_motion()
	await _frames(4)


func _test_foam_bands_and_isolation() -> void:
	var foam := flat.get_node("C1_Foam5") as CoffeeFoam
	var other := flat.get_node("C3_Foam5") as CoffeeFoam
	await _place_on(foam)
	var dissolving: bool = foam.state == CoffeeFoam.State.DISSOLVING
	# 等到 1～2 秒区间
	for i in 400:
		await _frames(1)
		if foam.state != CoffeeFoam.State.DISSOLVING:
			break
		if foam.get_remaining_time() <= 1.7:
			break
	var slow_hz := foam.get_warning_hz()
	var slow_energy := await _sample_energy(foam, 24)
	var isolated: bool = _surface_override(foam) != null and _surface_override(other) == null
	_check(
		"5. 泡沫 2Hz 档 + 材质按实例隔离",
		dissolving and is_equal_approx(slow_hz, 2.0) and slow_energy["spread"] > 0.05 and isolated,
		"Hz=%.0f 亮度范围 %.2f~%.2f，其他泡沫 override=%s"
		% [slow_hz, slow_energy["min"], slow_energy["max"], str(_surface_override(other))]
	)
	# 等到 0.5 秒以内
	for i in 400:
		await _frames(1)
		if foam.state != CoffeeFoam.State.DISSOLVING:
			break
		if foam.get_remaining_time() <= 0.45:
			break
	var urgent_hz := foam.get_warning_hz()
	_check(
		"6. 泡沫 6Hz 紧急档",
		is_equal_approx(urgent_hz, 6.0),
		"剩余 %.2fs，Hz=%.0f" % [foam.get_remaining_time(), urgent_hz]
	)
	await _release_all()


func _test_foam_and_flow_takes_earlier() -> void:
	var foam := slope.get_node("H_Foam1") as CoffeeFoam
	var mover := foam.get_node("CoffeeMover") as CoffeeMover
	foam.begin_reset(true)
	await _frames(2)
	# 手动进入破裂并推进 0.4 秒，避免等待期间流动进度变化
	foam._start_dissolve()
	foam.set("_elapsed", 0.4)
	mover.active = true
	mover.set("_progress", 0.97)
	# 同一帧内读取，保证两个时间来自同一时刻
	var flow_time := mover.get_time_to_end()
	var remaining := foam.get_remaining_time()
	var combined := foam.get_time_until_gone()
	var expected := minf(flow_time, remaining)
	var ok := absf(combined - expected) < 0.02 and flow_time < remaining
	_check(
		"7. 流动泡沫取两者更早的消失时间",
		ok,
		"流动 %.2fs / 破裂 %.2fs → 采用 %.2fs" % [flow_time, remaining, combined]
	)
	mover.reset_motion()
	foam.begin_reset(true)
	await _release_all()
	await _frames(6)


func _test_reset_clears_warning() -> void:
	var foam := flat.get_node("C1_Foam5") as CoffeeFoam
	foam.begin_reset(true)
	await _frames(20)
	var energy := foam.get_warning_energy()
	var hz := foam.get_warning_hz()
	_check(
		"8. 重置后清除预警并恢复正常外观",
		energy == 0.0 and hz == 0.0,
		"亮度=%.2f Hz=%.2f state=%s" % [energy, hz, str(foam.state)]
	)


# ---------------------------------------------------------------- 工具

func _surface_override(pad: CoffeePuddle) -> Material:
	var mesh_instance := pad.model_instance
	if mesh_instance == null:
		for child in pad.visual_root.get_children():
			if child is MeshInstance3D:
				mesh_instance = child
				break
	if mesh_instance == null or mesh_instance.mesh == null or mesh_instance.mesh.get_surface_count() == 0:
		return null
	return mesh_instance.get_surface_override_material(0)


func _sample_energy(pad: CoffeePuddle, frames: int) -> Dictionary:
	var low := INF
	var high := -INF
	for i in frames:
		await _frames(1)
		var energy := pad.get_warning_energy()
		low = minf(low, energy)
		high = maxf(high, energy)
	return {"min": low, "max": high, "spread": high - low}


func _place_on(pad: CoffeePuddle) -> void:
	await _release_all()
	player.global_position = pad.global_position + Vector3(0.0, 0.75, 0.0)
	player.velocity = Vector3.ZERO
	await _frames(10)


func _release_all() -> void:
	for action in ["move_forward", "move_back", "move_left", "move_right", "jump"]:
		Input.action_release(action)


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

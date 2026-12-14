extends Node

## 阶段五：咖啡因系统、HUD 与跳跃能力实测。
##
## 运行：
##   godot --headless --path . --fixed-fps 60 res://tests/caffeine_test.tscn

const LEVEL_SCENE := preload("res://scenes/levels/flat_level.tscn")
const SPAWN := Vector3(2.0, 0.55, 0.0)
const ACTION_LIST := ["move_forward", "move_back", "move_left", "move_right", "jump", "respawn", "pause"]

var level: Node3D
var player: Player
var camera_pivot: Node3D
var meter: CaffeineMeter

var _pending_press: Array[String] = []
var _pending_release: Array[String] = []
var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	level = LEVEL_SCENE.instantiate() as Node3D
	add_child(level)
	player = level.get_node("Player") as Player
	camera_pivot = player.get_node("CameraPivot") as Node3D
	meter = player.get_caffeine_meter()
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
	print("=== 咖啡因系统测试 ===")

	await _test_accumulation()
	await _test_air_no_gain()
	await _test_buffer_gain()
	await _test_foam_gain()
	await _test_jump_clears()
	await _test_invalid_jump_keeps()
	await _test_death_resets()
	await _test_ui_matches()
	await _measure_jump_table()

	print("---")
	print("CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("RESULT=%s" % ("PASS" if _failures == 0 else "FAIL"))
	await preload("res://tests/sfx_output.gd").unload_fixture(self)
	get_tree().quit(0 if _failures == 0 else 1)


# ---------------------------------------------------------------- 积累

func _test_accumulation() -> void:
	await _reset_to_spawn()
	var start := meter.get_caffeine()
	await _frames(60)
	var after_one_second := meter.get_caffeine()
	var rate_ok := absf((after_one_second - start) - 25.0) < 3.0
	await _frames(210)
	var after_four_seconds := meter.get_caffeine()
	_check(
		"1. 接地在咖啡上正常积累（约 25/s）",
		rate_ok and after_one_second > 20.0,
		"1 秒后 %.1f（起始 %.1f）" % [after_one_second, start]
	)
	_check(
		"2. 约 4 秒达到上限 100",
		meter.is_full() and absf(after_four_seconds - 100.0) < 0.5,
		"3.5 秒后 %.1f" % after_four_seconds
	)


func _test_air_no_gain() -> void:
	await _reset_to_spawn()
	meter.set_caffeine(40.0)
	player.global_position = Vector3(2.0, 3.0, 0.0)
	player.velocity = Vector3.ZERO
	await _frames(25)
	_check(
		"3. 空中不积累咖啡因",
		absf(meter.get_caffeine() - 40.0) < 0.01,
		"空中 25 帧后 %.2f" % meter.get_caffeine()
	)
	await _place(SPAWN)


func _test_buffer_gain() -> void:
	await _reset_to_spawn()
	meter.set_caffeine(0.0)
	# 出生区 +X 边缘外 0.10 m（缓冲内）
	var spawn := level.get_node("A0_Spawn") as CoffeePuddle
	var tip := Vector2(-INF,0)
	for point in spawn.get_outline():
		if point.x > tip.x:
			tip = point
	var deaths := player.death_count
	await _place(spawn.to_global(Vector3(tip.x+0.1,0.55,tip.y)))
	var state := player.get_coffee_state()
	await _frames(60)
	_check(
		"4. 边缘缓冲区域可以积累咖啡因",
		state == Player.CoffeeState.BUFFER and meter.get_caffeine() > 20.0 and deaths == player.death_count,
		"state=%s 1 秒后 %.1f" % [str(state), meter.get_caffeine()]
	)


func _test_foam_gain() -> void:
	await _reset_to_spawn()
	var foam := level.get_node("C1_Foam5") as CoffeeFoam
	meter.set_caffeine(0.0)
	await _place(Vector3(foam.global_position.x, 0.55, foam.global_position.z))
	await _frames(40)
	var on_foam := foam.state == CoffeeFoam.State.DISSOLVING and meter.get_caffeine() > 10.0
	_check(
		"5. 泡沫区域可以积累咖啡因",
		on_foam,
		"泡沫=%s 咖啡因 %.1f" % [_foam_state(foam.state), meter.get_caffeine()]
	)

	# 让泡沫完全消失后再站上去：不应积累
	await _release_all()
	player.require_coffee_surface = false
	await _place(SPAWN)
	await _frames(320)
	meter.set_caffeine(0.0)
	await _place(Vector3(foam.global_position.x, 0.55, foam.global_position.z))
	await _frames(40)
	_check(
		"6. 泡沫完全消失后不再提供咖啡因",
		foam.state == CoffeeFoam.State.EXPIRED and meter.get_caffeine() < 1.0,
		"泡沫=%s 咖啡因 %.2f" % [_foam_state(foam.state), meter.get_caffeine()]
	)
	player.require_coffee_surface = true


# ---------------------------------------------------------------- 起跳

func _test_jump_clears() -> void:
	await _reset_to_spawn()
	meter.set_caffeine(100.0)
	await _frames(2)
	var grounded_before := player.is_on_floor()
	_press("jump")
	var takeoff_speed := 0.0
	for i in 4:
		await _frames(1)
		takeoff_speed = maxf(takeoff_speed, player.velocity.y)
	_release("jump")
	var cleared := meter.get_caffeine() < 0.01
	_check(
		"7. 起跳瞬间清零且本次跳跃速度不受影响",
		cleared and absf(takeoff_speed - 8.0) < 0.2,
		"起跳 vy=%.2f，清零后咖啡因=%.2f，起跳前接地=%s，状态=%s"
		% [takeoff_speed, meter.get_caffeine(), grounded_before, str(player.get_coffee_state())]
	)
	await _frames(40)


func _test_invalid_jump_keeps() -> void:
	await _reset_to_spawn()
	meter.set_caffeine(60.0)
	# 先起跳离地，再在空中按跳跃（无地面、无土狼时间）→ 无效输入
	_press("jump")
	await _frames(1)
	_release("jump")
	await _frames(25)
	meter.set_caffeine(60.0)
	_press("jump")
	await _frames(1)
	_release("jump")
	var kept := absf(meter.get_caffeine() - 60.0) < 0.01
	_check(
		"8. 无效跳跃输入不消耗咖啡因",
		kept and not player.is_on_floor(),
		"空中按跳跃后咖啡因=%.2f" % meter.get_caffeine()
	)
	await _frames(60)


func _test_death_resets() -> void:
	await _reset_to_spawn()
	meter.set_caffeine(80.0)
	player.die("测试：咖啡因归零")
	await player.recovery_finished
	await _frames(1)
	_check(
		"9. 死亡 / 重生后咖啡因归零",
		meter.get_caffeine() < 0.6,
		"重生后 %.2f" % meter.get_caffeine()
	)


func _test_ui_matches() -> void:
	await _reset_to_spawn()
	meter.set_caffeine(37.0)
	await _frames(3)
	var hud := level.get_node("CaffeineHud")
	var value_label := hud.get_node("Root/Panel/VBox/Value") as Label
	var bar := hud.get_node("Root/Panel/VBox/Bar") as CaffeineBar
	var expected_text := "%d / %d" % [roundi(meter.get_caffeine()), roundi(meter.max_caffeine)]
	_check(
		"14. HUD 数值与实际咖啡因一致",
		value_label.text == expected_text and absf(bar.get_ratio() - meter.get_ratio()) < 0.02,
		"label=\"%s\" 实际=%.1f bar=%.2f" % [value_label.text, meter.get_caffeine(), bar.get_ratio()]
	)
	meter.set_caffeine(100.0)
	await _frames(3)
	_check(
		"11. 满咖啡因时进度条满格（颜色反馈由 full_color 控制）",
		bar.get_ratio() >= 0.999 and value_label.text == "100 / 100",
		"label=\"%s\" bar=%.2f" % [value_label.text, bar.get_ratio()]
	)


# ---------------------------------------------------------------- 跳跃实测

func _measure_jump_table() -> void:
	print("--- JUMP TABLE ---")
	player.require_coffee_surface = false
	var static_rows: Array[String] = []
	var moving_rows: Array[String] = []
	var apex_ok := true
	var distance_ok := true
	var previous_apex := -1.0
	var previous_distance := -1.0

	for caffeine in [0.0, 25.0, 50.0, 75.0, 100.0]:
		var still := await _measure_jump(caffeine, false)
		var moving := await _measure_jump(caffeine, true)
		static_rows.append("caf=%.0f apex=%.2f" % [caffeine, still["apex"]])
		moving_rows.append(
			"caf=%.0f apex=%.2f dist=%.2f" % [caffeine, moving["apex"], moving["distance"]]
		)
		if still["apex"] <= previous_apex + 0.05:
			apex_ok = false
		if moving["distance"] <= previous_distance + 0.05:
			distance_ok = false
		previous_apex = still["apex"]
		previous_distance = moving["distance"]
		print(
			"MEASURE caf=%.0f still_apex=%.2f moving_apex=%.2f moving_distance=%.2f"
			% [caffeine, still["apex"], moving["apex"], moving["distance"]]
		)

	player.require_coffee_surface = true
	_check("12. 咖啡因越高跳跃高度越高（实测 5 档）", apex_ok, " | ".join(static_rows))
	_check("13. 咖啡因越高跳跃距离越远（实测 5 档）", distance_ok, " | ".join(moving_rows))


func _measure_jump(caffeine: float, moving: bool) -> Dictionary:
	await _release_all()
	player.respawn()
	await _frames(18)
	player.require_coffee_surface = false
	player.global_position = SPAWN
	player.velocity = Vector3.ZERO
	camera_pivot.rotation.y = deg_to_rad(-90.0)
	await _frames(6)
	meter.set_caffeine(caffeine)

	var takeoff := player.global_position
	if moving:
		_press("move_forward")
		await _frames(14)
		meter.set_caffeine(caffeine)
		takeoff = player.global_position

	_press("jump")
	await _frames(1)
	_release("jump")

	var max_y := takeoff.y
	var landed := Vector3.ZERO
	var has_landed := false
	for i in 140:
		await _frames(1)
		max_y = maxf(max_y, player.global_position.y)
		if player.is_on_floor() and i > 4:
			landed = player.global_position
			has_landed = true
			break
	await _release_all()
	var distance := 0.0
	if has_landed and moving:
		distance = Vector2(landed.x - takeoff.x, landed.z - takeoff.z).length()
	return {"apex": max_y - takeoff.y, "distance": distance}


# ---------------------------------------------------------------- 工具

func _reset_to_spawn() -> void:
	if player.recovering():
		await player.recovery_finished
	await _release_all()
	player.respawn()
	await _frames(18)


func _place(position: Vector3) -> void:
	if player.recovering():
		await player.recovery_finished
	await _release_all()
	player.global_position = position
	player.velocity = Vector3.ZERO
	await _frames(8)


func _press(action: String) -> void:
	_pending_press.append(action)


func _release(action: String) -> void:
	_pending_release.append(action)


func _release_all() -> void:
	for action in ACTION_LIST:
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


func _foam_state(state: CoffeeFoam.State) -> String:
	match state:
		CoffeeFoam.State.IDLE:
			return "IDLE"
		CoffeeFoam.State.DISSOLVING:
			return "DISSOLVING"
		CoffeeFoam.State.EXPIRED:
			return "EXPIRED"
		_:
			return "RESET"

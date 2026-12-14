extends Node

## 史莱姆视觉：状态机、朝向、底部稳定、咖啡因接口测试。
## 运行：godot --headless --path . --fixed-fps 60 res://tests/slime_visual_test.tscn

const MAIN := preload("res://scenes/main.tscn")
const ACTIONS := ["move_forward", "move_back", "move_left", "move_right", "jump", "respawn", "pause"]

var main: Node3D
var flat: Node3D
var player: Player
var visual: SlimeVisual

var _pending_press: Array[String] = []
var _pending_release: Array[String] = []
var _states: Array[String] = []
var _probe_actions := OS.get_environment("SLIME_CLIP_TEST") == "1"
var _pending_charge := -1
var _checks := 0
var _failures := 0


func _ready() -> void:
	main = MAIN.instantiate() as Node3D
	if _probe_actions:
		# 空片段只在内存中验证播放器调度，无轨道、关键帧或外部资源。
		var library := AnimationLibrary.new()
		for id in ["jump","land","fully_charged"]:
			library.add_animation(id,Animation.new())
		main.get_node("FlatLevel/Player/VisualRoot/SlimeVisual").action_library = library
	add_child(main)
	flat = main.get_node("FlatLevel")
	player = flat.get_node("Player") as Player
	visual = player.get_node("VisualRoot/SlimeVisual") as SlimeVisual
	visual.state_changed.connect(func(state: SlimeVisual.State) -> void: _states.append(SlimeVisual.State.keys()[state]))
	_run()


func _physics_process(_delta: float) -> void:
	for action in _pending_release:
		Input.action_release(action)
	_pending_release.clear()
	# Input.action_press 的跳跃边沿下一物理帧才被 Player 读取。
	if _pending_charge >= 0 and not _pending_press.has("jump"):
		player.caffeine_meter.set_caffeine(_pending_charge)
		_pending_charge = -1
	for action in _pending_press:
		Input.action_press(action)
	_pending_press.clear()


func _run() -> void:
	await _frames(30)
	print("=== 史莱姆视觉测试 ===")

	await _test_idle_and_bottom()
	await _test_move_facing()
	await _test_jump_cycle()
	await _test_death_respawn()
	await _test_caffeine_interface()
	await _test_low_gravity()
	await _test_carry_does_not_face()
	await _test_feedback()

	print("---")
	print("CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("RESULT=%s" % ("PASS" if _failures == 0 else "FAIL"))
	await preload("res://tests/sfx_output.gd").unload_fixture(self)
	get_tree().quit(0 if _failures == 0 else 1)


func _test_idle_and_bottom() -> void:
	await _reset(Vector3(2.0, 0.6, 0.0))
	player.caffeine_meter.clear()
	await _frames(8)
	var state_ok := visual.state == SlimeVisual.State.IDLE
	var bottom_ok := _bottom_aligned()
	_check(
		"1. 待机状态 + 模型底部贴合脚底",
		state_ok and bottom_ok,
		"state=%s 底部偏差=%.3f m" % [visual.state_name(), _bottom_offset()]
	)


func _test_move_facing() -> void:
	# Start behind centre so the 30-frame run stays on the spawn coffee.
	await _reset(Vector3(1.0, 0.6, 0.0))
	var before := player.visual_root.rotation.y
	_press("move_forward")
	await _frames(30)
	var after := player.visual_root.rotation.y
	await _release_all_frames()
	var turned := absf(angle_difference(before, after)) > 0.2
	_check(
		"2. 移动时平滑转向 + 进入 Move 状态",
		turned and visual.state in [SlimeVisual.State.MOVE, SlimeVisual.State.IDLE],
		"yaw %.2f → %.2f，state=%s" % [before, after, visual.state_name()]
	)


func _test_jump_cycle() -> void:
	await _reset(Vector3(2.0, 0.6, 0.0))
	_states.clear()
	player.get_caffeine_meter().set_caffeine(60.0)
	_press("jump")
	await _frames(8)
	_release("jump")
	await _frames(60)
	var saw_jump := "JUMP" in _states
	var saw_air := "RISING" in _states or "FALLING" in _states
	var saw_land := "LAND" in _states
	_check(
		"3. 跳跃 / 上升 / 下落 / 落地 状态切换",
		saw_jump and saw_air and saw_land and "RISING" in _states and "FALLING" in _states,
		"states=%s" % ",".join(_states)


	)
	await _frames(20)


func _test_death_respawn() -> void:
	await _reset(Vector3(2.0, 0.6, 0.0))
	_states.clear()
	player.die("测试：史莱姆死亡")
	await player.recovery_finished
	var death_ok := "DEATH" in _states
	var respawn_ok := "RESPAWN" in _states
	var bottom_ok := _bottom_aligned()
	_check(
		"4. 死亡 / 重生状态 + 重生后无残留形变",
		death_ok and respawn_ok and bottom_ok,
		"states=%s 底部偏差=%.3f m" % [",".join(_states), _bottom_offset()]
	)
	await _frames(30)


func _test_caffeine_interface() -> void:
	await _reset(Vector3(2.0, 0.6, 0.0))
	player.get_caffeine_meter().set_caffeine(50)
	await _frames(4)
	_check("Charging", visual.state == SlimeVisual.State.CHARGING and visual.caffeine_ratio >= 0.50,visual.state_name())
	player.get_caffeine_meter().set_caffeine(100.0)
	await _frames(4)
	var full_ok := visual.state == SlimeVisual.State.FULLY_CHARGED and visual.caffeine_full and absf(visual.caffeine_ratio - 1.0) < 0.01
	player.get_caffeine_meter().clear()
	await _frames(4)
	var cleared_ok := not visual.caffeine_full and visual.caffeine_ratio < 0.05
	_check(
		"5. 咖啡因比例 / 满值接口 + 清零立即恢复",
		full_ok and cleared_ok,
		"满值=%s，清零后=%.2f" % [str(full_ok), visual.caffeine_ratio]
	)


func _test_low_gravity() -> void:
	await _reset(Vector3(2.0, 0.6, 0.0))
	var normal := player.gravity
	player.caffeine_meter.clear()
	player.gravity = 5.4
	await _frames(6)
	var low_ok := visual.state == SlimeVisual.State.LOW_GRAVITY
	player.gravity = normal
	await _frames(6)
	_check(
		"6. 低重力状态",
		low_ok,
		"state=%s" % visual.state_name()
	)


func _test_carry_does_not_face() -> void:
	var coffee := main.get_node("SlopeLevel/F_Flow1") as CoffeePuddle
	var mover := coffee.get_node("CoffeeMover") as CoffeeMover
	mover.active = false
	var before := player.visual_root.rotation.y
	await _reset(coffee.global_position + Vector3(0.0, 0.7, 0.0))
	for i in 60:
		await _frames(1)
		if player.is_on_coffee():
			break
	_states.clear()
	mover.active = true
	await _frames(40)
	var after := player.visual_root.rotation.y
	var carry := player.get_carry_velocity().length()
	_check(
		"7. 平台携带速度不改变朝向",
		not "LAND" in _states and not "MOVE" in _states and carry > 0.5 and absf(angle_difference(before, after)) < 0.05,
		"carry=%.2f m/s，yaw 变化 %.3f rad" % [carry, absf(angle_difference(before, after))]
	)


func _test_feedback() -> void:
	await _reset(Vector3(2,0.6,0))
	await _frames(25)
	var previous := 0.0
	var normal_impact := 0.0
	for charge in [0,50,100]:
		_states.clear()
		_pending_charge = charge
		_press("jump")
		await _frames(2)
		_release("jump")
		var stretch := visual.scale.y
		var ok: bool = visual.last_jump_caffeine == charge and visual.jump_strength > previous
		ok = ok and visual.caffeine_ratio == 0 and not visual.caffeine_full and player.caffeine_meter.get_caffeine() == 0
		ok = ok and _bottom_aligned() and visual.state == SlimeVisual.State.JUMP
		if _probe_actions:
			ok = ok and visual._clip.current_animation == "actions/jump" and visual._clip.current_animation_position > 0
		previous = visual.jump_strength
		await _frames(11)
		_press("jump") # 空中无效输入
		await _frames(2)
		_release("jump")
		for i in 90:
			if player.is_on_floor():
				break
			await _frames(1)
		ok = ok and _states.count("JUMP") == 1 and _states.count("LAND") == 1
		ok = ok and is_equal_approx(visual.impact_speed,-player.before_slide.y)
		ok = ok and visual.land_strength > normal_impact
		if _probe_actions:
			ok = ok and visual._clip.current_animation == "actions/land"
		normal_impact = visual.land_strength
		_check("jump %d" % charge,ok,"spent=%.2f stretch=%.3f speed=%.3f land=%.3f " % [
			visual.last_jump_caffeine,stretch,visual.impact_speed,visual.land_strength]+str(_states))
	# 在 Land 尚未结束时立即再跳，暂停后状态和形变都应保持。
	_press("jump")
	await _frames(3)
	_release("jump")
	await _frames(2)
	var pose := visual.transform
	var timer := visual._jump_timer
	get_tree().paused = true
	await get_tree().create_timer(0.2).timeout
	var held := visual.transform == pose and timer == visual._jump_timer and visual.state == SlimeVisual.State.JUMP
	get_tree().paused = false
	await _frames(45)
	_check("repeat jump and pause",held and _states.count("LAND")==2 and _states.count("JUMP")==2,str(_states))

	var phase := main.get_node("GamePhase")
	player.clear_motion()
	player.position = phase.checkpoint.position
	await _frames(250)
	_states.clear()
	_pending_charge = 100
	_press("jump")
	await _frames(2)
	_release("jump")
	for i in 210:
		if player.is_on_floor():
			break
		await _frames(1)
	_check("return soft landing",phase.stage_name()=="RETURN" and _states.count("LAND")==1
		and visual.land_strength < normal_impact and is_equal_approx(visual.impact_speed,-player.before_slide.y),
		"speed=%.3f land=%.3f" % [visual.impact_speed,visual.land_strength])
	await _frames(12)
	player.caffeine_meter.set_caffeine(100)
	await _frames(2)
	if _probe_actions:
		_check("full clip",visual._clip.current_animation=="actions/fully_charged",visual._clip.current_animation)
	player.die("full charge")
	var locked := visual.state == SlimeVisual.State.DEATH and visual.caffeine_ratio == 0 and not visual.caffeine_full
	await _frames(22)
	locked = locked and visual.state == SlimeVisual.State.DEATH
	await player.recovery_finished
	_check("death priority and reset", locked and visual.scale.is_equal_approx(Vector3.ONE)
		and visual.last_jump_caffeine == 0 and visual.land_strength == 0,visual.state_name())
	await _frames(30)
	player.caffeine_meter.set_caffeine(100)
	await _frames(2)
	player.restart_checkpoint()
	var reset := not visual.caffeine_full and visual.caffeine_ratio == 0 and visual.state == SlimeVisual.State.RESPAWN
	await player.recovery_finished
	_check("R clears feedback",reset and visual.scale.is_equal_approx(Vector3.ONE),visual.state_name())


# ---------------------------------------------------------------- 工具

func _reset(position: Vector3) -> void:
	if player.recovering():
		await player.recovery_finished
	await _release_all_frames()
	player.respawn()
	await _frames(16)
	player.global_position = position
	player.velocity = Vector3.ZERO
	await _frames(12)


func _bottom_aligned() -> bool:
	return absf(_bottom_offset()) < 0.03


func _bottom_offset() -> float:
	var box := AABB()
	var first := true
	for node in visual.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		var world: AABB = mi.global_transform * mi.get_aabb()
		if first:
			box = world
			first = false
		else:
			box = box.merge(world)
	var foot := player.global_position.y - 0.5
	return box.position.y - foot


func _press(action: String) -> void:
	_pending_press.append(action)


func _release(action: String) -> void:
	_pending_release.append(action)


func _release_all_frames() -> void:
	for action in ACTIONS:
		Input.action_release(action)
	_pending_press.clear()
	_pending_release.clear()
	await _frames(2)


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

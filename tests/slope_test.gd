extends Node

## 阶段六：斜坡与流动咖啡测试。
## 运行：godot --headless --path . --fixed-fps 60 res://tests/slope_test.tscn

const MAIN_SCENE := preload("res://scenes/main.tscn")
const ACTIONS := ["move_forward", "move_back", "move_left", "move_right", "jump", "respawn", "pause"]

var main: Node3D
var flat: Node3D
var slope: Node3D
var player: Player
var camera_pivot: Node3D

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
	print("=== 斜坡 / 流动咖啡测试 ===")

	_check_hidden_marks("开局")
	await _test_slope_profile()
	await _test_slide_with_coffee()
	await _test_move_while_sliding()
	await _test_caffeine_on_flow()
	await _test_visual_sync()
	await _test_jump_inherits()
	await _test_death_off_coffee()
	await _test_moving_foam()
	await _test_checkpoint()
	_check_hidden_marks("死亡重生")
	await _test_cycle_respawn()
	await _test_checkpoint_return()
	await _test_idle_flows()
	await _test_phase_cycle()

	print("---")
	print("CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("RESULT=%s" % ("PASS" if _failures == 0 else "FAIL"))
	await _frames(2)
	get_tree().quit(0 if _failures == 0 else 1)


# ---------------------------------------------------------------- 测试

func _check_hidden_marks(stage: String) -> void:
	var visible_marks := 0
	for mark in slope.get_node("SlopeSurface").find_children("*Mark*", "MeshInstance3D"):
		if mark.is_visible_in_tree():
			visible_marks += 1
	_check(stage + "无流动路径标记", visible_marks == 0, "可见数量=%d" % visible_marks)


func _test_idle_flows() -> void:
	# 逐块在上游落下，不输入，验证不能搭便车穿过整区或随循环回上游。
	for child in slope.get_children():
		var coffee := child as CoffeePuddle
		if not coffee or not coffee.has_node("CoffeeMover"):
			continue
		var mover := coffee.get_node("CoffeeMover") as CoffeeMover
		if player.recovering():
			await player.recovery_finished
		for i in 300:
			if coffee.visible and mover.get_progress() < 0.08:
				break
			await _frames(1)
		await _place(coffee.position + Vector3.UP * 0.58)
		await _frames(5)
		var entered := player.get_current_coffee_surface() == coffee
		var before := player.death_count
		var previous := player.position
		var ride := 0.0
		var continuous := true
		for frame in 300:
			await _frames(1)
			if player.death_count != before:
				break
			var dx := player.position.x - previous.x
			continuous = continuous and absf(dx) < 0.09
			ride += dx
			previous = player.position
		_check("Idle " + str(coffee.name), entered and continuous and ride < 8.0 and ride > 0.3,
			"entered=%s travel=%.2f deaths=%d" % [entered,ride,player.death_count-before])


func _test_phase_cycle() -> void:
	if player.recovering():
		await player.recovery_finished
	await get_tree().physics_frame
	player.respawn()
	var pads: Array[CoffeePuddle] = []
	var initial: Array[Vector3] = []
	for node in slope.get_children():
		if node is CoffeePuddle:
			pads.append(node)
			initial.append(node.position)
	var max_span := 0.0
	var lateral := 0.0
	var base_span := 0.0
	for frame in 720:
		await _frames(1)
		# 包含 20 cm 缓冲的保守矩形包围盒。按世界 XZ 合并相连区域。
		var boxes: Array[Rect2] = []
		for pad in pads:
			if not pad.visible:
				continue
			var box := Rect2(Vector2(pad.position.x,pad.position.z),Vector2.ZERO)
			for point in pad.get_outline():
				var v := pad.to_global(Vector3(point.x,0,point.y))
				box = box.expand(Vector2(v.x,v.z))
			box = box.grow(0.2)
			lateral = maxf(lateral,maxf(absf(box.position.y),absf(box.end.y)))
			var j := 0
			while j < boxes.size():
				if box.intersects(boxes[j], true):
					box = box.merge(boxes[j])
					boxes.remove_at(j)
					j = 0
				else:
					j += 1
			boxes.append(box)
			if box.end.x >= 130:
				base_span = maxf(base_span, box.size.x)
			else:
				max_span = maxf(max_span, box.size.x)
	var drift := 0.0
	for i in pads.size():
		drift = maxf(drift, pads[i].position.distance_to(initial[i]))
	_check("12 s phase repeat", drift < 0.001, "max drift=%.6f" % drift)
	_check("No continuous corridor", max_span < 12 and lateral < 11 and base_span < 20, "span=%.2f lateral=%.2f base=%.2f" % [max_span,lateral,base_span])


func _test_slope_profile() -> void:
	# 10° / 20° / 30° 三个区段各取一点，检查实际坡度（测量期间允许站干燥坡面）
	var samples := [[6.0, 10.0], [24.0, 20.0], [45.0, 30.0]]
	var details: Array[String] = []
	var ok := true
	player.require_coffee_surface = false
	for sample in samples:
		var point := _point_at(sample[0], 0.0)
		await _place(point + Vector3(0.0, 0.9, 0.0))
		await _frames(24)
		var angle := player.get_slope_angle_degrees()
		details.append("%.0f°实测%.1f°" % [sample[1], angle])
		if absf(angle - float(sample[1])) > 2.5:
			ok = false
	player.require_coffee_surface = true
	_check("1. 10°/20°/30° 区段坡度正确", ok, " ".join(details))


func _test_slide_with_coffee() -> void:
	var coffee := slope.get_node("F_Flow1") as CoffeePuddle
	await _place_on_flow(coffee)
	await _frames(10)
	var start_player := player.global_position
	var start_coffee := coffee.global_position
	await _frames(60)
	var player_delta := Vector2(player.global_position.x - start_player.x, player.global_position.z - start_player.z)
	var coffee_delta := Vector2(coffee.global_position.x - start_coffee.x, coffee.global_position.z - start_coffee.z)
	_check(
		"2. 无输入时随咖啡向下滑动",
		coffee_delta.length() > 0.4
			and player_delta.length() > 0.3
			and player_delta.distance_to(coffee_delta) < 0.45
			and player.is_on_coffee(),
		"玩家位移 %.2f m / 咖啡位移 %.2f m，差 %.2f m"
		% [player_delta.length(), coffee_delta.length(), player_delta.distance_to(coffee_delta)]
	)


func _test_move_while_sliding() -> void:
	var coffee := slope.get_node("F_Flow2") as CoffeePuddle
	await _place_on_flow(coffee)
	await _frames(10)
	_press("move_forward")
	await _frames(14)
	var active := player.get_active_speed()
	await _release_all()
	_check(
		"3. 滑动咖啡上仍可主动移动",
		active > 1.5 and player.is_on_coffee(),
		"主动速度 %.2f m/s，继承 %.2f m/s"
		% [active, player.get_carry_velocity().length()]
	)


func _test_caffeine_on_flow() -> void:
	var coffee := slope.get_node("F_Flow3") as CoffeePuddle
	await _place_on_flow(coffee)
	player.get_caffeine_meter().set_caffeine(0.0)
	await _frames(45)
	_check(
		"4. 流动咖啡上正常积累咖啡因",
		player.get_caffeine_meter().get_caffeine() > 12.0,
		"0.75 秒后 %.1f" % player.get_caffeine_meter().get_caffeine()
	)


func _test_visual_sync() -> void:
	await _place(Vector3(77, 0.55, 0))
	var coffee := slope.get_node("G_Flow2") as CoffeePuddle
	var mover := coffee.get_node("CoffeeMover") as CoffeeMover
	for i in 300:
		if coffee.visible and mover.get_progress() < 0.08:
			break
		await _frames(1)
	var start := coffee.global_position
	await _frames(40)
	var moved := coffee.global_position.distance_to(start)
	var origin := coffee.global_position
	var inside := coffee.contains_global_point(origin)
	var edge_distance := coffee.distance_to_edge_global(coffee.to_global(Vector3(0.0, 0.0, 0.0)))
	_check(
		"5. 咖啡视觉与安全区域同步移动",
		absf(moved - mover.speed * 40.0 / 60.0) < 0.001 and inside and edge_distance == 0.0,
		"移动 %.2f m，中心包含=%s" % [moved, inside]
	)


func _test_jump_inherits() -> void:
	var coffee := slope.get_node("G_Flow3") as CoffeePuddle
	await _place_on_flow(coffee)
	await _frames(10)
	player.get_caffeine_meter().set_caffeine(50.0)
	var flow := coffee.get_flow_velocity()
	_press("jump")
	var horizontal := 0.0
	for i in 4:
		await _frames(1)
		horizontal = maxf(horizontal, Vector2(player.velocity.x, player.velocity.z).length())
	_release("jump")
	_check(
		"6. 起跳继承咖啡水平速度且咖啡因清零",
		horizontal > 0.8 and player.get_caffeine_meter().get_caffeine() < 0.01,
		"咖啡水平速度 %.2f m/s，起跳水平 %.2f m/s，咖啡因 %.2f"
		% [Vector2(flow.x, flow.z).length(), horizontal, player.get_caffeine_meter().get_caffeine()]
	)


func _test_death_off_coffee() -> void:
	await _place(_point_at(20.0, 12.0) + Vector3(0.0, 0.8, 0.0))
	var deaths := player.death_count
	await _frames(40)
	_check(
		"7. 离开合法区域立即死亡",
		player.death_count == deaths + 1,
		"deaths=%d reason=%s" % [player.death_count, player.last_death_reason]
	)


func _test_moving_foam() -> void:
	await _place(Vector3(77, 0.55, 0))
	var foam := slope.get_node("H_Foam1") as CoffeeFoam
	var mover := foam.get_node("CoffeeMover") as CoffeeMover
	for i in 300:
		if foam.visible and mover.get_progress() < 0.08:
			break
		await _frames(1)
	var start := foam.global_position
	await _frames(30)
	var moved := foam.global_position.distance_to(start)
	await _place_on_flow(foam)
	await _frames(6)
	_check(
		"8. 流动泡沫同时移动并破裂",
		absf(moved - mover.speed * 0.5) < 0.001 and foam.state == CoffeeFoam.State.DISSOLVING,
		"30 帧移动 %.2f m，状态=%s" % [moved, _foam_state(foam.state)]
	)


func _test_checkpoint() -> void:
	var marker := slope.get_node("Checkpoints/Checkpoint1/Spawn") as Marker3D
	await _place(marker.global_position)
	await _frames(10)
	var activated: bool = slope.get_active_checkpoint_index() == 1
	player.die("测试：斜坡检查点")
	await player.recovery_finished
	await _frames(8)
	var respawned := player.global_position.distance_to(marker.global_position) < 1.0
	_check(
		"9. 斜坡检查点激活并可作为重生点",
		activated and respawned,
		"激活=%s 重生距离=%.2f m" % [activated, player.global_position.distance_to(marker.global_position)]
	)


func _test_cycle_respawn() -> void:
	var coffee := slope.get_node("F_Flow1") as CoffeePuddle
	await _place(Vector3(80.5, 0.8, 0.0))
	await _frames(10)
	var before := player.global_position
	var hidden := false
	var recycled := false
	for i in 800:
		await _frames(1)
		if not coffee.visible:
			hidden = true
		elif hidden:
			recycled = true
			break
	_check("10. 循环后固定点不漂移", recycled and player.position.distance_to(before) < 0.05,
		"recycled=%s drift=%.5f" % [recycled,player.position.distance_to(before)])


func _test_checkpoint_return() -> void:
	var late := slope.get_node("Checkpoints/Checkpoint1/Spawn") as Marker3D
	var early := flat.get_node("Checkpoints/Checkpoint2/Spawn") as Marker3D
	await _place(late.global_position)
	await _frames(15)
	var deaths := player.death_count
	await _place(early.global_position)
	var entered := player.position.distance_to(early.global_position) < 0.2
	_press("respawn")
	await _frames(3)
	_release("respawn")
	if player.recovering():
		await player.recovery_finished
	await _frames(20)
	_check("11. 退回平地检查点再手动重生", entered and player.death_count == deaths
		and player.position.distance_to(late.global_position) < 0.1 and player.is_on_coffee(),
		"spawn=%s deaths=%d" % [player.position,player.death_count-deaths])
	_check_hidden_marks("R 重置")
	for x in [79.49,79.75,80.0,80.51]:
		deaths = player.death_count
		await _place(Vector3(x, 0, 16))
		await _frames(150)
		_check("连接区掉落 x=%.2f" % x, player.death_count == deaths+1
			and player.position.distance_to(late.global_position)<0.1 and player.is_on_coffee(),
			"deaths=%d spawn=%s" % [player.death_count-deaths, player.position])


# ---------------------------------------------------------------- 工具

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
	await _frames(8)


## 冻结咖啡移动，把玩家放到咖啡上，再恢复移动（避免落地瞬间咖啡漂走）。
func _place_on_flow(coffee: CoffeePuddle) -> void:
	var mover := coffee.get_node_or_null("CoffeeMover")
	if mover != null:
		# 动态相位可能处于隐藏段或接近终点，等到覆盖整个测量时长。
		if player.recovering():
			await player.recovery_finished
		for i in 300:
			if coffee.visible and mover.get_remaining_distance() > mover.speed * 1.3:
				break
			await _frames(1)
		mover.active = false
	await _place(coffee.global_position + Vector3(0.0, 0.75, 0.0))
	await _frames(6)
	if mover != null:
		mover.active = true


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

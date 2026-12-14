extends Node

## 阶段二自动化运动测试。
##
## 用法（headless，无窗口）：
##   godot --headless --path . --fixed-fps 60 res://tests/movement_smoke_test.tscn
##
## 通过在物理帧开始时注入 Input 动作来驱动真实输入路径，
## 再用位移、速度、is_on_floor() 等可观测状态断言结果。

const LEVEL_SCENE := preload("res://scenes/levels/movement_test.tscn")
const SPAWN := Vector3(0.0, 0.55, 0.0)
## 空旷区域，避免测试方向与跳跃距离时撞到测试几何体。
const SAFE := Vector3(-15.0, 0.55, 0.0)
const ACTIONS := [
	"move_forward", "move_back", "move_left", "move_right", "jump", "respawn", "pause"
]

var player: Player
var camera_pivot: Node3D
var spring_arm: SpringArm3D

var _pending_press: Array[String] = []
var _pending_release: Array[String] = []
var _checks: int = 0
var _failures: int = 0
var _jump_emit_count: int = 0
var _jump_emit_speed: float = 0.0
var _jump_emit_velocity: float = 0.0


func _ready() -> void:
	var level := LEVEL_SCENE.instantiate() as Node3D
	add_child(level)
	player = level.get_node("Player") as Player
	player.jumped.connect(_on_player_jumped)
	camera_pivot = player.get_node("CameraPivot") as Node3D
	spring_arm = player.get_node("CameraPivot/SpringArm3D") as SpringArm3D
	_run()


## 在物理帧开始时应用挂起的输入，确保玩家在同一帧读到 just_pressed。
func _physics_process(_delta: float) -> void:
	for action in _pending_release:
		Input.action_release(action)
	_pending_release.clear()
	for action in _pending_press:
		Input.action_press(action)
	_pending_press.clear()


func _run() -> void:
	await _frames(12)
	print("=== 阶段二运动测试 ===")

	_check("出生点落地", player.is_on_floor(), "y=%.3f" % player.global_position.y)

	await _test_directions()
	await _test_diagonal()
	await _test_facing()
	await _test_camera_relative()
	await _test_jump_height()
	await _test_dynamic_jump_velocity()
	await _test_jump_signal()
	await _test_jump_distance()
	await _test_air_control()
	await _test_coyote_time()
	await _test_jump_buffer()
	await _test_no_auto_repeat()
	await _test_height_steps()
	await _test_slopes()
	await _test_camera_collision()
	await _test_respawn()
	await _test_fall_respawn()

	print("---")
	print("CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("RESULT=%s" % ("PASS" if _failures == 0 else "FAIL"))
	await preload("res://tests/sfx_output.gd").unload_fixture(self)
	get_tree().quit(0 if _failures == 0 else 1)


# ---------------------------------------------------------------- 测试用例

func _test_directions() -> void:
	var forward := await _move_and_measure("move_forward", 25)
	_check("W 前进 (-Z)", forward.z < -0.8 and absf(forward.x) < 0.15, _vec(forward))

	var back := await _move_and_measure("move_back", 25)
	_check("S 后退 (+Z)", back.z > 0.8 and absf(back.x) < 0.15, _vec(back))

	var left := await _move_and_measure("move_left", 25)
	_check("A 左移 (-X)", left.x < -0.8 and absf(left.z) < 0.15, _vec(left))

	var right := await _move_and_measure("move_right", 25)
	_check("D 右移 (+X)", right.x > 0.8 and absf(right.z) < 0.15, _vec(right))


func _test_diagonal() -> void:
	await _reset(SAFE)
	var start := player.global_position
	_press("move_forward")
	_press("move_right")
	await _frames(40)
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var direction := Vector3(player.velocity.x, 0.0, player.velocity.z).normalized()
	var delta := player.global_position - start
	await _clear_input()
	_check("对角线速度归一化 (5 m/s)", absf(speed - 5.0) < 0.2, "speed=%.3f" % speed)
	_check(
		"对角线方向 (+X,-Z)",
		absf(direction.x - 0.7071) < 0.05 and absf(direction.z + 0.7071) < 0.05,
		"dir=(%.3f, %.3f) move=%.2f m" % [direction.x, direction.z, delta.length()]
	)


func _test_facing() -> void:
	# 向 +X 移动时，VisualRoot 应转到 -90°（模型默认朝 -Z）。
	await _reset(SAFE)
	_press("move_right")
	await _frames(35)
	var yaw_deg := rad_to_deg(player.get_node("VisualRoot").rotation.y)
	var error_deg := absf(rad_to_deg(angle_difference(deg_to_rad(-90.0), deg_to_rad(yaw_deg))))
	await _clear_input()
	_check("角色朝向移动方向 (+X → -90°)", error_deg < 8.0, "yaw=%.1f° 误差=%.1f°" % [yaw_deg, error_deg])


func _test_camera_relative() -> void:
	await _reset(SAFE)
	camera_pivot.rotation.y = PI * 0.5
	await _frames(2)
	var start := player.global_position
	_press("move_forward")
	await _frames(30)
	var delta := player.global_position - start
	await _clear_input()
	camera_pivot.rotation.y = 0.0
	await _frames(2)
	_check(
		"镜头右转 90° 后 W 朝 -X",
		delta.x < -1.0 and absf(delta.z) < 0.25,
		"delta=(%.2f, %.2f)" % [delta.x, delta.z]
	)


func _test_jump_height() -> void:
	await _reset(SAFE)
	var ground_y := player.global_position.y
	_jump_now()
	await _frames(1)
	_release("jump")
	var max_y := ground_y
	for i in 90:
		await _frames(1)
		max_y = maxf(max_y, player.global_position.y)
	var apex := max_y - ground_y
	# 理论值：v0² / (2g) = 6² / 36 = 1.00 m（离散积分会略低）
	_check("跳跃高度 ≈ 1.0 m", absf(apex - 1.0) < 0.12, "apex=%.3f m" % apex)


func _test_dynamic_jump_velocity() -> void:
	# 起跳速度必须在"每次起跳"时重新读取，而不是初始化时缓存。
	await _reset(SAFE)
	_jump_now(100.0)
	var vy_high := 0.0
	for i in 4:
		await _frames(1)
		vy_high = maxf(vy_high, player.velocity.y)
	_release("jump")
	await _frames(30)

	await _reset(SAFE)
	_jump_now(50.0)
	var vy_default := 0.0
	for i in 4:
		await _frames(1)
		vy_default = maxf(vy_default, player.velocity.y)
	_release("jump")
	await _frames(30)
	_check(
		"起跳速度每次重新读取",
		absf(vy_high - 8.0) < 0.2 and absf(vy_default - 6.0) < 0.2,
		"jump_velocity=8 → vy=%.2f；=6 → vy=%.2f" % [vy_high, vy_default]
	)


func _test_jump_signal() -> void:
	# jumped 信号只在成功起跳、且速度已作用到 velocity 之后发出。
	_jump_emit_count = 0
	_jump_emit_speed = 0.0
	_jump_emit_velocity = 0.0
	await _reset(SAFE)
	_jump_now()
	await _frames(1)
	_release("jump")
	await _frames(4)
	var first_ok := (
		_jump_emit_count == 1
		and absf(_jump_emit_speed - 6.0) < 0.01
		and absf(_jump_emit_velocity - _jump_emit_speed) < 0.01
	)

	# 空中再按跳跃：输入未成功执行，不应发出信号（也不应影响数据）。
	await _frames(6)
	_jump_now()
	await _frames(2)
	_release("jump")
	await _frames(4)
	_check(
		"jumped 信号：成功起跳后发出且速度已生效",
		first_ok and _jump_emit_count == 1,
		"发射 %d 次，速度=%.2f，发射时 velocity.y=%.2f（空中输入未发射）"
		% [_jump_emit_count, _jump_emit_speed, _jump_emit_velocity]
	)


func _on_player_jumped(jump_speed: float) -> void:
	_jump_emit_count += 1
	_jump_emit_speed = jump_speed
	_jump_emit_velocity = player.velocity.y


func _test_jump_distance() -> void:
	await _reset(SAFE)
	_press("move_forward")
	await _frames(20)
	_jump_now()
	await _frames(1)
	_release("jump")

	var takeoff := Vector3.ZERO
	var landing := Vector3.ZERO
	var airborne := false
	for i in 150:
		await _frames(1)
		if not airborne and not player.is_on_floor():
			airborne = true
			takeoff = player.global_position
		elif airborne and player.is_on_floor():
			landing = player.global_position
			break
	var distance := 0.0
	if airborne:
		distance = Vector2(landing.x - takeoff.x, landing.z - takeoff.z).length()
	await _clear_input()
	# 理论值：水平 5 m/s × 滞空 0.667 s ≈ 3.33 m
	_check("跳跃水平距离 ≈ 3.3 m", absf(distance - 3.33) < 0.5, "distance=%.3f m" % distance)


func _test_air_control() -> void:
	await _reset(SAFE)
	_jump_now()
	await _frames(1)
	_release("jump")
	await _frames(12)
	var vx_before := player.velocity.x
	_press("move_right")
	await _frames(12)
	var vx_after := player.velocity.x
	await _clear_input()
	_check(
		"空中可变向",
		absf(vx_before) < 0.2 and vx_after > 1.5,
		"vx %.2f -> %.2f" % [vx_before, vx_after]
	)


func _test_coyote_time() -> void:
	# 站在 1m 高平台边缘，向右走下平台后立刻起跳。
	await _reset(Vector3(3.3, 1.5, -6.0))
	await _frames(10)
	var on_platform := player.is_on_floor()

	_press("move_right")
	var left_ground := false
	for i in 90:
		await _frames(1)
		if not player.is_on_floor():
			left_ground = true
			break
	_release("move_right")
	_jump_now()
	await _frames(2)
	var vy_after := player.velocity.y
	_release("jump")
	await _clear_input()
	_check(
		"土狼时间内可补跳 (0.1s)",
		on_platform and left_ground and vy_after > 2.0,
		"on_platform=%s left=%s vy=%.2f" % [on_platform, left_ground, vy_after]
	)

	# 同样走下平台，但等土狼时间过期后再按跳跃，不应起跳。
	await _reset(Vector3(3.3, 1.5, -6.0))
	await _frames(10)
	_press("move_right")
	for i in 90:
		await _frames(1)
		if not player.is_on_floor():
			break
	_release("move_right")
	await _frames(12)
	_jump_now()
	await _frames(2)
	var vy_expired := player.velocity.y
	_release("jump")
	await _clear_input()
	_check(
		"土狼时间过期后不能跳",
		vy_expired < 0.0,
		"vy=%.2f (应为下落)" % vy_expired
	)


func _test_jump_buffer() -> void:
	# 从 3m 高处下落，在离地约 0.2m 时按下跳跃，落地瞬间应自动起跳。
	await _reset(SAFE)
	player.global_position = Vector3(SAFE.x, 3.0, SAFE.z)
	player.velocity = Vector3.ZERO
	await _frames(2)

	var pressed := false
	var max_y_after_press := 0.0
	for i in 80:
		await _frames(1)
		if not pressed and player.global_position.y < 0.85:
			_jump_now()
			pressed = true
			max_y_after_press = player.global_position.y
		elif pressed:
			max_y_after_press = maxf(max_y_after_press, player.global_position.y)
		if pressed and i == 6:
			_release("jump")
	await _clear_input()
	_check(
		"跳跃输入缓冲（落地自动起跳）",
		pressed and max_y_after_press > 1.2,
		"press=%s max_y=%.3f" % [pressed, max_y_after_press]
	)


func _test_no_auto_repeat() -> void:
	await _reset(SAFE)
	_jump_now()
	var takeoffs := 0
	var previous_vy := 0.0
	for i in 180:
		await _frames(1)
		var vy := player.velocity.y
		if vy > 5.0 and previous_vy < 1.0:
			takeoffs += 1
		previous_vy = vy
	await _clear_input()
	_check("长按跳跃不会连续起跳", takeoffs == 1, "takeoffs=%d" % takeoffs)


func _test_height_steps() -> void:
	# 从 -Z 侧助跑跳上各高度台阶；起跳时机用少量采样，避免依赖单次偶然。
	var heights := [0.25, 0.5, 0.75, 1.0]
	var step_x := [-8.0, -4.5, -1.0, 2.5]
	var delays := [0, 3, 6, 9]
	for i in heights.size():
		var step_height: float = heights[i]
		var success := false
		var best_y := 0.0
		for delay in delays:
			await _reset(Vector3(step_x[i], 0.5, -3.2))
			_press("move_forward")
			await _frames(delay)
			_jump_now()
			await _frames(1)
			_release("jump")
			# 起跳后松开前进，避免落到台阶上后又从另一侧走下去。
			await _frames(12)
			_release("move_forward")
			await _frames(60)
			await _clear_input()
			var landed_y := player.global_position.y
			best_y = maxf(best_y, landed_y)
			if player.is_on_floor() and absf(landed_y - (0.5 + step_height)) < 0.08:
				success = true
				break
		_check(
			"可跳上 %.2f m 台阶" % step_height,
			success,
			"最高落点 y=%.3f（目标 %.3f）" % [best_y, 0.5 + step_height]
		)


func _test_slopes() -> void:
	await _walk_slope("15° 斜坡", Vector3(-4.0, 2.2, -14.0), 0.5)
	await _walk_slope("30° 斜坡", Vector3(3.0, 2.2, -14.0), 0.5)
	await _walk_slope("45° 斜坡", Vector3(10.8, 2.6, -14.0), 0.3)


func _walk_slope(label: String, start: Vector3, expected_climb: float) -> void:
	await _reset(start)
	await _frames(30)
	var grounded_before := player.is_on_floor()
	var start_y := player.global_position.y
	_press("move_right")
	await _frames(45)
	var end_y := player.global_position.y
	var grounded_after := player.is_on_floor()
	await _clear_input()
	_check(
		"%s 可向上行走" % label,
		grounded_before and grounded_after and end_y > start_y + expected_climb,
		"y %.2f -> %.2f grounded=%s/%s" % [start_y, end_y, grounded_before, grounded_after]
	)


func _test_camera_collision() -> void:
	await _reset(SAFE)
	await _frames(8)
	var open_length := spring_arm.get_hit_length()
	_check("弹簧臂默认长度 5m", absf(open_length - 5.0) < 0.15, "length=%.3f" % open_length)

	# 初始俯角 30°、距离 5m：镜头应在玩家上方约 2.5m、后方约 4.33m。
	var camera := spring_arm.get_node("Camera3D") as Camera3D
	var offset := camera.global_position - player.global_position
	_check(
		"初始俯视角 30° / 距离 5m",
		absf(offset.y - 2.5) < 0.25 and absf(offset.z - 4.33) < 0.35,
		"offset=(%.2f, %.2f, %.2f) fov=%.0f" % [offset.x, offset.y, offset.z, camera.fov]
	)

	# 玩家背靠墙站立，镜头方向朝墙，弹簧臂应缩短。
	await _reset(Vector3(0.0, 0.55, 11.4))
	await _frames(8)
	var wall_length := spring_arm.get_hit_length()
	_check("弹簧臂遇墙缩短", wall_length < 2.5, "length=%.3f" % wall_length)


func _test_respawn() -> void:
	await _reset(SAFE)
	_press("move_forward")
	await _frames(25)
	await _clear_input()
	await _frames(2)
	var moved := player.global_position.distance_to(SPAWN)
	_press("respawn")
	await _frames(1)
	_release("respawn")
	await player.recovery_finished
	await _frames(3)
	var distance := player.global_position.distance_to(SPAWN)
	var speed := player.velocity.length()
	_check(
		"R 重生回到出生点",
		moved > 0.5 and distance < 0.2,
		"移动过 %.2f m，重生后距出生点 %.3f m" % [moved, distance]
	)
	_check("重生清除残留速度", speed < 0.1, "speed=%.3f" % speed)


func _test_fall_respawn() -> void:
	await _reset(SAFE)
	player.global_position = Vector3(0.0, -12.0, 0.0)
	player.velocity = Vector3.ZERO
	await _frames(10)
	var distance := player.global_position.distance_to(SPAWN)
	_check("掉出地图自动重生", distance < 0.5, "distance=%.3f" % distance)


# ---------------------------------------------------------------- 工具函数

func _move_and_measure(action: String, frames: int) -> Vector3:
	await _reset(SAFE)
	var start := player.global_position
	_press(action)
	await _frames(frames)
	var delta := player.global_position - start
	await _clear_input()
	return delta


func _reset(position: Vector3) -> void:
	await _clear_input()
	player.velocity = Vector3.ZERO
	player.global_position = position
	await _frames(5)


func _clear_input() -> void:
	for action in ACTIONS:
		Input.action_release(action)
	_pending_press.clear()
	_pending_release.clear()
	await _frames(2)


func _press(action: String) -> void:
	_pending_press.append(action)


## 起跳前设定咖啡因（默认为 50 → 6 m/s），让移动手感回归测试保持原有基准。
func _jump_now(caffeine: float = 50.0) -> void:
	player.get_caffeine_meter().set_caffeine(caffeine)
	_pending_press.append("jump")


func _release(action: String) -> void:
	_pending_release.append(action)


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


func _vec(value: Vector3) -> String:
	return "delta=(%.2f, %.2f, %.2f)" % [value.x, value.y, value.z]

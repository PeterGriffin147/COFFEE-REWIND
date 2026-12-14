class_name Player
extends CharacterBody3D

## Coffee Rewind 的角色控制器。
##
## 只负责基础移动、跳跃、斜坡行走与死亡过渡，不包含咖啡机制本身。
## 重力大小与方向都来自 @export，运动逻辑中没有硬编码的重力常量，
## 便于后续重力异常阶段在运行时切换。
##
## 跳跃初速度不是一个常量，而是每次成功起跳时通过 calculate_jump_velocity()
## 现取现用（咖啡因系统接入后重写该方法即可，不必改动跳跃流程）。
## 起跳速度生效后才会发出 jumped 信号，供咖啡因等系统在被清空前读取本次速度。

enum Life { ALIVE, MELTING, FADE_OUT, RESPAWNING, FADE_IN }
signal recovery_finished

signal checkpoint_restarted
signal respawned
## 死亡开始时发出。检查点复位与恢复操作分别由 respawned 和 recovery_finished 通知。
signal died(reason: String)
## 成功起跳、本次跳跃速度已作用到 velocity 之后发出。
## 咖啡因系统接入后，在这里清空咖啡因，即可保证"先取速度、后清零"。
signal jumped(jump_speed: float)

## 脚底相对咖啡的安全状态。
## AIRBORNE 只看是否接地；INSIDE 在实际咖啡内；BUFFER 在边缘缓冲内；DANGER 两者都不是。
enum CoffeeState { AIRBORNE, INSIDE, BUFFER, DANGER }

@export_group("移动")
## 最大水平移动速度（m/s）。
@export var move_speed: float = 5.0
## 地面加速度（m/s²），有输入时生效。
@export var ground_acceleration: float = 30.0
## 空中加速度（m/s²），用于空中变向。
@export var air_acceleration: float = 15.0
## 地面减速度（m/s²），无输入时生效。
@export var ground_deceleration: float = 30.0
## 角色朝向转向速度（1/s），越大转得越快。
@export var turn_speed: float = 12.0

@export_group("跳跃")

## 土狼时间（秒）：离开地面后仍允许起跳的宽限。
@export var coyote_time: float = 0.1
## 跳跃输入缓冲（秒）：落地前提前按跳跃，落地瞬间自动起跳。
@export var jump_buffer_time: float = 0.12

@export_group("重力")
## 重力加速度大小（m/s²）。运行时修改即可改变重力强度。
@export var gravity: float = 18.0
## 重力方向（内部会归一化）。后续阶段可在运行时修改，运动逻辑无需改动。
@export var gravity_direction: Vector3 = Vector3.DOWN

@export_group("斜坡")
## 可行走的最大坡度（度）。默认 45°，即 45° 斜坡处于可行走极限。
@export_range(0.0, 89.0) var floor_max_angle_deg: float = 45.0

@export_group("重生")
## 出生点 Marker3D 的节点路径；解析失败时使用场景中的初始位置。
@export var spawn_marker_path: NodePath = ^"../SpawnPoint"

@export_group("咖啡安全区域")
## 是否启用「只能站在咖啡上」的死亡判定。
## 由含咖啡的关卡在 _ready 中开启；movement_test 等无咖啡场景保持关闭。
@export var require_coffee_surface: bool = false
## 边缘缓冲距离（米）：脚底中心离开实际咖啡边缘多远以内仍算合法咖啡区。
## 0 表示关闭缓冲，恢复原始判定。
@export_range(0.0, 2.0, 0.01) var coffee_edge_buffer: float = 0.2
## 重生后忽略干燥地面判定的时间（秒），避免判定更新延迟造成连续死亡。
@export var respawn_grace_time: float = 0.2

@export_group("Death transition")
## Seconds to collapse into the coffee pool.
@export_range(0.01, 3, 0.01) var melt_seconds := 0.30
## Seconds to fade to black.
@export_range(0.01, 3, 0.01) var fade_out_seconds := 0.25
## Seconds held at full black.
@export_range(0.01, 3, 0.01) var black_seconds := 0.10
## Seconds to reveal the checkpoint.
@export_range(0.01, 3, 0.01) var fade_in_seconds := 0.35
## Manual reset times in seconds, fade out / black / fade in.
@export var restart_seconds := Vector3(0.12, 0.05, 0.18)

@onready var visual_root: Node3D = $VisualRoot
@onready var camera_pivot: Node3D = $CameraPivot
@onready var ground_ray: RayCast3D = $GroundRayCast

## 与重力方向相反的"上"方向，跳跃与地面判定都以它为准。
var _up_direction: Vector3 = Vector3.UP
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _spawn_transform: Transform3D = Transform3D.IDENTITY

## 物理帧诊断，保存引擎滑动前后的速度（m/s）。
var before_slide: Vector3
var after_slide: Vector3
## 由所属场景注入，旧的独立运动测试不需要阶段管理。
var game_phase: Node
## 累计死亡次数（手动 R 重生不计入）。
var death_count: int = 0
## 最近一次死亡原因，供调试 HUD 显示。
var last_death_reason: String = ""

var _foot_offset: float = 0.5
var _current_surface: Node3D = null
var _edge_distance: float = INF
var _coffee_state: CoffeeState = CoffeeState.AIRBORNE
var _was_grounded_safe: bool = false
var _death_grace: float = 0.0
var life := Life.ALIVE
var _elapsed := 0.0
var _durations: Vector3
var _black_presented := false
@onready var _mask: ColorRect = $DeathOverlay/Black
@onready var _slime: SlimeVisual = $VisualRoot/SlimeVisual
var _active_velocity := Vector3.ZERO
## 接地携带与空中惯性互斥。
var _platform_velocity: Vector3 = Vector3.ZERO
var _air_velocity: Vector3 = Vector3.ZERO
@onready var caffeine_meter: CaffeineMeter = $CaffeineMeter


func _ready() -> void:
	add_to_group("player")
	_up_direction = _resolve_up_direction()
	up_direction = _up_direction
	floor_max_angle = deg_to_rad(clampf(floor_max_angle_deg, 0.0, 89.0))
	floor_stop_on_slope = true
	_spawn_transform = global_transform
	var marker := get_node_or_null(spawn_marker_path) as Node3D
	if marker != null:
		_spawn_transform = marker.global_transform

	var collision := $CollisionShape3D as CollisionShape3D
	if collision != null and collision.shape is CapsuleShape3D:
		_foot_offset = (collision.shape as CapsuleShape3D).height * 0.5

	# 初始也给一段宽限，避免刚进场景、还没落稳时被误判为干燥桌面死亡。
	_death_grace = respawn_grace_time


func _physics_process(delta: float) -> void:
	if recovering():
		_advance_recovery(delta)
		return
	if game_phase and game_phase.controls_locked():
		return
	if Input.is_action_just_pressed("respawn"):
		restart_checkpoint()
		return

	_update_timers(delta)
	_apply_gravity(delta)

	# 只在"本帧刚按下"时刷新缓冲；按住不放不会再次起跳。
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time

	# 咖啡已经前进，沿用上次接触身份，移动完成后再判定边界。
	_platform_velocity = Vector3.ZERO
	if is_on_floor() and is_instance_valid(_current_surface):
		_platform_velocity = _current_surface.get_flow_velocity()
	var jumping := _jump_buffer_timer > 0.0 and _can_jump()
	if jumping:
		_jump()

	_apply_movement(delta, jumping)
	if game_phase:
		game_phase.filter_contacts(delta)
	before_slide = velocity
	move_and_slide()
	after_slide = velocity
	# 上坡切线有向上的分量，自动吸附会被跳过。仅在非起跳的携带帧尝试贴地。
	if not jumping and not _platform_velocity.is_zero_approx() and not is_on_floor():
		apply_floor_snap()
	_face_movement_direction(delta)
	_update_coffee_state(delta)
	if not recovering():
		_accumulate_caffeine(delta)


func clear_motion() -> void:
	velocity = Vector3.ZERO
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_platform_velocity = Vector3.ZERO
	_active_velocity = Vector3.ZERO
	_air_velocity = Vector3.ZERO


func recovering() -> bool:
	return life != Life.ALIVE


func _locked() -> bool:
	return recovering() or (game_phase != null and game_phase.controls_locked())


func restart_checkpoint() -> void:
	if _locked():
		return
	_begin_recovery(Life.FADE_OUT, restart_seconds.max(Vector3.ONE * 0.01))
	checkpoint_restarted.emit()


func die(reason: String) -> void:
	if _locked():
		return
	_begin_recovery(Life.MELTING, Vector3(fade_out_seconds,black_seconds,fade_in_seconds))
	death_count += 1
	last_death_reason = reason
	died.emit(reason)


func _begin_recovery(first: Life, durations: Vector3) -> void:
	life = first
	_elapsed = 0.0
	_durations = durations
	clear_motion()
	_current_surface = null
	_coffee_state = CoffeeState.AIRBORNE
	_mask.color.a = 0.0
	_mask.show()
	camera_pivot.set_process_unhandled_input(false)


func _advance_recovery(delta: float) -> void:
	var first_tick := _elapsed == 0.0
	_elapsed += delta
	match life:
		Life.MELTING:
			_slime.melt(clampf(_elapsed / melt_seconds,0,1))
			if _elapsed + 0.000001 >= melt_seconds:
				_elapsed = 0
				life = Life.FADE_OUT
		Life.FADE_OUT:
			_mask.color.a = smoothstep(0.0,_durations.x,_elapsed)
			if _elapsed + 0.000001 >= _durations.x:
				_mask.color.a = 1.0
				_elapsed = 0
				life = Life.RESPAWNING
				_black_presented = DisplayServer.get_name() == "headless"
				if not _black_presented:
					RenderingServer.frame_post_draw.connect(_on_black_drawn, CONNECT_ONE_SHOT)
		Life.RESPAWNING:
			# Wait for a rendered black frame even when several physics ticks share a draw.
			if not _black_presented:
				_elapsed = 0
				return
			if first_tick:
				_restore_checkpoint()
			if _elapsed + 0.000001 >= _durations.y:
				_elapsed = 0
				life = Life.FADE_IN
		Life.FADE_IN:
			_mask.color.a = 1.0 - smoothstep(0.0,_durations.z,_elapsed)
			if _elapsed + 0.000001 >= _durations.z:
				_mask.hide()
				_mask.color.a = 0.0
				camera_pivot.set_process_unhandled_input(true)
				life = Life.ALIVE
				recovery_finished.emit()


func _on_black_drawn() -> void:
	_black_presented = true


## Immediate placement for initialisation and standalone test scenes.
func respawn() -> void:
	if not _locked():
		_restore_checkpoint()


func _restore_checkpoint() -> void:
	global_transform = _spawn_transform
	clear_motion()
	_current_surface = null
	_edge_distance = INF
	_coffee_state = CoffeeState.AIRBORNE
	_was_grounded_safe = false
	_death_grace = respawn_grace_time
	if caffeine_meter != null:
		caffeine_meter.clear()
	reset_physics_interpolation()
	respawned.emit()


## 设置重生点（检查点激活时调用）。
# 当前两段关卡均沿 +X 排列，跨关卡共享进度。
func activate_checkpoint(point: Transform3D) -> bool:
	if recovering() or (game_phase and not game_phase.is_outbound()):
		return false
	if point.origin.x < _spawn_transform.origin.x:
		return false
	set_respawn_point(point)
	return true


func set_respawn_point(point: Transform3D) -> void:
	_spawn_transform = point


## 脚底中心的世界坐标：安全区域判定以此点为准，而不是角色碰撞体。
func get_foot_position() -> Vector3:
	return global_position - _up_direction * _foot_offset


## 出生点对应的脚底位置，供关卡校验「出生点是否在咖啡上」。
func get_spawn_foot_position() -> Vector3:
	return _spawn_transform.origin - _up_direction * _foot_offset


## 脚底到最近咖啡边缘的距离（世界米）。在实际咖啡内为 0，附近没有咖啡时为 INF。
func get_distance_to_coffee_edge() -> float:
	return _nearest_coffee_distance(get_foot_position())


## 是否位于**实际**咖啡区域内（不含缓冲，仍要求接地）。
func is_on_coffee_surface() -> bool:
	return is_on_floor() and get_distance_to_coffee_edge() == 0.0


## 是否位于**边缘缓冲**区域（实际区域之外、缓冲距离之内，仍要求接地）。
func is_in_coffee_buffer() -> bool:
	if not is_on_floor():
		return false
	var distance := get_distance_to_coffee_edge()
	return distance > 0.0 and distance <= coffee_edge_buffer


## 合法咖啡站立状态：实际区域或边缘缓冲区域，并且接地。
## 预留给后续咖啡因系统读取；每次调用都重新判定，不依赖帧缓存。
func is_on_coffee() -> bool:
	return is_on_floor() and get_distance_to_coffee_edge() <= coffee_edge_buffer


## 当前安全状态（实时计算；与 is_on_coffee()/is_in_coffee_buffer() 同源）。
func get_coffee_state() -> CoffeeState:
	if not is_on_floor():
		return CoffeeState.AIRBORNE
	var distance := get_distance_to_coffee_edge()
	if distance == 0.0:
		return CoffeeState.INSIDE
	if distance <= coffee_edge_buffer:
		return CoffeeState.BUFFER
	return CoffeeState.DANGER


## 当前脚底最近/所在的咖啡区域（每物理帧更新；危险区时为最近的那块）。
func get_current_coffee_surface() -> Node3D:
	return _current_surface if is_instance_valid(_current_surface) else null


## 脚底当前到最近咖啡边缘的距离（每物理帧缓存，供调试显示）。
func get_cached_coffee_edge_distance() -> float:
	return _edge_distance


## 当前重力向量（大小 + 方向），供运动逻辑统一读取。
func get_gravity_vector() -> Vector3:
	if gravity_direction.length_squared() < 0.000001:
		return Vector3.ZERO
	return gravity_direction.normalized() * gravity


func _resolve_up_direction() -> Vector3:
	if gravity_direction.length_squared() < 0.000001:
		return Vector3.UP
	return -gravity_direction.normalized()


func _update_timers(delta: float) -> void:
	if _is_grounded():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)
	_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)


func _apply_gravity(delta: float) -> void:
	velocity += get_gravity_vector() * delta


func _can_jump() -> bool:
	return _is_grounded() or _coyote_timer > 0.0


func _jump() -> void:
	# 1. 读取当前咖啡因 → 2. 算出本次初速度 → 3. 赋给垂直速度
	var takeoff_speed := calculate_jump_velocity()
	if is_instance_valid(_current_surface) and _current_surface is CoffeePuddle and _current_surface.support:
		takeoff_speed += _platform_velocity.dot(_up_direction)
	var speed_along_up := velocity.dot(_up_direction)
	velocity += _up_direction * (takeoff_speed - speed_along_up)
	_jump_buffer_timer = 0.0
	_coyote_timer = 0.0
	jumped.emit(takeoff_speed)
	# 4. 速度已经生效之后才清零，绝不影响本次跳跃
	if caffeine_meter != null:
		caffeine_meter.clear()
	# 5. 起跳后持续保留水平惯性，升降台垂直分量已一次计入起跳速度
	if is_on_floor():
		_air_velocity = _platform_velocity.slide(_up_direction)
	_platform_velocity = Vector3.ZERO


## 计算本次起跳的初速度（m/s）。每次成功起跳时调用一次，空中不会调用。
## 数值由 CaffeineMeter 按 lerp(4, 8, caffeine / 100) 计算。
## 未成功执行的跳跃输入不会调用本方法，因此不会消耗咖啡因。
func calculate_jump_velocity() -> float:
	if caffeine_meter == null:
		return 4.0
	return caffeine_meter.get_jump_velocity()


## 供 UI 与测试读取的咖啡因模块。
func get_caffeine_meter() -> CaffeineMeter:
	return caffeine_meter


## 只在"实际接地 + 合法咖啡（含缓冲）"时积累；空中、干燥地面都不积累。
func _accumulate_caffeine(delta: float) -> void:
	if caffeine_meter == null:
		return
	if _coffee_state == CoffeeState.INSIDE or _coffee_state == CoffeeState.BUFFER:
		caffeine_meter.accumulate(delta)


func _apply_movement(delta: float, jumping: bool) -> void:
	var wish := _get_wish_direction()
	var rate := air_acceleration
	if _is_grounded():
		rate = ground_deceleration if wish.is_zero_approx() else ground_acceleration
	_active_velocity = _active_velocity.move_toward(wish * move_speed, rate * delta)
	if not jumping and is_on_floor() and not _platform_velocity.is_zero_approx():
		# 沿接触面移动，主动速度不包含咖啡速度。
		var tangent := _active_velocity.slide(get_floor_normal())
		velocity = tangent.normalized() * _active_velocity.length() + _platform_velocity
		if is_instance_valid(_current_surface) and _current_surface is CoffeePuddle and _current_surface.support:
			# 支撑面已先移动。向下贴地由碰撞恢复和吸附完成，不能再叠加向上位移。
			velocity.y = minf(_platform_velocity.y, 0.0) - gravity * delta
	else:
		velocity = _active_velocity + _air_velocity + _up_direction * velocity.dot(_up_direction)


func _get_wish_direction() -> Vector3:
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if input_vector.length_squared() < 0.000001:
		return Vector3.ZERO

	var camera_yaw := camera_pivot.global_rotation.y
	var direction := Vector3(input_vector.x, 0.0, input_vector.y).rotated(Vector3.UP, camera_yaw)
	direction -= _up_direction * direction.dot(_up_direction)
	if direction.length_squared() < 0.000001:
		return Vector3.ZERO
	return direction.normalized()


## 让 VisualRoot 平滑转向主动移动方向。
## 使用输入方向而不是速度：平台携带速度不会改变朝向，无输入时保持上一次朝向。
func _face_movement_direction(delta: float) -> void:
	var direction := _get_wish_direction()
	if direction.length_squared() < 0.01:
		return
	var target_yaw := atan2(-direction.x, -direction.z)
	visual_root.rotation.y = wrapf(
		lerp_angle(visual_root.rotation.y, target_yaw, 1.0 - exp(-turn_speed * delta)),
		-PI,
		PI
	)


## 是否贴地：物理接触，或脚下短射线命中符合坡度的表面。
func _is_grounded() -> bool:
	if is_on_floor():
		return true
	if not ground_ray.is_colliding():
		return false
	return ground_ray.get_collision_normal().dot(_up_direction) >= cos(floor_max_angle)


## 每物理帧更新咖啡安全状态，并在超出「实际区域 + 边缘缓冲」且接地时触发死亡。
##
## 注意只使用 is_on_floor()（真实接地），不使用辅助射线：
## 刚起跳时射线可能仍指向地面，用射线会误判为"站在干燥地面"而错误死亡。
func _update_coffee_state(delta: float) -> void:
	_death_grace = maxf(_death_grace - delta, 0.0)

	var grounded := is_on_floor()
	var previous := _current_surface
	_current_surface = null
	_edge_distance = INF
	_coffee_state = CoffeeState.AIRBORNE

	if grounded:
		var foot := get_foot_position()
		for node in get_tree().get_nodes_in_group("coffee_surface"):
			var surface := node as Node3D
			if surface == null or not surface.has_method("distance_to_edge_global"):
				continue
			if surface is CoffeePuddle and surface.support and not surface.support.accepts_foot(foot):
				continue
			var distance: float = surface.distance_to_edge_global(foot)
			if distance < _edge_distance or (distance == _edge_distance and surface == previous):
				_edge_distance = distance
				_current_surface = surface
		if _edge_distance == 0.0:
			_coffee_state = CoffeeState.INSIDE
		elif _edge_distance <= coffee_edge_buffer:
			_coffee_state = CoffeeState.BUFFER
		else:
			_coffee_state = CoffeeState.DANGER
			_current_surface = null

	if (
		require_coffee_surface
		and grounded
		and _coffee_state == CoffeeState.DANGER
		and _death_grace <= 0.0
	):
		var reason := "走出咖啡区域，落在干燥桌面上" if _was_grounded_safe else "落在干燥桌面上"
		die(reason)
		return

	_was_grounded_safe = grounded and _coffee_state != CoffeeState.DANGER
	_update_platform_velocity()


## 更新脚下的流动咖啡速度。接地时跟随平台，空中保留起跳瞬间的水平惯性。
func _update_platform_velocity() -> void:
	if is_on_floor():
		_air_velocity = Vector3.ZERO
	elif not _platform_velocity.is_zero_approx():
		_air_velocity = _platform_velocity.slide(_up_direction)
	_platform_velocity = Vector3.ZERO
	if _current_surface != null:
		_platform_velocity = _current_surface.get_flow_velocity()


func get_ride_velocity() -> Vector3:
	return _platform_velocity


## 接地时返回坡面速度，空中返回水平惯性（m/s）。
func get_carry_velocity() -> Vector3:
	return _platform_velocity if is_on_floor() else _air_velocity


## 玩家主动输入产生的水平速度（不含平台继承）。
func get_active_speed() -> float:
	return _active_velocity.length()


func get_active_velocity() -> Vector3:
	return _active_velocity


## 当前站立表面的坡度（度）；空中返回 0。
func get_slope_angle_degrees() -> float:
	if not is_on_floor():
		return 0.0
	return rad_to_deg(acos(clampf(get_floor_normal().dot(_up_direction), -1.0, 1.0)))


## 脚底到最近咖啡边缘的距离（单次遍历，供公共接口使用）。
func _nearest_coffee_distance(point: Vector3) -> float:
	var nearest := INF
	for node in get_tree().get_nodes_in_group("coffee_surface"):
		var surface := node as Node3D
		if surface == null or not surface.has_method("distance_to_edge_global"):
			continue
		if surface is CoffeePuddle and surface.support and not surface.support.accepts_foot(point):
			continue
		nearest = minf(nearest, surface.distance_to_edge_global(point))
	return nearest

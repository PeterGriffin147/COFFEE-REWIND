class_name SlimeVisual
extends Node3D

## 史莱姆角色的视觉状态机与程序化形变。
##
## 只读取 Player 的既有状态/信号，不改变任何物理参数；
## 节点原点位于角色脚底，缩放/倾斜都以脚底为支点，因此形变时底部保持稳定。
## 可在 melt_animation 指定手工动画，使用相对本节点的 Slime 变换轨道。

signal state_changed(state: State)
## 与落地形变共用离地计时和重生保护，冲击速度相对新落脚的咖啡计算。
signal coffee_landed(relative_speed: float, low_gravity: bool)

enum State { IDLE, MOVE, JUMP, RISING, FALLING, LAND, DEATH, RESPAWN, LOW_GRAVITY, CHARGING, FULLY_CHARGED }

@export_group("绑定")
## 玩家节点路径（默认 SlimeVisual → VisualRoot → Player）。
@export var player_path: NodePath = ^"../.."

@export_group("状态形变（相对基础比例）")
@export var idle_scale := Vector3(1.02, 0.98, 1.02)
@export var move_scale := Vector3(1.05, 0.95, 1.05)
@export var jump_scale := Vector3(0.88, 1.18, 0.88)
@export var rising_scale := Vector3(0.92, 1.10, 0.92)
@export var falling_scale := Vector3(0.96, 1.07, 0.96)
@export var land_scale := Vector3(1.20, 0.80, 1.20)
@export var death_scale := Vector3(1.65, 0.035, 1.65)
@export var respawn_scale := Vector3(0.75, 1.25, 0.75)
@export var low_gravity_scale := Vector3(0.92, 1.12, 0.92)

@export_group("时间")
## 形变混合速度（越大越快接近目标形状）。
@export var blend_speed: float = 14.0
## 起跳形变保持时间（秒）。
@export var jump_hold: float = 0.18
## 落地形变保持时间（秒）。
@export var land_hold: float = 0.16
## 重生弹跳时间（秒）。
@export var respawn_hold: float = 0.28
## 动画播放速度倍率（预留给手工动画）。
@export_range(0.0, 3.0, 0.05) var anim_speed: float = 1.0

@export_group("待机 / 移动")
@export var idle_breath_speed: float = 1.6
@export var idle_breath_amount: float = 0.015
@export var move_wobble_speed: float = 9.0
@export var move_wobble_amount: float = 0.035
## 移动时左右摇摆角度（度）。
@export var move_wobble_degrees: float = 5.0
## 移动时前倾角度（度）。
@export var move_lean_degrees: float = 6.0
## 空中倾斜角度（度）。
@export var airborne_tilt_degrees: float = 7.0
## 倾斜跟随速度。
@export var tilt_speed: float = 10.0

@export_group("咖啡因表现")
## 每 100% 咖啡因带来的额外缩放。
@export var caffeine_scale_gain: float = 0.06
## 满咖啡因时的脉动速度。
@export var caffeine_pulse_speed: float = 7.0
## 满咖啡因时的脉动幅度。
@export var caffeine_pulse_amount: float = 0.045
## 达到此比例后，静止蓄力从待机呼吸切换至蓄力姿态。
@export_range(0.0, 0.9, 0.01) var charge_pose_ratio := 0.10
## 蓄力时渐进压缩的最大比例。
@export_range(0.0, 0.25, 0.01) var charge_squash := 0.08

@export_group("起跳与落地反馈")
## 空咖啡因和满咖啡因时的起跳形变倍率。
@export var jump_strength_range := Vector2(0.65, 1.8)
## 满蓄力时起跳动作额外保持秒数，不改变滞空时间。
@export_range(0.0, 0.2, 0.01) var full_jump_extension := 0.045
## 最短离地秒数，滤除贴坡和平台接触抖动。
@export_range(0.0, 0.25, 0.01) var min_air_time := 0.08
## 小于该下落速度不触发落地反馈（米/秒）。
@export_range(0.0, 4.0, 0.1) var min_impact_speed := 1.0
## 达到标准落地形变时的下落速度（米/秒）。
@export_range(1.0, 20.0, 0.1) var strong_impact_speed := 8.0
## 低重力下降时的落地形变倍率。
@export_range(0.1, 1.0, 0.05) var low_gravity_impact := 0.55
## 低重力判定的重力阈值比例（相对初始重力）。
@export var low_gravity_ratio: float = 0.9
## 低重力下接近最高点时的柔和形变速度范围（m/s）。
@export_range(0.1, 8.0, 0.1) var low_gravity_air_speed: float = 1.5

@export_group("手工动画")
## 可选动作库。片段以状态的小写英文名命名，只使用 Slime 的局部变换轨道。
@export var action_library: AnimationLibrary

var state: State = State.IDLE
var last_jump_caffeine := 0.0
var jump_strength := 0.0
var impact_speed := 0.0
var land_strength := 0.0
var _action_rate := 1.0
var _can_land := false
var _has_melt_clip := false
## 当前咖啡因比例（0～1），供后续手工动画/材质使用。
var caffeine_ratio: float = 0.0
## 是否满咖啡因。
var caffeine_full: bool = false

var _player: Player
var _meter: CaffeineMeter
var _normal_gravity: float = 18.0
var _time: float = 0.0
var _jump_timer: float = 0.0
var _land_timer: float = 0.0

@export_group("Melt")
## Optional non-looping clip with transform tracks for Slime, relative to SlimeVisual.
@export var melt_animation: Animation
## Diameter in metres before fitting the hand-made mesh.
@export_range(0.3, 2.0, 0.05) var pool_size := 1.15
const LIQUID := preload("res://resources/coffee/visuals.tres")
@onready var _pool: MeshInstance3D = $"../../MeltPool"
@onready var _rest: Transform3D = transform
@onready var _model_rest: Transform3D = $Slime.transform
var _clip: AnimationPlayer
var _start: Transform3D
var _floor_pose: Transform3D
var _pool_pose: Transform3D
var _pool_models: Array[Mesh] = []
var _pool_rng := RandomNumberGenerator.new()
var _pool_index := -1
@onready var _body := $Slime.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
var _respawn_timer: float = 0.0
var _was_grounded: bool = true
var _air_time: float = 0.0
var _tilt := Vector3.ZERO


func _ready() -> void:
	_player = get_node_or_null(player_path) as Player
	if _player == null:
		push_warning("SlimeVisual: 找不到 Player（%s）" % player_path)
		set_process(false)
		return
	_normal_gravity = _player.gravity
	_meter = _player.get_caffeine_meter()
	_player.jumped.connect(_on_jumped)
	_player.respawned.connect(_on_respawned)
	_player.checkpoint_restarted.connect(_on_restart)
	_player.died.connect(_on_died)
	for asset in [LIQUID.COFFEE, LIQUID.MILK, LIQUID.CREAM]:
		_pool_models.append(LIQUID.mesh_for_scene(asset))
	if melt_animation or action_library:
		_clip = AnimationPlayer.new()
		_clip.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		add_child(_clip)
		if action_library:
			_clip.add_animation_library(&"actions",action_library)
		if melt_animation and _valid_tracks(melt_animation):
			_has_melt_clip = true
			var library := AnimationLibrary.new()
			library.add_animation(&"melt",melt_animation)
			_clip.add_animation_library(&"",library)
	_play_action()
	scale = _state_scale(state)


func _physics_process(delta: float) -> void:
	if _player == null or _player.recovering():
		return
	# 父节点已完成 move_and_slide 和咖啡判定。离地时间用物理秒，不随动画速率改变。
	if _meter == null:
		_meter = _player.get_caffeine_meter()
	caffeine_ratio = _meter.get_ratio() if _meter else 0.0
	caffeine_full = _meter != null and _meter.is_full()
	_tick_timers(delta * anim_speed)
	var grounded := _player.is_on_floor()
	if grounded:
		if _can_land and not _was_grounded and _air_time >= min_air_time:
			var downward := -_player.before_slide.dot(_player.up_direction)
			var on_coffee := _player.get_current_coffee_surface() != null
			if on_coffee:
				var relative := _player.get_ride_velocity() - _player.before_slide
				coffee_landed.emit(relative.dot(_player.up_direction), _low_gravity())
			var safe := not _player.require_coffee_surface or on_coffee
			if downward >= min_impact_speed and safe:
				impact_speed = downward
				land_strength = minf(impact_speed / strong_impact_speed, 1.0)
				if _low_gravity():
					land_strength *= low_gravity_impact
				_jump_timer = 0.0
				_land_timer = land_hold
		_air_time = 0.0
		_can_land = true
	else:
		_air_time += delta
	_was_grounded = grounded
	_update_state(grounded, _player.get_active_speed(), _player.velocity.y)


func _process(delta: float) -> void:
	if _player == null or _player.recovering():
		return
	var step := delta * anim_speed
	_time += step
	var grounded := _player.is_on_floor()
	var speed := _player.get_active_speed()
	_apply_deformation(delta, grounded)
	_apply_tilt(delta, grounded, speed)
	if _clip and _clip.is_playing():
		_clip.advance(step * _action_rate)


func _low_gravity() -> bool:
	return _player.gravity < _normal_gravity * low_gravity_ratio


func _tick_timers(delta: float) -> void:
	_jump_timer = maxf(_jump_timer - delta, 0.0)
	_land_timer = maxf(_land_timer - delta, 0.0)
	_respawn_timer = maxf(_respawn_timer - delta, 0.0)


func _update_state(grounded: bool, speed: float, vertical: float) -> void:
	if _jump_timer > 0.0:
		_set_state(State.JUMP)
	elif _land_timer > 0.0 and grounded:
		_set_state(State.LAND)
	elif _respawn_timer > 0.0:
		_set_state(State.RESPAWN)
	elif not grounded:
		_set_state(State.RISING if vertical > 0.0 else State.FALLING)
	elif speed > 0.25:
		_set_state(State.MOVE)
	elif caffeine_full:
		_set_state(State.FULLY_CHARGED)
	elif _player.get_current_coffee_surface() != null and caffeine_ratio >= charge_pose_ratio:
		_set_state(State.CHARGING)
	else:
		_set_state(State.LOW_GRAVITY if _low_gravity() else State.IDLE)


func _set_state(next: State) -> void:
	if state == next:
		return
	state = next
	_play_action()
	state_changed.emit(state)


# 只允许相对视觉节点的 Slime 局部变换，拒绝调用方法或写入玩家与摄像机。
func _valid_tracks(clip: Animation) -> bool:
	for i in clip.get_track_count():
		if clip.track_get_path(i) != ^"Slime" or clip.track_get_type(i) not in [
			Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D]:
			push_warning("Invalid Slime transform track in " + clip.resource_name)
			return false
	return true


func _play_action() -> void:
	if not _clip:
		return
	_clip.stop()
	$Slime.transform = _model_rest
	if not action_library or state in [State.DEATH, State.RESPAWN]:
		return
	var key := StringName("actions/" + state_name().to_lower())
	if not _clip.has_animation(key):
		return
	var clip := _clip.get_animation(key)
	if not _valid_tracks(clip):
		return
	_action_rate = 1.0
	if state == State.JUMP:
		_action_rate = clip.length / maxf(_jump_timer,0.001)
	elif state == State.LAND:
		_action_rate = clip.length / maxf(land_hold,0.001)
	_clip.play(key)
	_clip.advance(0.0)


func _state_scale(value: State) -> Vector3:
	match value:
		State.MOVE:
			return move_scale
		State.JUMP:
			return Vector3.ONE.lerp(jump_scale, jump_strength)
		State.RISING:
			return rising_scale
		State.FALLING:
			return falling_scale
		State.LAND:
			return Vector3.ONE.lerp(land_scale, land_strength)
		State.DEATH:
			return death_scale
		State.RESPAWN:
			return respawn_scale
		State.LOW_GRAVITY:
			return low_gravity_scale
		_:
			return idle_scale


func _apply_deformation(delta: float, grounded: bool) -> void:
	var target := _state_scale(state)
	if state in [State.IDLE, State.CHARGING, State.FULLY_CHARGED, State.LOW_GRAVITY]:
		target *= 1.0 + sin(_time * idle_breath_speed) * idle_breath_amount
	elif state == State.MOVE:
		target *= 1.0 + sin(_time * move_wobble_speed) * move_wobble_amount
	elif state in [State.RISING, State.FALLING] and _low_gravity():
		var apex := 1.0 - smoothstep(0,low_gravity_air_speed,absf(_player.velocity.y))
		target = target.lerp(low_gravity_scale,apex)

	# 蓄力与主动移动可同时表现，不把滑动平台的速度当成主动移动。
	if grounded and state not in [State.JUMP, State.LAND, State.RESPAWN]:
		var squeeze := charge_squash * caffeine_ratio
		if caffeine_full:
			squeeze += sin(_time * caffeine_pulse_speed) * caffeine_pulse_amount
		target *= Vector3(1.0 + squeeze*0.5,1.0 - squeeze,1.0 + squeeze*0.5)
		target *= 1.0 + caffeine_ratio * caffeine_scale_gain

	scale = scale.lerp(target, 1.0 - exp(-blend_speed * delta))


func _apply_tilt(delta: float, grounded: bool, speed: float) -> void:
	var target := Vector3.ZERO
	if grounded:
		var normalized := clampf(speed / maxf(_player.move_speed, 0.01), 0.0, 1.0)
		if speed > 0.25:
			target.x = -deg_to_rad(move_lean_degrees) * normalized
			target.z = deg_to_rad(sin(_time * move_wobble_speed) * move_wobble_degrees) * normalized
	elif _player.gravity >= _normal_gravity * low_gravity_ratio:
		var planar := Vector3(_player.velocity.x, 0.0, _player.velocity.z)
		target.x = -deg_to_rad(airborne_tilt_degrees) * clampf(
			planar.length() / maxf(_player.move_speed, 0.01), 0.0, 1.0
		)
	_tilt = _tilt.lerp(target, 1.0 - exp(-tilt_speed * delta))
	rotation.x = _tilt.x
	rotation.z = _tilt.z


func _on_jumped(_jump_speed: float) -> void:
	# jumped 同步发出，早于 CaffeineMeter.clear()，且不含升降平台的速度影响。
	var meter := _player.get_caffeine_meter()
	last_jump_caffeine = meter.get_caffeine() if meter else 0.0
	var ratio := meter.get_ratio() if meter else 0.0
	jump_strength = lerpf(jump_strength_range.x, jump_strength_range.y, ratio)
	caffeine_full = false
	caffeine_ratio = 0.0
	_land_timer = 0.0
	_respawn_timer = 0.0
	_jump_timer = jump_hold + full_jump_extension * ratio
	_can_land = true
	scale = _state_scale(State.JUMP)
	_set_state(State.JUMP)


func _clear_feedback() -> void:
	_jump_timer = 0.0
	_land_timer = 0.0
	_respawn_timer = 0.0
	_air_time = 0.0
	_can_land = false
	_was_grounded = true
	caffeine_ratio = 0.0
	caffeine_full = false
	last_jump_caffeine = 0.0
	jump_strength = 0.0
	impact_speed = 0.0
	land_strength = 0.0


func _on_restart() -> void:
	_clear_feedback()
	_set_state(State.RESPAWN)


func _choose_pool() -> void:
	# 每次死亡仅抽取一次，跳过上一轮的轮廓。随机序列独立于关卡。
	var count := _pool_models.size()
	if _pool_index < 0:
		_pool_index = _pool_rng.randi_range(0, count - 1)
	else:
		_pool_index = (_pool_index + _pool_rng.randi_range(1, count - 1)) % count
	_pool.mesh = _pool_models[_pool_index]
	# slime.glb 表面 0 是身体，其余为眼睛。仅覆盖临时液体实例。
	_pool.material_override = _body.get_active_material(0)
	_pool_pose = LIQUID.pose(&"MeltPool", _pool.mesh, Vector2.ONE * pool_size)


func _on_died(_reason: String) -> void:
	_choose_pool()
	_clear_feedback()
	_set_state(State.DEATH)
	_start = global_transform
	var normal := Vector3.UP
	var point := _player.get_foot_position()
	if _player.is_on_floor():
		var ray := _player.ground_ray
		ray.force_raycast_update()
		if ray.is_colliding():
			normal = ray.get_collision_normal()
			point = ray.get_collision_point()
	var forward := -_start.basis.z.slide(normal).normalized()
	_floor_pose = Transform3D(Basis.looking_at(forward,normal),point)
	if _has_melt_clip:
		_clip.play(&"melt")
	melt(0.0)


func melt(progress: float) -> void:
	var t := smoothstep(0,1,progress)
	if _has_melt_clip:
		_clip.seek(progress * melt_animation.length,true)
	else:
		var pose := _start.interpolate_with(_floor_pose.scaled_local(death_scale),t)
		# Let the liquid cover the last of the body instead of cutting away a wide disc.
		var sink := smoothstep(0.65,1.0,progress)
		global_transform = pose.scaled_local(Vector3.ONE * lerpf(1.0,0.12,sink))
	var spread := smoothstep(0.2,1.0,progress)
	if spread > 0.0:
		var width := lerpf(0.28,1.0,spread)
		var depth := lerpf(0.045,0.018,spread)
		var surface := _floor_pose.translated_local(Vector3.UP*(depth+0.002))
		_pool.global_transform = surface * _pool_pose.scaled(Vector3(width,depth,width))
		_pool.show()
	if progress >= 0.999999:
		hide()


func _on_respawned() -> void:
	if _clip:
		_clip.stop()
	$Slime.transform = _model_rest
	_pool.hide()
	show()
	transform = _rest
	_tilt = Vector3.ZERO
	_clear_feedback()
	_respawn_timer = 0 if _player.recovering() else respawn_hold
	_set_state(State.RESPAWN)


## 供外部（动画/材质）读取的状态名。
func state_name() -> String:
	return State.keys()[state]

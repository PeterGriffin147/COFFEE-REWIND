@tool
class_name CoffeeFoam
extends CoffeePuddle

## 会消散的咖啡泡沫。
##
## 复用 CoffeePuddle 的形状、视觉与距离判定；在此基础上加一个状态机，
## 并用节点缩放实现「从外围向中心逐渐缩小」——视觉与判定共用同一个 transform，
## 因此缩小过程中两者始终同步，0.20 m 边缘缓冲也会随实际边缘一起收缩。
##
## 状态：
##   IDLE       未触发，完整大小、安全
##   DISSOLVING 正在破裂，持续缩小
##   EXPIRED    完全消失，没有任何安全判定
##   RESET      恢复初始状态的过程（reset_duration 为 0 时立即完成）

enum State { IDLE, DISSOLVING, EXPIRED, RESET }

## 玩家首次合法接地后，泡沫完全消失所需时间（秒）。
@export_range(0.1, 30.0, 0.1) var dissolve_duration: float = 3.0
## 恢复初始状态的过程时长（秒）；0 表示立即恢复。
@export_range(0.0, 3.0, 0.05) var reset_duration: float = 0.0

signal state_changed(new_state: State)
signal dissolve_started()
signal expired()

var state: State = State.IDLE

var _player: Player = null
var _elapsed: float = 0.0
var _current_scale: float = 1.0
var _reset_start_scale: float = 1.0


func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint():
		add_to_group("coffee_foam")
		process_physics_priority = -2
	_apply_scale(1.0)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	match state:
		State.IDLE:
			_check_grounded_contact()
		State.DISSOLVING:
			_elapsed += delta
			var progress := clampf(_elapsed / maxf(dissolve_duration, 0.001), 0.0, 1.0)
			_apply_scale(1.0 - progress)
			if progress >= 1.0:
				_expire()
		State.RESET:
			_elapsed += delta
			var progress := clampf(_elapsed / maxf(reset_duration, 0.001), 0.0, 1.0)
			_apply_scale(lerpf(_reset_start_scale, 1.0, progress))
			if progress >= 1.0:
				_finish_reset()
		State.EXPIRED:
			pass


## 是否仍然提供安全判定（IDLE / DISSOLVING 阶段）。
func is_solid() -> bool:
	return state == State.IDLE or state == State.DISSOLVING


## 当前缩放（1 = 完整大小，0 = 完全消失）。
func get_foam_scale() -> float:
	return _current_scale


## 破裂进度（0～1）。
func get_dissolve_progress() -> float:
	if state == State.IDLE:
		return 0.0
	if state == State.EXPIRED:
		return 1.0
	if state == State.DISSOLVING:
		return clampf(_elapsed / maxf(dissolve_duration, 0.001), 0.0, 1.0)
	return 0.0


## 剩余存续时间（秒）：IDLE 为完整时长，DISSOLVING 为剩余，其余为 0。
func get_remaining_time() -> float:
	if state == State.IDLE:
		return dissolve_duration
	if state == State.DISSOLVING:
		return maxf(dissolve_duration - _elapsed, 0.0)
	return 0.0


## 同时受泡沫破裂与流动终点影响时，取两者中更早的消失时间。
func get_time_until_gone() -> float:
	var flow_time := super.get_time_until_gone()
	if state == State.DISSOLVING:
		return minf(flow_time, maxf(dissolve_duration - _elapsed, 0.0))
	return flow_time


## 立即（或按 reset_duration 动画）恢复到初始状态。
func begin_reset(force: bool = false) -> void:
	if state == State.IDLE and not force:
		return
	if reset_duration <= 0.0:
		_reset_now()
		return
	_reset_start_scale = _current_scale
	_elapsed = 0.0
	state = State.RESET
	visible = true
	state_changed.emit(state)


# 覆盖基类：EXPIRED / RESET 期间不提供任何安全范围（含缓冲）。
func contains_global_point(world_point: Vector3) -> bool:
	if not is_solid():
		return false
	return super.contains_global_point(world_point)


func distance_to_edge_global(world_point: Vector3) -> float:
	if not is_solid():
		return INF
	return super.distance_to_edge_global(world_point)


func _check_grounded_contact() -> void:
	_ensure_player()
	if _player == null:
		return
	if _player.recovering() or not _player.is_on_floor():
		return
	if support and _player.get_current_coffee_surface() != self:
		return
	if contains_global_point(_player.get_foot_position()):
		_start_dissolve()


func _start_dissolve() -> void:
	state = State.DISSOLVING
	_elapsed = 0.0
	dissolve_started.emit()
	state_changed.emit(state)


func _expire() -> void:
	state = State.EXPIRED
	_apply_scale(0.01)
	visible = false
	expired.emit()
	state_changed.emit(state)
	# 由 Player 在本帧移动后统一判定是否仍有合法落点。


func _reset_now() -> void:
	state = State.IDLE
	_elapsed = 0.0
	visible = true
	_apply_scale(1.0)
	state_changed.emit(state)


func _finish_reset() -> void:
	_reset_now()


func _apply_scale(value: float) -> void:
	_current_scale = clampf(value, 0.01, 1.0)
	scale = Vector3.ONE * _current_scale
	if _debug_boundaries_enabled and is_node_ready():
		_refresh_debug_boundaries()


func _ensure_player() -> void:
	if _player != null and is_instance_valid(_player):
		return
	_player = get_tree().get_first_node_in_group("player") as Player
	if _player != null and not _player.respawned.is_connected(_on_player_respawned):
		_player.respawned.connect(_on_player_respawned)


func _on_player_respawned() -> void:
	begin_reset()

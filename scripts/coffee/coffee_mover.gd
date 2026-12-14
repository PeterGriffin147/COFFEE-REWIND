class_name CoffeeMover
extends Node

## 让父节点（任意 CoffeePuddle / CoffeeFoam）沿固定路径匀速移动的组件。
##
## 路径由 start_position → end_position 定义（父节点坐标系），速度是世界空间真实速度。
## 到达终点后父节点离开安全区域（移出场景并隐藏），等待 respawn_delay 后从上游重新生成。
## 全程确定性：没有随机数，位置只由时间、速度与初始进度决定。

## 路径起点（父节点坐标系，通常是斜坡关卡本地坐标）。
@export var start_position: Vector3 = Vector3.ZERO
## 路径终点。
@export var end_position: Vector3 = Vector3(10.0, 0.0, 0.0)
## 移动速度（m/s，世界空间真实速度）。
@export_range(0.0, 10.0, 0.05) var speed: float = 1.0
## 到达终点后等待多久重新生成（秒）。
@export_range(0.1, 30.0, 0.1) var respawn_delay: float = 1.5
## 初始进度（0～1），用于错开多个咖啡的相位。
@export_range(0.0, 1.0, 0.01) var initial_progress: float = 0.0
## 初始处于循环等待段时，距首次出现的秒数。
@export_range(0.0, 30.0, 0.01) var initial_delay: float = 0.0
## 是否启用移动。
@export var active: bool = true

signal reached_end()
signal respawned()

var _progress: float = 0.0
var _wait: float = 0.0
var _velocity: Vector3 = Vector3.ZERO


func _ready() -> void:
	process_physics_priority = -1
	reset_motion()


## 恢复到确定的初始位置与相位（玩家重生时调用）。
func reset_motion() -> void:
	_velocity = Vector3.ZERO
	_progress = clampf(initial_progress, 0.0, 1.0)
	_wait = initial_delay
	var parent := get_parent() as Node3D
	if _wait > 0.0:
		_hide_flow(parent)
	else:
		_show_flow(parent)


func _show_flow(parent: Node3D) -> void:
	parent.visible = true
	_apply(parent)
	if parent is CoffeeFoam:
		parent.begin_reset(true)
	respawned.emit()


func _hide_flow(parent: Node3D) -> void:
	parent.visible = false
	parent.position = Vector3(0.0, -1000.0, 0.0)


func _physics_process(delta: float) -> void:
	_velocity = Vector3.ZERO
	if not active:
		return
	var parent := get_parent() as Node3D
	var travel := maxf(start_position.distance_to(end_position), 0.001)
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.000001:
			_progress = maxf(-_wait, 0.0) * speed / travel
			_wait = 0.0
			_show_flow(parent)
		return
	_progress += speed * delta / travel
	if _progress >= 0.999999:
		# 保留跨帧余量，正常循环从上游开始，只有关卡重置才使用初始相位。
		var excess := (_progress - 1.0) * travel / maxf(speed, 0.001)
		_wait = maxf(respawn_delay - excess, 0.000001)
		_progress = 1.0
		_hide_flow(parent)
		reached_end.emit()
		return
	_apply(parent)
	_velocity = (end_position - start_position).normalized() * speed


func _apply(parent: Node3D) -> void:
	parent.position = start_position.lerp(end_position, _progress)


## 当前世界空间速度（m/s）。
func get_velocity() -> Vector3:
	return _velocity


## 距流动终点还剩多少秒；等待重生期间与停用（返程阶段）返回 INF。
func get_time_to_end() -> float:
	if not active or _wait > 0.0 or speed <= 0.0:
		return INF
	var travel := maxf(start_position.distance_to(end_position), 0.001)
	return maxf((1.0 - _progress) * travel / speed, 0.0)


## 距终点还剩多少米。
func get_remaining_distance() -> float:
	return maxf((end_position - start_position).length() * (1.0 - _progress), 0.0)


func get_progress() -> float:
	return _progress

class_name CaffeineMeter
extends Node

## 独立的咖啡因管理模块。
##
## 只负责数值与跳跃初速度映射，不关心玩家在哪里、如何积累：
## 由 Player 在合法咖啡区域调用 accumulate()，起跳时调用 get_jump_velocity() 并 clear()。
## 所有参数都在 Inspector 中可调。

@export_group("咖啡因")
## 咖啡因上限。
@export_range(1.0, 1000.0, 1.0) var max_caffeine: float = 100.0
## 初始咖啡因（进入场景时）。
@export_range(0.0, 1000.0, 1.0) var initial_caffeine: float = 0.0
## 每秒积累量（仅在合法咖啡区域内、接地时由 Player 调用）。
@export_range(0.0, 500.0, 0.5) var gain_per_second: float = 25.0

@export_group("跳跃映射")
## 咖啡因为 0 时的跳跃初速度（m/s）。
@export_range(0.0, 20.0, 0.1) var min_jump_velocity: float = 4.0
## 咖啡因满时的跳跃初速度（m/s）。
@export_range(0.0, 20.0, 0.1) var max_jump_velocity: float = 8.0

signal changed(current: float, maximum: float)
signal became_full()
signal emptied()

var _caffeine: float = 0.0


func _ready() -> void:
	reset_to_initial()


## 恢复到初始值（进入场景时调用）。
func reset_to_initial() -> void:
	_caffeine = clampf(initial_caffeine, 0.0, max_caffeine)
	changed.emit(_caffeine, max_caffeine)


## 按每秒积累量累积。
func accumulate(delta: float) -> void:
	add(gain_per_second * delta)


## 增加咖啡因（自动夹在上限内，不会超过最大值）。
func add(amount: float) -> void:
	set_caffeine(_caffeine + amount)


func set_caffeine(value: float) -> void:
	var clamped := clampf(value, 0.0, max_caffeine)
	if is_equal_approx(clamped, _caffeine):
		return
	var was_full := _caffeine >= max_caffeine
	_caffeine = clamped
	changed.emit(_caffeine, max_caffeine)
	if _caffeine >= max_caffeine and not was_full:
		became_full.emit()


## 清空咖啡因（成功起跳、死亡、重生时调用）。
func clear() -> void:
	if _caffeine <= 0.0:
		return
	_caffeine = 0.0
	changed.emit(_caffeine, max_caffeine)
	emptied.emit()


func get_caffeine() -> float:
	return _caffeine


func get_ratio() -> float:
	if max_caffeine <= 0.0:
		return 0.0
	return _caffeine / max_caffeine


func is_full() -> bool:
	return _caffeine >= max_caffeine


## 当前咖啡因对应的跳跃初速度：
## lerp(min_jump_velocity, max_jump_velocity, caffeine / max_caffeine)
func get_jump_velocity() -> float:
	return lerpf(min_jump_velocity, max_jump_velocity, get_ratio())

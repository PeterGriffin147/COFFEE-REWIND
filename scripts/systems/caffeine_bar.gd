class_name CaffeineBar
extends Control

## 咖啡因计量条：背景 + 连续填充 + 0/25/50/75/100 刻度 + 边框。
## 满值时填充色切换，提供颜色反馈。

@export var fill_color: Color = Color(0.72, 0.45, 0.22)
@export var full_color: Color = Color(1.0, 0.80, 0.28)
@export var empty_color: Color = Color(0.09, 0.09, 0.11, 0.92)
@export var border_color: Color = Color(0.92, 0.90, 0.85, 0.65)
@export var tick_color: Color = Color(1.0, 1.0, 1.0, 0.28)
## 刻度段数：4 段对应 0 / 25 / 50 / 75 / 100 五条刻度线。
@export_range(1, 10) var segments: int = 4

var _ratio: float = 0.0


func set_ratio(value: float) -> void:
	var clamped := clampf(value, 0.0, 1.0)
	if is_equal_approx(clamped, _ratio):
		return
	_ratio = clamped
	queue_redraw()


func get_ratio() -> float:
	return _ratio


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, empty_color)
	if _ratio > 0.0:
		var color := full_color if _ratio >= 1.0 else fill_color
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * _ratio, size.y)), color)
	for i in segments + 1:
		var x := size.x * float(i) / float(segments)
		draw_line(Vector2(x, 0.0), Vector2(x, size.y), tick_color, 1.0)
	draw_rect(rect, border_color, false, 1.0)

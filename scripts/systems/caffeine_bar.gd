class_name CaffeineBar
extends Control

## 咖啡因计量条：背景 + 连续填充 + 0/25/50/75/100 刻度 + 边框。
## 满值时填充色切换，提供颜色反馈。

@export var fill_color: Color = Color("f5954b")
@export var full_color: Color = Color("ffd965")
@export var empty_color: Color = Color("723f32")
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


func _pill(rect: Rect2, tint: Color) -> void:
	var r := minf(rect.size.x, rect.size.y) * 0.5
	var middle := rect.get_center().y
	draw_line(Vector2(rect.position.x + r, middle), Vector2(rect.end.x - r, middle), tint, r * 2)
	draw_circle(Vector2(rect.position.x + r, middle), r, tint, true, -1, true)
	draw_circle(Vector2(rect.end.x - r, middle), r, tint, true, -1, true)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	_pill(rect, border_color)
	var track := rect.grow(-1)
	_pill(track, empty_color)
	if _ratio > 0.0:
		var color := full_color if _ratio >= 1.0 else fill_color
		_pill(Rect2(track.position, Vector2(track.size.x * _ratio, track.size.y)), color)
	for i in range(1, segments):
		var x := size.x * float(i) / float(segments)
		draw_line(Vector2(x, 3), Vector2(x, size.y - 3), tick_color, 1.5, true)

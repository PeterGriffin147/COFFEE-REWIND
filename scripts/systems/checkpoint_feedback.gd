extends Label

## 只响应已通过进度检查的存档事件，不参与判定或重生。
## 尚未激活或已被后续检查点取代的咖啡底色。
@export_color_no_alpha var pending_color := Color("B86B36")
## 当前重生点的咖啡底色。
@export_color_no_alpha var active_color := Color("D99B48")
## 完全可见时长（秒），不包括淡出。
@export_range(0.1, 5.0, 0.05) var hold_seconds := 1.5
## 保存提示淡出时长（秒）。
@export_range(0.05, 1.0, 0.05) var fade_seconds := 0.3

var _pending: StandardMaterial3D
var _active: StandardMaterial3D
var _current: CoffeePuddle
var _outbound: Array[CoffeePuddle] = []
var _return: Dictionary[int, CoffeePuddle] = {}
var _fade: Tween


func watch_level(level: Node) -> void:
	var pads: Array[CoffeePuddle] = level.checkpoint_coffees
	_outbound.append_array(pads)
	for pad in pads:
		mark_pending(pad)
	var index: int = level.get_active_checkpoint_index()
	if index >= 0:
		# 出生点在 GamePhase 之前初始化，不弹出保存提示。
		_current = pads[index]
		_current.model_instance.set_surface_override_material(0, _active)
	level.checkpoint_activated.connect(_saved)


func mark_pending(pad: CoffeePuddle) -> void:
	if not pad or not pad.model_instance:
		return
	if not _pending:
		# 两份只读副本共用手工模型原有的粗糙度等参数，不改共享 GLB。
		var original := pad.model_instance.mesh.surface_get_material(0) as StandardMaterial3D
		_pending = original.duplicate()
		_pending.albedo_color = pending_color
		_active = original.duplicate()
		_active.albedo_color = active_color
	pad.model_instance.set_surface_override_material(0, _pending)


func return_saved(index: int, anchor: CoffeePuddle) -> void:
	if index == 0:
		# 去程检查点上浮后可能成为普通落点、支线或终点。
		for pad in _outbound:
			pad.model_instance.set_surface_override_material(0, null)
		_outbound.clear()
		_current = null
		_return[0] = anchor
	_saved(_return.get(index))


func register_return(index: int, pad: CoffeePuddle) -> void:
	_return[index] = pad
	mark_pending(pad)


func refresh_return() -> void:
	for pad: CoffeePuddle in _return.values():
		pad.model_instance.set_surface_override_material(0, _active if pad == _current else _pending)


func _saved(pad: CoffeePuddle) -> void:
	if not pad or pad == _current:
		return
	if _current:
		mark_pending(_current)
	_current = pad
	pad.model_instance.set_surface_override_material(0, _active)
	if _fade:
		_fade.kill()
	modulate.a = 1.0
	show()
	_fade = create_tween()
	_fade.tween_interval(hold_seconds)
	_fade.tween_property(self, "modulate:a", 0.0, fade_seconds)
	_fade.tween_callback(hide)

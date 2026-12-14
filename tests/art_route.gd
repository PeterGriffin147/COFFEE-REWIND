extends "res://tests/game_loop.gd"
## Wall-clock intervals of the stock 52-jump input replay, including the gravity transition.
var _times := PackedInt64Array()
var _last := 0
var _calls := 0
var _tri := 0
var _memory := 0
var _textures := 0


func _ready() -> void:
	RenderingServer.frame_post_draw.connect(_sample)
	super._ready()


# The input driver assumes a fixed yaw. Ignore desktop mouse noise for this replay only.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		get_viewport().set_input_as_handled()


func _sample() -> void:
	var now := Time.get_ticks_usec()
	if _last:
		_times.append(now - _last)
		_calls += int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		_tri += int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		if _times.size() % 30 == 0:
			_memory = maxi(_memory, int(Performance.get_monitor(Performance.MEMORY_STATIC)))
			_textures = maxi(_textures, int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)))
	_last = now


func _stage(stage: int) -> void:
	if stage == phase.Stage.COMPLETED:
		RenderingServer.frame_post_draw.disconnect(_sample)
		var elapsed := 0
		for t in _times:
			elapsed += t
		_times.sort()
		var count := float(_times.size())
		print("ART_ROUTE frames=", count, " fps=", count * 1000000 / elapsed,
			" ms=", elapsed / count / 1000, " p95=", _times[int(count * .95)] / 1000.0,
			" mem=", _memory, " tex=", _textures, " draws=", _calls / count, " primitives=", _tri / count)
	super._stage(stage)

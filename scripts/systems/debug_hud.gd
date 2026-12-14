extends CanvasLayer

## 调试信息 HUD：只用于测试地图，不是正式游戏 UI。
##
## 显示接地状态、咖啡安全状态、当前咖啡区域、垂直速度、死亡次数与最近死亡原因。
## 按 F3 切换显示；也可以在 Inspector 里取消 enabled。

@export var enabled: bool = false
## 玩家节点路径（默认同级的 Player）。
@export var player_path: NodePath = ^"../Player"

var _player: Player

@onready var _label: Label = $InfoLabel


func _ready() -> void:
	if not OS.is_debug_build():
		enabled = false
		set_process_unhandled_input(false)
	_player = get_node_or_null(player_path) as Player
	if _player == null:
		push_warning("DebugHud: 找不到玩家节点 %s" % player_path)
	visible = enabled


func _process(_delta: float) -> void:
	if not enabled or _player == null:
		return

	var surface := _player.get_current_coffee_surface()
	var surface_label := "-"
	if surface != null and surface.has_method("get_surface_label"):
		surface_label = surface.get_surface_label()

	var flow := _player.get_ride_velocity()
	var carry := _player.get_carry_velocity()
	var world_speed := Vector2(_player.velocity.x, _player.velocity.z).length()
	var remaining := 0.0
	var foam_time := -1.0
	if surface != null:
		if surface.has_method("get_remaining_distance"):
			remaining = surface.get_remaining_distance()
		if surface is CoffeeFoam:
			foam_time = (surface as CoffeeFoam).get_remaining_time()

	_label.text = "\n".join(
		PackedStringArray(
			[
				"阶段 %s   g %.2f   Y %.2f" % [_player.game_phase.stage_name() if _player.game_phase else "OUTBOUND", _player.gravity, _player.global_position.y],
				"漂浮平台 %s   v %s" % [surface_label, flow] if surface is CoffeePuddle and surface.support else "",
				"接地: %s" % _yes_no(_player.is_on_floor()),
				"咖啡安全区: %s" % _yes_no(_player.is_on_coffee()),
				"安全状态: %s" % _state_text(_player.get_coffee_state()),
				"当前咖啡区域: %s" % surface_label,
				"坡度: %.1f°" % _player.get_slope_angle_degrees(),
				"咖啡滑动速度: %.2f m/s" % flow.length(),
				"剩余移动距离: %.1f m" % remaining,
				"泡沫剩余: %s" % ("-" if foam_time < 0.0 else "%.1f s" % foam_time),
				"主动速度: %.2f m/s" % _player.get_active_speed(),
				"继承速度: %.2f m/s" % carry.length(),
				"世界速度: %.2f m/s" % world_speed,
				"距最近咖啡边缘: %s" % _distance_text(_player.get_cached_coffee_edge_distance()),
				"缓冲距离: %.2f m" % _player.coffee_edge_buffer,
				"垂直速度: %+.2f m/s" % _player.velocity.y,
				"死亡次数: %d" % _player.death_count,
				"最近死亡原因: %s" % _reason_text(_player.last_death_reason),
				"",
				"[F3] 隐藏调试信息   [F4] 显示安全/缓冲边界",
			]
		)
	)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		enabled = not enabled
		visible = enabled
		get_viewport().set_input_as_handled()


func _yes_no(value: bool) -> String:
	return "是" if value else "否"


func _reason_text(reason: String) -> String:
	return "-" if reason.is_empty() else reason


func _state_text(state: Player.CoffeeState) -> String:
	match state:
		Player.CoffeeState.INSIDE:
			return "内部"
		Player.CoffeeState.BUFFER:
			return "缓冲区"
		Player.CoffeeState.DANGER:
			return "危险区"
		_:
			return "空中"


func _distance_text(distance: float) -> String:
	if is_inf(distance):
		return "--"
	return "%.2f m" % distance

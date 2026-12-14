extends Node3D

## 阶段三：咖啡安全区域测试关卡。
##
## 桌面提供物理支撑；咖啡区域只提供「站上去是否安全」的判定。
## 不含咖啡因、咖啡流动、斜坡咖啡与重力切换。

@onready var player: Player = $Player
@onready var fall_detector: Area3D = $FallDetector

## 启动时是否直接显示安全/缓冲边界（仅调试，正式游戏必须关闭）。
@export var show_debug_boundaries: bool = false

var _debug_boundaries_visible: bool = false


func _ready() -> void:
	# 由关卡决定是否启用「只能站在咖啡上」的判定：
	# movement_test.tscn 等没有咖啡的场景不会打开它。
	player.require_coffee_surface = true
	fall_detector.body_entered.connect(_on_fall_detector_body_entered)
	_validate_spawn_on_coffee()

	_debug_boundaries_visible = show_debug_boundaries
	if _debug_boundaries_visible:
		_apply_debug_boundaries()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F4:
		_debug_boundaries_visible = not _debug_boundaries_visible
		_apply_debug_boundaries()
		get_viewport().set_input_as_handled()


func _on_fall_detector_body_entered(body: Node3D) -> void:
	if body == player:
		player.die("掉出地图")


## 把所有咖啡区域的调试边界同步成当前开关与缓冲距离。
func _apply_debug_boundaries() -> void:
	for node in get_tree().get_nodes_in_group("coffee_surface"):
		if node.has_method("set_debug_boundaries"):
			node.set_debug_boundaries(_debug_boundaries_visible, player.coffee_edge_buffer)


## 出生点必须在合法咖啡区域内，否则开局就会死亡。
func _validate_spawn_on_coffee() -> void:
	var spawn_foot := player.get_spawn_foot_position()
	for node in get_tree().get_nodes_in_group("coffee_surface"):
		var surface := node as Node3D
		if surface == null or not surface.has_method("contains_global_point"):
			continue
		if surface.contains_global_point(spawn_foot):
			return
	push_warning("关卡：出生点不在任何咖啡区域内 %s" % spawn_foot)

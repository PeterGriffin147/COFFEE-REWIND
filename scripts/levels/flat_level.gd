extends Node3D

signal checkpoint_activated(coffee: CoffeePuddle)

## 阶段四：80m 平坦桌面灰盒关卡。
##
## 沿 +X 方向分为 A～E 五个区段；咖啡由普通咖啡与咖啡泡沫混合组成。
## 负责：启用咖啡判定、检查点、掉落死亡、初始镜头朝向、调试边界开关。

## 初始镜头朝向（度）。关卡沿 +X 前进，因此默认让 W 指向 +X。
@export var initial_camera_yaw_degrees: float = -90.0
## 启动时是否显示安全/缓冲边界（仅调试）。
@export var show_debug_boundaries: bool = false

@onready var player: Player = $Player
@onready var fall_detector: Area3D = $FallDetector
@onready var checkpoints_root: Node3D = $Checkpoints
## 与 Checkpoints 子节点顺序一致，以实际 Spawn 所在的平台为准。
@onready var checkpoint_coffees: Array[CoffeePuddle] = [$A0_Spawn, $C2, $E1]

var _active_checkpoint: int = -1
var _debug_boundaries_visible: bool = false


func _ready() -> void:
	player.require_coffee_surface = true
	_apply_initial_camera()
	fall_detector.body_entered.connect(_on_fall_detector_body_entered)
	_setup_checkpoints()
	_validate_spawn_on_coffee()

	_debug_boundaries_visible = OS.is_debug_build() and show_debug_boundaries
	if _debug_boundaries_visible:
		_apply_debug_boundaries()


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F4:
		_debug_boundaries_visible = not _debug_boundaries_visible
		_apply_debug_boundaries()
		get_viewport().set_input_as_handled()


## 当前激活的检查点序号（0 / 1 / 2，初始为 0）。
func get_active_checkpoint_index() -> int:
	return _active_checkpoint


func _apply_initial_camera() -> void:
	var pivot := player.get_node_or_null("CameraPivot") as Node3D
	if pivot != null:
		pivot.rotation.y = deg_to_rad(initial_camera_yaw_degrees)


func _setup_checkpoints() -> void:
	for index in checkpoints_root.get_child_count():
		var area := checkpoints_root.get_child(index) as Area3D
		if area == null:
			continue
		area.body_entered.connect(_on_checkpoint_body_entered.bind(index))
	_activate_checkpoint(0)


func _on_checkpoint_body_entered(body: Node3D, index: int) -> void:
	if body == player:
		_activate_checkpoint(index)


func _activate_checkpoint(index: int) -> void:
	if index <= _active_checkpoint:
		return
	if index >= checkpoints_root.get_child_count():
		return
	var area := checkpoints_root.get_child(index) as Area3D
	var marker := area.get_node_or_null("Spawn") as Marker3D
	if marker == null:
		return
	if not player.activate_checkpoint(marker.global_transform):
		return
	_active_checkpoint = index
	checkpoint_activated.emit(checkpoint_coffees[index])


func _on_fall_detector_body_entered(body: Node3D) -> void:
	if body == player:
		player.die("掉出地图")


func _apply_debug_boundaries() -> void:
	for node in get_tree().get_nodes_in_group("coffee_surface"):
		if node.has_method("set_debug_boundaries"):
			node.set_debug_boundaries(_debug_boundaries_visible, player.coffee_edge_buffer)


func _validate_spawn_on_coffee() -> void:
	var spawn_foot := player.get_spawn_foot_position()
	for node in get_tree().get_nodes_in_group("coffee_surface"):
		var surface := node as Node3D
		if surface == null or not surface.has_method("contains_global_point"):
			continue
		if surface.contains_global_point(spawn_foot):
			return
	push_warning("FlatLevel: 出生点不在任何咖啡区域内 %s" % spawn_foot)

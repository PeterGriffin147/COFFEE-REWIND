extends Node3D

signal checkpoint_activated(coffee: CoffeePuddle)

## F/G/H 斜坡关卡：与平坦关卡拼成一张连续地图（不切换场景）。
## 负责：检查点、掉落死亡、玩家重生时把流动咖啡 / 泡沫复位。

@onready var fall_detector: Area3D = $FallDetector
@onready var checkpoints_root: Node3D = $Checkpoints
## 与 Checkpoints 子节点顺序一致，以实际 Spawn 所在的平台为准。
@onready var checkpoint_coffees: Array[CoffeePuddle] = [$F_Start, $H_Start]

var _player: Player = null
var _active_checkpoint: int = -1


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	if _player != null:
		_player.respawned.connect(_on_player_respawned)
	fall_detector.body_entered.connect(_on_fall_detector_body_entered)
	for index in checkpoints_root.get_child_count():
		var area := checkpoints_root.get_child(index) as Area3D
		if area != null:
			area.body_entered.connect(_on_checkpoint_body_entered.bind(index))


## 玩家重生：所有流动咖啡回到确定的初始位置与相位。
func _on_player_respawned() -> void:
	if _player.game_phase and not _player.game_phase.is_outbound():
		return
	for node in get_tree().get_nodes_in_group("coffee_surface"):
		var mover := node.get_node_or_null("CoffeeMover")
		if mover != null and mover.has_method("reset_motion"):
			mover.reset_motion()


func _on_fall_detector_body_entered(body: Node3D) -> void:
	if body == _player:
		_player.die("掉出斜坡")


func _on_checkpoint_body_entered(body: Node3D, index: int) -> void:
	if body == _player:
		_activate_checkpoint(index)


func _activate_checkpoint(index: int) -> void:
	if index <= _active_checkpoint or _player == null:
		return
	if index >= checkpoints_root.get_child_count():
		return
	var area := checkpoints_root.get_child(index) as Area3D
	var marker := area.get_node_or_null("Spawn") as Marker3D
	if marker == null:
		return
	if not _player.activate_checkpoint(marker.global_transform):
		return
	_active_checkpoint = index
	checkpoint_activated.emit(checkpoint_coffees[index])


func get_active_checkpoint_index() -> int:
	return _active_checkpoint

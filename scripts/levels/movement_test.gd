extends Node3D

## 阶段二运动测试场景。
##
## 只用 Godot 基础几何体搭建，用于验证角色移动、跳跃、斜坡与摄像机，
## 不包含任何咖啡机制，允许玩家站在所有平台上。

@onready var player: Player = $Player
@onready var fall_detector: Area3D = $FallDetector


func _ready() -> void:
	fall_detector.body_entered.connect(_on_fall_detector_body_entered)


## 掉出测试地图后自动回到出生点。
func _on_fall_detector_body_entered(body: Node3D) -> void:
	if body == player:
		player.respawn()

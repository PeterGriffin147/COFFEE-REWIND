class_name ThirdPersonCamera
extends Node3D

## 第三人称摄像机支架（挂在 Player/CameraPivot 上）。
##
## 本节点负责水平旋转（yaw），SpringArm3D 负责俯仰（pitch）与避障。
## 鼠标被捕获时才会响应移动；ESC 释放鼠标，点击窗口重新捕获。

@export_group("视角")
var invert_y := false
## 水平与垂直共用的灵敏度，默认 0.0025 弧度/像素。
@export var mouse_sensitivity: float = 0.0025
## 俯仰下限，默认 -80°，即从水平向上看 80°。
@export_range(-89.0, 0.0) var min_pitch_deg: float = -80.0
## 俯仰上限，默认 +80°，即从水平向下看 80°。
@export_range(0.0, 89.0) var max_pitch_deg: float = 80.0
## 初始俯视角（度），30° 为轻微俯视。
@export_range(-89.0, 89.0) var initial_pitch_deg: float = 30.0
## 弹簧臂被地面压缩时，距镜头 1.5 米内不绘制自身模型，防止遮挡仰视。
@export_range(0.0, 3.0, 0.05, "suffix:m") var player_hide_distance: float = 1.5

@export_group("鼠标")
## 启动时是否直接捕获鼠标。Web 端若被浏览器拦截，点击后会自动捕获。
@export var capture_mouse_on_start: bool = true

@onready var spring_arm: SpringArm3D = $SpringArm3D

## 当前俯仰角（度），正值向下俯视。
var _pitch_deg: float = 30.0


func _ready() -> void:
	_pitch_deg = clampf(initial_pitch_deg, min_pitch_deg, max_pitch_deg)
	rotation = Vector3(0.0, rotation.y, 0.0)
	# SpringArm3D 沿本地 +Z 投射，+Z 是镜头所在方向；俯角越大，相机越靠上。
	spring_arm.rotation = Vector3(-deg_to_rad(_pitch_deg), 0.0, 0.0)
	_exclude_player_from_spring_arm()
	# 按相机与网格的距离剔除，不改角色可见状态或死亡动画。
	var visuals := get_node_or_null("../VisualRoot")
	if visuals:
		for mesh: MeshInstance3D in visuals.find_children("*", "MeshInstance3D", true, false):
			mesh.visibility_range_begin = player_hide_distance

	# headless（自动化测试）下没有窗口，跳过鼠标捕获。
	if capture_mouse_on_start and not OS.has_feature("web") and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation.y -= event.relative.x * mouse_sensitivity
		var pitch_delta := rad_to_deg(event.relative.y * mouse_sensitivity)
		_pitch_deg = clampf(_pitch_deg + (-pitch_delta if invert_y else pitch_delta), min_pitch_deg, max_pitch_deg)
		spring_arm.rotation.x = -deg_to_rad(_pitch_deg)
		return

	# 未捕获时点击窗口（含 Web 端的用户点击）重新捕获。
	if event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().set_input_as_handled()


## SpringArm3D 从角色体内出发，必须排除玩家自身，否则镜头会被自身碰撞体顶到角色脸上。
func _exclude_player_from_spring_arm() -> void:
	var body := get_parent() as CollisionObject3D
	if body != null:
		spring_arm.add_excluded_object(body.get_rid())

extends Node

## 两个播放器随玩家场景加载和释放，继承关卡暂停模式。
@export_group("Jump")
## 空槽到满槽的音调倍率，默认 0.90 → 1.20。
@export var jump_pitch := Vector2(0.90, 1.20)
## 空槽到满槽的音量，默认 -10 → -4 dB。
@export var jump_volume_db := Vector2(-10.0, -4.0)

@export_group("Landing")
## 轻落地和重落地对应的相对垂直速度，默认 1 → 10 m/s，区间外使用端点。
@export var impact_speed := Vector2(1.0, 10.0)
## 轻落地到重落地的音调倍率，默认 1.12 → 0.86。
@export var land_pitch := Vector2(1.12, 0.86)
## 轻落地到重落地的音量，默认 -14 → -5 dB。
@export var land_volume_db := Vector2(-14.0, -5.0)
## 低重力落地的额外增益，默认 -3 dB。
@export_range(-24.0, 0.0, 0.1, "suffix:dB") var low_gravity_gain_db := -3.0

@onready var _player: Player = get_parent()
@onready var _jump: AudioStreamPlayer = $Jump
@onready var _land: AudioStreamPlayer = $Land


func _ready() -> void:
	var visual: SlimeVisual = _player.get_node("VisualRoot/SlimeVisual")
	visual.coffee_landed.connect(_on_landed)
	_player.jumped.connect(_on_jumped)
	_player.died.connect(_stop.unbind(1))
	_player.checkpoint_restarted.connect(_stop)
	_player.respawned.connect(_stop)


func _on_jumped(_speed: float) -> void:
	# jumped 只在起跳成功后同步发出，此时咖啡因尚未清零。
	var meter := _player.get_caffeine_meter()
	var ratio := meter.get_ratio() if meter else 0.0
	_jump.pitch_scale = lerpf(jump_pitch.x, jump_pitch.y, ratio)
	_jump.volume_db = lerpf(jump_volume_db.x, jump_volume_db.y, ratio)
	_jump.play()


func _on_landed(speed: float, low_gravity: bool) -> void:
	if speed <= 0.0:
		return
	var span := maxf(impact_speed.y - impact_speed.x, 0.001)
	var strength := clampf((speed - impact_speed.x) / span, 0.0, 1.0)
	_land.pitch_scale = lerpf(land_pitch.x, land_pitch.y, strength)
	_land.volume_db = lerpf(land_volume_db.x, land_volume_db.y, strength)
	if low_gravity:
		_land.volume_db += low_gravity_gain_db
	_land.play()


func _stop() -> void:
	_jump.stop()
	_land.stop()

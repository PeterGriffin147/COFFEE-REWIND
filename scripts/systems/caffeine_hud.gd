extends CanvasLayer

## 咖啡因 HUD：屏幕底部中央，英文标题 CAFFEINE + 连续进度条 + 当前值 / 上限。
## 每帧直接从 CaffeineMeter 读取数据，显示值永远等于真实值。

@export var player_path: NodePath = ^"../Player"

var _meter: CaffeineMeter

@onready var _bar: CaffeineBar = $Root/Panel/VBox/Bar
@onready var _value: Label = $Root/Panel/VBox/Value


func _ready() -> void:
	var player := get_node_or_null(player_path) as Player
	if player != null:
		_meter = player.get_caffeine_meter()
	if _meter == null:
		push_warning("CaffeineHud: 找不到玩家的 CaffeineMeter（%s）" % player_path)
	_refresh()


func _process(_delta: float) -> void:
	_refresh()


func _refresh() -> void:
	if _meter == null:
		return
	_bar.set_ratio(_meter.get_ratio())
	_value.text = "%d / %d" % [roundi(_meter.get_caffeine()), roundi(_meter.max_caffeine)]

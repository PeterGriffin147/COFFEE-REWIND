extends RefCounted

var outbound := 0.0
var returning := 0.0
var deaths := 0
var restarts := 0
var jumps := 0
var frozen := false
var beans: Dictionary[StringName, int] = {}
var outbound_total := 0
var return_total := 0
var bean_total: int:
	get: return outbound_total + return_total


func count_beans(stage: int) -> int:
	return beans.values().count(stage)


func collect(id: StringName, stage: int) -> bool:
	if frozen or beans.has(id):
		return false
	beans[id] = stage
	return true


func bind_player(player: Player) -> void:
	player.died.connect(func(_reason: String) -> void:
		if not frozen:
			deaths += 1)
	player.jumped.connect(func(_speed: float) -> void:
		if not frozen:
			jumps += 1)
	player.checkpoint_restarted.connect(func() -> void:
		if not frozen:
			restarts += 1)

static func format_time(seconds: float) -> String:
	var hundredths := roundi(seconds * 100.0)
	return "%02d:%02d.%02d" % [hundredths / 6000, (hundredths / 100) % 60, hundredths % 100]

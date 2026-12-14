extends Node

# 60 Hz，行内为目标、期望落点的沿坡距离和横向坐标、起跳帧。
const ROUTE := [
	["F_Flow1", 4.7, 2.3, 210],
	["F_Flow2", 7.3, -0.75, 330],
	["F_Flow3", 9.65, -3.85, 450],
	["G_Flow1", 13.75, -5.3, 570],
	["G_Flow2", 16.85, -8.25, 690],
	["G_Flow3", 20.0, -5.25, 810],
	["G_Flow4", 22.9, -2.2, 930],
	["G_Flow5", 25.9, 0.8, 1050],
	["H_Start", 30.65, 0.0, 1170],
	["H_Flow1", 34.1, 2.65, 1650],
	["H_Foam1", 36.0, 5.25, 1740],
	["H_Flow2", 38.45, 7.7, 1830],
	["H_Flow3", 41.35, 5.0, 1920],
	["H_Foam2", 44.25, 2.3, 2010],
	["H_Flow4", 47.1, -0.4, 2100],
	["H_EndFixed", 51.5, 0.0, 2190],
]
const Metrics := preload("res://tests/liquid_fit.gd")
var record_gaps := OS.get_environment("COFFEE_GAPS") == "1"
var launch_edges: Array[PackedVector2Array] = []
var gaps := ["# 斜坡动态间距", "", "标准实跑起跳帧的源平台到实际落地帧的目标平台，世界 XZ 投影最小间距（米，未加缓冲）。源平台保留当时的泡沫缩放。", "", "| 目标 | 起跳帧 | 落地帧 | 旧轮廓 | 新轮廓 |","|---|---:|---:|---:|---:|"]

var player: Player
var slope: Node3D
var tick := 0
var step := 0
var airborne := false
var start := Vector3.ZERO
var takeoff := 0
var info := ""
var offset := int(OS.get_environment("SHIFT"))
var group := int(OS.get_environment("SHIFT_GROUP"))
var extra_wait := 720 * int(OS.get_environment("WAIT_CYCLES"))
var checkpoint := int(OS.get_environment("CHECKPOINT"))
var deaths := 0
var actions := ["move_forward", "move_back", "move_right", "move_left", "jump"]


var external_main: Node3D
var external_run := false

var route := ROUTE.duplicate()
var detour := OS.get_environment("OUT_ROUTE")
const G_PATH := [
	["Side4_1",13.75,-0.85,570],["Side4_2",16.85,2.05,690],
	["Side4_3",20.0,4.8,810],["Side4_4",23.35,2.95,930]]
const H_PATH := [
	["Side5_1",34.1,-2.85,1650],["Side5_2",36.45,-5.45,1740],
	["Side5_3",39.6,-8.0,1830],["Side5_4",42.7,-5.5,1920],
	["Side5_5",45.85,-3.05,2010],["H_EndFixed",51.3,-1.6,2100]]

func _ready() -> void:
	if detour in ["4","all"]:
		route = route.slice(0,3) + G_PATH + route.slice(7)
	if detour in ["5","all"]:
		route = route.slice(0,9) + H_PATH
	var main := external_main
	if not main:
		main = preload("res://scenes/main.tscn").instantiate()
		add_child(main)
	slope = main.get_node("SlopeLevel")
	player = main.get_node("FlatLevel/Player")
	if not external_run:
		player.position = Vector3(77, 0.55, 0)
	if checkpoint:
		player.position = slope.get_node("Checkpoints/Checkpoint%d/Spawn" % (checkpoint - 1)).position
		tick = -50
		deaths = 1
		if checkpoint == 2:
			step = 9
	player.died.connect(func(reason: String) -> void: print("death ", tick," ",player.position, reason))


func _steer(diff: Vector2, flying: bool) -> void:
	var speed := player.get_active_speed()
	if diff.length() < maxf(0.045, speed * speed / (30.0 if flying else 60.0)):
		return
	var dir := diff.normalized()
	Input.action_press(actions[0 if dir.x > 0 else 1], absf(dir.x))
	Input.action_press(actions[2 if dir.y > 0 else 3], absf(dir.y))


func _x(s: float) -> float:
	return 80 + minf(s,12)*cos(deg_to_rad(10)) + clampf(s-12,0,18)*cos(deg_to_rad(20)) + clampf(s-30,0,20)*cos(deg_to_rad(30)) + maxf(s-50,0)


func _physics_process(_delta: float) -> void:
	tick += 1
	for action in actions:
		Input.action_release(action)
	if tick < 0:
		return
	if tick == 0:
		if slope.get_active_checkpoint_index() != checkpoint - 1:
			print("FAIL missing checkpoint")
			get_tree().quit(1)
			return
		player.die("checkpoint replay")
		await player.respawned
		tick = 1440 if checkpoint == 2 else 0
		return
	if player.recovering():
		return
	var pad := player.get_current_coffee_surface() as CoffeePuddle
	if player.death_count != deaths or tick > 2500 + extra_wait:
		print("FAIL ", step, " ", tick, " ",info)
		get_tree().quit(1)
		return
	if step == route.size():
		if tick - takeoff > 245:
			var ok: bool = pad == slope.get_node("H_EndFixed") and slope.get_active_checkpoint_index() == 1
			ok = ok and player.game_phase.stage == player.game_phase.Stage.RETURN and is_equal_approx(player.gravity, 5.4)
			print("PASS" if ok else "FAIL", " shift=",offset," cp=",checkpoint)
			get_tree().quit(int(not ok))
		return
	var row: Array = route[step]
	var target := (slope.get_node("../OutboundBranches/"+row[0]) if row[0].begins_with("Side") else slope.get_node(row[0])) as CoffeePuddle
	var margin := 24 if step < 4 else (14 if step < 9 else 9)
	var launch: int = row[3] + extra_wait + (clampi(offset, -margin, margin) if group == 0 or step % 3 + 1 == group else 0)
	var pos := Vector2(player.position.x, player.position.z)
	if airborne and tick == takeoff + 1:
		if player.is_on_floor() or player.caffeine_meter.get_caffeine() > 0.0:
			print("FAIL jump ", step)
			get_tree().quit(1)
			return
	if airborne and player.is_on_floor():
		print(step+1, " ", info, " land=",tick," ",player.position, " dy=%.2f air=%.3f " % [player.position.y-start.y,(tick-takeoff)/60.0], pad.name if pad else "-", " center=",target.position)
		if pad != target:
			get_tree().quit(1)
			return
		if record_gaps:
			var line := "| %s | %d | %d |" % [target.name,takeoff,tick]
			for i in 2:
				var edge := Metrics.projected(target,i == 0)
				var from := launch_edges[i]
				line += " %.2f |" % minf(Metrics.gap(from,edge),Metrics.gap(edge,from))
			gaps.append(line)
			if step == route.size()-1:
				var file := FileAccess.open("res://docs/out_slope_gaps.md" if detour != "" else "res://docs/model_slope_gaps.md", FileAccess.WRITE)
				file.store_line("\n".join(gaps))
		step += 1
		airborne = false
		return
	if tick < launch-6:
		var center := Vector2(_x(1.4),0) if step == 0 else Vector2(_x(30.65),0)
		if step != 0 and step != 9 and pad:
			center = Vector2(pad.position.x,pad.position.z)
		_steer(center-pos, false)
		return
	# Input.action_press 的跳跃边沿在下一物理帧被读取。
	if tick == launch-1:
		Input.action_press("jump")
	if tick == launch:
		if not pad or (step > 0 and pad.name != route[step - 1][0]):
			print("FAIL no source ", step," ",player.position," ",player.game_phase.stage_name())
			get_tree().quit(1)
			return
		if record_gaps:
			launch_edges.assign([Metrics.projected(pad,true),Metrics.projected(pad,false)])
		start = player.position
		takeoff = tick
		info = "%d %s p=%s src=%s v=%.2f active=%s carry=%.3f C=%.2f remain=%.2f foam=%.2f target=%s" % [tick,pad.name,start,pad.position,pad.get_flow_velocity().length(),player.get_active_velocity(),player.get_ride_velocity().x,player.caffeine_meter.get_caffeine(),pad.get_remaining_distance(),pad.get_remaining_time() if pad is CoffeeFoam else 0.0,target.position]
		airborne = true
	var aim := Vector2(_x(row[1]),row[2])
	var flight := 0.94 if step == 0 or step == 9 else 0.68
	var carry := player.get_carry_velocity().x
	aim.x -= carry * maxf(0, flight - (tick-launch)/60.0)
	_steer(aim-pos, airborne)

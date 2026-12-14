extends Node3D

const FLOATING := preload("res://scenes/coffee/floating_coffee.tscn")
## 每行依次为原咖啡 ID、目标世界 X/Y/Z、检查点序号（0 为普通）、建议咖啡因。
const ROUTE := [
	[&"H_Flow4", Vector3(124, -14.9, 4), 0, 66],
	[&"H_Flow3", Vector3(119, -13.4, -3), 0, 67],
	[&"H_Flow2", Vector3(112, -9.2, 3), 0, 89],
	[&"H_Flow1", Vector3(104, -5.8, -3), 0, 84],
	[&"G_Flow5", Vector3(96, -2.8, 3), 1, 76],
	[&"G_Flow4", Vector3(88, 0, -3), 0, 83],
	[&"G_Flow3", Vector3(80, 1.5, 3), 2, 65],
	[&"H_Foam2", Vector3(72, 3.1, -2), 0, 63],
	[&"F_Flow2", Vector3(64, 4, 4), 0, 66],
	[&"E3_Finish", Vector3(55, 5, -3), 3, 69],
	[&"D4_Checkpoint", Vector3(45, 6.5, 4), 0, 78],
	[&"D2_Foam3", Vector3(36, 5, -3), 0, 76],
	[&"C2", Vector3(29, 3, 2), 4, 31],
	[&"B3", Vector3(22, 5.5, -4), 0, 70],
	[&"A4", Vector3(15, 4, 3), 0, 64],
	[&"A2", Vector3(8, 6, -4), 0, 73],
	[&"A0_Spawn", Vector3(2, 6.5, 0), 5, 52],
]
# 支线使用原先分散在地图外沿的备用落点。每行依次是源 ID、世界坐标、运动振幅（可选）。
const BRANCHES := [
	{"id": &"sunrise", "entry": &"H_Flow4", "merge": &"H_Flow2", "tier": 0, "pads": [
		[&"F_Start", Vector3(123,-12.9,11)],
		[&"H_Start", Vector3(115,-10.2,14)]]},
	{"id": &"ridge", "entry": &"H_Flow2", "merge": &"G_Flow5", "tier": 1, "pads": [
		[&"G_Flow1", Vector3(106,-6.6,10)],
		[&"G_Flow2", Vector3(104,-3.1,19)],
		[&"F_Lip", Vector3(96,-0.6,16)]]},
	{"id": &"crosswind", "entry": &"G_Flow3", "merge": &"F_Flow2", "tier": 1, "pads": [
		[&"F_Flow1", Vector3(80,3.5,13)],
		[&"B2", Vector3(73,5.6,21), Vector3(1.25,0,0)],
		[&"B1", Vector3(64,6.8,17)]]},
	{"id": &"crema", "entry": &"E3_Finish", "merge": &"D2_Foam3", "tier": 1, "pads": [
		[&"B5_Checkpoint", Vector3(54,7.5,-13)],
		[&"C1_Foam5", Vector3(49,9.6,-22)],
		[&"D1_Foam3", Vector3(41,8.7,-24)],
		[&"E1", Vector3(36,7.6,-17)]]},
	{"id": &"last_roast", "entry": &"B3", "merge": &"A2", "tier": 2, "pads": [
		[&"A3", Vector3(24,8.6,-14)],
		[&"E2_Foam2", Vector3(26,11.6,-24)],
		[&"B4", Vector3(20,10.6,-28)],
		[&"C3_Foam5", Vector3(9,12,-27), Vector3(0,0,1.35)],
		[&"A1", Vector3(8,10,-17.8)]]},
]
## 简单、中等、困难分别相对去程原尺寸的等比倍率。
@export var branch_scales := Vector3(0.65,0.60,0.50)
## 支线横移一个往返周期（秒）。
@export_range(2.0,12.0,0.1) var branch_period := 5.5
const BEAN := preload("res://scenes/coffee/golden_bean.tscn")
var beans := {}

# 旁路泡沫保持各自原始寿命，供逆坡与桌面段尝试不同落点。
const FOAM_ALTERNATIVES := {
	&"H_Foam1": Vector3(101, -8.5, 1),
	&"F_Flow3": Vector3(76, 1.0, 0),
	&"D3_Foam3": Vector3(18, 3.8, 0),
}
const MOTION := {
	&"G_Flow4": Vector3(0, 0.6, 0),
	&"H_Foam2": Vector3(0, 0, 0.55),
	&"D4_Checkpoint": Vector3(0, 0.55, 0.4),
	&"A4": Vector3(0, 0, 0.7),
}

func register_surfaces(surfaces: Array[Node], anchor: CoffeePuddle, destinations: Dictionary = {}) -> void:
	var entries := {}
	for row in ROUTE:
		entries[row[0]] = row
	var detours := {}
	for branch in BRANCHES:
		for row in branch.pads:
			detours[row[0]] = [branch,row]
	var index := 0
	for node in surfaces:
		var pad := node as CoffeePuddle
		if not pad or pad == anchor:
			continue
		var platform := FLOATING.instantiate()
		platform.name = pad.name
		platform.source = pad
		var entry: Array = entries.get(pad.name, [])
		var start := launch_position(pad)
		if destinations.has(pad):
			platform.position = destinations[pad]
		elif entry.is_empty():
			# 备用落点分列路径两侧，保留原地图的纵向分布。
			platform.position = FOAM_ALTERNATIVES.get(pad.name, Vector3(start.x, start.y + 3.0 + index % 4, (-1 if index % 2 else 1) * (19.0 + index % 3)))
			index += 1
		else:
			platform.position = entry[1]
			platform.route_index = entry[2]
			platform.amplitude = MOTION.get(pad.name, Vector3.ZERO)
			platform.minimum_size = Vector2(6, 5) if entry[2] else (Vector2(4.6, 4.2) if pad is CoffeeFoam else Vector2(4, 4))
		if detours.has(pad.name):
			var branch: Dictionary = detours[pad.name][0]
			var row: Array = detours[pad.name][1]
			platform.position = row[1]
			platform.branch_scale = branch_scales[branch.tier]
			if row.size() > 2:
				platform.amplitude = row[2]
				platform.period = branch_period
			if row == branch.pads.back():
				var bean := BEAN.instantiate()
				bean.bean_id = branch.id
				platform.add_child(bean)
				beans[pad] = bean
		add_child(platform)
		if platform.route_index == 5:
			var signpost := Label3D.new()
			signpost.text = "FINISH"
			signpost.position.y = 1.2
			signpost.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			signpost.modulate = Color("ffe6b4")
			signpost.font_size = 64
			signpost.pixel_size = 0.012
			platform.add_child(signpost)
			var marker := MeshInstance3D.new()
			var bar := BoxMesh.new()
			bar.size = Vector3(0.14, 0.02, 3.8)
			marker.mesh = bar
			marker.position.y = 0.028
			var accent := StandardMaterial3D.new()
			accent.albedo_color = Color("f4b56f")
			marker.material_override = accent
			platform.add_child(marker)
			signpost.hide()
			marker.hide()
			platform.set_meta("finish_sign", signpost)
			platform.set_meta("finish_marker", marker)


static func launch_position(pad: CoffeePuddle) -> Vector3:
	var mover := pad.get_node_or_null("CoffeeMover") as CoffeeMover
	return pad.get_parent_node_3d().to_global(mover.start_position) if mover else pad.global_position

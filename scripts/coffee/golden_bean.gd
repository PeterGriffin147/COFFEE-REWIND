extends Area3D

## 可替换为正式咖啡豆场景，使用其首个网格。
@export var model: PackedScene
## 金豆最长边（米）。
@export_range(0.2,1.2,0.05) var length := 0.9
## 视觉悬浮振幅（米），不移动领取判定。
@export_range(0.0, 0.16, 0.01) var bob_height := 0.075
## 每秒绕竖轴旋转的角度。
@export_range(0.0, 180.0, 1.0) var turn_speed := 62.0
## 视觉起伏周期（秒）。
@export_range(0.5, 5.0, 0.1) var bob_period := 2.3
var bean_id: StringName
var _pose := Transform3D.IDENTITY
var _time := 0.0
var _visual := MeshInstance3D.new()


func _ready() -> void:
	var source := model.instantiate()
	var part := source as MeshInstance3D
	if not part:
		part = source.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var visual := _visual
	visual.mesh = part.mesh
	source.free()
	var box := visual.mesh.get_aabb()
	var axis := Basis.from_euler(Vector3(0.3,0.6,1.32)) * (length / box.size[box.size.max_axis_index()])
	visual.transform = Transform3D(axis, -(axis * box.get_center()))
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("ffb019")
	gold.metallic = 0.58
	gold.roughness = 0.24
	gold.emission_enabled = true
	gold.emission = Color("ffac14")
	gold.emission_energy_multiplier = 0.23
	visual.material_override = gold
	_pose = visual.transform
	add_child(visual)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_visual.transform = _pose.rotated(Vector3.UP, deg_to_rad(turn_speed) * _time).translated(
			Vector3.UP * bob_height * sin(_time * TAU / bob_period))


func activate() -> void:
	show()
	monitoring = true


func touching(player: Player) -> bool:
	return visible and overlaps_body(player) and player.is_on_floor() and player.is_on_coffee() and is_visible_in_tree()


func retire() -> void:
	hide()
	monitoring = false

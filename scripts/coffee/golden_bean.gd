extends Area3D

## 可替换为正式咖啡豆场景，使用其首个网格。
@export var model: PackedScene
## 金豆最长边（米）。
@export_range(0.2,1.2,0.05) var length := 0.9
var bean_id: StringName


func _ready() -> void:
	var source := model.instantiate()
	var part := source as MeshInstance3D
	if not part:
		part = source.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var visual := MeshInstance3D.new()
	visual.mesh = part.mesh
	source.free()
	var box := visual.mesh.get_aabb()
	var axis := Basis.from_euler(Vector3(0.3,0.6,1.32)) * (length / box.size[box.size.max_axis_index()])
	visual.transform = Transform3D(axis, -(axis * box.get_center()))
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("ffb019")
	gold.metallic = 0.48
	gold.roughness = 0.32
	gold.emission_enabled = true
	gold.emission = Color("ffac14")
	gold.emission_energy_multiplier = 0.32
	visual.material_override = gold
	add_child(visual)


func activate() -> void:
	show()
	monitoring = true


func touching(player: Player) -> bool:
	return visible and overlaps_body(player) and player.is_on_floor() and player.is_on_coffee() and is_visible_in_tree()


func retire() -> void:
	hide()
	monitoring = false

extends Node3D

const SEEDS := [3, 4, 7]
static var _previous_random_seed := 0

## 每局从通过路线验证的种子中抽取一次。固定选项用于复现指定布局。
@export_enum("Random:0", "A:3", "B:4", "C:7") var shape_seed := 0


func _enter_tree() -> void:
	if shape_seed == 0 and OS.is_debug_build():
		shape_seed = OS.get_environment("COFFEE_SHAPE_SEED").to_int()
	if shape_seed not in SEEDS:
		var choices := SEEDS.duplicate()
		choices.erase(_previous_random_seed)
		shape_seed = choices.pick_random()
		_previous_random_seed = shape_seed
	for level in get_children():
		if level.is_in_group("liquid_visuals"):
			level.set_meta("coffee_shape_seed", shape_seed)

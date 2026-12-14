extends Node

enum Stage { OUTBOUND, TRANSITION, RETURN, COMPLETED }
signal stage_changed(stage: Stage)

## 玩家及坡底固定咖啡。只有脚底实际站在该区域才触发。
@export var player: Player
@export var trigger: CoffeePuddle
## 返程起始重生点（角色中心）。
@export var checkpoint: Marker3D
## 当前场景的漂浮平台容器。
@export var platforms: Node3D
@export var branches: Node3D
## 正式地图的桌面、装饰和演出镜头，独立实验场留空。
@export var environment_motion: Node
## 只用于订阅去程关卡的检查点显示事件。
@export var checkpoint_levels: Array[NodePath] = []
## 独立实验场从低重力开始。
@export var laboratory := false
## 重力转换持续秒数。
@export_range(0.1, 10.0) var duration := 3.0
## 返程玩家重力加速度（m/s²）。
@export_range(0.1, 30.0, 0.1) var return_gravity := 5.4
## 返程掉出世界的最低 Y 坐标（米）。
@export var fall_height := -30.0

const Statistics := preload("res://scripts/systems/run_statistics.gd")
var stats := Statistics.new()

var stage: Stage = Stage.OUTBOUND
var _elapsed := 0.0
var _normal_gravity: float
var _return_index := -1
@onready var _prompt: Label = $Overlay/Prompt
@onready var _feedback := $Overlay/CheckpointSaved


func _ready() -> void:
	process_physics_priority = 1
	player.game_phase = self
	stats.bind_player(player)
	if not laboratory:
		for path in checkpoint_levels:
			_feedback.watch_level(get_node(path))
		_feedback.mark_pending(trigger)
	_normal_gravity = player.gravity
	player.respawned.connect(_on_respawn)
	if branches:
		stats.outbound_total = branches.beans.size()
		stats.return_total = platforms.BRANCHES.size()
		_update_beans()
	if laboratory:
		_enter_return()
		_prompt.hide()


func is_outbound() -> bool:
	return stage == Stage.OUTBOUND


func controls_locked() -> bool:
	return stage in [Stage.TRANSITION, Stage.COMPLETED]


func stage_name() -> String:
	return Stage.keys()[stage]


func _physics_process(delta: float) -> void:
	match stage:
		Stage.OUTBOUND:
			stats.outbound += delta
			if player.recovering():
				return
			if branches:
				_collect(branches.beans)
			if trigger and player.get_current_coffee_surface() == trigger and player.is_on_coffee():
				_begin_transition()
		Stage.TRANSITION:
			_elapsed += delta
			var progress := smoothstep(0.0, duration, _elapsed)
			player.gravity = lerpf(_normal_gravity, return_gravity, progress)
			trigger.set_visual_lift(progress)
			for body in platforms.get_children():
				body.lift(progress)
			if environment_motion:
				environment_motion.transition(_elapsed, duration, progress)
			if _elapsed >= duration - 0.000001:
				_enter_return()
		Stage.RETURN:
			stats.returning += delta
			if environment_motion:
				environment_motion.drift(stats.returning)
			if player.recovering():
				return
			var pad := player.get_current_coffee_surface() as CoffeePuddle
			if not laboratory:
				_collect(platforms.beans)
			if pad and pad.support:
				var support := pad.support
				var index: int = support.route_index
				if index == 5 and player.is_on_coffee():
					stage = Stage.COMPLETED
					stats.frozen = true
					$Overlay/Beans.hide()
					player.clear_motion()
					_prompt.text = "BACK TO THE START"
					_prompt.show()
					for body in platforms.get_children():
						body.set_physics_process(false)
					for foam in get_tree().get_nodes_in_group("coffee_foam"):
						foam.set_physics_process(false)
					stage_changed.emit(stage)
					return
				if index > 0:
					activate_return_checkpoint(index, Transform3D(Basis.IDENTITY, support.home + Vector3.UP * 0.55))
			if player.global_position.y < fall_height:
				player.die("Fell below floating coffee")
			_elapsed += delta
			if _elapsed >= duration:
				_prompt.hide()


func _begin_transition() -> void:
	if environment_motion and not _prepare_anchor():
		return
	stage = Stage.TRANSITION
	if branches:
		for bean in branches.beans.values():
			bean.retire()
			bean.top_level = true
	_prompt.text = "GRAVITY LOST"
	_prompt.show()
	activate_return_checkpoint(0, checkpoint.global_transform)
	for pad in get_tree().get_nodes_in_group("coffee_surface"):
		var mover := pad.get_node_or_null("CoffeeMover") as CoffeeMover
		if mover:
			mover.active = false
	player.clear_motion()
	if environment_motion:
		environment_motion.begin(player)
	platforms.register_surfaces(get_tree().get_nodes_in_group("coffee_surface"), trigger, branches.destinations if branches else {})
	for body in platforms.get_children():
		body.begin_lift()
		if body.route_index > 0 and body.route_index < 5:
			_feedback.register_return(body.route_index, body.coffee)
	for pad in get_tree().get_nodes_in_group("coffee_foam"):
		if pad.support == null:
			pad.begin_reset(true)
	stage_changed.emit(stage)


func _prepare_anchor() -> bool:
	# 沿用实际桌面承重高度。咖啡模型原点比桌面高 8 mm，直接用它会让脚底处在单向面下方。
	var center := trigger.global_position
	var query := PhysicsRayQueryParameters3D.create(center + Vector3.UP, center + Vector3.DOWN, 1)
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		push_error("Missing base under return anchor")
		return false
	var anchor := preload("res://scenes/coffee/floating_coffee.tscn").instantiate()
	anchor.name = "ReturnAnchor"
	anchor.source = trigger
	anchor.position = trigger.to_local(hit.position)
	trigger.add_child(anchor)
	if not anchor.support_anchor(player):
		anchor.queue_free()
		push_error("Could not build return anchor")
		return false
	player.collision_mask |= anchor.SUPPORT_LAYER
	player.platform_floor_layers &= ~anchor.SUPPORT_LAYER
	return true


func _enter_return() -> void:
	stage = Stage.RETURN
	if not laboratory:
		for bean in platforms.beans.values():
			bean.activate()
		_update_beans()
	_elapsed = 0
	activate_return_checkpoint(0, checkpoint.global_transform)
	player.gravity = return_gravity
	player.clear_motion()
	# 支撑层只走自定义 carry，不参与 Godot 自动平台速度。
	player.collision_mask |= 8
	player.platform_floor_layers &= ~8
	_on_respawn()
	if not laboratory:
		# 首次落位时 apply_return_size 会重建模型节点。
		_feedback.refresh_return()
	_prompt.text = "RETURN TO THE START"
	_prompt.show()
	stage_changed.emit(stage)


func activate_return_checkpoint(index: int, point: Transform3D) -> bool:
	if stage not in [Stage.TRANSITION, Stage.RETURN] or index <= _return_index:
		return false
	_return_index = index
	player.set_respawn_point(point)
	if not laboratory:
		_feedback.return_saved(index, trigger)
	return true


func _on_respawn() -> void:
	if stage in [Stage.RETURN, Stage.COMPLETED]:
		for body in platforms.get_children():
			body.reset_platform(player)


func filter_contacts(delta: float) -> void:
	if stage in [Stage.RETURN, Stage.COMPLETED]:
		if trigger and trigger.support:
			trigger.support.filter_contact(player, delta)
		for body in platforms.get_children():
			body.filter_contact(player, delta)


func _unhandled_input(event: InputEvent) -> void:
	if player.recovering() or not OS.is_debug_build() or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F9 and is_outbound():
		player.clear_motion()
		player.global_transform = checkpoint.global_transform
		player.reset_physics_interpolation()
	elif event.keycode == KEY_F10 and not laboratory:
		get_tree().change_scene_to_file("res://scenes/levels/floating_test.tscn")


func _update_beans() -> void:
	$Overlay/Beans.text = "GOLDEN BEANS: %d/%d" % [stats.beans.size(),stats.bean_total]
	$Overlay/Beans.show()


func _collect(rewards: Dictionary) -> void:
	var pad := player.get_current_coffee_surface()
	var bean: Area3D = rewards.get(pad)
	if bean and bean.touching(player) and stats.collect(bean.bean_id, stage):
		bean.retire()
		_update_beans()

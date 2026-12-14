extends Node

var wraps := 0


func _ready() -> void:
	var world := preload("res://scenes/main.tscn").instantiate()
	add_child(world)
	var phase := world.get_node("GamePhase")
	var foam := world.get_node("SlopeLevel/H_Foam2") as CoffeeFoam
	var original := foam.model_instance.mesh
	var mover := foam.get_node("CoffeeMover") as CoffeeMover
	mover.respawned.connect(func() -> void: wraps += 1)
	for frame in 725:
		await get_tree().physics_frame
		assert(foam.model_instance.mesh == original)
		assert(foam.model_instance.is_visible_in_tree() == foam.visible)
	assert(wraps > 0)
	phase.player.position = phase.checkpoint.position
	for frame in 205:
		await get_tree().physics_frame
	assert(phase.stage_name() == "RETURN")
	var support: CollisionShape3D = foam.support.get_node("Support")
	var initial := support.shape
	var full := foam.get_outline()
	var tip := full[0]
	for v in full:
		if v.x > tip.x:
			tip = v
	foam._start_dissolve()
	var samples := 0
	for i in ceili(60*foam.dissolve_duration)+3:
		await get_tree().physics_frame
		if not foam.is_solid():
			break
		assert(foam.model_instance.mesh == original and foam.get_outline() == full)
		assert(support.shape != null)
		var farthest := -INF
		for vertex in support.shape.get_faces():
			farthest = maxf(farthest,vertex.x)
		var edge := tip.x * foam.get_foam_scale()
		assert(absf(farthest-edge-0.20)<0.003)
		assert(is_equal_approx(foam._liquid.global_basis.x.length(),foam.get_foam_scale()))
		samples += 1
	assert(not foam.is_solid() and not foam.model_instance.is_visible_in_tree() and support.shape == null)
	phase.player.die("test")
	await phase.player.recovery_finished
	await get_tree().physics_frame
	assert(foam.is_solid() and foam.visible and support.shape == initial and foam.model_instance.mesh == original)
	print("PASS flow wraps=",wraps," shrinking frames=",samples," expired and restored")
	get_tree().quit()

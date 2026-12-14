extends Node

const MAIN := preload("res://scenes/main.tscn")
const LAB := preload("res://scenes/levels/floating_test.tscn")
var world: Node3D
var player: Player
var phase: Node
var failed := 0
var count := 0
var pending := ""
var transitions := 0


func _physics_process(_delta: float) -> void:
	if pending != "":
		Input.action_press(pending)
		pending = ""


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func check(ok: bool, label: String) -> void:
	count += 1
	if not ok:
		failed += 1
	print("PASS " if ok else "FAIL ", label)


func load_world(scene: PackedScene) -> void:
	if world:
		world.free()
	world = scene.instantiate()
	add_child(world)
	phase = world.get_node("GamePhase")
	player = phase.player
	await frames(20)


func _ready() -> void:
	await load_world(MAIN)
	await transition()
	await load_world(MAIN)
	check(phase.is_outbound() and player.gravity == 18 and world.get_node("SlopeLevel/F_Flow1/CoffeeMover").active, "new game")
	var key := InputEventKey.new()
	key.keycode = KEY_F9
	key.pressed = true
	Input.parse_input_event(key)
	await frames(30)
	check(phase.controls_locked(), "debug F9")
	await load_world(LAB)
	await support()
	await jumps()
	print("CHECKS=",count," FAILURES=",failed)
	get_tree().quit(int(failed > 0))


func transition() -> void:
	phase.stage_changed.connect(func(stage: int) -> void:
		if stage == phase.Stage.TRANSITION:
			transitions += 1)
	var mover := world.get_node("SlopeLevel/F_Flow1/CoffeeMover") as CoffeeMover
	var foam := world.get_node("SlopeLevel/H_Foam2") as CoffeeFoam
	var flowing := mover.get_parent() as CoffeePuddle
	var old_origin := flowing.global_position
	foam._expire()
	check(not foam._liquid.is_visible_in_tree(), "expired model hidden")
	player.position = Vector3(130,-14,0)
	await frames(10)
	check(flowing.global_position.distance_to(old_origin) > 0.01 and flowing._liquid.global_position.is_equal_approx(flowing.to_global(Vector3.UP * flowing.thickness)), "flow model follows slope")
	var originals := get_tree().get_nodes_in_group("coffee_surface")
	check(phase.is_outbound() and not player.is_on_floor(), "no airborne trigger")
	for i in 60:
		await frames(1)
		if phase.controls_locked():
			break
	var anchor := player.position
	check(phase.platforms.get_child_count() == originals.size() - 1 and get_tree().get_nodes_in_group("coffee_surface") == [phase.trigger], "only anchor active during lift")
	var lift_start := foam.global_position
	check(phase.controls_locked() and player.is_on_coffee() and phase.get_node("Overlay/Prompt").text == "GRAVITY LOST", "trigger " + phase.stage_name())
	Input.action_press("move_forward")
	pending = "jump"
	await frames(90)
	Input.action_release("jump")
	check(foam._liquid.is_visible_in_tree() and absf(foam._liquid.scale.y - (foam.thickness + foam.visuals.drop_depth * foam.visuals.return_depth_multiplier) * 0.5) < 0.002, "mid lift model")
	check(absf(player.gravity - 11.7) < 0.02 and foam.global_position.distance_to(lift_start)>0.1, "mid gravity %.3f" % player.gravity)
	await frames(90)
	Input.action_release("move_forward")
	check(phase.stage == phase.Stage.RETURN and player.position.distance_to(anchor)<0.01 and player.death_count==0 and is_equal_approx(player.gravity,5.4), "180 frames control lock " + phase.stage_name())
	check(phase.get_node("Overlay/Prompt").text=="RETURN TO THE START" and phase.get_node("Overlay/Prompt").visible,"return objective")
	var restored := get_tree().get_nodes_in_group("coffee_surface")
	var matched := restored.size() == originals.size()
	for pad in originals:
		matched = matched and restored.has(pad)
		if pad != phase.trigger:
			matched = matched and pad.support != null and pad.support.coffee == pad
	check(matched, "all surface identities returned")
	check(foam.is_solid() and foam.visible and foam.is_in_group("coffee_surface") and foam.support != null and foam.global_position.distance_to(phase.platforms.get_node("H_Foam2").home)<0.01, "recovered and moved foam")
	await frames(250)
	check(not mover.active and transitions==1, "stopped cycle + once")
	var first := world.get_node("FloatingPlatforms/H_Flow4")
	# 从固定终点实际跳回第一块漂浮平台，保留游戏输入与加速度。
	Input.action_press("move_back")
	Input.action_press("move_right", 0.6)
	await frames(18)
	pending = "jump"
	await frames(2)
	Input.action_release("jump")
	for i in 180:
		if player.position.z > first.home.z - 0.8:
			Input.action_release("move_right")
		if player.position.x < first.home.x + 0.8:
			Input.action_release("move_back")
		await frames(1)
		if player.is_on_floor():
			break
	Input.action_release("move_back")
	Input.action_release("move_right")
	check(player.get_current_coffee_surface()==first.coffee and player.is_on_floor(), "converted support " + str(player.position))
	foam._start_dissolve()
	await frames(30)
	check(foam.scale.x < 1.0 and is_equal_approx(foam._liquid.global_basis.x.length(),foam.get_foam_scale()), "model shrinks with floating foam")
	player.die("return")
	await player.respawned
	check(foam._liquid.is_visible_in_tree() and is_equal_approx(foam._liquid.global_basis.x.length(),1.0) and is_equal_approx(foam._liquid.scale.y,foam.visuals.drop_depth * foam.visuals.return_depth_multiplier), "death restores full visual")
	check(player.velocity.is_zero_approx() and player.caffeine_meter.get_caffeine()==0 and player.position.distance_to(phase.checkpoint.position)<0.001, "death clear")
	await player.recovery_finished
	await frames(30)
	pending = "respawn"
	await frames(2)
	Input.action_release("respawn")
	await player.recovery_finished
	check(player.death_count==1 and player.velocity.is_zero_approx() and player.caffeine_meter.get_caffeine()==0 and phase.stage==phase.Stage.RETURN and is_equal_approx(player.gravity,5.4), "R retains gravity and clears")
	await frames(60)
	check(transitions == 1 and not mover.active and player.is_on_coffee(), "no replay")
	check(phase.activate_return_checkpoint(1, Transform3D(Basis.IDENTITY,first.home + Vector3.UP*0.6)) and not phase.activate_return_checkpoint(0,phase.checkpoint.global_transform), "independent return index")
	player.respawn()
	await frames(30)
	check(player.get_current_coffee_surface() == first.coffee, "return to smaller x")


func place(point: Vector3) -> void:
	if player.recovering():
		await player.recovery_finished
	player.respawn()
	player.position = point
	await frames(20)


func support() -> void:
	var pads := world.get_node("Platforms")
	var start := pads.get_node("Start")
	check(player.is_on_floor() and player.is_on_coffee(), "real start floor "+str(player.position))
	await place(Vector3(4.19,0.6,0))
	check(player.is_in_coffee_buffer(), "0.19 m supported "+str(player.position))
	await place(Vector3(4.21,0.6,0))
	check(not player.is_on_floor() and player.position.y<0.5,"0.21 m falls "+str(player.position))
	player.respawn()
	player.position = Vector3(4.4,0.25,0)
	Input.action_press("move_back")
	await frames(18)
	Input.action_release("move_back")
	check(not player.is_on_floor() and not player.is_on_coffee() and player.position.x<4,"side entry below top "+str(player.position))
	await place(Vector3(0,-0.1,0))
	check(not player.is_on_floor() and not player.is_on_coffee(),"underneath")
	await frames(190)
	check(player.is_on_floor() and player.get_current_coffee_surface()==start.coffee and player.death_count==1,"fall respawn")
	for pad in [pads.get_node("Cross"),pads.get_node("Lift")]:
		await place(pad.home+Vector3.UP*0.6)
		var stable := true
		var relative: Vector3 = player.position-pad.position
		var error := 0.0
		player.caffeine_meter.clear()
		for i in 360:
			await frames(1)
			stable = stable and player.is_on_floor() and player.get_current_coffee_surface()==pad.coffee
			error = maxf(error,relative.distance_to(player.position-pad.position))
		check(stable and error<0.05 and player.caffeine_meter.is_full(),"%s follow error %.5f stable=%s" % [pad.name,error,stable])
		var v: Vector3 = pad.get_velocity()
		pending = "jump"
		await frames(2)
		Input.action_release("jump")
		check(not player.is_on_floor() and player.caffeine_meter.get_caffeine()==0 and absf(player.velocity.z-v.z)<0.05 and absf(player.velocity.y-8-v.y)<0.06,"inherit "+str(player.velocity)+" from "+str(v))
	var foam := pads.get_node("Foam")
	await place(foam.home + Vector3.UP*3)
	check(foam.coffee.state==CoffeeFoam.State.IDLE,"air over foam")
	await place(foam.home + Vector3.UP*0.53)
	await frames(80)
	var r: float = foam.coffee.scale.x*2
	var edge: Vector3 = foam.position + Vector3.RIGHT*r
	var space := world.get_world_3d().direct_space_state
	for distance in [0.19,0.21]:
		var point: Vector3 = edge + Vector3.RIGHT * distance
		var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP,point-Vector3.UP,8)
		check(space.intersect_ray(ray).is_empty() == (distance>0.2), "foam ray %.2f" % distance)
	check(r<1.3 and r>0.6 and player.is_on_floor() and absf(foam.coffee.distance_to_edge_global(edge+Vector3.RIGHT*0.19)-0.19)<0.002,"shrink r="+str(r))
	await frames(100)
	check(not player.is_on_floor() and not foam.coffee.is_solid() and foam.get_node("Support").shape==null and player.position.y<1.5, "foam falls "+str(player.position))
	player.respawn()
	await frames(2)
	check(foam.coffee.is_solid() and foam.get_node("Support").shape!=null and foam.coffee.scale.x==1,"restored")
	await place(foam.home + Vector3(1.4,0.53,0))
	await frames(90)
	check(not player.is_on_floor() and foam.coffee.is_solid() and player.position.y<1.4, "shrinking edge drops rider before expiry")


func jumps() -> void:
	var runway := preload("res://scenes/coffee/floating_coffee.tscn").instantiate()
	runway.position = Vector3(10,0,35)
	runway.size = Vector2(40,6)
	world.get_node("Platforms").add_child(runway)
	runway.reset_platform(player)
	for c in [0,25,50,75,100]:
		await attempt(runway,c,true)
		for label in ["Gap3","Gap5","Gap8","Gap10","Gap12","Up1","Up2","Up3","Up4","Up5","Down2"]:
			await attempt(world.get_node("Platforms/"+label),c,false)


func attempt(target: Node3D, charge: int, measure: bool) -> void:
	await place(Vector3(2.075,0.56,target.position.z))
	Input.action_press("move_forward")
	await frames(26)
	pending = "jump"
	await frames(1)
	player.caffeine_meter.set_caffeine(charge)
	var origin := player.position
	var peak := 0.0
	await frames(1)
	Input.action_release("jump")
	var vy := player.velocity.y
	var valid := not player.is_on_floor() and absf(vy-4-0.04*charge)<0.001 and player.caffeine_meter.get_caffeine()==0 and absf(origin.x-3.95)<0.04
	var ticks := 1
	while ticks < 230 and not player.is_on_floor() and player.position.y > -4:
		if not measure and player.position.x > target.position.x - 0.8:
			Input.action_release("move_forward")
		peak = maxf(peak,player.position.y-origin.y)
		await frames(1)
		ticks += 1
	Input.action_release("move_forward")
	var hit: bool = player.get_current_coffee_surface()==target.coffee
	if measure:
		print("ARC ",charge," vy=%.3f peak=%.4f range=%.4f air=%.4f" % [vy,peak,player.position.x-origin.x,ticks/60.0])
		check(valid and hit,"runway "+str(charge)+" origin="+str(origin))
	else:
		print("TRY ",charge," ",target.name," ",hit," ", player.position)
		if not valid:
			check(false,"invalid takeoff "+str(origin))
		var thresholds := {"Gap3":0,"Gap5":0,"Gap8":25,"Gap10":50,"Gap12":75,
			"Up1":0,"Up2":25,"Up3":50,"Up4":75,"Up5":100,"Down2":0}
		check(hit == (charge >= thresholds[str(target.name)]),"arc %d %s" % [charge,target.name])

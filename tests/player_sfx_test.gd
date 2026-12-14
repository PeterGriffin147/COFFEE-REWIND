extends Node

## 加 -- --check-mix 并按实时速度运行可核对实际混音波形。
const OUTPUT := preload("res://tests/sfx_output.gd")

var shell := preload("res://scenes/ui/main_menu.tscn").instantiate()
var player: Player
var jump: AudioStreamPlayer
var land: AudioStreamPlayer
var capture := AudioEffectCapture.new()
var jump_ids := {}
var land_ids := {}


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
		if jump.playing:
			jump_ids[jump.get_stream_playback().get_instance_id()] = true
		if land.playing:
			land_ids[land.get_stream_playback().get_instance_id()] = true


func _ready() -> void:
	var bus := AudioServer.get_bus_index(&"SFX")
	assert(bus > 0 and AudioServer.get_bus_send(bus) == &"Master")
	var realtime := OS.get_cmdline_user_args().has("--check-mix")
	capture.buffer_length = 1.2
	AudioServer.add_bus_effect(bus, capture)
	shell.settings_path = "user://sfx_test.cfg"
	add_child(shell)
	shell.start_game()
	player = shell.phase.player
	jump = player.get_node("PlayerSfx/Jump")
	land = player.get_node("PlayerSfx/Land")
	assert(jump.bus == &"SFX" and land.bus == &"SFX")
	assert(not jump.stream.loop and not land.stream.loop)
	await _frames(30)
	assert(player.is_on_coffee() and jump_ids.is_empty() and land_ids.is_empty())
	shell.pause_run()
	shell.show_settings()
	for child in shell.stack.get_children():
		if child is HSlider and child.max_value == 1.0:
			child.value = 0.4
	assert(is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.4))
	shell.resume()

	for i in 3:
		capture.clear_buffer()
		Input.action_press("jump")
		await _frames(1)
		player.caffeine_meter.set_caffeine(i * 50.0)
		await _frames(1)
		assert(jump.playing and player.caffeine_meter.get_caffeine() == 0)
		assert(is_equal_approx(jump.pitch_scale, 0.9 + i * 0.15))
		assert(is_equal_approx(jump.volume_db, -10.0 + i * 3.0))
		if i == 1:
			await _frames(5)
			shell.pause_run()
			await _frames(6)
			assert(jump.stream_paused)
			shell.resume()
			assert(not jump.stream_paused)
		if i == 2:
			Input.action_release("jump")
			await _frames(8)
			Input.action_press("jump")
		await _frames(12)
		var jump_peak := OUTPUT.peak_level(capture)
		if realtime:
			assert(jump_peak > 0.01)
		for tick in 60:
			if player.is_on_floor():
				break
			await _frames(1)
		assert(player.is_on_coffee() and land.playing)
		await _frames(28)
		Input.action_release("jump")
		var land_peak := OUTPUT.peak_level(capture)
		if realtime:
			assert(land_peak > 0.01)
		print("SFX charge=", i * 50, " pitch=", jump.pitch_scale, " db=", jump.volume_db,
			" land_db=", land.volume_db, " peaks=", Vector2(jump_peak, land_peak))
		assert(jump_ids.size() == i + 1 and land_ids.size() == i + 1)

	# 不经跳跃的高速下落也只播一次，重落地音量应封顶。
	player.global_position += Vector3.UP * 4.0
	await _frames(43)
	assert(player.is_on_coffee() and land_ids.size() == 4)
	assert(is_equal_approx(land.pitch_scale, 0.86) and is_equal_approx(land.volume_db, -5.0))
	Input.action_press("jump")
	await _frames(2)
	Input.action_release("jump")
	assert(jump.playing)
	Input.action_press("respawn")
	await _frames(2)
	Input.action_release("respawn")
	assert(player.recovering() and not jump.playing and not land.playing)
	await _frames(60)
	assert(player.is_on_coffee() and land_ids.size() == 4)
	player.global_position = Vector3(7, 2, 6)
	await _frames(30)
	assert(player.recovering() and player.death_count == 1)
	Input.action_press("jump")
	await _frames(72)
	Input.action_release("jump")
	assert(player.is_on_coffee() and jump_ids.size() == 4 and land_ids.size() == 4)
	Input.action_press("jump")
	await _frames(2)
	Input.action_release("jump")
	assert(jump.playing)
	shell.start_game()
	await get_tree().process_frame
	await get_tree().process_frame
	assert(not is_instance_valid(jump) and not is_instance_valid(land))
	assert(not shell.phase.player.get_node("PlayerSfx/Jump").playing)
	assert(not shell.phase.player.get_node("PlayerSfx/Land").playing)
	AudioServer.remove_bus_effect(bus, 0)
	await OUTPUT.verify_silence(get_tree())
	print("PASS SFX input, pause, death, restart, new game, Master, realtime=", realtime)
	get_tree().quit()

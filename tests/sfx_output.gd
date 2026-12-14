extends RefCounted

## Tests can finish several hundred physics ticks ahead of the audio mixer.
## Release the fixture first so the last jumping/landing voices can shut down.
static func unload_fixture(test: Node) -> void:
	for child in test.get_children():
		child.queue_free()
	await test.get_tree().process_frame
	await verify_silence(test.get_tree())


static func peak_level(effect: AudioEffectCapture) -> float:
	var peak := 0.0
	for sample in effect.get_buffer(effect.get_frames_available()):
		peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
	return peak


## 快进不改变音频线程的速率。跳过正在混音的缓冲块，再检查 0.2 秒实际输出。
static func verify_silence(tree: SceneTree) -> void:
	var bus := AudioServer.get_bus_index(&"SFX")
	var output := AudioEffectCapture.new()
	output.buffer_length = 0.5
	var index := AudioServer.get_bus_effect_count(bus)
	AudioServer.add_bus_effect(bus, output)
	var deadline := Time.get_ticks_msec() + 1500
	while output.get_frames_available() < AudioServer.get_mix_rate() * 0.26:
		if Time.get_ticks_msec() >= deadline:
			push_error("SFX mixer timeout")
			tree.quit(1)
			return
		OS.delay_msec(4)
		await tree.process_frame
	output.get_buffer(int(AudioServer.get_mix_rate() * 0.06))
	assert(is_zero_approx(peak_level(output)), "SFX leaked past scene change")
	AudioServer.remove_bus_effect(bus, index)

extends Node

## 全屏 / 窗口模式测试（需要真实窗口，不能 --headless）。
## 阶段一（默认）：切换、尺寸恢复、F11、设置界面同步、写盘。
## 阶段二（DISPLAY_TEST_PHASE=verify）：重启后是否自动应用保存的全屏设置。

const MENU := preload("res://scenes/ui/main_menu.tscn")

var shell: Node
var _checks := 0
var _failures := 0


func _ready() -> void:
	shell = MENU.instantiate()
	shell.settings_path = "user://display_test.cfg"
	add_child(shell)
	await _frames(8)
	var phase := OS.get_environment("DISPLAY_TEST_PHASE")
	if phase == "verify":
		await _verify_restart()
	else:
		await _run_suite()
	print("---")
	print("CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("RESULT=%s" % ("PASS" if _failures == 0 else "FAIL"))
	await _frames(2)
	get_tree().quit(0 if _failures == 0 else 1)


func _run_suite() -> void:
	print("=== DISPLAY TEST ===")
	print("server=%s" % DisplayServer.get_name())

	# 统一从窗口模式 1280x720 开始
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	await _frames(20)
	var start_mode := DisplayServer.window_get_mode()
	var start_size := DisplayServer.window_get_size()
	_check(
		"1. 起始为窗口模式 1280x720",
		start_mode == DisplayServer.WINDOW_MODE_WINDOWED and start_size == Vector2i(1280, 720),
		"mode=%d size=%s" % [start_mode, start_size]
	)

	# 设置界面切到全屏
	var ok_full: bool = shell.display.apply(true)
	await _frames(20)
	var full_mode := DisplayServer.window_get_mode()
	var full_size := DisplayServer.window_get_size()
	_check(
		"2. 设置切全屏立即生效",
		ok_full and full_mode == DisplayServer.WINDOW_MODE_FULLSCREEN,
		"apply=%s mode=%d size=%s" % [str(ok_full), full_mode, full_size]
	)

	# 切回窗口模式，恢复尺寸
	var ok_win: bool = shell.display.apply(false)
	await _frames(20)
	var back_mode := DisplayServer.window_get_mode()
	var back_size := DisplayServer.window_get_size()
	var back_pos := DisplayServer.window_get_position()
	_check(
		"3. 切回窗口模式并恢复尺寸/位置",
		ok_win and back_mode == DisplayServer.WINDOW_MODE_WINDOWED
			and back_size == Vector2i(1280, 720) and back_pos.x >= 0 and back_pos.y >= 0,
		"mode=%d size=%s pos=%s" % [back_mode, back_size, back_pos]
	)

	# F11 切换
	await _press_f11()
	var f11_mode := DisplayServer.window_get_mode()
	var saved_full: bool = shell.config.get_value("display", "fullscreen", false)
	_check(
		"4. F11 进入全屏并写盘",
		f11_mode == DisplayServer.WINDOW_MODE_FULLSCREEN and saved_full,
		"mode=%d config.fullscreen=%s" % [f11_mode, str(saved_full)]
	)

	await _press_f11()
	var f11_back := DisplayServer.window_get_mode()
	var saved_win: bool = shell.config.get_value("display", "fullscreen", true)
	_check(
		"5. 再按 F11 回到窗口模式并写盘",
		f11_back == DisplayServer.WINDOW_MODE_WINDOWED and not saved_win,
		"mode=%d config.fullscreen=%s" % [f11_back, str(saved_win)]
	)

	# 长按：echo 事件不应重复切换
	var before_echo := DisplayServer.window_get_mode()
	var echo := InputEventKey.new()
	echo.keycode = KEY_F11
	echo.physical_keycode = KEY_F11
	echo.pressed = true
	echo.echo = true
	Input.parse_input_event(echo)
	await _frames(10)
	_check(
		"6. 长按 F11（echo）不会反复切换",
		DisplayServer.window_get_mode() == before_echo,
		"before=%d after=%d" % [before_echo, DisplayServer.window_get_mode()]
	)

	# 设置界面选项与实际状态一致
	shell.show_settings()
	await _frames(6)
	var option: OptionButton = shell._mode_option
	var option_ok := option != null and option.selected == 0 and option.item_count == 2
	_check(
		"7. 设置界面显示 Windowed / Fullscreen 且状态正确",
		option_ok,
		"items=%d selected=%d" % [option.item_count if option else -1, option.selected if option else -1]
	)

	# 通过设置界面选项切换
	if option != null:
		option.select(1)
		option.item_selected.emit(1)
	await _frames(20)
	var ui_mode := DisplayServer.window_get_mode()
	_check(
		"8. 设置界面选择 Fullscreen 生效且界面同步",
		ui_mode == DisplayServer.WINDOW_MODE_FULLSCREEN and option.selected == 1,
		"mode=%d selected=%d note=\"%s\"" % [ui_mode, option.selected, shell._mode_note.text.substr(0, 24)]
	)

	# 暂停菜单里也能用 F11：进入世界 → 暂停 → F11
	shell.start_game()
	await _frames(20)
	shell.pause_run()
	await _frames(6)
	await _press_f11()
	var pause_mode := DisplayServer.window_get_mode()
	_check(
		"9. 暂停菜单中 F11 可用",
		pause_mode == DisplayServer.WINDOW_MODE_WINDOWED,
		"暂停后按 F11 mode=%d" % pause_mode
	)

	# 结算界面：直接进入 results 页再按 F11
	shell.show_results()
	await _frames(6)
	await _press_f11()
	var results_mode := DisplayServer.window_get_mode()
	_check(
		"10. 结算界面 F11 可用",
		results_mode == DisplayServer.WINDOW_MODE_FULLSCREEN,
		"结算页按 F11 mode=%d" % results_mode
	)

	# 留给 verify 阶段：保持全屏并写盘
	shell._save()
	await _frames(4)
	print("SAVED fullscreen=%s" % str(shell.config.get_value("display", "fullscreen", false)))


func _verify_restart() -> void:
	print("=== RESTART VERIFY ===")
	var saved: bool = shell.config.get_value("display", "fullscreen", false)
	var mode := DisplayServer.window_get_mode()
	_check(
		"11. 重启后自动应用上次保存的全屏设置",
		saved and mode == DisplayServer.WINDOW_MODE_FULLSCREEN,
		"saved=%s mode=%d" % [str(saved), mode]
	)
	# 复位，避免影响后续手动运行
	shell.display.apply(false)
	shell._save()
	await _frames(10)


func _press_f11() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_F11
	event.physical_keycode = KEY_F11
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(12)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _check(label: String, passed: bool, detail: String) -> void:
	_checks += 1
	if passed:
		print("PASS  %s  [%s]" % [label, detail])
	else:
		_failures += 1
		print("FAIL  %s  [%s]" % [label, detail])

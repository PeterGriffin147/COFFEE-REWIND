extends Node

const CAFE := preload("res://scripts/ui/cafe_theme.gd")
const WORLD := preload("res://scenes/main.tscn")
const RESULTS := preload("res://scenes/ui/results.tscn")
var settings_path := "user://settings.cfg"
var config := ConfigFile.new()
var world: Node3D
var phase: Node
var page := ""
var invert := false
var sensitivity := 0.0025
var volume := 1.0
var panel: PanelContainer
var stack: VBoxContainer
var scroll: ScrollContainer
@onready var screen: Control = $Overlay/Screen
@onready var display: DisplayManager = $DisplayManager

var _mode_option: OptionButton
var _mode_note: Label
## 启动应用完成前不做状态回读，避免把「尚未应用」的全屏设置误判成窗口模式并写回配置。
var _display_ready := false

func _ready() -> void:
	screen.theme = CAFE.menu_theme()
	config.load(settings_path)
	sensitivity = clampf(float(config.get_value("input", "sensitivity", sensitivity)), 0.0005, 0.009)
	invert = bool(config.get_value("input", "invert", false))
	volume = clampf(float(config.get_value("audio", "volume", 1.0)), 0, 1)
	_apply_settings()
	display.mode_changed.connect(_on_display_mode_changed)
	display.fullscreen = bool(config.get_value("display", "fullscreen", false))
	# 网页版不在加载时强制全屏：必须由用户操作触发。
	if not OS.has_feature("web"):
		_apply_saved_display.call_deferred()
	else:
		display.fullscreen = false
		_display_ready = true
	show_menu()


## 启动时应用保存的窗口模式：必须等窗口真正创建后再调用，
## 否则 DisplayServer.window_set_mode() 会被忽略（表现为「设置了全屏但没生效」）。
func _apply_saved_display() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if display.fullscreen:
		display.apply(true)
	_display_ready = true


func _process(_delta: float) -> void:
	# 外部改变窗口模式（Alt+Tab、浏览器退出全屏）时同步状态与设置界面。
	if _display_ready:
		display.sync()


func _on_display_mode_changed(fullscreen: bool) -> void:
	_save()
	if is_instance_valid(_mode_option):
		_mode_option.selected = 1 if fullscreen else 0
	if is_instance_valid(_mode_note):
		_mode_note.text = "Current: %s" % display.mode_name()

func _input(event: InputEvent) -> void:
	# F11：主菜单、游玩、暂停、结算都能切换全屏；忽略 key repeat，避免长按反复切换。
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11 or event.physical_keycode == KEY_F11:
			get_viewport().set_input_as_handled()
			display.toggle()
			return
	if not world or phase.stage_name() == "COMPLETED" or not event.is_action_pressed("pause") or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	if get_tree().paused:
		resume()
	else:
		pause_run()

func start_game() -> void:
	_clear_world()
	world = WORLD.instantiate()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	phase = world.get_node("GamePhase")
	phase.stage_changed.connect(_stage_changed)
	_apply_settings()
	resume()

func _clear_world() -> void:
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	world = null
	phase = null
	get_tree().paused = false

func show_menu() -> void:
	_clear_world()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build("menu", "COFFEE REWIND", "Stay caffeinated. Find your way back.")
	_button("START GAME", start_game)
	_button("HOW TO PLAY", show_help)
	_button("SETTINGS", show_settings)
	if not OS.has_feature("web"):
		_button("QUIT", get_tree().quit)

func show_help() -> void:
	_build("help", "HOW TO PLAY")
	_text("WASD — Move\nMouse — Look Around\nSpace — Jump\nR — Restart from Checkpoint\nEsc — Pause / Release Cursor")
	_text("Stay on coffee.\nStanding on coffee builds caffeine.\nMore caffeine means a stronger jump.\nJumping consumes all caffeine.\nFoam disappears after you stand on it.")
	_button("BACK", show_menu)

func pause_run() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build("pause", "PAUSED")
	_button("RESUME", resume)
	_button("RESTART CHECKPOINT", _restart)
	_button("SETTINGS", show_settings)
	_button("MAIN MENU", _confirm_exit)

func _restart() -> void:
	phase.player.restart_checkpoint()
	resume()

func _confirm_exit() -> void:
	_build("confirm", "LEAVE THIS RUN?")
	_button("MAIN MENU", show_menu)
	_button("CANCEL", pause_run)

func resume() -> void:
	page = "play"
	screen.hide()
	get_tree().paused = false
	if DisplayServer.get_name() != "headless" and not OS.has_feature("web"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _stage_changed(stage: int) -> void:
	if stage != phase.Stage.COMPLETED:
		return
	var completed_world := world
	await get_tree().create_timer(1.2).timeout
	if world != completed_world:
		return
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show_results()

func show_results() -> void:
	_build("results", "BACK TO THE START")
	var layout := RESULTS.instantiate()
	stack.add_child(layout)
	layout.present(phase.stats)
	_button("PLAY AGAIN", start_game)
	_button("MAIN MENU", show_menu)

func show_settings() -> void:
	_build("settings", "SETTINGS")
	_slider("Mouse Sensitivity", 0.0005, 0.009, 0.0001, sensitivity, func(value: float) -> void: sensitivity = value)
	_toggle("Invert Y", invert, func(value: bool) -> void: invert = value)
	_slider("Master Volume", 0, 1, 0.01, volume, func(value: float) -> void: volume = value)
	_display_mode_row()
	_button("BACK", func() -> void:
		if world:
			pause_run()
		else:
			show_menu())

func _apply_settings() -> void:
	if world:
		phase.player.camera_pivot.mouse_sensitivity = sensitivity
		phase.player.camera_pivot.invert_y = invert
	AudioServer.set_bus_volume_linear(0, volume)


## 设置界面的 Display Mode 选项：Windowed / Fullscreen。
## 网页版同样可用（点击属于用户手势，浏览器才允许进入全屏）；不支持的选项禁用。
func _display_mode_row() -> void:
	_text("Display Mode")
	_mode_option = OptionButton.new()
	_mode_option.add_item("Windowed", 0)
	_mode_option.add_item("Fullscreen", 1)
	_mode_option.selected = 1 if display.fullscreen else 0
	_mode_option.disabled = not display.is_available()
	_mode_option.custom_minimum_size.y = 40
	_mode_option.add_theme_constant_override("modulate_arrow", 1)
	stack.add_child(_mode_option)
	_mode_option.item_selected.connect(func(index: int) -> void:
		var wanted := index == 1
		var ok := display.apply(wanted)
		if not ok:
			_mode_option.selected = 0
		_update_mode_note())
	_mode_note = Label.new()
	_mode_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mode_note.add_theme_color_override("font_color", CAFE.GREEN)
	stack.add_child(_mode_note)
	_update_mode_note()


func _update_mode_note() -> void:
	if not is_instance_valid(_mode_note):
		return
	if not display.is_available():
		_mode_note.text = "Window mode is not available in this run."
	elif display.unsupported:
		_mode_note.text = (
			"Fullscreen is not available in this run.\n"
			+ "Turn off Embed Game (Editor Settings > Run >\n"
			+ "Window Placement) or use the exported build."
		)
	else:
		_mode_note.text = "%s  —  F11" % display.mode_name()

func _save() -> void:
	config.set_value("input", "sensitivity", sensitivity)
	config.set_value("input", "invert", invert)
	config.set_value("audio", "volume", volume)
	config.set_value("display", "fullscreen", display.fullscreen)
	config.save(settings_path)
	_apply_settings()

func _slider(title: String, low: float, high: float, step: float, initial: float, setter: Callable) -> void:
	_text(title)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = initial
	slider.custom_minimum_size.y = 24
	stack.add_child(slider)
	slider.value_changed.connect(func(value: float) -> void:
		setter.call(value)
		_save())

func _toggle(title: String, initial: bool, setter: Callable) -> void:
	var toggle := CheckButton.new()
	toggle.text = title
	toggle.button_pressed = initial
	stack.add_child(toggle)
	toggle.toggled.connect(func(value: bool) -> void:
		setter.call(value)
		_save())

func _build(next: String, heading: String, subtitle := "") -> void:
	page = next
	for child in screen.get_children():
		screen.remove_child(child)
		child.queue_free()
	screen.show()
	var menu := page == "menu"
	CAFE.backdrop(screen, menu, is_instance_valid(world))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.name = "Frame"
	screen.add_child(center)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	center.add_child(scroll)
	panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(panel)
	panel.minimum_size_changed.connect(_resize, CONNECT_DEFERRED)
	var box := CAFE.rounded(Color.TRANSPARENT if menu else CAFE.CREAM, 28)
	if not menu:
		box.shadow_size = 16
		box.shadow_color = Color("210e0e44")
		box.shadow_offset = Vector2(0, 6)
	box.set_content_margin_all(10 if menu else 30)
	panel.add_theme_stylebox_override("panel", box)
	stack = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 13)
	panel.add_child(stack)
	if menu:
		var motif := Control.new()
		motif.custom_minimum_size.y = 21
		motif.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(motif)
		motif.draw.connect(CAFE.rewind_mark.bind(motif))
	var title := _text(heading)
	CAFE.headline(title, menu)
	if subtitle != "":
		var line := _text(subtitle)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.add_theme_font_size_override("font_size", 17)
		line.add_theme_color_override("font_color", Color("773923"))
	var gap := Control.new()
	gap.custom_minimum_size.y = 10 if menu else 2
	stack.add_child(gap)
	_resize.call_deferred()
	var enter := panel.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	enter.tween_property(panel, "modulate", Color.WHITE, 0.19).from(Color(1, 0.94, 0.85, 0.84))


func _resize() -> void:
	if not is_instance_valid(scroll) or not screen.has_node("Frame"):
		return
	var menu := page == "menu"
	var wide := menu and screen.size.x / maxf(screen.size.y, 1.0) >= 1.28
	var frame: CenterContainer = screen.get_node("Frame")
	frame.anchor_right = 0.46 if wide else 1.0
	if menu:
		screen.get_node("NarrowTint").visible = not wide
	var width := minf(366 if menu else 558, maxf(140, screen.size.x * frame.anchor_right - 28))
	scroll.custom_minimum_size = Vector2(width, minf(panel.get_combined_minimum_size().y, maxf(120, screen.size.y - 24)))


func _text(value: String) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(label)
	return label

func _button(title: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = title
	CAFE.style_button(button, title in ["START GAME", "PLAY AGAIN", "RESUME", "BACK", "CANCEL"])
	stack.add_child(button)
	button.pressed.connect(callback)
	if stack.get_child_count() and get_viewport().gui_get_focus_owner() == null:
		button.grab_focus()

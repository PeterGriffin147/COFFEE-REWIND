extends RefCounted
## Shared menu styles. Baked scene artwork stays behind native focusable controls.
const MORNING := preload("res://assets/textures/post_jam/morning.png")
const INK := Color("422018")
const GREEN := Color("185650")
const CREAM := Color("fff5dc")


static func rounded(fill: Color, radius: int, depth := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(0)
	if depth > 0:
		box.border_color = fill.darkened(0.24)
		box.border_width_bottom = depth
		box.content_margin_bottom = depth
	return box


static func menu_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 18
	for kind in [&"Label", &"CheckButton", &"OptionButton", &"Button"]:
		for key in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color"]:
			theme.set_color(key, kind, INK)
	for state in [&"normal", &"hover", &"pressed", &"disabled"]:
		var opt := rounded(Color("edd7b4") if state != &"hover" else Color("f2c799"), 12)
		opt.content_margin_left = 14
		opt.content_margin_right = 14
		theme.set_stylebox(state, &"OptionButton", opt)
	var rail := rounded(Color("d7b389"), 4)
	rail.set_content_margin_all(4)
	var track := rounded(GREEN, 4)
	track.set_content_margin_all(4)
	theme.set_stylebox(&"slider", &"HSlider", rail)
	theme.set_stylebox(&"grabber_area", &"HSlider", track)
	theme.set_stylebox(&"grabber_area_highlight", &"HSlider", track)
	var focus := rounded(Color.TRANSPARENT, 16)
	focus.set_border_width_all(2)
	focus.border_color = Color("bf5c34")
	focus.set_expand_margin_all(3)
	for kind in [&"Button", &"OptionButton", &"CheckButton", &"HSlider"]:
		theme.set_stylebox(&"focus", kind, focus)
	return theme


static func style_button(button: Button, primary: bool) -> void:
	var fill := GREEN if primary else Color("ffebc9")
	button.add_theme_stylebox_override(&"normal", rounded(fill, 14, 3))
	button.add_theme_stylebox_override(&"hover", rounded(Color("24756b") if primary else Color("ffdb9c"), 14, 3))
	button.add_theme_stylebox_override(&"pressed", rounded(fill.darkened(0.14), 14))
	if primary:
		for key in [&"font_color", &"font_focus_color", &"font_hover_color", &"font_pressed_color"]:
			button.add_theme_color_override(key, CREAM)
	button.add_theme_font_size_override(&"font_size", 18 if primary else 16)
	button.custom_minimum_size.y = 54 if primary else 46
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func backdrop(screen: Control, menu: bool, playing: bool) -> void:
	var tint := ColorRect.new()
	if not playing:
		var picture := TextureRect.new()
		picture.texture = MORNING
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		screen.add_child(picture)
	if menu:
		var gradient := GradientTexture2D.new()
		gradient.gradient = Gradient.new()
		gradient.gradient.offsets = PackedFloat32Array([0, 0.27, 0.47, 1])
		gradient.gradient.colors = PackedColorArray([Color("ffe6bf"), Color("ffe6bfc5"), Color("ffdfa800"), Color("ffdfa800")])
		gradient.width = 512
		gradient.height = 4
		var wash := TextureRect.new()
		wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		wash.texture = gradient
		wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		screen.add_child(wash)
		tint.name = "NarrowTint"
		tint.color = Color("ffe6bfde")
	else:
		tint.color = Color("281018ae")
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(tint)


static func headline(title: Label, menu: bool) -> void:
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 1.08 if menu else 0.7
	font.variation_transform = Transform2D(Vector2.RIGHT, Vector2(-0.09, 1), Vector2.ZERO)
	title.add_theme_font_override("font", font)
	title.add_theme_font_size_override("font_size", 76 if menu else 33)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if menu:
		title.text = "Coffee\nRewind"
		title.add_theme_constant_override("line_spacing", -23)
		title.add_theme_color_override("font_shadow_color", Color("fff1bf"))
		title.add_theme_constant_override("shadow_offset_y", 4)
	else:
		title.add_theme_color_override("font_color", GREEN)



static func rewind_mark(mark: Control) -> void:
	var pos := mark.size / 2
	for side in [-1, 1]:
		mark.draw_line(pos + Vector2(32 * side, 0), pos + Vector2(76 * side, 0), Color("ac5433"), 2, true)
		mark.draw_circle(pos + Vector2(86 * side, 0), 2.5, Color("ac5433"), true, -1, true)
	for x in [-17, 1]:
		var tip := pos + Vector2(x, 0)
		mark.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(15, -10), tip + Vector2(15, 10)]), GREEN)

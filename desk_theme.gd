extends RefCounted
## Win98-оформление содержимого окон: кнопки, надписи, поля ввода.

const FACE: Color = Color("c0c0c0")
const FACE_HOVER: Color = Color("dfdfdf")
const DARK: Color = Color("404040")
const GRAY: Color = Color("808080")
const NAVY: Color = Color("000080")
const DARK_RED: Color = Color("800000")
const DARK_GREEN: Color = Color("006400")


static func style_button(b: Button) -> void:
	var n: StyleBoxFlat = _pad(_raised(FACE))
	var h: StyleBoxFlat = _pad(_raised(FACE_HOVER))
	var p: StyleBoxFlat = _pad(_sunken(FACE))
	var d: StyleBoxFlat = _pad(_flat())
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("hover_pressed", p)
	b.add_theme_stylebox_override("disabled", d)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.BLACK)
	b.add_theme_color_override("font_disabled_color", GRAY)
	b.add_theme_font_size_override("font_size", 16)
	b.custom_minimum_size = Vector2(0, 34)


static func style_label(l: Label, sz: int, color: String) -> void:
	var fs: int = sz - 2
	if fs < 15:
		fs = 15
	var col: Color = _map(color)
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_size_override("font_size", fs)
	if sz >= 22:
		l.add_theme_constant_override("outline_size", 1)
		l.add_theme_color_override("font_outline_color", col)


static func style_input(l: LineEdit) -> void:
	var sb: StyleBoxFlat = _field()
	l.add_theme_stylebox_override("normal", sb)
	l.add_theme_stylebox_override("focus", sb)
	l.add_theme_color_override("font_color", Color.BLACK)
	l.add_theme_color_override("font_selected_color", Color.WHITE)
	l.add_theme_color_override("caret_color", Color.BLACK)
	l.add_theme_color_override("selection_color", NAVY)


static func _raised(bg: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_width_top = 1
	sb.border_width_left = 1
	sb.border_color = Color.WHITE
	sb.shadow_color = DARK
	sb.shadow_size = 1
	sb.shadow_offset = Vector2(1, 1)
	return sb


static func _sunken(bg: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_width_top = 2
	sb.border_width_left = 2
	sb.border_color = DARK
	sb.shadow_color = Color.WHITE
	sb.shadow_size = 1
	sb.shadow_offset = Vector2(1, 1)
	return sb


static func _flat() -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = FACE
	sb.border_color = GRAY
	sb.border_width_top = 1
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	return sb


static func _field() -> StyleBoxFlat:
	var sb: StyleBoxFlat = _sunken(Color.WHITE)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


static func _pad(sb: StyleBoxFlat) -> StyleBoxFlat:
	sb.content_margin_left = 9
	sb.content_margin_top = 4
	sb.content_margin_right = 9
	sb.content_margin_bottom = 4
	return sb


static func _map(hex: String) -> Color:
	var s: String = hex.to_lower().strip_edges().trim_prefix("#")
	if s.is_empty():
		return Color.BLACK
	if s == "ffcc56":
		return NAVY
	var c: Color = Color(s)
	if c.v > 0.8 and c.s < 0.35:
		return Color.BLACK
	if c.r > c.g and c.r > c.b:
		return DARK_RED
	if c.g > c.r and c.g > c.b:
		return DARK_GREEN
	return Color.BLACK

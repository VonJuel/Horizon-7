extends Panel
signal action(id: String, verb: String)
var app: String = ""
var scroll: ScrollContainer
var titlebar: ColorRect
var footer: Label
var title_label: Label
var close_button:Button
var icon
var maximized: bool = false
var saved: Rect2 = Rect2()
var dragging: bool = false
var drag_off: Vector2 = Vector2.ZERO
class BevelBox extends StyleBox:
	var fill: Color
	var light: Color
	var dark: Color
	var bw: int
	func _init(bg: Color, top_left: Color, bottom_right: Color, w: int) -> void:
		fill = bg
		light = top_left
		dark = bottom_right
		bw = w
		set_content_margin_all(w + 1)
	func _draw(ci:RID, rect: Rect2) -> void:
		RenderingServer.canvas_item_add_rect(ci, rect, fill)
		RenderingServer.canvas_item_add_rect(ci, Rect2(rect.position, Vector2(rect.size.x, bw)), light)
		RenderingServer.canvas_item_add_rect(ci, Rect2(rect.position, Vector2(bw, rect.size.y)), light)
		RenderingServer.canvas_item_add_rect(ci, Rect2(Vector2(rect.position.x, rect.end.y - bw), Vector2(rect.size.x, bw)), dark)
		RenderingServer.canvas_item_add_rect(ci, Rect2(Vector2(rect.end.x - bw, rect.position.y), Vector2(bw, rect.size.y)), dark)
func _ready() -> void:
	add_theme_stylebox_override("panel", BevelBox.new(Color8(192, 192, 192), Color8(255, 255, 255), Color8(128, 128, 128), 2))
	titlebar = ColorRect.new()
	titlebar.color = Color8(0, 0, 128)
	titlebar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	titlebar.offset_left = 4
	titlebar.offset_top = 4
	titlebar.offset_right = -4
	titlebar.offset_bottom = 36
	titlebar.gui_input.connect(_on_title_input)
	add_child(titlebar)
	title_label = Label.new()
	title_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	title_label.add_theme_font_size_override("font_size",16)
	title_label.add_theme_color_override("font_color", Color8(255, 255, 255))
	title_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_label.offset_left = 34
	title_label.offset_right = -80
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	titlebar.add_child(title_label)
	var raised = BevelBox.new(Color8(192, 192, 192), Color8(255, 255, 255), Color8(128, 128, 128), 1)
	var sunk = BevelBox.new(Color8(192, 192, 192), Color8(128, 128, 128), Color8(255, 255, 255), 1)
	var defs = [["min", "_"], ["max", "□"], ["close", "×"]]
	for i in defs.size():
		var b = Button.new()
		if i==2: close_button=b
		b.tooltip_text=["Свернуть","Развернуть / восстановить","Закрыть"][i]
		b.add_theme_color_override("font_hover_color",Color.BLACK)
		b.add_theme_color_override("font_pressed_color",Color.BLACK)
		b.text = defs[i][1]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_color_override("font_color", Color8(0, 0, 0))
		b.add_theme_stylebox_override("normal", raised)
		b.add_theme_stylebox_override("hover", raised)
		b.add_theme_stylebox_override("pressed", sunk)
		b.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		b.offset_top = 5
		b.offset_bottom = -5
		b.offset_right = -4 - (2 - i) * 24
		b.offset_left = b.offset_right - 22
		b.pressed.connect(func(): action.emit(app, defs[i][0]))
		titlebar.add_child(b)
	scroll = ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 12
	scroll.offset_top = 46
	scroll.offset_right = -12
	scroll.offset_bottom = -39
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	footer = Label.new()
	footer.add_theme_font_size_override("font_size",14)
	footer.clip_text=true
	footer.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	footer.add_theme_stylebox_override("normal", BevelBox.new(Color8(192, 192, 192), Color8(128, 128, 128), Color8(255, 255, 255), 1))
	footer.add_theme_color_override("font_color", Color8(0, 0, 0))
	footer.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_left = 12
	footer.offset_top = -36
	footer.offset_right = -12
	footer.offset_bottom = -12
	add_child(footer)
func setup(id: String, caption: String, initial_rect: Rect2) -> void:
	app = id
	icon = preload("res://desktop_icon.gd").new()
	icon.app = id
	icon.size = Vector2(48, 48)
	icon.scale = Vector2(0.5, 0.5)
	icon.position = Vector2(6, 4)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titlebar.add_child(icon)
	title_label.text = caption
	if id in ["rpg","arcade"]:
		var game_frame=BevelBox.new(Color("121928"),Color("555555"),Color.WHITE,2)
		game_frame.set_content_margin_all(8)
		scroll.add_theme_stylebox_override("panel",game_frame)
	if id in ["mail","sent","files","report","archive","account","stats","brief","chat","shell"]:
		var sheet=BevelBox.new(Color.WHITE,Color("777777"),Color.WHITE,2)
		sheet.set_content_margin_all(10)
		scroll.add_theme_stylebox_override("panel",sheet)
	position = initial_rect.position
	size = initial_rect.size
func activate(active: bool) -> void:
	titlebar.color = Color8(0, 0, 128) if active else Color8(128, 128, 128)
func toggle_max() -> void:
	if maximized:
		position = saved.position
		size = saved.size
	else:
		saved = Rect2(global_position, size)
		global_position = Vector2.ZERO
		size = get_viewport_rect().size - Vector2(0, 48)
	maximized = not maximized
func _on_title_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.double_click and event.pressed:
				dragging=false
				toggle_max()
			else:
				dragging = event.pressed and not maximized
				drag_off = event.global_position - global_position
	elif event is InputEventMouseMotion and dragging:
		global_position = event.global_position - drag_off
		global_position = global_position.clamp(Vector2.ZERO, (get_viewport_rect().size - Vector2(0, 48) - size).max(Vector2.ZERO))

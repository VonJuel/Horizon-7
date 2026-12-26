extends RefCounted
## desktop.gd — рабочий стол ГЕОС 98: пейзаж, ярлыки, виджет вахты, панель задач.

const ICON: GDScript = preload("res://desktop_icon.gd")
const ART: GDScript = preload("res://desktop_art.gd")
const APPS: Dictionary = {
	"brief": "Наряд", "account": "Кошелёк", "orders": "Снабжение", "mail": "Почта",
	"scope": "Сейсмограф", "files": "Файлы", "report": "Отчёт", "sent": "Исходящие",
	"monitor": "Станция", "cctv": "Камера", "archive": "Архив 1974", "shell": "Консоль",
	"chat": "Радиочат", "rpg": "Маяк", "arcade": "Лесной дозор", "stats": "Статистика",
	"acoustic": "Бур звука", "upgrades": "Улучшения"
}
const GRAY: Color = Color("c0c0c0")
const NAVY: Color = Color("000080")
const INK: Color = Color("1c1c1c")
const LIGHT: Color = Color(1, 1, 1)
const DARK: Color = Color("808080")

func build(ui, size: Vector2) -> void:
	var art: Control = ART.new()
	ui.base.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_icons(ui)
	_brief(ui, size)
	var layer=Control.new()
	layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.base.add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.session.layer=layer
	taskbar(ui, size)

func _icons(ui) -> void:
	var ids: Array = APPS.keys()
	for row: int in ceili(ids.size()/4.0):
		for col: int in 4:
			if row*4+col>=ids.size(): break
			var id: String = ids[row * 4 + col]
			var b = Button.new()
			_apply(b, {"focus_mode": Control.FOCUS_NONE, "position": Vector2(36 + col * 148, 30 + row * 114), "size": Vector2(140, 100)})
			for s: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
				b.set("theme_override_styles/" + s, StyleBoxEmpty.new())
			b.add_child(_apply(ICON.new(), {"app": id, "position": Vector2(46, 8), "size": Vector2(48, 48), "mouse_filter": Control.MOUSE_FILTER_IGNORE}))
			var l = _apply(Label.new(), {"text": APPS[id], "horizontal_alignment": HORIZONTAL_ALIGNMENT_CENTER, "vertical_alignment": VERTICAL_ALIGNMENT_CENTER, "position": Vector2(0, 62), "size": Vector2(140, 24), "mouse_filter": Control.MOUSE_FILTER_IGNORE})
			_apply(l, {"theme_override_font_sizes/font_size": 16, "theme_override_colors/font_color": Color(1, 1, 1), "theme_override_colors/font_shadow_color": Color(0, 0, 0, 0.85), "theme_override_constants/shadow_offset_x": 1, "theme_override_constants/shadow_offset_y": 1})
			b.add_child(l)
			b.mouse_entered.connect(_hover.bind(l, true))
			b.mouse_exited.connect(_hover.bind(l, false))
			b.pressed.connect(ui.launch_program.bind(id))
			ui.controls[id] = b
			ui.base.add_child(b)

func _brief(ui, size: Vector2) -> void:
	var win: Panel = _apply(Panel.new(), {"position": Vector2(size.x - 420, 52), "size": Vector2(380, 150), "theme_override_styles/panel": _box(GRAY)})
	ui.base.add_child(win)
	_bevel(win)
	var bar: ColorRect = _apply(ColorRect.new(), {"color": NAVY, "position": Vector2(5, 5), "size": Vector2(370, 22)})
	win.add_child(bar)
	bar.add_child(_apply(Label.new(), {"text": "ГЕОС 98   /   Вахта", "position": Vector2(10, 2), "theme_override_font_sizes/font_size": 14, "theme_override_colors/font_color": Color(1, 1, 1)}))
	win.add_child(_apply(Label.new(), {"text": ui.g.ops.title(), "theme_override_font_sizes/font_size": 16, "position": Vector2(14, 36), "size": Vector2(352, 22), "theme_override_colors/font_color": INK}))
	win.add_child(_apply(Label.new(), {"name":"Pending","text": ui.g.ops.pending(), "theme_override_font_sizes/font_size": 15, "position": Vector2(14, 60), "size": Vector2(352, 46), "autowrap_mode": TextServer.AUTOWRAP_WORD, "theme_override_colors/font_color": INK}))
	ui.session.pending=win.get_node("Pending")
	var wb: Button = _button("Открыть наряд", Vector2(170, 28))
	wb.position = Vector2(14, 112)
	wb.pressed.connect(ui.launch_program.bind("brief"))
	win.add_child(wb)

func taskbar(ui, size: Vector2) -> void:
	var tb: Panel = _apply(Panel.new(), {"position": Vector2(0, size.y - 48), "size": Vector2(size.x, 48), "theme_override_styles/panel": _box(GRAY)})
	ui.base.add_child(tb)
	_bevel(tb)
	var menu: Panel = _menu(ui)
	tb.add_child(menu)
	ui.session.menu=menu
	var b = _button("Пуск", Vector2(96, 40))
	b.position = Vector2(6, 4)
	b.pressed.connect(func() -> void: menu.visible = not menu.visible)
	ui.controls.start_menu=b
	tb.add_child(b)
	var quit = _button("Выход", Vector2(80, 40))
	quit.position = Vector2(108, 4)
	quit.pressed.connect(ui.open.bind(""))
	ui.controls.back=quit
	tb.add_child(quit)
	var tasks=HBoxContainer.new()
	tasks.position=Vector2(194,4)
	tasks.size=Vector2(size.x-564,40)
	tb.add_child(tasks)
	ui.session.tasks=tasks
	var cash: Button = _button(str(ui.g.ops.data.cash) + " руб.", Vector2(150, 40))
	cash.position = Vector2(size.x - 366, 4)
	cash.pressed.connect(ui.launch_program.bind("account"))
	tb.add_child(cash)
	ui.session.cash=cash
	var clock=Label.new()
	ui.online_label=clock
	clock.add_theme_font_size_override("font_size",16)
	_apply(clock, {"position": Vector2(size.x - 208, 0), "size": Vector2(200, 48), "horizontal_alignment": HORIZONTAL_ALIGNMENT_CENTER, "vertical_alignment": VERTICAL_ALIGNMENT_CENTER, "theme_override_colors/font_color": INK})
	tb.add_child(clock)
	_bevel(clock, true)

func _menu(ui) -> Panel:
	var height=(APPS.size()+2)*28+8
	var m: Panel = _apply(Panel.new(), {"visible": false, "position": Vector2(6, -height), "size": Vector2(210, height), "theme_override_styles/panel": _box(GRAY)})
	_bevel(m)
	var items: Array = []
	for id in APPS: items.append([id,APPS[id]])
	items.append(["pc","Свернуть все"])
	items.append(["back","Выход"])
	for i: int in items.size():
		var it: Array = items[i]
		var mb = Button.new()
		mb.add_theme_font_size_override("font_size",16)
		mb.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		_apply(mb, {"text": it[1], "alignment": HORIZONTAL_ALIGNMENT_LEFT, "focus_mode": Control.FOCUS_NONE, "position": Vector2(8, 4 + i * 28), "size": Vector2(196, 28), "theme_override_colors/font_color": INK, "theme_override_colors/font_hover_color": Color(1, 1, 1), "theme_override_colors/font_pressed_color": Color(1, 1, 1), "theme_override_colors/font_hover_pressed_color": Color(1, 1, 1)})
		_apply(mb, {"theme_override_styles/normal": StyleBoxEmpty.new(), "theme_override_styles/hover": _box(NAVY), "theme_override_styles/pressed": _box(NAVY), "theme_override_styles/hover_pressed": _box(NAVY), "theme_override_styles/focus": StyleBoxEmpty.new()})
		if APPS.has(it[0]):
			mb.text="    "+it[1]
			mb.add_child(_apply(ICON.new(), {"app":it[0],"position":Vector2(3,2),"scale":Vector2(.5,.5),"mouse_filter":Control.MOUSE_FILTER_IGNORE}))
		mb.pressed.connect(ui.open.bind("") if it[0] == "back" else ui.launch_program.bind(it[0]))
		if it[0] != "back":
			mb.pressed.connect(func() -> void: m.visible = false)
		m.add_child(mb)
	return m

func _apply(o, props: Dictionary):
	for k: String in props:
		o.set(k, props[k])
	return o

func _box(bg: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	return sb

func _button(text: String, sz: Vector2) -> Button:
	var b = Button.new()
	b.add_theme_font_size_override("font_size",16)
	_apply(b, {"text": text, "focus_mode": Control.FOCUS_NONE, "size": sz, "custom_minimum_size": sz})
	_apply(b, {"theme_override_colors/font_color": INK, "theme_override_colors/font_hover_color": INK, "theme_override_colors/font_pressed_color": INK, "theme_override_colors/font_focus_color": INK, "theme_override_colors/font_hover_pressed_color": INK})
	var up: StyleBoxFlat = _box(GRAY)
	up.set_content_margin_all(3)
	var dn: StyleBoxFlat = _box(Color("a8a8a8"))
	dn.set_content_margin_all(3)
	_apply(b, {"theme_override_styles/normal": up, "theme_override_styles/hover": up, "theme_override_styles/disabled": up, "theme_override_styles/pressed": dn, "theme_override_styles/hover_pressed": dn, "theme_override_styles/focus": StyleBoxEmpty.new()})
	var f: Control = _bevel(b)
	b.button_down.connect(_sink.bind(f, true))
	b.button_up.connect(_sink.bind(f, false))
	return b

func _bevel(c: Control, sunken: bool = false) -> Control:
	var f: Control = Control.new()
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(f)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	f.draw.connect(_paint_frame.bind(f, sunken))
	return f

func _paint_frame(f: Control, sunken: bool) -> void:
	var down: bool = sunken or bool(f.get_meta("sink", false))
	var light: Color = DARK if down else LIGHT
	var dark: Color = LIGHT if down else DARK
	var w: float = f.size.x
	var h: float = f.size.y
	f.draw_rect(Rect2(0, 0, w, 1), light)
	f.draw_rect(Rect2(0, 0, 1, h), light)
	f.draw_rect(Rect2(0, h - 1, w, 1), dark)
	f.draw_rect(Rect2(w - 1, 0, 1, h), dark)

func _sink(f: Control, down: bool) -> void:
	f.set_meta("sink", down)
	f.queue_redraw()

func _hover(l: Label, on: bool) -> void:
	if on:
		l.add_theme_stylebox_override("normal", _box(NAVY))
	else:
		l.remove_theme_stylebox_override("normal")

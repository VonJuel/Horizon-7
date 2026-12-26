extends RefCounted

var ui
var cash:Button
var pending:Label
var last=[]
var windows = {}
var states = {}
var active = ""
var layer: Control
var tasks: HBoxContainer
var menu: Panel

func launch(id):
	var first = not windows.has(id)
	if first:
		var size = Vector2(918, 570) if id != "shell" else Vector2(570, 300)
		if id in ["account", "brief", "stats", "orders"]:
			size = Vector2(860, 540)
		var area = Vector2(maxf(layer.size.x, 1280.0), maxf(layer.size.y-48, 672.0))
		var k = layer.get_child_count() % 8
		var pos = Vector2(60 + (k*97)%310,22+(k*41)%126).min(area-size)
		if id in ["account","stats","brief","sent","files"]: size=Vector2(620,426)
		if id=="orders": size.y=570
		pos=pos.min(area-size)
		var win = preload("res://desk_window.gd").new()
		layer.add_child(win)
		win.setup(id, ui.desktop.APPS[id], Rect2(pos, size))
		win.action.connect(command)
		windows[id] = win
	focus_app(id)
	if first:
		ui.render_app(id)

func focus_app(id):
	var changed = active != id
	if id != "" and not windows.has(id): return
	if changed and id != "":
		var win = windows[id]
		layer.move_child(win, layer.get_child_count() - 1)
		win.show()
	active = id
	for wid in windows:
		windows[wid].activate(wid == id)
	if id != "" and states.has(id):
		ui.restore_app(id)
	elif id == "":
		ui.restore_app("pc")
	if changed:
		ui.get_viewport().gui_release_focus()
	_update_tasks()

func command(id, verb):
	var win = windows.get(id)
	if win == null:
		return
	if verb == "max":
		win.toggle_max()
	elif verb == "min":
		win.hide()
		_activate_top()
	elif verb == "close":
		states.erase(id)
		windows.erase(id)
		layer.remove_child(win)
		win.queue_free()
		var b = tasks.get_node_or_null("task_" + id)
		if b != null:
			tasks.remove_child(b)
			b.queue_free()
		_activate_top()
		if ui.g.tutorial and windows.is_empty():
			ui.start_desktop()

func _activate_top():
	for i in range(layer.get_child_count() - 1, -1, -1):
		var win = layer.get_child(i)
		if win.visible and not win.is_queued_for_deletion():
			focus_app(win.app)
			return
	focus_app("")

func click(pos):
	if menu.visible and menu.get_global_rect().has_point(pos):
		return
	if pos.y >= layer.size.y - 48.0:
		return
	menu.hide()
	for i in range(layer.get_child_count() - 1, -1, -1):
		var win = layer.get_child(i)
		if win.visible and not win.is_queued_for_deletion() and win.get_global_rect().has_point(pos):
			focus_app(win.app)
			return
	focus_app("")

func _task_pressed(id):
	menu.hide()
	if active == id:
		command(id, "min")
	else:
		focus_app(id)

func _update_tasks():
	for id in windows:
		var b = tasks.get_node_or_null("task_" + id)
		if b == null or b.is_queued_for_deletion():
			b = Button.new()
			b.name = "task_" + id
			b.text = ui.desktop.APPS[id]
			b.focus_mode=Control.FOCUS_NONE
			b.tooltip_text=b.text
			b.clip_text = true
			b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed.connect(_task_pressed.bind(id))
			preload("res://desk_theme.gd").style_button(b)
			b.custom_minimum_size.x = 0
			tasks.add_child(b)
		b.add_theme_stylebox_override("normal",preload("res://desk_theme.gd")._sunken(Color("e4e4e4")) if id==active else preload("res://desk_theme.gd")._raised(Color("c0c0c0")))

func sync_ui():
	var g=ui.g
	var d=g.ops.data
	var s=g.s
	var key=[d.cash,d.paid,d.deliveries,d.claimed,s.sent,s.files.size(),s.disk.size(),s.registered,s.failure,s.vent,s.history.size(),s.outage]
	if key!=last:
		last=key
		cash.text=str(d.cash)+" руб."
		pending.text=g.ops.pending()
		for id in ["orders","account","brief","stats","sent","files","report","monitor","upgrades"]:
			if states.has(id): ui.render_app(id)
	if states.has("monitor"):
		states.monitor.diagnostics.text=ui.status()+"\n"+g.life.climate_text()
		states.monitor.weather_label.text=g.climate.summary()+"    /    "+g.climate.forecast

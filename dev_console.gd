extends CanvasLayer

var commands=preload("res://dev_commands.gd").new()
var opened=false
var g
var field=LineEdit.new()
var journal=Label.new()
var lines:Array[String]=[]
var history:Array[String]=[]
var cursor=0
var draft=""
var old_mouse
var old_pause=false

func setup(game):
	g=game
	layer=100
	process_mode=Node.PROCESS_MODE_ALWAYS
	hide()
	var panel=ColorRect.new()
	add_child(panel)
	panel.color=Color("051310f7")
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	panel.offset_left=32
	panel.offset_right=-32
	panel.offset_top=26
	panel.offset_bottom=394
	var stripe=ColorRect.new()
	panel.add_child(stripe)
	stripe.color=Color("67dbab")
	stripe.set_anchors_preset(Control.PRESET_TOP_WIDE)
	stripe.offset_bottom=3
	var box=VBoxContainer.new()
	panel.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left=22
	box.offset_right=-22
	box.offset_top=14
	box.offset_bottom=-14
	box.add_theme_constant_override("separation",8)
	var heading=Label.new()
	heading.text="ГЕОС–98   /   КОНСОЛЬ РАЗРАБОТЧИКА                         ПАУЗА    •    F2 / ESC   ЗАКРЫТЬ"
	var hint=Label.new()
	hint.text="TAB  Дополнить    ↑ ↓  История    ENTER  Выполнить    help  Команды    status  Показатели"
	for item in [heading,journal,field,hint]:
		box.add_child(item)
		item.add_theme_font_override("font",g.ui.mono)
		item.add_theme_font_size_override("font_size",18 if item!=hint else 16)
		item.add_theme_color_override("font_color",Color("ffcc66" if item==heading else "a7efc4"))
	journal.size_flags_vertical=Control.SIZE_EXPAND_FILL
	journal.clip_text=true
	journal.add_theme_constant_override("line_spacing",1)
	field.custom_minimum_size.y=42
	field.max_length=128
	field.keep_editing_on_text_submit=true
	field.placeholder_text="Введите команду…"
	field.add_theme_color_override("caret_color",Color("ffcc66"))
	var style=StyleBoxFlat.new()
	style.bg_color=Color("103529")
	style.content_margin_left=12
	field.add_theme_stylebox_override("normal",style)
	field.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	field.text_submitted.connect(submit)
	log_line("sanity 15     vision rear     vision front     goto A01     vision door     storm 60")
	log_line("Изменения показателей попадут в следующее сохранение.")

func log_line(message):
	for part in message.split("\n"):
		lines.append(part)
		if lines.size()>8: lines.pop_front()
	journal.text="\n".join(lines)

func close_console():
	if not opened: return
	opened=false
	field.release_focus()
	hide()
	get_tree().paused=old_pause
	Input.mouse_mode=old_mouse

func _input(e):
	if not e is InputEventKey or not e.pressed: return
	var key=e.physical_keycode if e.physical_keycode else e.keycode
	if key in [KEY_F2,KEY_QUOTELEFT]:
		if not opened and (g.was_menu or g.ui.page!="" or g.elevator.active): return
		get_viewport().set_input_as_handled()
		if e.echo: return
		if opened:
			close_console()
			return
		old_mouse=Input.mouse_mode
		old_pause=get_tree().paused
		get_tree().paused=true
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		opened=true
		show()
		field.clear()
		field.grab_focus()
		cursor=history.size()
		return
	if not opened or key not in [KEY_ESCAPE,KEY_UP,KEY_DOWN,KEY_TAB]: return
	get_viewport().set_input_as_handled()
	if key==KEY_ESCAPE:
		close_console()
		return
	if key==KEY_TAB:
		var options=[]
		for name_ in commands.NAMES:
			if name_.begins_with(field.text.to_lower()): options.append(name_)
		if options.size()==1: field.text=options[0]+" "
		elif options.size()>1: log_line("   ".join(options))
	else:
		if cursor==history.size(): draft=field.text
		cursor=clampi(cursor+(-1 if key==KEY_UP else 1),0,history.size())
		field.text=draft if cursor==history.size() else history[cursor]
	field.caret_column=field.text.length()

func submit(raw):
	var input=raw.strip_edges()
	if input.is_empty(): return
	if history.is_empty() or history.back()!=input: history.append(input)
	if history.size()>64: history.pop_front()
	cursor=history.size()
	field.clear()
	log_line("> "+input)
	var reply=commands.run(g,input)
	log_line(reply.trim_prefix("!"))
	if reply.begins_with("!"):
		close_console()
		g.notify(reply.substr(1))


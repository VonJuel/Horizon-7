extends CanvasLayer
var g
var page=""
const DRIVE=preload("res://vent_drive.gd")
const CACHE=preload("res://shift_cache.gd")
var thermometer
var diagnostics
var well_ready=false
var adventure
var desktop=preload("res://desktop.gd").new()
var live=["archive","rpg","arcade","chat","pc","mail","monitor","scope","files","report","account","orders","sent","shell","cctv","stats","brief"]
var index=0
var base
var col
var overlay
var mono
var primary=false
var section=0
var inspect_back=""
var weather_label
var mind_label
var online_label
var ink
var gold="ffcc56"
var white="e4e7dc"
var slots=["quick","auto","01","02","03"]
var names=["Быстрое","После сна","Ячейка 01","Ячейка 02","Ячейка 03"]
var preview
var session
const WIN_THEME=preload("res://desk_theme.gd")
var load_back="pause"
var controls={}
var next_control=""
var puzzle_hint

func setup(game):
	g=game
	base=Control.new()
	add_child(base)
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay=preload("res://overlay.gd").new()
	add_child(overlay)
	overlay.setup(game)
	mono=overlay.mono
	var theme=Theme.new()
	theme.default_font=mono
	theme.default_font_size=19
	base.theme=theme

func update_hud():
	overlay.update(self)
	if is_instance_valid(mind_label):
		mind_label.text="СПОКОЙСТВИЕ  %d%%     /     РАССУДОК  %d%%"%[100.-g.s.stress,g.ops.data.sanity]
	if is_instance_valid(diagnostics):
		if page=="well":
			diagnostics.text=g.life.climate_text()
			if well_ready!=(g.life.well_fault()==""):
				open("well")
			elif is_instance_valid(thermometer):
				thermometer.position.x=28.+clampf(g.ops.data.room_temp,0.,35.)*22.
	if session: session.sync_ui()
	if is_instance_valid(online_label):
		online_label.text=g.clock_text()

func rect(parent,p,sz,color):
	var r=ColorRect.new()
	parent.add_child(r)
	r.position=p
	r.size=sz
	r.color=Color(color)
	return r

func line(t,sz=19,color="",parent=null):
	var l=Label.new()
	if parent==null: parent=col
	parent.add_child(l)
	l.text=t
	l.add_theme_color_override("font_color",Color(ink if color=="" else color))
	l.add_theme_font_size_override("font_size",sz)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if session: WIN_THEME.style_label(l,sz,color)
	return l

func row():
	var r=HBoxContainer.new()
	col.add_child(r)
	r.add_theme_constant_override("separation",9)
	return r

func button(t,fn,parent=null,enabled=true,id=""):
	var b=Button.new()
	if parent==null: parent=col
	parent.add_child(b)
	b.text=t
	if id!="": controls[id]=b
	b.disabled=not enabled
	var title=page=="title"
	var heading=title and primary
	b.custom_minimum_size.y=42 if title else 44
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
	b.add_theme_font_size_override("font_size",25 if title else 19)
	b.add_theme_color_override("font_color",Color(gold if heading else ink))
	b.add_theme_color_override("font_hover_color",Color("0a1414"))
	b.add_theme_color_override("font_pressed_color",Color("091612"))
	b.add_theme_color_override("font_disabled_color",Color("728183"))
	var focus_color=gold
	if g.tutorial: focus_color="b4d5ce"
	for k in ["normal","hover","pressed","disabled"]:
		var st=StyleBoxFlat.new()
		var focus=k in ["hover","pressed"]
		st.bg_color=Color(focus_color) if focus else Color("00000000" if title else "1d282c")
		if not title and k=="disabled": st.bg_color=Color("121a1d")
		st.content_margin_left=16
		st.content_margin_right=12
		st.border_color=Color(focus_color if focus else "39474b")
		if not title:
			st.set_border_width_all(1)
			st.border_width_left=3
		b.add_theme_stylebox_override(k,st)
	if title:
		b.text=(">  " if heading else "   ")+t.to_upper()
		b.mouse_entered.connect(func(): b.text=">  "+t.to_upper())
		b.mouse_exited.connect(func(): b.text=(">  " if heading else "   ")+t.to_upper())
		primary=false
	if session: WIN_THEME.style_button(b)
	b.pressed.connect(func():
		g.play("click")
		fn.call())
	return b

func link(t,p,parent=null):
	button(t,open.bind(p),parent,true,p)

func back():
	if session and session.menu.visible:
		session.menu.hide()
		return
	if session and session.active!="":
		session.command(session.active,"close")
		return
	match page:
		"title","dead": return
		"atlas": open("journal")
		"shift_reread": open("journal")
		"reread": open("atlas")
		"belt": open("vent")
		"isolate": open("server")
		"load": open(load_back)
		"inspect": open(inspect_back)
		"settings","credits","save": open("title" if g.was_menu else "pause")
		_: open("")

func open(p):
	if page in ["witness","recorder"] and p!=page and g.station.polar:
		g.station.polar.witness.leave()
	if p=="archive" and not session: p="paper_archive"
	if g.life.requires_power(p) and not g.power():
		open("")
		g.notify("Станция обесточена   /   F — фонарь. Через шахту в C05")
		return
	if p=="belt" and (g.ops.data.vent_stage==0 or g.s.vent or g.s.bag[5]<1): p="vent"
	if g.ops.data.attack and p in live: p="offline"
	if p in live:
		if not session: start_desktop()
		if p=="pc": show_desktop()
		elif p==session.active: render_app(p)
		else: launch_program(p)
		return
	session=null
	thermometer=null
	diagnostics=null
	weather_label=null
	adventure=null
	if p=="map" and page!="map": section=g.s.level
	if p=="inspect" and page!="inspect": inspect_back=page if page in ["bag","store"] else ""
	if p=="load": load_back=page
	if page=="" and p!="":
		g.notice_time=0.
		if g.station.props.held: g.station.props.release(false,true)
	page=p
	controls={}
	next_control=""
	for child in base.get_children():
		base.remove_child(child)
		child.queue_free()
	mind_label=null
	online_label=null
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if p=="" else Input.MOUSE_MODE_VISIBLE
	if p=="": return
	var s=g.s
	var title=p=="title"
	ink=white
	if p=="witness":
		g.station.polar.witness.render(self)
		return
	var size=get_viewport().get_visible_rect().size
	var w=488 if title else 930
	var h=size.y if title else 624
	var origin=Vector2(61,0) if title else ((size-Vector2(w,h))*.5).floor()
	var top=round((size.y-548)/2.) if title else 62
	primary=title
	if title:
		var gradient=GradientTexture2D.new()
		gradient.gradient=Gradient.new()
		gradient.gradient.colors=PackedColorArray([Color("05090bf8"),Color("070e12e3"),Color("070f1266"),Color("0b111410")])
		gradient.gradient.offsets=PackedFloat32Array([0.,.318,.575,1.])
		var wash=TextureRect.new()
		base.add_child(wash)
		wash.texture=gradient
		wash.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		wash.size=size
		wash.mouse_filter=Control.MOUSE_FILTER_IGNORE
		stripes(Vector2(0,size.y-12),size.x,12)
		overlay.text_at(base,"НИИ ПРИКЛАДНОЙ ГЕОФИЗИКИ",Vector2(66,top),Vector2(450,24),18,"8bc4b0")
		var mark=preload("res://mark.gd").new()
		base.add_child(mark)
		mark.position=Vector2(64,top+44)
		overlay.text_at(base,"ЗАПОЛЯРЬЕ   /   −3 200 М   /   1998",Vector2(65,top+132),Vector2(488,25),18,"bdc8bf")
		rect(base,Vector2(65,top+179),Vector2(396,1),"45534f")
		stripes(Vector2(65,top+176),92,7)
		overlay.text_at(base,"СОСТАВ СМЕНЫ    01 ЧЕЛ.",Vector2(66,size.y-77),Vector2(412,25),16,"8db3a8")
	else:
		rect(base,Vector2.ZERO,size,"020708a1")
		rect(base,origin,Vector2(w,h),"506064")
		rect(base,origin+Vector2(2,2),Vector2(w-4,h-4),"0b1216fc")
		rect(base,origin+Vector2(2,2),Vector2(w-4,40),"243033")
		overlay.text_at(base,"ГОРИЗОНТ–7    /    "+"ABCDП"[s.level]+"    "+g.STATION.FLOORS[s.level].to_upper(),origin+Vector2(26,2),Vector2(730,40),17,ink)
		stripes(origin+Vector2(w-143,16),113,11)
	var scroll=ScrollContainer.new()
	base.add_child(scroll)
	scroll.position=origin+Vector2(0,top+202) if title else origin+Vector2(28,top)
	scroll.size=Vector2(388,328) if title else Vector2(w-56,h-top-77)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	col=VBoxContainer.new()
	scroll.add_child(col)
	col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation",4 if title else 10)
	var note
	if not title and p!="dead":
		rect(base,origin+Vector2(28,h-72),Vector2(w-56,1),"35454b")
		var b=button("ESC   Назад" if p!="pause" else "ESC   На станцию",back,base,true,"back")
		b.position=origin+Vector2(28,h-60)
		b.size=Vector2(252,44)
		note=overlay.text_at(base,"НИИ ПГ     /     "+g.clock_text(),origin+Vector2(w-524,h-60),Vector2(494,44),16,"92aca5")
		note.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	match p:
		"title":
			button("Обучение",g.start.bind(true),null,true,"tutorial")
			button("Новая смена",g.start)
			var latest=""
			var stamp=0
			for slot in slots:
				var path=g.save_prefix+slot+".sav"
				if FileAccess.file_exists(path) and FileAccess.get_modified_time(path)>stamp:
					latest=slot
					stamp=FileAccess.get_modified_time(path)
			button("Продолжить",g.restore.bind(latest),null,latest!="")
			link("Загрузить","load")
			link("Настройки","settings")
			link("Авторы","credits")
			button("Выход",get_tree().quit)
		"pause","dead":
			line("Смена прервана" if p=="dead" else "Пауза",32,gold)
			if p=="pause":
				button("F1   "+("Выключить обучение" if g.tutorial else "Включить обучение в этой смене"),g.toggle_tutorial)
				link("Сохранить","save") if g.intro<=0 else line("Сохранение доступно после спуска")
				link("Настройки","settings")
			link("Загрузить","load")
			button("В главное меню   /   без сохранения",g.title)
			line("E  Сесть в кресло    Пробел  Встать     C  Перекур на улице     B04  Защита сети    C05  Дизель\nWASD  Ходьба     Shift  Бег     Ctrl  Присесть     E / R  Действие     F  Фонарь\nT  Часы     M  Карта     J  Журнал     Tab  Рюкзак     1–5  Слот     Q  Положить\nG  Взять / отпустить   R + мышь  Поворот   Колесо  Дистанция   ЛКМ  Бросить\nЛКМ  Использовать     ПКМ  Осмотр     F5 / F9  Быстрое сохранение / загрузка",17)
		"complete":
			line("Обучение пройдено",32,gold)
			line("Отчёт передан, смена сохранена. Сегодня вы сами решаете, чем заняться. Можно исследовать станцию или снова замерить две скважины и отправить новый отчёт.")
			line("После выхода из этого окна время пойдёт. Следите за водой и сытостью в журнале. Еду и воду можно найти в столовой A02.",19,gold)
			line("J  Журнал     M  Карта     Tab  Рюкзак     F  Фонарь\nF5  Сохранить     F9  Загрузить     F1  Подсказки по шагам",18)
			button("Продолжить в песочнице",open.bind(""))
		"credits":
			line("ГОРИЗОНТ-7    /    1998",32,gold)
			line("Движок Godot 4.8   •   GDScript\n\nИнтерфейс — PSX Facility UI\nМодель рук — FPS Arms\nМузыка и звук — Pizza Doggy’s Mystery Packages\nЭмбиент — Crow Shade, It Feels Like\nLiminal Spaces Ambient Pack Vol. 2\nТекстуры, реквизит и звуки — Half-Life Unified SDK, Valve и Gearbox.\nМодели — PSX Anomalies. Графика игры — Tileset.\nЧасть звуков создана процедурно.")
		"load","save":
			line("Сменный архив",30,gold)
			for i in slots.size():
				var k=slots[i]
				if p=="save" and i<2: continue
				var data=g.read_slot(k)
				var r=row()
				var info="свободно" if not data else "день %02d   /   %s"%[data.state.day,"ABCDП"[data.state.level]]
				button(names[i]+"     •     "+info,slot_action.bind(k),r,p=="save" or data!=null)
				if p=="load" and g.read_slot(k+".bak"): button("Резерв",g.restore.bind(k+".bak"),r)
		"settings":
			line("Настройки",30,gold)
			for entry in [["fov","Угол обзора",55,100,1],["sens","Мышь",.0005,.007,.0001],["bob","Покачивание",0,1.5,.1],["brightness","Яркость",.7,1.6,.05],["volume","Громкость",0,1,.05],["ambience","Эмбиент",0,1,.05],["echoes","Пугающие звуки",0,1,.05]]:
				var r=row()
				var l=line(entry[1]+"    "+str(g.opt[entry[0]]),17,"",r)
				l.custom_minimum_size.x=287
				var sl=HSlider.new()
				r.add_child(sl)
				sl.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				sl.min_value=entry[2]
				sl.max_value=entry[3]
				sl.step=entry[4]
				sl.value=g.opt[entry[0]]
				sl.value_changed.connect(func(v):
					l.text=entry[1]+"    "+str(snapped(v,.0001))
					option(entry[0],v,false))
			button("Прослушать эмбиент",g.atmosphere.audition,null,g.opt.ambience>0. and not g.music.playing,"audition")
			button("Разрешение    /    "+["320 × 240","426 × 240","640 × 360","854 × 480","Нативное"][g.opt.res],option.bind("res",(g.opt.res+1)%5))
			button("PSX   /   цвет, атмосфера и помехи   /   "+yn(g.opt.fx),option.bind("fx",not g.opt.fx))
			button("Сглаживание MSAA 2×   /   "+yn(g.opt.aa),option.bind("aa",not g.opt.aa))
			button("Подсказка маршрута   /   "+yn(g.opt.guide),option.bind("guide",not g.opt.guide))
			button("Полный экран   /   "+yn(DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN),fullscreen)
		"lift","map":
			if p=="lift" and not g.power():
				line("ЛИФТ ОБЕСТОЧЕН    /    Аварийная лестница",26,"ff956b")
				line("До C05 идите по скобам в шахте. На уровне C выйдите в коридор и откройте третью дверь слева вручную.")
				line("П    —    A    —    B    —    C    —    D       /       Только рюкзак, без груза",18,gold)
				var order=g.SURVIVAL.SHAFT
				var at=order.find(s.level)
				for offset in [-1,1]:
					if at+offset<0 or at+offset>=5: continue
					var floor_id=order[at+offset]
					button(("Подняться" if offset<0 else "Спуститься")+"    /    "+"ABCDП"[floor_id]+"   "+g.STATION.FLOORS[floor_id],g.life.climb.bind(floor_id),null,true,"ladder"+str(floor_id))
			elif p=="lift":
				line("Грузовой лифт   /   Выберите уровень",26,gold)
				for i in 5: button("ABCDП"[i]+"    "+g.STATION.FLOORS[i]+("     ◂" if i==s.level else ""),g.elevator.request.bind(i),null,true,"floor"+str(i))
				line("Вещи из доставки и предметы из рюкзака можно перевозить на полу кабины.",17,gold)
			else:
				line("СХЕМА СТАНЦИИ",27,gold)
				map_page()
		"journal":
			line(g.clock_text(),26,gold)
			line(g.climate.summary()+"    /    "+g.climate.forecast,17,"9ed9fa")
			line(g.task(),21)
			if g.ops.data.case_stage>0:
				link("Чужая смена    /    Копия журнала Серова"+("    •    Отправлено" if g.ops.data.case_stage==2 else "    •    Ждут в почте ГЕОС"),"shift_reread")
			journal_meters()
			line(g.life.health_text(),18,"addcd4")
			line(g.cleanup.summary(),16,gold)
			var d=g.ops.data
			if d.injury!="" or d.frost or d.illness!="": line("Аптечка лечит болезнь и обморожение от 35,6 °C. Полное лечение и обогрев в A03.",16,gold)
			line("Бак %.1f л   •   Воздух %d%%   •   "%[s.fuel,s.air]+g.life.filter_text(),17,gold)
			line(g.life.climate_text(),17,"9ed9fa")
			line("Квадроцикл   %.1f / 10 л    •    В канистрах %.1f л    •    R у машины для заправки"%[g.ops.data.petrol,g.ops.data.cans],17,gold)
			link("Тайга    /    Найдено журналов %d из %d"%[g.ops.data.notes.size(),TAIGA.SITES.size()],"atlas")
			line("Одежда   %s    •    Сигареты %d    •    C   Перекуры %d / 2"%[clothing(),g.ops.data.smokes,g.ops.data.breaks],17,gold)
			if g.ops.data.attack: line("АТАКА   /   B04   Восстановите серверы",19,"ff9374")
			line(g.ops.title()+"     •     "+g.ops.pending(),17,"8fe3be")
			if g.ops.data.memo!="": line(g.ops.data.memo,16,gold)
			if not g.ops.data.inbox.is_empty(): line("A06   На выдаче предметов   × "+str(g.ops.count_in(g.ops.data.inbox)),17,gold)
			if not g.ops.data.cart.is_empty(): line(g.ops.eta(),17,gold)
			field_summary()
			for k in s.wells: line("D0%d    %.2f °C    %.2f мм"%[k+1,s.wells[k][0],s.wells[k][1]],16)
			line("Личные записи",17,gold)
			var diary=TextEdit.new()
			col.add_child(diary)
			diary.custom_minimum_size.y=90
			diary.text=s.diary
			diary.text_changed.connect(func(): s.diary=diary.text)
			for t in s.history.slice(-4): line(t,16)
		"bag","store": inventory(p)
		"inspect":
			line(g.ITEMS[g.selected]+"    × "+str(s.bag[g.selected]),28,gold)
			show_item()
			line(item_info(g.selected))
			if g.selected<4: button("Использовать",consume.bind(g.selected),null,s.bag[g.selected]>0)
		_: equipment(p)
	if g.tutorial and note:
		tutorial_footer(note,origin+Vector2(296,h-60))

func tutorial_footer(note,pos):
	var help=g.tutor.help_for(self,g.tutor.goal(g))
	if help.is_empty(): return
	note.text=help[0]
	note.position=pos+Vector2(16,0)
	note.size=Vector2(588,44)
	note.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	note.add_theme_font_size_override("font_size",17)
	overlay.bar(note.get_parent(),pos+Vector2(1,3),Vector2(3,38),gold)
	note.add_theme_color_override("font_color",Color(gold))
	next_control=help[1]
	if not controls.has(next_control): return
	var b=controls[next_control]
	if b.disabled: return
	if page=="pc":
		var highlight=StyleBoxFlat.new()
		highlight.bg_color=Color("493818")
		highlight.border_color=Color(gold)
		highlight.set_border_width_all(2)
		b.add_theme_stylebox_override("normal",highlight)
		b.add_theme_color_override("font_color",Color(gold))
		return
	if next_control=="slot4":
		overlay.bar(b,Vector2(8,98),Vector2(98,4),gold)
		return
	var st=b.get_theme_stylebox("normal").duplicate()
	b.text=">  "+b.text
	st.bg_color=Color("493818")
	st.border_color=Color(gold)
	st.border_width_left=6
	b.add_theme_stylebox_override("normal",st)
	b.add_theme_color_override("font_color",Color(gold))
	for state in ["hover","pressed"]:
		var lit=b.get_theme_stylebox(state).duplicate()
		lit.bg_color=Color(gold)
		lit.border_color=Color(gold)
		b.add_theme_stylebox_override(state,lit)

func yn(v): return "ВКЛ" if v else "ВЫКЛ"
func option(key,v,rebuild=true):
	g.opt[key]=v
	g.apply_options()
	FileAccess.open(g.save_prefix+"prefs",FileAccess.WRITE).store_var(g.opt)
	if rebuild: open(page)
func fullscreen():
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
	open(page)
func slot_action(k):
	if page=="save":
		g.save_slot(k)
		open("")
	else: g.restore(k)
func travel(i):
	if not g.power(): return open("lift")
	g.station.props.snapshot(i)
	g.s.doors.lift=true
	g.build(i)
	g.body.position=g.station.free_position(g.body.position,g.capsule.radius)
	g.play("door")
	open("")
	g.notify("ABCDП"[i]+"   /   "+g.STATION.FLOORS[i])
func select_item(i):
	g.selected=i
	open(page)
func transfer(i,n):
	if n not in [-1,1] or i<0 or i>=g.s.stock.size(): return
	if (n>0 and g.s.stock[i]<1) or (n<0 and g.s.bag[i]<1): return
	if n>0:
		if not g.acquire(i): return
	else: g.s.bag[i]-=1
	g.s.stock[i]-=n
	open(page)
func consume(i):
	g.use(i)
	open(page)

func equipment(p):
	var s=g.s
	match p:
		"case":
			line("Личное дело   /   07",30,gold)
			line("Чемодан оставлен в каюте.\n\nВы — младший геофизик на одиночной вахте. После консервации нижней галереи институт вновь получил сигнал с глубины. Выясните, что фиксируют скважины.\n\nВернитесь к лифту. На задней стене кабины выберите B, затем первую дверь слева и почту ГЕОС.\n\nM   Схема станции      J   Задачи      F   Фонарь")
		"recorder":
			g.station.polar.witness.deck(self)
		"shift_copy","shift_reread":
			CACHE.slip(self)
			preload("res://witness.gd").hint(self)
			if g.ops.data.case_stage==1: line("В почте ГЕОС укажите время странного вызова. Премия 850 руб.",17)
		"archive","paper_archive":
			if p=="archive" and g.ops.data.case_stage>0:
				CACHE.slip(self)
				link("Вернуться в почту","mail")
			line("Дело 17    /    ноябрь 1974",28,gold)
			line("Когда мы сняли питание с насосов, ровная полоса исчезла. Остались короткие пачки. На второй трассе гребень приходит на сорок миллисекунд позже.\n\nЗаписал на полях — проверить ещё раз после затопления выработки. Не успели. Завтра опечатывают нижнюю станцию.")
		"bed":
			line("Отбой    /    "+g.clock_text(),27,gold)
			line("Отчёт отправлен." if s.sent else "Без отчёта не будет оплаты за исследование.")
			line("На счёте %d руб.   /   Запасы на складе после сна не пополняются."%g.ops.data.cash,17)
			if not g.ops.data.claimed: line("Несданный наряд сменится новым. "+g.ops.pending(),17,gold)
			if not g.ops.data.cart.is_empty(): line("Утром в A06 будет ждать доставка.",17,"8fe3be")
			if not safe_night(): line("Сон опасен. Нужны дизель, вытяжка, обогрев и не менее 40% воздуха.",17,"ff956b")
			button("Спать до 07∶00 и сохранить смену",sleep_day,null,safe_night(),"sleep")
		"eat":
			line("Столовая   /   запасы C01",29,gold)
			button("Налить воду   /   1 фляга со склада  × %d"%s.stock[0],meal.bind(0),null,s.stock[0]>0)
			button("Заварить лапшу   /   1 паёк",meal.bind(1),null,g.power() and s.bag[1]>0)
			button("Сварить кофе   /   1 фляга со склада",meal.bind(2),null,g.power() and s.stock[0]>0)
		"belt": DRIVE.new().setup(g)
		"grid","gen","pump","vent":
			if p in ["pump","vent"] and s[p]: g.ops.mark(p)
			if p=="grid" and not s.outage: g.ops.mark("light")
			if p=="gen" and s.gen and s.fuel>0.: g.ops.mark("diesel")
			line({"grid":"Линия приборов D","gen":"Дизель","pump":"Насос","vent":"Вытяжка"}[p]+"   /   "+yn(s[p]),26,gold)
			line(status())
			if p=="gen":
				line("Бак  %.1f / 100 л    •    Запас  %.1f л"%[s.fuel,g.ops.data.diesel],18,gold)
				button("Заправить из резерва",refill,null,g.ops.data.diesel>0 and s.fuel<100,"refuel")
				if s.fuel<=0. and g.ops.data.diesel<=0.:
					button("Ручной насос   /   Остаток из труб   %d / 5   •   9 л за 12 бодрости и 8 воды"%g.ops.data.manual_prime,g.life.prime,null,true,"prime")
				button("Дизель 50 л в A06   /   550 руб.   •   На счёте %d руб."%g.ops.data.cash,radio_order,null,g.power() and g.ops.count_in(g.ops.data.cart)<3 and g.ops.data.cash>=g.ops.PRICE[10],"radio")
				line("Остановка дизеля отключает всю станцию и сбивает привод вытяжки. После запуска нужен ремонт в C04.",16,"ffac83")
				line(g.ops.eta()+"   На выдаче в A06   × "+str(g.ops.data.inbox.get(10,0)) if g.power() else "Сначала заправьте бак и запустите дизель. Рация и выдача A06 обесточены.",16)
			if p=="grid":
				button("Сброс реле освещения",change.bind("outage",false))
				line("Если вода выше 52 см, запустите насос C03. Для замеров уровень должен упасть до 18 см.",17)
			if p=="vent":
				line(g.life.climate_text(),17)
				button("Обогрев D    /    "+yn(s.heat_on),change.bind("heat_on",not s.heat_on))
				if not s.vent:
					line("Снимите кожух ключом из шкафа C06. Совместите шкивы, натяните ремень и запустите мотор.",17,gold)
					button("Снять кожух и начать ремонт" if g.ops.data.vent_stage==0 else "Продолжить ремонт",DRIVE.isolate.bind(g),null,s.bag[5]>0,"repair")
					return
			button("Остановить" if s[p] else {"grid":"Заменить предохранитель","gen":"Запустить","pump":"Подтянуть муфту ключом"}[p],repair.bind(p),null,p!="gen" or s.fuel>0.,"repair")
		"well":
			line("Деформометр   /   D0"+str(index+1),27,gold)
			well_ready=g.life.well_fault()==""
			diagnostics=line(g.life.climate_text(),17,"8fe3be" if well_ready else "ff956b")
			if not well_ready:
				var meter=Control.new()
				col.add_child(meter)
				meter.custom_minimum_size=Vector2(0,134)
				rect(meter,Vector2.ZERO,Vector2(850,134),"081014")
				for zone in [[0,18,"305474"],[18,22,"218452"],[22,35,"7d4132"]]:
					rect(meter,Vector2(30+zone[0]*22,48),Vector2((zone[1]-zone[0])*22,26),zone[2])
				for v in [0,5,10,15,18,22,25,30,35]:
					rect(meter,Vector2(30+v*22,76),Vector2(2,8),"84a1ac")
					overlay.text_at(meter,str(v)+"°",Vector2(22+v*22,88),Vector2(48,23),15,"a4bfd0")
				overlay.text_at(meter,"ВОЗДУХ В ПОМЕЩЕНИИ",Vector2(30,10),Vector2(360,30),16,"a4bfd0")
				overlay.text_at(meter,"НОРМА",Vector2(447,10),Vector2(80,30),16,"78efbe")
				thermometer=rect(meter,Vector2(28+g.ops.data.room_temp*22.,40),Vector2(5,41),"ffd483")
				line("Калибровка и запись приостановлены. Прибор разблокируется автоматически.",18)
				line("C01   Линия D        C03   Откачка        C04   Вытяжка и обогрев",17,gold)
				return
			var sample=g.sample(index)
			line("Порода   %.2f °C     •     Смещение   %.2f мм"%sample)
			if s.previous.has(index): line("Прошлая запись   %.2f °C     •     %.2f мм"%s.previous[index])
			line("Эталон 10.00 мВ    /    На выходе %.2f мВ"%(10+s.offset[index]*.25))
			var r=row()
			button("− 0.25 мВ",calibrate.bind(-1),r,true,"minus")
			button("+ 0.25 мВ",calibrate.bind(1),r,true,"plus")
			button("Внести в журнал",measure,null,s.offset[index]==0 and g.power() and not s.failure,"measure")
			line("Выровняйте выход по эталону. Для записи нужна исправная линия.",16)
		"rpg","arcade":
			adventure=preload("res://lighthouse.gd").new() if p=="rpg" else preload("res://forest_guard.gd").new()
			col.add_child(adventure)
			adventure.setup(g)
		"chat": g.mind.radio.show_chat(self)
		"mast": g.mind.radio.cabinet(self)
		"account": account_page()
		"cold":
			line("ШЛЮЗ    /    "+g.climate.summary(),21,gold)
			line("На вас сейчас — "+clothing()+". Без полного комплекта вы замёрзнете. В тамбуре есть шкаф с двумя жёлтыми полосами.")
			button("Надеть весь комплект и открыть шлюз",airlock.bind(true))
			button("Выйти как есть",airlock.bind(false))
		"atlas":
			line("ЭКСПЕДИЦИЯ   /   ТАЙГА",24,gold)
			var total=TAIGA.SITES.size()
			line("Открыто мест %d / %d    •    Найдено записей %d / %d"%[g.ops.data.found.size(),total,g.ops.data.notes.size(),total])
			if g.ops.data.notes.is_empty(): line("По слухам, в сотне метров к северо-западу от шлюза осталось зимовье. Внутри ищите жёлтый журнал на ящике.")
			if not g.ops.data.found.has(TAIGA.CITY):
				line("На старой схеме виден Полярск. От ворот около 650 м на север и 285 м на восток. Ищите панельные дома за лесом.",17,gold)
			for i in g.ops.data.found:
				var nameplate=TAIGA.SITES[i][1]
				if g.ops.data.notes.has(i): button(nameplate,show_note.bind(i))
				elif i==TAIGA.CITY: line(nameplate+"    /    Жёлтый журнал на ящике у остановки",17,gold)
				else: line(nameplate+"    /    Журнал ещё не прочитан",17,gold)
		"expedition","reread":
			line(TAIGA.SITES[index][1].to_upper(),26,gold)
			line("ПОЛЕВАЯ ЗАПИСЬ   /   1974     •     Собрано %d из %d"%[g.ops.data.notes.size(),TAIGA.SITES.size()],17,"82e6bb")
			line(TAIGA.SITES[index][2],21)
			if g.ops.data.notes.size()==TAIGA.SITES.size(): line("Архив собран. Все записи отмечены в журнале экспедиции.",18,gold)
			line("M   Карта    /    J   Журнал экспедиции",17)
		"field_filter":
			var step=g.ops.data.filter_step
			line(g.life.filter_text(),17,gold)
			line("ПОЛИГОН    /    Блок продувки",26,gold)
			line(["Воздухозаборник обледенел. Оба сканера остановлены.","Кассета снята. В складках сетки плотно набит снег.","Сетка чистая. Верните кассету в гнездо.","Давление в норме. Снимите показания на двух постах с антеннами."][step])
			if step<3: button(["Снять кассету","Очистить фильтр от наледи","Вернуть кассету в гнездо"][step],service_filter,null,true,"service")
		"scanner":
			line("ПОЛИГОН    /    "+["01    ЗАПАД","02    ВОСТОК"][index],26,gold)
			if g.ops.data.filter_step<3:
				line("Нет продувки. Очистите фильтр на поляне к северу от ворот.",20,"ff9374")
			elif g.ops.data.field.has(index):
				line("Замер внесён в журнал    /    J",20,"82e6bb")
				line(g.ops.data.field[index])
			else:
				line("Сигнал устойчив. Сравните время прихода волны на двух постах.")
				line(scan_value(),22,"82e6bb")
				button("Внести замер в полевой журнал",log_scan,null,true,"log_scan")
		"wardrobe":
			line("ЗИМНЕЕ СНАРЯЖЕНИЕ    /    %.0f °C"%g.climate.temperature,26,gold)
			line("Сейчас на вас — "+clothing()+". Для выхода на мороз нужны обе части комплекта. В тёплом тамбуре можно отогреться.")
			button("Надеть весь комплект",dress.bind(3))
			button(("Снять" if g.ops.data.outfit&1 else "Надеть")+"   /   Парка и меховая шапка",dress.bind(g.ops.data.outfit^1))
			button(("Снять" if g.ops.data.outfit&2 else "Надеть")+"   /   Утеплённые брюки и сапоги",dress.bind(g.ops.data.outfit^2))
			button("Переодеться в рабочую форму",dress.bind(0))
			if s.level==4: button("Вернуть квадроцикл к шлюзу",g.station.polar.quad.recover)
		"offline":
			line("ГЕОС–98   /   НЕТ СВЯЗИ",28,"ff9374")
			line("Серверы заблокированы. Войдите в B04 на научном уровне, вторая дверь справа от лифта. Нажмите E у любой серверной стойки.")
			line("Пока есть питание, топливо можно заказать по рации C05.",18,gold)
		"server":
			line("B04   /   ЗАЩИТА СЕРВЕРОВ",28,gold)
			line("АТАКА   •   Сеть ГЕОС отключена" if g.ops.data.attack else "СЕТЬ В НОРМЕ   •   Все три сектора доступны",19,"ff927c" if g.ops.data.attack else "82e6bb")
			line("Запомните порядок светящихся узлов и повторите его в трёх секторах. После ошибки можно повторить текущий сектор.")
			button("Отразить атаку" if g.ops.data.attack else "Начать тренировку",g.incidents.begin.bind(not g.ops.data.attack),null,true,"defend")
		"isolate": g.incidents.build_panel(self)
		"protected":
			line("B04   /   3 ИЗ 3",28,gold)
			line("Тренировка завершена." if g.incidents.training else "Атака отражена. Все службы ГЕОС снова доступны.",22,"82e6bb")
		"brief": briefing()
		"receiving": receiving()
		"mail":
			if not s.registered and s.day==1:
				s.failure=true
				s.grid=false
				g.station.refresh()
				if g.tutorial: g.play("alert")
				else: g.incidents.alarm("Обрыв линии   /   C01   Замените предохранитель")
			s.registered=true
			if s.failure: line("АВАРИЯ   /   Обрыв линии D. В C01 возьмите предохранитель из серой картотеки и замените его в щите. Скважины ждут основную линию.",18,gold)
			line("ВХОДЯЩИЕ    /    НИИ ПГ    •    Вахта "+str(s.day),24)
			if not g.tutorial: CACHE.mail(self)
			line(["Доступ подтверждён. Нужна фоновая запись для повторного запуска линии.","Участились низкие частоты. Исключите наводку двигателя.","Сравните сигнал с делом 17 в архиве B03.","Увеличилось смещение. Контролируйте поправку датчиков.","Если внизу вода, сначала запустите откачку.","Контракт можно продлить. Сохраняйте копии на дискете."][min(5,int((s.day-1)/5))])
			line("Снимите две точки D, отстройте ноль по эталону. В ГЕОС включите прибор, проверьте датчик, выберите полосу для "+str(s.freq)+" Гц. Сохраните запись. У шлюза сядьте на квадроцикл. Довезите полевой комплект до каждого прибора. Очистите фильтр на северной поляне и запишите показания обоих сканеров. Вернитесь в ГЕОС за отчётом.")
			line("Пачки с паузами — движение пород. Ровный непрерывный тон — наводка. Питание и насосы обслуживаются в C.",18,gold)
			link("От начальника смены   /   "+g.ops.title(),"brief")
		"monitor":
			diagnostics=line(status()+"\n"+g.life.climate_text(),17)
			weather_label=line(g.climate.summary()+"    /    "+g.climate.forecast,17,gold)
			for i in 4:
				button("Свет    /    "+"ABCDП"[i]+"    "+yn(s.lights[i]),switch_light.bind(i))
			button("Обогрев    /    "+yn(s.heat_on),change.bind("heat_on",not s.heat_on))
			button("Реле коридоров    /    "+yn(not s.outage),change.bind("outage",not s.outage))
			for t in s.history.slice(-3): line(t,15)
		"orders":
			orders_page()
		"scope":
			var graph=preload("res://graph.gd").new()
			graph.g=g
			col.add_child(graph)
			graph.custom_minimum_size.y=160
			var r=row()
			button("Питание "+yn(s.online),setting.bind("online",not s.online),r,true,"online")
			button("Датчик "+("✓" if s.sensor else " / тест"),setting.bind("sensor",true),r,s.online,"sensor")
			button("Канал "+str(s.channel+1),setting.bind("channel",1-s.channel),r)
			r=row()
			button("Усиление ×"+str(s.gain),setting.bind("gain",s.gain%3+1),r,true,"gain")
			button(["1–4 Гц","5–9 Гц"][s.band],setting.bind("band",1-s.band),r,true,"band")
			button("Фильтр "+yn(s.filter),setting.bind("filter",not s.filter),r,true,"filter")
			line("Пик %d Гц    /    Шум %.2f    /    Окно 3 с    /    %.2f мВ"%[s.freq,.02 if s.filter else .26,s.amplitude*s.gain],17)
			line("Держите пик в полосе и амплитуду до 1 мВ. Смена настройки очищает буфер.",16,gold)
			r=row()
			button("Записать 3 с",record,r,s.online and s.sensor,"record")
			button("Сохранить трассу",save_trace,r,not s.trace.is_empty(),"save_trace")
		"files":
			line("Локальный архив    /    "+str(s.files.size())+"     A∶   "+str(s.disk.size()))
			for file in s.files.slice(-6): line("Г7_%03d    /    канал %d    %d Гц    %.2f мВ     %s"%[file.day,file.channel+1,file.freq,file.peak,"годна" if file.ok else "брак"],17)
			button("Скопировать последнюю на A∶",copy_disk,null,s.bag[6]>0 and not s.files.is_empty())
			button("Прочесть A∶",read_disk,null,s.bag[6]>0 and not s.disk.is_empty())
		"report":
			var ok=g.good_trace()
			field_summary()
			line("Сводка № %03d     /     Точек %d     /     Трасса %s"%[s.day,s.wells.size(),"готова" if ok else "нужна годная запись"],21)
			for k in s.wells: line("D0%d     %.2f °C     %.2f мм"%[k+1,s.wells[k][0],s.wells[k][1]])
			if g.tutorial and ok and not s.sent:
				var saved=preload("res://graph.gd").new()
				saved.g=g
				saved.samples=s.files[-1].data
				col.add_child(saved)
				saved.custom_minimum_size.y=114
			line("Укажите источник сигнала. За верный ответ +1000 руб. Одна попытка.",17,gold)
			for i in 2: button(["Геологическое событие","Техническая наводка"][i],submit.bind(i),null,ok and g.field_next()==3 and not s.sent and s.wells.size()>=2 and s.registered and not s.failure and s.vent,"choice"+str(i))
			if not s.registered: line("Сначала откройте почту.")
			if s.failure: line("Восстановите линию скважин в C01.")
			if not s.vent: line("Для отправки восстановите вытяжку в C04.",17,gold)
			if s.sent: line(s.reports[-1])
		"stats":
			line("ОТЧЁТНОСТЬ    /    "+str(s.day)+" сут.",24)
			line("Передано заключений   %d     •     Подтверждено   %d\nТрасс в архиве   %d     •     Событий   %d"%[s.reports.size(),s.score,s.files.size(),s.history.size()])
			for t in s.history.slice(-8): line(t,16)
		"sent":
			line("Подтверждено институтом   /   "+str(s.score)+" из "+str(s.reports.size()))
			for t in s.reports.slice(-10): line(t,17)
		"cctv":
			line("КАМЕРА    /    "+"ABCDП"[s.level]+"–00     •     ПРЯМОЙ ЭФИР",19,gold)
			var feed=SubViewportContainer.new()
			col.add_child(feed)
			feed.custom_minimum_size.y = 340
			var mat = g.psx.setup_feed(feed, g.opt.fx)
			var toggle = func(): g.psx.toggle_thermal(mat, controls["thermal"])
			controls["thermal"] = button("Палитра   /   Обычная", toggle, null, true, "thermal")
			feed.stretch=true
			feed.stretch_shrink=2
			feed.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
			var video=SubViewport.new()
			video.positional_shadow_atlas_16_bits=false
			feed.add_child(video)
			video.world_3d=g.vp.world_3d
			var camera=Camera3D.new()
			video.add_child(camera)
			camera.environment=g.cam.environment
			camera.position=Vector3(1.3,2.58,1.5)
			camera.look_at(Vector3(0,1,-7))
			camera.current=true
			for corner in [Vector2(8,12),Vector2(618,12),Vector2(8,424),Vector2(618,424)]:
				var coord=Vector2(8 if corner.x<100 else 848,9 if corner.y<100 else 287)
				overlay.sprite(feed,"Camera_Overlay",coord,Vector2(16,44),Rect2(corner,Vector2(16,44)))
		"shell":
			line("H7 >    status    /    time    /    task")
			var input=LineEdit.new()
			WIN_THEME.style_input(input)
			controls.command=input
			col.add_child(input)
			var out=line("")
			input.text_submitted.connect(func(t):
				out.text={"status":status(),"time":g.clock_text(),"task":g.task()}.get(t.strip_edges(),"Неизвестная команда")
				input.clear())
			input.grab_focus()

func status():
	var s=g.s
	var on=g.power()
	return "Линия D %s   •   Дизель %s   •   Бак %d%%\nНасос %s   /   Вода %.1f см     •     Вытяжка %s   /   Воздух %d%%"%[yn(on and s.grid),yn(on),s.fuel,yn(on and s.pump),s.water*100,yn(on and s.vent),s.air]

func safe_night():
	return g.power() and g.s.vent and g.s.heat_on and g.s.air>=40.

func sleep_day():
	if not safe_night(): return
	var completed=g.tutorial and g.s.sent
	if completed: g.tutorial=false
	g.next_day()
	g.save_slot("auto")
	open("complete" if completed else "")
func meal(i):
	if not g.power() or i not in [0,1,2]: return
	if i==1 and g.s.bag[1]<1: return
	if i!=1:
		if g.s.stock[0]<1: return
		g.s.stock[0]-=1
	match i:
		0: g.s.drink=100.
		1:
			g.s.bag[1]-=1
			g.s.food=100.
		2:
			g.s.energy=min(100,g.s.energy+23)
			g.s.drink=max(0,g.s.drink-7)
	open("")
	g.notify("Состояние обновлено   /   J")
func change(key,v):
	if key=="fuel": g.ops.mark("fuel")
	g.s[key]=v
	g.station.refresh()
	open(page)
func repair(p):
	var s=g.s
	if p!="gen" and not g.power(): return
	if p=="vent" and not s.vent: return DRIVE.isolate(g)
	if p=="gen" and s.gen:
		open("")
		g.play("machine_off")
		return g.life.trip("Дизель остановлен")
	if p=="vent": g.ops.data.vent_stage=0
	if not s[p]:
		if p=="grid":
			if s.water>.52 or s.bag[4]<1: return g.notify("Нужны сухая линия и предохранитель")
			s.bag[4]-=1
			s.failure=false
		if p in ["vent","pump"] and s.bag[5]==0: return g.notify("Возьмите ключ на складе")
		if p=="gen" and s.fuel<=0: return g.notify("Бак пуст")
	var start=not s[p]
	g.play("machine_on" if start else "machine_off",g.body.position,-15.)
	s[p]=start
	g.station.refresh()
	open("")
	g.arms.action(("fuse" if p=="grid" else "wrench") if start and p!="gen" else "switch")
	if p=="gen" and start: g.life.report("Дизель запущен   /   Проверьте C04 и запас топлива")
	g.cooldown=.42
func switch_light(i):
	g.s.lights[i]=not g.s.lights[i]
	g.station.refresh()
	open(page)
func calibrate(n):
	if g.life.well_fault()!="": return
	g.s.offset[index]=clamp(g.s.offset[index]+n,-20,20)
	open(page)
func measure():
	if g.life.well_fault()!="" or g.s.offset[index]!=0: return
	g.s.wells[index]=g.sample(index)
	g.play("ok")
	open("")
	g.notify("Данные внесены   /   J")
func setting(key,v):
	g.s.trace=[]
	change(key,v)
func record():
	var s=g.s
	s.trace=[]
	for i in 360: s.trace.append(g.signal_at(g.wave_time-3+i/120.))
	s.record={"day":s.day,"channel":s.channel,"freq":s.freq,"peak":s.amplitude*s.gain,"ok":(s.freq<=4)==(s.band==0) and s.filter and s.amplitude*s.gain<=1.,"data":s.trace}
	open(page)
func save_trace():
	g.s.files.append(g.s.record.duplicate(true))
	open("files")
func copy_disk():
	g.s.disk.append(g.s.files[-1].duplicate(true))
	open(page)
func read_disk():
	g.s.files.append(g.s.disk[-1].duplicate(true))
	open(page)
func submit(i):
	var s=g.s
	if s.sent or g.field_next()!=3 or not g.power() or s.wells.size()<2 or not s.vent: return
	s.sent=true
	if i==s.origin:
		s.score+=1
		g.ops.post(1000,"Подтверждённый отчёт")
	s.reports.append("День %02d    %s    /    %s"%[s.day,["Сдвиг","Наводка"][i],"подтверждено   +1000 руб." if s.origin==i else "вывод отклонён"])
	s.reports[-1]+="\n"+g.ops.data.field[0]+"    •    "+g.ops.data.field[1]
	s.outage=true
	g.station.refresh()
	g.play("ok")
	open("sent")




func show_item():
	col.add_child(item_view(266))
	line("Вращение   /   удерживайте левую кнопку мыши",16,gold)

func item_view(h):
	var surface=SubViewportContainer.new()
	surface.custom_minimum_size.y=h
	surface.stretch=true
	surface.stretch_shrink=2
	surface.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var vp=SubViewport.new()
	surface.add_child(vp)
	vp.own_world_3d=true
	vp.transparent_bg=true
	preview=preload("res://item.gd").new()
	vp.add_child(preview)
	preview.make(g.selected)
	preview.rotation=Vector3(.2,-.42,.09)
	var c=Camera3D.new()
	vp.add_child(c)
	c.position.z=.56
	c.fov=42
	c.current=true
	for i in 2:
		var l=DirectionalLight3D.new()
		vp.add_child(l)
		l.rotation=Vector3(-.7,-.6+i*2.8,0)
		l.light_energy=1.7 if i==0 else .75
	return surface

func stripes(pos,width,height):
	# Reuse only the hazard border. All labels stay localised.
	var strip=overlay.sprite(base,"Title_Menu",pos,Vector2(width,height),Rect2(0,448,640,32))
	strip.stretch_mode=TextureRect.STRETCH_TILE
	strip.modulate=Color("ffcb9a")

func item_info(i):
	return ["Фляга питьевой воды. Утоляет жажду.","Сухой паёк. Можно разогреть в A02.","Сменный элемент питания фонаря.","Восстанавливает до 45 здоровья и лечит травмы. При температуре тела от 35,6 °C снимает болезнь и обморожение.","Восстанавливает линию скважин в C01.","Для ремонта насоса C03 и вытяжки C04.","Магнитный носитель для архива ГЕОС–98."][i]

func inventory(p):
	var s=g.s
	var i=g.selected
	var count=s.bag.reduce(func(a,b):return a+b)
	var headline=row()
	line("СКЛАД  /  РЮКЗАК" if p=="store" else "РЮКЗАК",27,gold,headline).custom_minimum_size.x=445
	var summary=line("%.2f / 9 кг     •     %d / 16 мест"%[g.weight(),count],18,"b5c5c1",headline)
	summary.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	summary.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	line(g.cleanup.summary(),16,"addcd4")
	var belt=row()
	belt.add_theme_constant_override("separation",11)
	for k in g.ITEMS.size():
		var slot=Button.new()
		belt.add_child(slot)
		controls["slot"+str(k)]=slot
		slot.custom_minimum_size=Vector2(114,105)
		slot.focus_mode=Control.FOCUS_NONE
		slot.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		slot.tooltip_text=g.ITEMS[k]
		for state in ["normal","pressed","hover"]:
			var frame=StyleBoxTexture.new()
			frame.texture=overlay.picture("Slot_Selected" if k==i or state=="pressed" else ("Slot_Hover" if state=="hover" else "Slot_Empty"))
			frame.set_texture_margin_all(12)
			slot.add_theme_stylebox_override(state,frame)
		slot.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		var icon=Control.new()
		icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		icon.position=Vector2(25,16)
		draw_item(icon,k)
		if s.bag[k]==0: icon.modulate.a=.38
		if k<5: overlay.text_at(slot,str(k+1),Vector2(11,6),Vector2(24,23),15,"9eafaf")
		overlay.text_at(slot,"× "+str(s.bag[k]),Vector2(68,75),Vector2(38,20),16,gold if i==k else white)
		slot.pressed.connect(select_item.bind(k))
	var panel=row()
	panel.add_theme_constant_override("separation",24)
	var preview_space=ColorRect.new()
	panel.add_child(preview_space)
	preview_space.custom_minimum_size=Vector2(306,244)
	preview_space.color=Color("111d20")
	var surface=item_view(244)
	preview_space.add_child(surface)
	surface.size=Vector2(306,244)
	var details=VBoxContainer.new()
	panel.add_child(details)
	details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation",10)
	line(g.ITEMS[i].to_upper()+"    /    %.2f кг"%g.WEIGHT[i],23,gold,details)
	line(item_info(i),18,white,details)
	if p=="store":
		line("Склад C01   /   остаток × "+str(s.stock[i]),18,"9ccabd",details)
		var move_row=HBoxContainer.new()
		details.add_child(move_row)
		move_row.add_theme_constant_override("separation",8)
		button("Взять",transfer.bind(i,1),move_row,s.stock[i]>0,"take")
		button("Вернуть",transfer.bind(i,-1),move_row,s.bag[i]>0,"return")
	elif i<4: button("Использовать",consume.bind(i),details,s.bag[i]>0)
	button("Осмотреть",open.bind("inspect"),details)
	line("1–5  Быстрый выбор    /    ЛКМ  Использовать    /    Q  Положить",16,"9db0af")

func draw_item(host,i):
	if i in [2,3]:
		overlay.sprite(host,"Icon_Battery" if i==2 else "Icon_MedKit",Vector2.ZERO,Vector2(64,64))
		return
	var shapes=[
		[[24,2,16,10,"484d43"],[17,12,30,46,"4d644e"],[11,18,42,36,"809369"],[17,18,5,36,"b8ad83"],[41,18,5,36,"554331"],[24,2,16,3,"bfc2ad"]],
		[[11,7,42,50,"c4c1a9"],[11,12,42,40,"af4932"],[11,9,6,46,"ffffff44"],[11,23,42,15,"ebc77b"],[37,23,12,15,"c39550"],[47,12,6,39,"00000044"]],
		[],[],
		[[22,6,20,52,"d6ab69"],[25,17,14,30,"7c9c96"],[30,17,4,30,"fef1be"],[22,6,4,12,"fff8c2"],[22,46,4,12,"fff8c2"]],
		[[16,6,9,22,"87999d"],[39,6,9,22,"a5b1af"],[20,20,24,12,"c1cac7"],[27,28,10,30,"8d9e9c"],[26,36,12,23,"ae5733"]],
		[[7,7,50,50,"4d6575"],[17,7,30,20,"b8bfb5"],[35,10,8,14,"162829"],[14,32,36,25,"ebe2c7"],[18,37,28,3,"ae5533"],[18,43,22,2,"7a8280"]]]
	for r in shapes[i]: overlay.bar(host,Vector2(r[0],r[1]),Vector2(r[2],r[3]),r[4])

func map_page():
	var s=g.s
	var tabs=row()
	for f in 5:
		var b=button("ABCDП"[f]+"  "+["Жилой","Научный","Технический","Глубинный","Поверхность"][f],map_floor.bind(f),tabs,true,"floor"+str(f))
		if f==section: b.add_theme_color_override("font_color",Color(gold))
	if section==4:
		line("ПОВЕРХНОСТЬ   /   "+g.climate.summary(),20,gold)
		polar_map()
		line("N   Компас / домой / приборы    •    E   Сесть или сойти    •    Пробел   Тормоз",17)
		line("R у машины   /   Бак %.1f л   •   Канистры %.1f л   •   Заказ в ГЕОС"%[g.ops.data.petrol,g.ops.data.cans],19,gold)
		return
	var goal=g.tutor.goal(g) if g.tutorial else {}
	var accent="60edcf"
	var plan=Control.new()
	col.add_child(plan)
	plan.custom_minimum_size.y=320
	var track="436665"
	var current=g.body.position
	var room_id=g.tutor.room_at(current)
	overlay.bar(plan,Vector2(433,26),Vector2(8,267),track)
	overlay.text_at(plan,"Д–7    /    ЕЩЁ 170 М" if section==3 else "КОНЕЦ ЛИНИИ",Vector2(297,0),Vector2(280,22),16,"93b8ad").horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	for i in 6:
		var right=i%2==1
		var y=30+(2-int(i/2))*79
		var here=section==s.level and room_id==i
		var target=g.tutorial and section==goal.level and i==goal.room
		var pos=Vector2(490 if right else 10,y)
		overlay.bar(plan,Vector2(437 if right else 381,y+27),Vector2(57,6),track)
		overlay.bar(plan,pos,Vector2(374,62),accent if target else (gold if here else track))
		overlay.bar(plan,pos+Vector2(2,2),Vector2(370,58),"16433e" if target else ("312e21" if here else "132022"))
		overlay.text_at(plan,"ABCDП"[section]+"0"+str(i+1),pos+Vector2(17,0),Vector2(60,62),20,gold if here else "8ad4c4")
		overlay.text_at(plan,g.STATION.ROOMS[section][i],pos+Vector2(78,0),Vector2(266,62),19)
	if g.tutorial and s.level!=goal.level and section==s.level:
		overlay.bar(plan,Vector2(368,270),Vector2(138,46),accent)
	overlay.bar(plan,Vector2(371,273),Vector2(132,40),"394b4e")
	overlay.text_at(plan,"ЛИФТ",Vector2(371,273),Vector2(132,40),19).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	if section==s.level:
		var mark=Vector2(437,clamp(261+(current.z-2)*6.55,18,261))
		if room_id>=0: mark=Vector2(843 if room_id%2 else 362,61+(2-int(room_id/2))*79)
		elif current.z>2: mark=Vector2(391,293)
		overlay.bar(plan,mark-Vector2(9,9),Vector2(18,18),"111717")
		overlay.bar(plan,mark-Vector2(6,6),Vector2(12,12),gold)
	var arrival="    /    A06   Груз на выдаче" if not g.ops.data.inbox.is_empty() else ""
	line("■  Вы на уровне "+"ABCDП"[s.level]+"     /     До лифта %.0f м"%g.body.position.distance_to(Vector3(0,0,4))+arrival,18,gold)

func map_floor(i):
	section=i
	open("map")

func journal_meters():
	var s=g.s
	var strip=Control.new()
	col.add_child(strip)
	strip.custom_minimum_size.y=53
	var d=g.ops.data
	for i in 4:
		var v=[s.hp,s.run,100-s.stress,d.sanity][i]
		var x=i*219
		var colr="ff976c" if v<40. else "abd5cb"
		overlay.text_at(strip,["Здоровье","Выносливость","Спокойствие","Рассудок"][i]+"  %d%%"%v,Vector2(x,0),Vector2(215,28),17,colr)
		overlay.bar(strip,Vector2(x,35),Vector2(200,12),"27353c")
		overlay.bar(strip,Vector2(x,35),Vector2(v*2.,12),"e57d57" if v<40. else ["b94036","cba344","499980","78bfe0"][i])
	if d.sanity<60.: line("Возможны видения. Выносливость восстанавливается медленнее.",17,"ffa669")
	line("Отдых за ПК   /   Игра или радиочат     •     Р–7   "+["Ключ в C06, вышка во дворе","Настройте частоту у вышки","Есть связь"][d.mast],16,"96d5b9")
	line("Сытость %d    Вода %d    Бодрость %d    Тело %.1f °C    Фонарь %d%%"%[s.food,s.drink,s.energy,s.heat,s.battery],18)







func briefing():
	var ops=g.ops
	line("НАЧАЛЬНИК СМЕНЫ    /    "+ops.job()[0],25,gold)
	line(ops.job()[1])
	for key in ops.job()[2]:
		var ok=ops.done(key)
		line(("[+]  " if ok else "[ ]  ")+ops.CHECKS[key],18,"8fe3be" if ok else "e5e8cb")
	line("Премия за наряд    /    700 руб.    •    Сдано %d"%ops.data.cleared,17,gold)
	line("Сдать можно до сна. После сна придёт новое поручение.",16)
	var r=row()
	button("Уже принято" if ops.data.claimed else "Сдать наряд",file_job,r,not ops.data.claimed and ops.job()[2].all(ops.done),"claim")
	link("Снабжение","orders",r)

func file_job():
	g.ops.claim()
	open("brief")

func orders_page():
	var ops=g.ops
	var n=ops.count_in(ops.data.cart)
	line("Снабжение    /    %d руб.    •    В пути %d из 3    •    A06 × %d"%[ops.data.cash,n,ops.count_in(ops.data.inbox)],22,gold)
	line(ops.eta(),16)
	var actions=row()
	button("Отмена   /   вернуть %d руб."%ops.data.paid,clear_order,actions,n>0,"cancel_order")
	link("Кошелёк","account",actions)
	var r
	for i in ops.PACK.size():
		if i%2==0: r=row()
		var t=ops.label(i)
		if ops.PACK[i]>1: t+=" ×%d"%ops.PACK[i]
		t+="   %d руб."%ops.PRICE[i]
		if ops.data.cart.has(i): t+="  [%d]"%ops.data.cart[i]
		var b=button(t,add_order.bind(i),r,n<3 and ops.data.cash>=ops.PRICE[i],"order"+str(i))
		b.add_theme_font_size_override("font_size",16)
		b.custom_minimum_size.y=36
		if i<7: b.tooltip_text="На складе C01    × %d"%g.s.stock[i]
	line("Серые позиции недоступны. Выдача в A06, пополнение склада вручную.",16)

func add_order(i):
	g.ops.order(i)
	open("orders")

func clear_order():
	g.ops.cancel()
	open("orders")

func receiving():
	var ops=g.ops
	line("A06    /    ПРИЁМНАЯ ГРУЗОВ    •    %d руб."%ops.data.cash,23,gold)
	dock_work()
	if ops.data.inbox.is_empty():
		line("Лента свободна. Закажите груз на компьютере ГЕОС в разделе «Снабжение».")
		line(ops.eta(),18,gold)
		return
	line("Крупные вещи появятся перед лентой. Переносите их клавишей G.",18)
	line("Рюкзак   %.2f / 9 кг      •      Осталось предметов   %d"%[g.weight(),ops.count_in(ops.data.inbox)],17,gold)
	for i in ops.data.inbox:
		var r=row()
		line(ops.label(i)+" ×"+str(ops.data.inbox[i]),18,white,r).custom_minimum_size.x=330
		if i>=7:
			button("Забрать канистру" if i==12 else "В карман" if i==11 else "В резерв C05" if i==10 else "Выгрузить",take_delivery.bind(i,false),r,true,"take"+str(i))
		else:
			button("В рюкзак",take_delivery.bind(i,false),r,true,"take"+str(i))
			button("На склад C01",take_delivery.bind(i,true),r,true,"stock"+str(i))

func take_delivery(i,stock):
	g.ops.receive(i,stock)
	open("receiving")





func radio_order():
	g.ops.order(10)
	open("gen")

func refill():
	var litres=minf(g.ops.data.diesel,100.-g.s.fuel)
	if litres<=0: return
	g.ops.data.diesel-=litres
	g.ops.mark("fuel")
	g.s.fuel+=litres
	g.play("clipinsert1")
	g.notify("В бак залито %.1f л"%litres)
	open("gen")


func clothing():
	return ["рабочая форма","парка и шапка","брюки и сапоги","зимний комплект"][g.ops.data.outfit]

func dress(parts):
	g.ops.data.outfit=parts
	g.play("grab_rope",null,-19.)
	open("wardrobe")

func airlock(equip):
	if equip: g.ops.data.outfit=3
	g.s.doors.airlock=true
	g.station.set_door("airlock")
	g.play("door")
	open("")


func service_filter():
	if page!="field_filter" or g.ops.data.filter_step>=3: return
	g.ops.data.filter_step+=1
	g.play("ok" if g.ops.data.filter_step==3 else "click")
	if g.ops.data.filter_step==3:
		g.ops.data.exposure=0.
		g.ops.data.filter_age=0.
		open("")
		g.arms.action("service")
	else: open("field_filter")

func scan_value():
	var delay=11+g.s.day%7
	if index==1 and g.s.origin==0: delay+=8+g.s.freq
	return "%s   %d Гц   +%d мс"%[["ЗАП","ВОСТ"][index],g.s.freq,delay]

func log_scan():
	if not g.power(): return
	var d=g.ops.data
	if page!="scanner" or d.filter_step!=3 or d.field.has(index): return
	d.field[index]=scan_value()
	g.play("ok")
	open("scanner")

func field_summary():
	var d=g.ops.data
	line("ПОЛИГОН    /    Фильтр %d/3    •    Сканеры %d/2"%[d.filter_step,d.field.size()],17,gold)
	if g.field_next()<3: line("Лифт → П    /    "+g.FIELD_NAMES[g.field_next()],17)
	for i in 2:
		if d.field.has(i): line(d.field[i],17,"82e6bb")
	if g.field_next()==3: line("Разное время прихода указывает на движение пород. Одинаковое — на наводку.",16)



const TAIGA=preload("res://taiga.gd")

func show_note(i):
	index=i
	open("reread")

func polar_map():
	var plan=Control.new()
	col.add_child(plan)
	plan.custom_minimum_size.y=306
	var origin=Vector2(159,265)
	overlay.bar(plan,Vector2(15,6),Vector2(288,288),"152c2c")
	for i in 7:
		overlay.bar(plan,Vector2(15+i*48,6),Vector2(1,288),"24413f")
		overlay.bar(plan,Vector2(15,6+i*48),Vector2(288,1),"24413f")
	var sites=g.FIELD_POINTS+[Vector3(0,0,-38)]
	var labels=["Фильтр","Запад","Восток","Ворота"]
	for i in sites.size():
		var p=sites[i]
		var loc=origin+Vector2(p.x,p.z)*.32
		overlay.bar(plan,loc-Vector2(4,4),Vector2(8,8),"60edcf")
		var caption=labels[i]
		if g.s.level==4: caption+="   %.0f м"%g.body.position.distance_to(p)
		overlay.text_at(plan,caption,Vector2(337,51+i*28),Vector2(175,25),17,"60edcf")
		overlay.text_at(plan,labels[i],loc+Vector2(-25,-24),Vector2(80,22),14)
	overlay.text_at(plan,"СЕВЕР ↑   150 м",Vector2(334,9),Vector2(440,25),18,gold)
	overlay.text_at(plan,"ОТКРЫТО   %d / %d"%[g.ops.data.found.size(),TAIGA.SITES.size()],Vector2(538,9),Vector2(300,25),18,gold)
	for i in TAIGA.SITES.size():
		var site=TAIGA.SITES[i]
		var known=g.ops.data.found.has(i)
		var colr="ffdb91" if known else "788d92"
		if known:
			var v=origin+Vector2(site[0].x,site[0].z)*.32
			if i==TAIGA.CITY:
				var half_size=TAIGA.CITY_HALF_SIZE*.32
				overlay.bar(plan,v-half_size,half_size*2.,"ffdb9133")
			overlay.bar(plan,v-Vector2(8,9),Vector2(16,18),"523518")
			overlay.text_at(plan,str(i+1),v-Vector2(5,11),Vector2(17,22),16,colr)
		var title=str(i+1)+"   "+(site[1] if known else "···")+("  +" if known and site[3] else "")
		if i==TAIGA.CITY and known and g.s.level==4: title+="   %.0f м"%g.body.position.distance_to(site[0])
		overlay.text_at(plan,title,Vector2(538,45+i*24),Vector2(320,24),17,colr)
	if g.s.level==4:
		var atv=g.station.polar.quad.bike.position
		var pos=g.body.position
		overlay.bar(plan,origin+Vector2(atv.x,atv.z)*.32-Vector2(6,6),Vector2(12,12),"ff793d")
		overlay.bar(plan,origin+Vector2(pos.x,pos.z)*.32-Vector2(3,3),Vector2(6,6),gold)
		overlay.text_at(plan,"■ Квадроцикл",Vector2(337,186),Vector2(180,27),17,"ff793d")
		overlay.text_at(plan,"■ Вы   "+["С","СЗ","З","ЮЗ","Ю","ЮВ","В","СВ"][posmod(roundi(g.body.rotation.y*4./PI),8)],Vector2(337,215),Vector2(168,28),17,gold)
	overlay.text_at(plan,"+ Тёплое укрытие    /    J  Записи экспедиции",Vector2(335,266),Vector2(540,28),17)


func dock_deck():
	var rng = RandomNumberGenerator.new()
	rng.seed = 4000 + g.s.day
	var items = ["вода", "батареи", "медикаменты", "дизель"]
	var deck = []
	for i in range(5):
		var it = items[rng.randi_range(0, items.size() - 1)]
		var dest = "C01"
		if it == "медикаменты":
			dest = "A03"
		elif it == "дизель":
			dest = "C05"
		deck.append({"item": it, "dest": dest})
	return deck


func dock_work():
	if page != "receiving" or not g.power():
		return
	var step = int(g.ops.data.work_step)
	if step < 0 or step > 5:
		step = 0
		g.ops.data.work_step = 0
	if step >= 5:
		line("A06: смена отработана, +600 руб. начислено.", 17, gold)
		return
	line("Сортировка накладных    /    +600 руб. за 5 верных подряд", 17, gold)
	line("Накладная %d из 5" % (step + 1), 17)
	var deck = dock_deck()
	line("Груз: %s" % deck[step].item, 17)
	var r = row()
	button("C01 — вода/батареи", dock_sort.bind(0, step), r)
	button("A03 — медикаменты", dock_sort.bind(1, step), r)
	button("C05 — дизель", dock_sort.bind(2, step), r)


func dock_sort(i, step):
	if page != "receiving" or not g.power():
		return
	if step < 0 or step > 4 or i < 0 or i > 2:
		return
	if int(g.ops.data.work_step) != step:
		return
	var deck = dock_deck()
	var dests = ["C01", "A03", "C05"]
	if deck[step].dest != dests[i]:
		g.ops.data.work_step = 0
		open("receiving")
		return
	g.ops.data.work_step = step + 1
	if step + 1 >= 5:
		g.ops.post(600, "Сортировка A06")
	open("receiving")


func account_page():
	line("ГЕОС — ЛИЧНЫЙ СЧЁТ", 17, gold)
	line("На счёте   %d руб." % int(g.ops.data.cash), 28)
	line("Верный отчёт +1000, наряд +700, подработка A06 +600 (раз за смену)", 17)
	var r = row()
	link("Наряд", "brief", r)
	link("Снабжение", "orders", r)
	line("ПОСЛЕДНИЕ ОПЕРАЦИИ", 17, gold)
	if g.ops.data.ledger.is_empty(): line("Аванс за вахту   +1200 руб.",17)
	for entry in g.ops.data.ledger:
		line(entry, 17)


func start_desktop():
	if page=="" and g.station.props.held: g.station.props.release(false,true)
	g.notice_time=0.
	for node in base.get_children():
		base.remove_child(node)
		node.queue_free()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	session=preload("res://desk_session.gd").new()
	session.ui=self
	controls={}
	page="pc"
	ink="151515"
	var size=get_viewport().get_visible_rect().size
	desktop.build(self,size)
	session.states.pc={"col":null,"controls":controls,"next_control":"","adventure":null,"mind_label":null,"diagnostics":null,"weather_label":null}
	restore_app("pc")
	if g.tutorial:
		var pos=Vector2(36,size.y-134)
		var host=Control.new()
		host.mouse_filter=Control.MOUSE_FILTER_IGNORE
		base.add_child(host)
		base.move_child(host,session.layer.get_index())
		overlay.bar(host,pos-Vector2(8,8),Vector2(620,60),"08172df5")
		var hint=overlay.text_at(host,"",pos,Vector2(588,44),17,gold)
		tutorial_footer(hint,pos)
		session.states.pc.next_control=next_control
	update_hud()

func show_desktop():
	for win in session.windows.values(): win.hide()
	session.menu.hide()
	session.focus_app("")

func launch_program(id):
	if not session: return
	session.menu.hide()
	if id=="pc":
		show_desktop()
		return
	if g.tutorial and ((session.active=="report" and id=="sent") or (session.active=="scope" and id=="files")):
		session.command(session.active,"close")
	session.launch(id)

func _input(event):
	if not session: return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		session.click(event.position)

const APP_FIELDS=["col","controls","next_control","adventure","mind_label","diagnostics","weather_label"]

func restore_app(id):
	page=id
	for field in APP_FIELDS: set(field,session.states[id][field])

func render_app(id):
	var win=session.windows[id]
	var scroll=win.scroll
	var old_y=scroll.scroll_vertical
	for child in scroll.get_children():
		if child is VBoxContainer:
			scroll.remove_child(child)
			child.queue_free()
	page=id
	controls={"back":win.close_button}
	next_control=""
	adventure=null
	mind_label=win.footer if id in ["rpg","arcade","chat"] else null
	diagnostics=null
	weather_label=null
	win.footer.text="  Готово     •     ГЕОС 98     /     Терминал "+"ABCDП"[g.s.level]
	col=VBoxContainer.new()
	col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation",8)
	scroll.add_child(col)
	equipment(id)
	if old_y: scroll.set_deferred("scroll_vertical",old_y)
	if g.tutorial:
		var help=g.tutor.help_for(self,g.tutor.goal(g))
		if not help.is_empty():
			win.footer.text="  "+help[0].replace("\n","  ")
			next_control=help[1]
			if controls.has(next_control):
				var b=controls[next_control]
				b.add_theme_stylebox_override("normal",WIN_THEME._raised(Color("ffe489")))
	session.states[id]={}
	for field in APP_FIELDS: session.states[id][field]=get(field)
	if id!=session.active: restore_app(session.active if session.active!="" else "pc")



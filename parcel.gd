extends RefCounted

const KINDS=["Природное","Техника","Неизвестно"]
const STEPS=["G   Вложить дискету в коробку","E   Подписать лист замеров","E   Закрыть коробку","E   Взять коробку","E   Сдать коробку в соседнее окно","Груз отправлен"]
var remaining=0.
var progress=[]
var signature

func pending(g):
	var idx=g.ops.data.disk_index
	return idx>=0 and idx<g.s.disk.size() and not g.s.sent and not g.s.disk[idx].get("sent",false)

func disk_for(g):
	return g.s.disk[g.ops.data.disk_index]

func update_disk(g):
	var d=g.ops.data
	if not pending(g) or d.parcel_stage!=0: return
	var disk=disk_for(g)
	disk.wells=g.s.wells.duplicate(true)
	disk.field=d.field.duplicate(true)
	for rec in d.samples:
		if rec.stage==0 or (rec.stage==1 and not disk.audio.has(rec.id)):
			rec.stage=1
			disk.audio.append(rec.id)

func hint(g):
	var d=g.ops.data
	if g.s.sent: return "A06   Отчёт принят"
	if d.parcel_stage>0: return "A06   "+STEPS[d.parcel_stage]
	if g.s.wells.size()<2: return "D01–03   Измерьте две скважины   •   %d/2"%g.s.wells.size()
	if not pending(g): return "ГЕОС   Сейсмограф   /   Запишите 5 с и укажите явление"
	if d.field.size()<2: return "П   "+g.FIELD_NAMES[g.field_next()]
	return "A06   "+STEPS[0]

func refresh(ui):
	if ui.session:
		for id in ["scope","acoustic","files","report"]:
			if ui.session.states.has(id): ui.render_app(id)

func start(ui):
	var g=ui.g
	if remaining>0 or not ui.session or not g.power() or g.ops.data.attack or pending(g) or g.s.sent: return
	var s=g.s
	s.online=true
	s.sensor=true
	s.band=int(s.freq>4)
	s.filter=true
	s.gain=1
	s.trace=[]
	s.record={}
	progress.clear()
	remaining=5.
	refresh(ui)

func tick(ui,dt):
	if remaining<=0: return
	var g=ui.g
	if not ui.session or not g.power() or g.ops.data.attack:
		remaining=0.
		return
	remaining=maxf(0.,remaining-dt)
	for bar in progress:
		if is_instance_valid(bar): bar.value=5.-remaining
	if remaining>0: return
	var s=g.s
	s.trace=[]
	for i in 600: s.trace.append(g.signal_at(g.wave_time-5.+i/120.))
	s.record={"day":s.day,"channel":s.channel,"freq":s.freq,"peak":s.amplitude,"ok":true,"data":s.trace}
	g.play("ok")
	refresh(ui)

func confirm(ui,i):
	var g=ui.g
	var s=g.s
	var d=g.ops.data
	if i not in [0,1,2] or not ui.session or not g.power() or d.attack or pending(g) or s.sent or remaining>0 or s.record.get("data",[]).size()!=600: return
	var disk=s.record.duplicate(true)
	disk.kind=KINDS[i]
	disk.result=i
	disk.origin=s.origin
	disk.audio=[]
	disk.note=""
	d.disk_index=s.disk.size()
	s.disk.append(disk)
	s.files.append(s.record.duplicate(true))
	s.record={}
	update_disk(g)
	g.play("ok")
	refresh(ui)

func screen(ui,graph=true):
	var g=ui.g
	var s=g.s
	if graph:
		var view=preload("res://graph.gd").new()
		view.g=g
		if pending(g): view.samples=disk_for(g).data
		elif s.record.get("data",[]).size()==600: view.samples=s.record.data
		ui.col.add_child(view)
		view.custom_minimum_size.y=126
	if s.sent:
		ui.line(s.reports[-1])
		return
	if pending(g):
		var disk=disk_for(g)
		ui.line("A∶   Г7–%03d   /   %s   •   5 с   •   Звуковых записей %d"%[disk.day,disk.kind,disk.audio.size()],19,ui.gold)
		ui.line("Скважины %d/2    •    Сканеры %d/2    •    Все замеры дописываются автоматически."%[disk.wells.size(),disk.field.size()],16)
		for k in disk.wells: ui.line("D0%d     %.2f °C     %.2f мм"%[k+1,disk.wells[k][0],disk.wells[k][1]],16)
		for value in disk.field.values(): ui.line(value,16)
		ui.line(hint(g),17,ui.gold)
		return
	ui.line("Одна служебная дискета на смену. Звук бура, скважины и уличные замеры сохраняются вместе.",16)
	if remaining>0:
		ui.line("Идёт запись   /   5 секунд",18,ui.gold)
		var bar=ProgressBar.new()
		bar.max_value=5.
		bar.step=.01
		bar.value=5.-remaining
		ui.col.add_child(bar)
		progress.append(bar)
	elif s.record.get("data",[]).size()==600:
		ui.line("Подтвердите явление и запишите на A∶   /   Паузы — порода, ровный тон — техника.",16,ui.gold)
		var row=ui.row()
		for i in 3: ui.button(KINDS[i],confirm.bind(ui,i),row,true,"choice"+str(i))
	else:
		var row=ui.row()
		ui.button("Записать 5 секунд",start.bind(ui),row,true,"record")
		ui.button("Канал "+str(s.channel+1),ui.setting.bind("channel",1-s.channel),row)

func advance(g,stage):
	g.ops.data.parcel_stage=stage
	g.station.dock.parcel.sync(stage)
	g.play("ok")
	g.notify(hint(g))

func insert(g):
	var d=g.ops.data
	if g.s.level!=0 or not g.station.dock or d.parcel_stage!=0 or not pending(g) or g.s.wells.size()<2 or d.field.size()<2:
		g.notify(hint(g))
		return
	update_disk(g)
	advance(g,1)

func interact(ui,action):
	var g=ui.g
	var stage=g.ops.data.parcel_stage
	if action=="outbox":
		if stage==4: deliver(ui)
		else: g.notify(hint(g))
		return
	match stage:
		1: ui.open("packing")
		2,3: advance(g,stage+1)
		_: g.notify(hint(g))

func form(ui):
	var disk=disk_for(ui.g)
	sheet(ui,disk)
	signature=LineEdit.new()
	signature.max_length=32
	signature.text="Вахта №%02d   /   Замеры"%disk.day
	signature.placeholder_text="Подпись к замерам"
	signature.add_theme_font_size_override("font_size",20)
	ui.col.add_child(signature)
	ui.button("Подписать и прикрепить лист к коробке",sign_sheet.bind(ui),null,true,"sign")

func sign_sheet(ui):
	var g=ui.g
	if ui.page!="packing" or g.ops.data.parcel_stage!=1: return
	var note=signature.text.strip_edges()
	if note.is_empty():
		signature.clear()
		signature.placeholder_text="Укажите подпись к замерам"
		return
	disk_for(g).note=note
	ui.open("")
	advance(g,2)

func deliver(ui):
	var g=ui.g
	var s=g.s
	var d=g.ops.data
	if s.level!=0 or not g.station.dock or not pending(g) or d.parcel_stage!=4: return
	if not g.power():
		g.notify("Пункт сбора обесточен")
		return
	var disk=disk_for(g)
	if disk.note.is_empty() or disk.wells.size()<2 or disk.field.size()<2: return
	s.sent=true
	disk.sent=true
	var pay=500
	if disk.result==disk.origin:
		s.score+=1
		pay=1000
	g.ops.post(pay,"Замеры   /   "+disk.kind)
	for rec in d.samples:
		if rec.stage==1 and disk.audio.has(rec.id):
			rec.stage=2
			rec.due=ui.acoustic.now(g)+1440.
	s.reports.append("№%03d   %s   /   %s   •   +%d руб.\n%s    •    %s"%[disk.day,disk.note,disk.kind,pay,disk.field[0],disk.field[1]])
	s.history.append("A06   /   "+disk.note+"   •   "+disk.kind)
	advance(g,5)
	g.notify("A06   Принято   /   +%d руб.   •   Звук придёт в почту через сутки"%pay)

func sheet(ui, disk) -> void:
	var p = Control.new()
	p.custom_minimum_size = Vector2(850, 340)
	ui.col.add_child(p)
	var R = func(x, y, w, h, col): ui.rect(p, Vector2(x, y), Vector2(w, h), col)
	var T = func(t, x, y, s, col): ui.overlay.text_at(p, t, Vector2(x, y), Vector2(835-x, 23), s, col)
	R.call(0, 0, 850, 340, "#f0e8d6")
	R.call(6, 6, 838, 328, "#2e4a8c")
	R.call(11, 11, 828, 318, "#faf6ea")
	R.call(628, 16, 190, 46, "#b33a2a")
	R.call(633, 21, 180, 36, "#faf6ea")
	T.call("ФОРМА 12-ПГ · ЭКСПЕДИЦИЯ", 26, 14, 10, "#5b74b5")
	T.call("ВЛОЖЕНИЕ К ПОЛЕВОМУ ДЕЛУ", 26, 28, 20, "#22335f")
	T.call("НИИ ПГ", 684, 24, 22, "#b33a2a")
	R.call(24, 72, 800, 2, "#2e4a8c")
	T.call("ДЕНЬ: %d      КЛАСС: %s      ЗАПИСЕЙ: %d" % [disk.day, disk.kind, disk.audio.size()], 26, 82, 14, "#22335f")
	for k in disk.wells: R.call(24 + k * 271, 106, 258, 66, "#e9e1cd")
	for k in disk.wells: T.call("СКВАЖИНА D%02d" % (k + 1), 40 + k * 271, 114, 12, "#2e4a8c")
	for k in disk.wells: T.call("%.1f °C" % disk.wells[k][0], 40 + k * 271, 138, 15, "#22335f")
	for k in disk.wells: T.call("%.1f мм" % disk.wells[k][1], 150 + k * 271, 138, 15, "#22335f")
	T.call("УЛИЧНЫЕ ЗАМЕРЫ", 26, 192, 12, "#2e4a8c")
	for k in disk.field: T.call(disk.field[k], 26, 214 + k * 24, 13, "#22335f")
	T.call("ЗВУКОЗАПИСИ: %s" % (", ".join(disk.audio.slice(0,12).map(func(i): return "№" + str(i))) if disk.audio.size() > 0 else "нет"), 26, 268, 13, "#22335f")
	R.call(24, 300, 800, 2, "#2e4a8c")
	T.call("ОПЕРАТОР: ____________        ПРОВЕРИЛ: ____________", 26, 308, 11, "#22335f")


extends RefCounted

const AUDIO = preload("res://bore_audio.gd")
const TYPES = ["Шум пород", "Обрывки слов • похоже на английский", "Диалог • язык не установлен"]
const DAY = 1440
enum Stage { RAW, DISK, SENT, READY }
var next_check = 0.0
var last_time = -1.0

func capture(g, well: int) -> void:
	var roll = g.rng.randi_range(0,99)
	var samples = g.ops.data.samples
	samples.append({
		"id":samples.size()+1, "well":well, "when":g.clock_text(),
		"kind":0 if roll<85 else (1 if roll<97 else 2),
		"seed":g.rng.randi(), "stage":Stage.RAW, "due":0.0
	})

func now(g) -> float:
	return (g.s.day+g.ops.data.get("extra_days",0))*DAY+g.s.time

func sleep_shift(g) -> void:
	# A shift can extend beyond the next 07:00. Keep processing time monotonic.
	var extra=maxi(0,floori((g.s.time-420.0)/DAY))
	if extra>0: g.ops.data.extra_days=g.ops.data.get("extra_days",0)+extra

func tick(ui) -> void:
	var g=ui.g
	if g.ops.data.samples.is_empty(): return
	var time=now(g)
	if time>=last_time and time<next_check: return
	last_time=time
	next_check=time+1.0
	var delivered=0
	for rec in g.ops.data.samples:
		if rec.stage!=Stage.SENT: continue
		if time>=rec.due:
			rec.stage=Stage.READY
			delivered+=1
		else: next_check=minf(next_check,rec.due)
	if delivered:
		g.notify("Почта ГЕОС   /   Обработано записей с глубины × %d"%delivered)
		refresh(ui)

func refresh(ui) -> void:
	if ui.session:
		for app in ["mail","acoustic"]:
			if ui.session.states.has(app): ui.render_app(app)

func summary(g) -> String:
	var counts=[0,0,0,0]
	for rec in g.ops.data.samples: counts[rec.stage]+=1
	return "Бур звука   /   В памяти %d   •   На A∶ %d   •   В НИИ %d   •   В почте %d"%counts

func label(rec) -> String:
	return "№%03d    D0%d    /    %s"%[rec.id,rec.well+1,rec.when]

func render(ui) -> void:
	ui.line("БУР ЗВУКА    /    Подземная акустика",24,ui.gold)
	ui.parcel.screen(ui,false)
	ui.line(summary(ui.g),16)
	ui.link("Почта    /    Результаты обработки","mail")
	for rec in ui.g.ops.data.samples:
		if rec.stage==Stage.READY: continue
		ui.line(label(rec)+"   •   "+["В памяти","На общей дискете","Обработка в НИИ"][rec.stage],16)

func mail(ui) -> void:
	var samples=ui.g.ops.data.samples
	if samples.is_empty(): return
	ui.link(summary(ui.g),"acoustic")
	var ready=[]
	for rec in samples:
		if rec.stage==Stage.READY: ready.append(rec)
	if ready.is_empty(): return
	ready.sort_custom(func(a,b): return a.due<b.due if a.due!=b.due else a.id<b.id)
	var win=ui.session.windows.mail
	var player=win.get_node_or_null("BorePlayback")
	if not player:
		player=AudioStreamPlayer.new()
		player.name="BorePlayback"
		win.add_child(player)
	ui.line("ЛАБОРАТОРИЯ АКУСТИКИ    /    Вложения по скважинам",17,ui.gold)
	var actions=ui.row()
	var archive=VBoxContainer.new()
	ui.col.add_child(archive)
	archive.visible=false
	ui.button("Стоп",player.stop,actions,true,"bore_stop")
	if ready.size()>1:
		ui.button("Другие записи (%d)"%(ready.size()-1),func(): archive.visible=not archive.visible,actions)
	for i in range(ready.size()-1,-1,-1):
		var rec=ready[i]
		var parent=ui.col if i==ready.size()-1 else archive
		ui.button("Слушать   /   "+label(rec)+"\n"+TYPES[rec.kind],listen.bind(ui,rec,player),parent,true,"listen_"+str(rec.id))

func listen(ui,rec,player:AudioStreamPlayer) -> void:
	if ui.page!="mail" or not ui.g.power() or ui.g.ops.data.attack or rec.stage!=Stage.READY: return
	player.stop()
	player.stream=AUDIO.make(rec.kind,rec.seed)
	player.play()

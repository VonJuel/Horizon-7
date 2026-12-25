extends RefCounted

var g
var siren
var pulse=0.
var grid=[]
var preview=0.
var entered=0
var training=false
var message=""
var stage=1
var ring

func _init(game):
	g=game

func reset():
	if is_instance_valid(siren): siren.queue_free()
	siren=null
	pulse=0.

func make_sound():
	var rate=22050
	var wav=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=rate
	var samples=PackedByteArray()
	var n=rate*6
	samples.resize(n*2)
	var phase=0.
	for i in n:
		var t=i/float(rate)
		var v
		var u=fmod(t,1.5)
		phase+=TAU*(362.+248.*sin(PI*u/1.5))/rate
		v=(.54*sin(phase)+.19*sin(2.*phase)+.09*sin(phase*3.01))*smoothstep(.0,.13,u)*(1.-smoothstep(1.12,1.46,u))
		samples.encode_s16(i*2,clampi(int(v*30000),-32000,32000))
	wav.data=samples
	return wav

func setup():
	ring=make_sound()
	g.sounds["warning"]=ring

func alarm(text):
	if g.was_menu or g.tutorial or not g.power(): return
	var d=g.ops.data
	d.alert=text
	d.alarm=7.
	g.s.stress=minf(100.,g.s.stress+24.)
	if is_instance_valid(siren): siren.queue_free()
	siren=g.play("warning",null,-10.)
	if g.ui.page in g.ui.live and d.attack: g.ui.open("offline")

func attack():
	var d=g.ops.data
	d.attack=true
	d.stage=1
	alarm("Вторжение в сеть   /   B04   Серверная")
	g.station.refresh()

func tick(dt):
	var d=g.ops.data
	pulse+=dt
	if d.alarm>0:
		if g.power() and not is_instance_valid(siren) and d.alarm>6. and pulse<1.: siren=g.play("warning",null,-10.)
		d.alarm=maxf(0.,d.alarm-dt)

func begin(practice=false):
	training=practice
	stage=1 if practice else g.ops.data.stage
	pattern("Запомните порядок вспышек")
	g.ui.open("isolate")

func pattern(note):
	message=note
	entered=0
	grid.clear()
	var pool=range(9)
	pool.shuffle()
	grid=pool.slice(0,stage+2)
	preview=grid.size()*.84+.62

func choose(i):
	if preview>0 or g.ui.page!="isolate": return
	if i!=grid[entered]:
		g.play("spark3",null,-15.)
		entered=0
		preview=grid.size()*.84+.62
		message="Ошибка. Повторяем тот же сектор"
		return
	g.play("tuner_blip1",null,-12.)
	entered+=1
	if entered<grid.size(): return
	if stage<3:
		stage+=1
		if not training: g.ops.data.stage=stage
		pattern("Сектор защищён. Следующая цепь")
		return
	if not training:
		g.ops.data.attack=false
		g.ops.data.alarm=0.
		if is_instance_valid(siren): siren.queue_free()
		g.s.history.append(g.clock_text()+"   Серверы B04 восстановлены")
		g.station.refresh()
	g.play("ok")
	g.ui.open("protected")

func build_panel(ui):
	ui.line("B04   /   "+("УЧЕНИЯ" if training else "ИЗОЛЯЦИЯ СБОЙНЫХ УЗЛОВ"),25,ui.gold)
	ui.line("Запомните вспышки. Когда они погаснут, нажмите узлы мышью в том же порядке.",17)
	var hint=ui.line("",19,ui.gold)
	for y in 3:
		var row=ui.row()
		for x in 3:
			var i=y*3+x
			var b=ui.button("УЗЕЛ  0"+str(i+1),choose.bind(i),row,true,"cell"+str(i))
			b.custom_minimum_size.y=69
			b.alignment=HORIZONTAL_ALIGNMENT_CENTER
	ui.button("Показать последовательность ещё раз",replay)
	hint.set_meta("last",-99)
	ui.puzzle_hint=hint

func replay():
	entered=0
	preview=grid.size()*.84+.62
	message="Повтор цепи"

func animate(ui,dt):
	if ui.page!="isolate": return
	preview=maxf(0.,preview-dt)
	var elapsed=grid.size()*.84-preview
	var k=floori(elapsed/.84)
	var hot=grid[k] if k>=0 and k<grid.size() and fmod(elapsed,.84)<.61 else -1
	var state=hot+20*entered+(1000 if preview<=0 else 0)+stage*2000
	if ui.puzzle_hint.get_meta("last")==state: return
	ui.puzzle_hint.set_meta("last",state)
	if hot>=0: g.play("tuner_blip1",null,-14.).pitch_scale=.8+.07*hot
	ui.puzzle_hint.text="СЕКТОР %d / 3    •    "%stage+(message if preview>0. else "Повторите цепь    %d / %d"%[entered,grid.size()])
	for i in 9:
		var b=ui.controls["cell"+str(i)]
		b.disabled=preview>0
		var correct=grid.slice(0,entered).has(i)
		var st=b.get_theme_stylebox("normal").duplicate()
		st.bg_color=Color("ffca56" if i==hot else ("246451" if correct else "14262c"))
		st.border_color=Color("ffe89a" if i==hot else ("82e6bb" if correct else "41606a"))
		b.add_theme_stylebox_override("normal",st)
		b.add_theme_stylebox_override("disabled",st)
		b.add_theme_color_override("font_disabled_color",Color("151819" if i==hot else "abbdc1"))
		b.text=("●   " if i==hot else ("✓   " if correct else ""))+"УЗЕЛ  0"+str(i+1)

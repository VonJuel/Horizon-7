extends RefCounted

const LINES=[
 "Стой! Дверь прикрой… Тише. Ты на смену, да? Господи, я уж думал, ты опять за окном стоишь.",
 "Я Лапин. Виктор. Я тебя сменить должен был… Нет, наоборот. Ты меня. Сколько сейчас? Какое число?",
 "Следы мои. Видишь, каблук оторван? Я до ящика дошёл, а оттуда мне навстречу… такие же.",
 "В два семнадцать зазвонил лифт. Снимаю трубку, а там я. Прошу себя открыть дверь. Я же тут стою!",
 "Подо льдом кто-то ходит. Длинные такие… Сначала я думал, тени. А потом одна эта тварь пригнулась, чтоб в окно заглянуть.",
 "Это пришельцы. Слышишь? Они наши голоса учат! Я три дня молчал. А они всё равно со мной разговаривали.",
 "Кассета у печки. Слушай второй канал. Только если услышишь, что я зову тебя с улицы… не выходи.",
 "Нет! Хватит! Я сбегаю. Я больше не хочу тут быть! Отойди от двери!",
 "Лапин. Вахта шестая. Два часа шестнадцать минут. Я один в доме.",
 "Витя, открой. Это я. Мне холодно. Я знаю, что ты один."
]
const ROUTE=[Vector3(0,0,1.8),Vector3(0,0,4.4),Vector3(-3,0,12),Vector3(-7,0,17)]
var g
var origin
var actor
var hit
var material
var tape
var led
var voice
var age=0.
var stride=0.
var route=-1
var gesture=0.
var flash=false
var in_dialogue=false
var side=1.
var channel=-1

func setup(p,a):
	g=p.g
	origin=a
	cabin(p,a)
	voice=AudioStreamPlayer.new()
	p.w.add_child(voice)
	voice.volume_db=-2.
	if not g.ops.data.fled:
		actor=preload("res://assets/relief/Character_Josh.fbx").instantiate()
		p.w.add_child(actor)
		actor.position=a+Vector3(1.62,-.022,0)
		actor.scale=Vector3.ONE*.90
		material=ShaderMaterial.new()
		material.shader=preload("res://witness.gdshader")
		material.set_shader_parameter("skin_tex",preload("res://assets/relief/Josh_PSX_512.png"))
		for mesh in actor.find_children("*","MeshInstance3D",true,false):
			mesh.material_override=material
			mesh.extra_cull_margin=2.
		hit=p.w.solid(a+Vector3(1.62,.93,0),Vector3(.68,1.86,.59),"witness","Виктор Лапин   /   Заговорить")

func tick(dt):
	var d=g.ops.data
	led.visible=d.fled and (voice.playing or fmod(age,1.2)<.68)
	age+=dt
	if route>=ROUTE.size() or not is_instance_valid(actor): return
	material.set_shader_parameter("t",age)
	if route>=0:
		var goal=origin+ROUTE[route]-Vector3.UP*.022
		var v=goal-actor.position
		actor.rotation.y=lerp_angle(actor.rotation.y,atan2(v.x,v.z),1.-exp(-16.*dt))
		actor.position=actor.position.move_toward(goal,4.6*dt)
		stride-=dt
		if stride<=0.:
			stride=.26
			side=-side
			g.play("snow2" if side>0 else "snow4",actor.position,-7.)
			if route>=2: g.tracks.step(actor.position,-PI+actor.rotation.y,side)
		if actor.position.is_equal_approx(goal):
			route+=1
			if route==ROUTE.size(): actor.queue_free()
		return
	var offset=g.body.position-actor.position
	if offset.length()>9.: return
	var speaking=g.ui.page=="witness"
	actor.rotation.y=lerp_angle(actor.rotation.y,atan2(offset.x,offset.z),1.-exp(-6.*dt))
	gesture=move_toward(gesture,(.71+.21*sin(age*4.)) if speaking else 0.,dt*3.)
	material.set_shader_parameter("talk",gesture)
	if speaking:
		var k=1.-exp(-8.*dt)
		g.body.rotation.y=lerp_angle(g.body.rotation.y,atan2(offset.x,offset.z),k)
		var dist=Vector2(offset.x,offset.z).length()
		g.cam.rotation.x=lerpf(g.cam.rotation.x,atan2(origin.y+1.36-g.cam.global_position.y,dist),k)
		g.cam.fov=lerpf(g.cam.fov,clampf(rad_to_deg(2.*atan2(.78,dist)),36.,88.),k)

func interact(action):
	var d=g.ops.data
	if not d.case_stage:
		g.notify("Лапин шепчет «Сначала проверь ящик у красной вешки. От ворот иди по следам».")
		return
	if action=="witness":
		if d.fled: return
		in_dialogue=true
		flash=g.torch.visible
		g.torch.hide()
		g.ui.open(action)
		say(int(d.witness))
	elif d.fled:
		channel=-1
		g.ui.open(action)
	else: g.notify("«Не трогай!» Поговорите с ним.")

func leave():
	voice.stop()
	if in_dialogue: g.torch.visible=flash
	in_dialogue=false

func say(i):
	voice.stop()
	var path="res://assets/relief/lapin%d.ogg"%i
	if ResourceLoader.exists(path):
		voice.stream=load(path)
		voice.play()

func advance(i):
	var d=g.ops.data
	d.witness=i
	if i in [2,3,5]: d.asked=int(d.asked)|{2:1,3:2,5:4}[i]
	g.ui.open("witness")
	say(i)

func render(ui):
	var d=g.ops.data
	var i=int(d.witness)
	var r=panel(ui,LINES[i],"ЗИМОВЬЕ    /    ESC  ВЫЙТИ")
	if i==7:
		ui.button("Отойти от двери",flee,r,true,"flee")
	elif i in [0,4,6]:
		ui.button({0:"Я со станции. Вы кто?",4:"Что это за существа?",6:"Виктор, пойдём на базу."}[i],advance.bind(i+1),r,true,"next")
	elif int(d.asked)==7:
		ui.button("Вы записали их голоса?",advance.bind(6),r,true,"next")
	else:
		for q in [[1,2,"Следы у ящика ваши?"],[2,3,"Кто звонил из лифта?"],[4,4,"Кого вы видели?"]]:
			if not (int(d.asked)&q[0]): ui.button(q[2],advance.bind(q[1]),r,true,"q"+str(q[0]))

func flee():
	if g.ops.data.fled:
		return
	g.ops.data.fled=true
	g.ui.open("")
	if is_instance_valid(hit):
		g.station.obstacles.erase(hit)
		hit.queue_free()
	hit=null
	if is_instance_valid(actor):
		material.set_shader_parameter("run",1.)
	route=0
	g.s.history.append("Виктор Лапин сбежал из зимовья. У печи остался кассетник.")
	g.notify("У печи осталась кассета. Проверь оба канала.")

func listen(i):
	channel=i
	g.ops.data.reels=int(g.ops.data.reels)|(1<<i)
	g.ui.open("recorder")
	say(8+i)

func deck(ui):
	ui.line("ЗИМОВЬЕ   /   МК–60",28,ui.gold)
	ui.line("Вместо наклейки на кассете клочок пластыря. На нём выведено «Сначала левый. На правом я молчу».")
	var r=ui.row()
	for i in 2:
		ui.button(["Левый   /   02∶16","Правый   /   02∶17"][i]+("    ✓" if int(g.ops.data.reels)&(1<<i) else ""),listen.bind(i),r,true,"tape"+str(i))
	if channel>=0:
		ui.line(["Лапин, у печи","Тот же голос, за дверью"][channel],18,ui.gold)
		ui.line("«"+LINES[8+channel]+"»",23)
	if int(g.ops.data.reels)==3:
		ui.line("В 02∶17 кто-то снаружи просит открыть дверь голосом Лапина. Серов в 1974 году услышал в трубке свой голос в ту же минуту.",17,ui.gold)
		hint(ui)

static func panel(ui, speech: String, direction: String) -> HBoxContainer:
	var vs: Vector2 = ui.get_viewport().get_visible_rect().size
	var p: ColorRect = ui.rect(ui.base, Vector2((vs.x - 1060.0) / 2.0, vs.y - 225.0), Vector2(1060.0, 225.0), "#15151B")
	ui.rect(p, Vector2(0, 0), Vector2(1060.0, 4.0), "#E8A33D")
	ui.overlay.text_at(p, "ВИКТОР ЛАПИН    /    ПРЕДЫДУЩАЯ СМЕНА", Vector2(24, 14), Vector2(640, 22), 16, "#D8D8DC")
	var d: Label = ui.overlay.text_at(p, direction.left(28), Vector2(756, 14), Vector2(280, 22), 16, "#8E8E98")
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var s: Label = ui.overlay.text_at(p, speech.left(155), Vector2(24, 50), Vector2(1012, 104), 20, "#EFEFEA")
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var hb: HBoxContainer = HBoxContainer.new()
	hb.position = Vector2(24, 170)
	hb.size = Vector2(1012, 38)
	p.add_child(hb)
	return hb

func cabin(p, a) -> void:
	var bx = func(pos, size, tint="2a2927"): return p.w.box(a + pos, size, tint)
	var wd = func(pos, size): return p.block(a + pos, size, "wood", Vector2.ONE, "wood", false)
	wd.call(Vector3(0, .005, 0),Vector3(6.8,.03,5.8))
	p.bulb(a+Vector3(2.65,2.32,.65),"ffe2ab",Vector3(.11,.24,.11))
	p.w.light(a+Vector3(2.55,2.26,.7),"ffdbad",1.6,4.,"red")
	wd.call(Vector3(-2.36, .84, .30), Vector3(1.6, .06, .8))
	for sx in [-.72, .72]:
		for sz in [-.32, .32]:
			bx.call(Vector3(-2.36 + sx, .455, .30 + sz), Vector3(.09, .71, .09))
	# кассетник: корпус, 2 катушки с осями смотрят +Z, кнопки, диод
	bx.call(Vector3(-2.36, .94, .30), Vector3(.62, .14, .36))
	for i in 2:
		bx.call(Vector3(-2.50 + i * .28, .96, .49), Vector3(.13, .13, .045),"c5bb99")
		bx.call(Vector3(-2.50 + i * .28, .96, .50), Vector3(.05, .05, .05))
	for i in 3:
		bx.call(Vector3(-2.46 + i * .1, .885, .49), Vector3(.055, .04, .03))
	led = p.bulb(a + Vector3(-2.12, .90, .49), "ff4420", Vector3(.05, .05, .03))
	p.w.light(a + Vector3(-2.12, .90, .55), "ff4420", 1.2, 1.2, "red")
	# кружка и стопка бумаг
	bx.call(Vector3(-1.95, .925, .52), Vector3(.09, .11, .09))
	for i in 3:
		bx.call(Vector3(-2.93, .88 + i * .014, .18), Vector3(.26, .013, .36),"e9d7ad").rotation_degrees.y = 7 * i
	# доска со схемой звёзд, нить, листочки
	wd.call(Vector3(1.75, 1.8, -2.86), Vector3(1.5, 1.05, .05))
	var pts: Array[Vector2] = [Vector2(1.2, 2.15), Vector2(2.3, 2.1), Vector2(2.0, 1.55), Vector2(1.25, 1.45), Vector2(1.75, 1.85)]
	for s in pts:
		bx.call(Vector3(s.x, s.y, -2.835), Vector3(.07, .07, .02),"f95036")
	for q in [[0, 1], [1, 2], [2, 3], [3, 0], [0, 4], [1, 4], [2, 4]]:
		var d = pts[q[1]] - pts[q[0]]
		bx.call(Vector3(pts[q[0]].x + d.x * .5, pts[q[0]].y + d.y * .5, -2.829), Vector3(d.length(), .012, .012),"c63021").rotation_degrees.z = rad_to_deg(atan2(d.y, d.x))
	for lf in [Vector2(1.45, 1.37), Vector2(1.86, 1.49), Vector2(2.35, 1.37)]:
		bx.call(Vector3(lf.x, lf.y, -2.828), Vector3(.14, .18, .012),"e5d3ad")
	tape = p.w.solid(a + Vector3(-2.36, .60, .30), Vector3(1.6, 1.20, .78), "recorder", "Кассетник / Воспроизвести")

static func report(ui) -> void:
	var d=ui.g.ops.data
	if d.verdict==1 or d.verdict==2:
		var text="Борт вылетел за Лапиным. Поисковики нашли след ботинка без каблука."
		if d.verdict==2:
			text="Борт ушёл с кассетой. Поиски Лапина отложены до утра."
		ui.line(text,16,ui.gold)
		return
	if int(d.reels)==3 and d.case_stage==2 and d.fled:
		ui.line("Решайте сейчас. Вертолёт один. Забрать кассету или искать Лапина?    •    600 руб.",16,ui.gold)
		var r=ui.row()
		ui.button("Отправить поисковую группу",submit.bind(ui,1),r,true,"rescue")
		ui.button("Передать кассету институту",submit.bind(ui,2),r,true,"lab")
	else: hint(ui)

static func hint(ui):
	var d=ui.g.ops.data
	if d.verdict:
		ui.line("Дело закрыто   /   "+("Выслана поисковая группа" if d.verdict==1 else "Кассета в институте"),17,ui.gold)
	elif !d.fled:
		ui.line("Идти по следам от ящика на северо-запад в избу к Лапину.",16,ui.gold)
	elif d.fled and int(d.reels)!=3:
		ui.line("Слушать оба канала у печи в избе.",16,ui.gold)
	elif d.case_stage<2:
		ui.line("Сначала отправить время вызова.",16,ui.gold)
	else:
		ui.line("ГЕОС   /   В почте выберите, кому передать свидетельство Лапина. Премия 600 руб.",16,ui.gold)

static func submit(ui,verdict:int) -> void:
	var d=ui.g.ops.data
	if not d.fled or int(d.reels)!=3 or d.case_stage!=2 or verdict not in [1,2]: return
	if ui.page!="mail" or !ui.g.power() or d.attack or d.verdict!=0:
		return
	d.verdict=verdict
	var text="Борт вылетел за Лапиным. Поисковики нашли след ботинка без каблука."
	if verdict==2:
		text="Борт ушёл с кассетой. Поиски Лапина отложены до утра."
	ui.g.ops.post(600,"Свидетель")
	ui.g.s.history.append(text)
	ui.open("mail")

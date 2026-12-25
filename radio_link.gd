extends RefCounted

# Recorded local dialogue branches. No network service or external messages.
const CALLS=[
	["Лида","Метеопост 12","У вас тоже зелёное небо? У нас сегодня сияние прямо над мачтой.",
	["Я под землёй. Расскажи, какое оно.","Видел из двора. Будто кто-то расправил парус."],
	["Как тонкие занавески. Ветер стих, а они всё равно шевелятся.","Точно. А я всё думала, на что это похоже."],
	"Что передать следующей вахте?",
	["Пусть привезут плёнку. Хочу это снять.","Пусть захватят с собой немного солнца."],
	["Положу тебе две катушки в почтовый мешок. Одну оставь на весну.","Передам. А пока зажгу на окне свой жёлтый фонарь."]],
	["Марк","Буровая 03","Снова работаешь один? У нас механик уже час спорит с чайником.",
	["Кто побеждает?","Мне бы хоть этот спор послушать."],
	["Пока чайник. Он у нас свистит на всю столовую.","Поставил рацию рядом. Слышишь, как закипает?"],
	"Кстати, что у тебя сегодня на ужин?",
	["Как обычно, сухпаёк.","Пока только чай."],
	["Согрей его в А02. Горячая еда здесь за двоих работает.","Пойду тоже налью. Давай хоть поужинаем в одно время."]],
	["Вера","Диспетчерская","Приняла твой позывной. Что-то голос усталый. Как ты там?",
	["В коридоре будто кто-то стоит.","Всё время прислушиваюсь к трубам."],
	["На третьей вахте у меня так же было. Сядь ближе к свету.","Я их тоже слышу на линии. Металл остывает, вот и стучит."],
	"Давай проверим связь. Назови две вещи перед собой.",
	["Клавиатура и чашка.","Экран и мои руки."],
	["Хорошо. Подержи чашку в руках. В следующий раз расскажешь, помогло ли.","Я на связи. Напиши ещё, если станет не по себе."]],
	["Юра","Зимовье 08","У двери опять следы. Хочешь знать, кто съел весь наш хлеб?",
	["Песец?","Ты сам вышел за полночь?"],
	["Угадал! На камере виден один хвост.","Обидно, что ты сразу догадался. Ладно, это был песец."],
	"Придумай ему имя, пока я чиню задвижку.",
	["Пусть будет Батон.","Назови его Начальник."],
	["Батон уже караулит у двери. Видимо, понравилось.","Тогда придётся сдавать ему отчёты каждое утро."]]
]

func cabinet(ui):
	var g=ui.g
	var d=g.ops.data
	ui.line("ПОЛЯРНАЯ СВЯЗЬ     /     РЕТРАНСЛЯТОР Р–7",25,ui.gold)
	ui.line("Мачта во дворе    •    Станция «Горизонт»",18,"aac7ce")
	if d.mast==0:
		ui.line("После обледенения ослабла клемма фидера. Нужен ключ из шкафа C06.",20)
		ui.button("Зачистить контакт и затянуть клемму",tighten.bind(g),null,g.s.bag[5]>0,"tighten")
		return
	if d.mast==2:
		ui.line("Канал открыт   •   %.2f МГц   •   100%%"%frequency(d.dial),23,"86edb4")
		ui.line("На компьютере откройте ГЕОС → Радиочат. После землетрясения проверьте настройку.")
		return
	var strength=100-abs(d.channel-d.dial)*10
	ui.line("Найдите максимум сигнала и зафиксируйте частоту.",19)
	ui.line("%.2f МГц      /      Сигнал %d%%"%[frequency(d.dial),strength],24,"9befc2")
	var r=ui.row()
	for i in 10: ui.rect(r,Vector2.ZERO,Vector2(1,1),"67e2b1" if i*10<strength else "293d45").custom_minimum_size=Vector2(74,16)
	r=ui.row()
	ui.button("−  0,05 МГц",tune.bind(g,-1),r,d.dial>0,"down")
	ui.button("+  0,05 МГц",tune.bind(g,1),r,d.dial<10,"up")
	ui.button("Зафиксировать частоту",tune.bind(g,0),null,strength==100,"lock_radio")

func frequency(step):
	return 145.1+step*.05

func tighten(g):
	if not g.power() or g.ops.data.mast!=0 or g.s.bag[5]<1: return
	g.ops.data.mast=1
	g.ops.data.channel=g.mind.rng.randi_range(3,9)
	g.arms.action("wrench")
	g.play("pwrench_hit1",null,-14.)
	g.ui.open("mast")

func tune(g,delta):
	var d=g.ops.data
	if not g.power() or d.mast!=1: return
	d.dial=clampi(d.dial+delta,0,10)
	if delta==0 and d.dial==d.channel:
		d.mast=2
		g.play("ok",null,-15.)
		g.life.report("Антенна Р–7 настроена. Радиочат доступен в ГЕОС.")
		g.ui.open("")
		return
	g.ui.open("mast")

func show_chat(ui):
	var g=ui.g
	var d=g.ops.data
	var c=CALLS[d.contact%CALLS.size()]
	ui.line("РАДИОЧАТ      /      Р–7",24,ui.gold)
	if d.mast!=2:
		ui.line("НЕТ НЕСУЩЕЙ     •     Ретранслятор отключён",20,"ffa785")
		ui.line("Возьмите ключ в C06 и наденьте зимний комплект. Идите к красно-белой вышке слева от ворот двора. Шкаф с красной лампой находится у основания, со стороны шлюза.",19)
		ui.line("Проверьте клемму и доведите сигнал до 100%. Для игры в «Ключ от маяка» связь не нужна.",17,"9cc3b5")
		ui.link("Вернуться в ГЕОС","pc")
		return
	if d.chat.is_empty():
		d.chat={"lines":[c[2]],"round":0,"pending":"","delay":0.}
	var chat=d.chat
	ui.line("●   %s    /    %s       •       %.2f МГц"%[c[0],c[1],frequency(d.dial)],18,"82edbb")
	for i in chat.lines.size():
		var row=ui.row()
		ui.rect(row,Vector2.ZERO,Vector2.ZERO,"c7a755" if i%2 else "52b48b").custom_minimum_size.x=3
		var author=ui.line("ВЫ" if i%2 else c[0].to_upper(),16,ui.gold if i%2 else "89d7b5",row)
		author.custom_minimum_size.x=62
		var message=ui.line(chat.lines[i],17,"ffe3ad" if i%2 else "d6f5e8",row)
		message.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if chat.pending!="":
		ui.line("Приём сообщения…",17,"8dcbb1")
	elif chat.round<2:
		ui.line("ПЕРЕДАТЬ    /    ВЫБЕРИТЕ ОТВЕТ",15,"75aa97")
		var choices=c[3 if chat.round==0 else 6]
		for i in 2:
			ui.button(choices[i],reply.bind(g,i),null,true,"say"+str(i))
	else:
		ui.line("Связь завершена    •    Спокойствие +32    /    Рассудок +24",17,"88efb9")
		if d.chat_wait>0.:
			ui.line("Эфир занят. Следующий сеанс через %d с."%ceili(d.chat_wait),16,"90b9a9").name="RadioTimer"
		else: ui.button("Вызвать следующую станцию",next.bind(g),null,true,"call")

func reply(g,i):
	var d=g.ops.data
	var chat=d.chat
	if g.ui.page!="chat" or d.mast!=2 or chat.pending!="" or chat.round>=2: return
	var c=CALLS[d.contact%CALLS.size()]
	var first=chat.round==0
	chat.lines.append(c[3 if first else 6][i])
	chat.pending=c[4 if first else 7][i]+(" "+c[5] if first else "")
	chat.delay=1.4
	g.ui.open("chat")

func next(g):
	var d=g.ops.data
	if d.chat_wait>0. or d.chat.round!=2: return
	d.contact+=1
	d.chat={}
	g.ui.open("chat")

func tick(g,dt):
	if not g.ui.session or not g.ui.session.states.has("chat"): return
	var d=g.ops.data
	if d.mast!=2 or d.chat.is_empty(): return
	var chat=d.chat
	if chat.pending!="":
		chat.delay-=dt
		if chat.delay<=0.:
			chat.lines.append(chat.pending)
			chat.pending=""
			chat.round+=1
			if chat.round==2:
				g.mind.restore(32.,24.)
				d.chat_wait=100.
			g.play("tuner_blip1",null,-19.)
			g.ui.render_app("chat")
	elif chat.round==2:
		var label=g.ui.session.states.chat.col.get_node_or_null("RadioTimer")
		if label:
			if d.chat_wait<=0.: g.ui.render_app("chat")
			else: label.text="Эфир занят. Следующий сеанс через %d с."%ceili(d.chat_wait)

extends RefCounted

# Daily work orders pay separately from confirmed seismic reports.
const JOBS=[
	["Первый выход","Нужна контрольная запись с двух точек. Снимите показания обоих сканеров. Сдайте подписанную коробку в A06.",["report"]],
	["Приёмка","Проверьте грузовой шлюз и заберите хотя бы одну позицию в A06.",["received"]],
	["Резервная копия","Прочтите дело 1974 года. Запишите 5 секунд в ГЕОС и выберите явление. Трасса сохранится на дискете.",["archive","disk"]],
	["Обход оборудования","Осмотрите обе установки. Проверьте муфту насоса и привод вытяжки. При остановке используйте ключ.",["pump","vent"]],
	["Проверка глубины","Сверьте первую и третью скважины. Жду два показания в журнале за сегодня.",["well0","well2"]],
	["Разгрузка","Освободите зону разгрузки. Перенесите любой грузовой ящик в жёлтый квадрат в A06 и отпустите. Используйте G.",["moved"]],
	["Проба дизеля","Заправьте бак и запустите резервную установку. Держите его включённым, он питает всю станцию.",["fuel","diesel"]],
	["Второй канал","Нужна годная трасса со второго канала. Подтвердите тип явления после пяти секунд записи.",["trace2"]],
	["Аварийный запас","Закажите батареи и предохранители в разделе «Снабжение». Примите обе позиции в A06.",["battery","fuse"]],
	["Осмотр после толчков","Погас свет, остановился насос. Верните реле и насос в рабочее состояние. Проверьте вторую скважину.",["light","pump","well1"]]
]
const CHECKS={"report":"A06     Сдать коробку с дискетой","received":"A06     Принять груз","archive":"B03     Прочитать дело 1974 года","disk":"ГЕОС    Записать годную трассу на дискету","pump":"C03     Осмотреть работающий насос","vent":"C04     Осмотреть работающую вытяжку","well0":"D01     Внести замер в журнал","well1":"D02     Внести замер в журнал","well2":"D03     Внести замер в журнал","moved":"A06     Поставить ящик в зону приёмки","fuel":"C05     Заправить бак","diesel":"C05     Проверить работающий дизель","trace2":"ГЕОС    Сохранить запись канала 2","battery":"A06     Принять батарею","fuse":"A06     Принять предохранитель","light":"C01     Восстановить освещение коридора"}
const BOT=13
const PACK=[3,3,2,1,4,1,2,1,1,1,1,1,1,1]
const EXTRA=["Рабочее кресло","Бочка","Ящик инструментов","Дизтопливо 50 л","Сигареты 20 шт.","Бензин • канистра 5 л","Бот БАНКА-07"]
const NEWS=["Станция принята. Проверьте почту в B01.","В грузовой шлюз A06 поступила пробная партия.","Отключилось реле освещения. Сброс в C01.","Вытяжка остановилась. Проверьте C04.","Ушёл ноль на датчиках D01 и D03.","В A06 требуется разгрузить ящики.","Утечка топлива в C05. Запас на исходе.","Сигнал сместился в верхнюю полосу частот.","Предупреждение института о подземных толчках.","Землетрясение! Повреждены реле и насос."]
var data={}
var g
var pulse=0.
var phase=0.
var status_time=0.

func _init(game):
	g=game
	reset()

func reset(saved={}):
	data={"cash":1200,"paid":0,"ledger":[],"work_step":0,"litter":{},"sack":[],"disposed":0,"cargo_car":{},"sky_seed":[1,5,9,13].pick_random(),"navigation":0,"petrol":7.,"cans":0.,"found":{},"notes":{},"weather_wait":randf_range(70.,135.),"storm":0.,"storm_length":0.,"filter_step":0,"field":{},"outfit":0,"smokes":20,"breaks":0,"diesel":50.,"attack":false,"stage":1,"alarm":0.,"alert":"","horror":505.,"last_echo":"","layout":{},"cart":{},"inbox":{},"due":-1.,"goods":[],"flags":{},"claimed":false,"cleared":0,"quake":0.,"memo":"","last_day":0,"deliveries":0}
	data.merge(g.SURVIVAL.DEFAULTS.duplicate(true),true)
	data.merge(g.mind.DEFAULTS.duplicate(true),true)
	data.case_stage=0
	data.upgrades={}
	data.samples=[]
	data.parcel_stage=0
	data.disk_index=-1
	data.bot_owned=false
	data.bot_enabled=false
	data.bot_floor=-1
	data.bot_pose=Transform3D.IDENTITY
	data.merge(saved,true)
	pulse=0.
	phase=0.
	status_time=0.

func cycle():
	return (g.s.day-1)%JOBS.size()

func job():
	return JOBS[cycle()]

func title():
	return "Наряд %03d   /   "%g.s.day+job()[0]

func mark(key):
	data.flags[key]=true

func done(key):
	var s=g.s
	if data.claimed: return true
	if key=="report": return s.sent
	if key.begins_with("well"): return s.wells.has(int(key.right(1)))
	if key=="disk":
		for record in s.disk:
			if record.ok and record.day==s.day: return true
	if key=="trace2":
		for record in s.files:
			if record.ok and record.day==s.day and record.channel==1: return true
	return data.flags.has(key)

func pending():
	for key in job()[2]:
		if not done(key): return CHECKS[key]
	return "ГЕОС    Сдать наряд начальнику смены" if not data.claimed else "Начальник принял наряд"

func label(i):
	return g.ITEMS[i] if i<7 else EXTRA[i-7]

func count_in(manifest):
	var count=0
	for n in manifest.values(): count+=n
	return count

func eta():
	if data.cart.is_empty(): return "Можно заказать до трёх упаковок за рейс."
	if g.tutorial: return "Доставка после сна или возобновления времени по F1."
	return "До разгрузки в A06 около %d мин. по часам станции."%maxi(1,ceili(data.due-g.s.time))

const PRICE = [120, 180, 140, 350, 160, 450, 100, 650, 400, 800, 550, 180, 260, 1800]

func bot_available():
	return not (data.bot_owned or data.cart.has(BOT) or data.inbox.has(BOT))
const BONUS = 700


func post(amount: int, reason: String) -> void:
	data.cash += amount
	var sgn := "+" if amount >= 0 else ""
	data.ledger.push_front("День %d — %s (%s%d руб.)" % [g.s.day, reason, sgn, amount])
	if data.ledger.size() > 16:
		data.ledger.resize(16)


func order(i: int) -> void:
	if i==BOT and not bot_available(): return
	if i < 0 or i >= PACK.size():
		return
	if not g.power():
		return
	if count_in(data.cart) >= 3:
		return
	var price: int = PRICE[i]
	if data.cash < price:
		g.notify("Недостаточно средств")
		return
	data.paid += price
	g.play("clipinsert1",null,-15.)
	post(-price, "Заказ: " + label(i))
	if count_in(data.cart) == 0:
		data.due = g.s.time + 45.0
	data.cart[i] = data.cart.get(i, 0) + 1
	g.notify("Заказ: %s — %d руб." % [label(i), price])


func clear_cart() -> void:
	data.cart.clear()
	data.paid = 0
	data.due = -1


func cancel() -> void:
	if count_in(data.cart) == 0:
		return
	if data.paid > 0: post(data.paid, "Отмена заказа")
	clear_cart()


func claim() -> void:
	if data.claimed:
		return
	for key in job()[2]:
		if not done(key):
			return
	data.claimed = true
	data.cleared += 1
	post(BONUS, str(job()[0]))
	g.s.history.append(g.clock_text()+"   Выполнено • "+job()[0])
	g.play("ok")
	g.notify("Задание «%s» выполнено: +%d руб." % [str(job()[0]), BONUS])

func arrive():
	if not g.power(): return
	if data.cart.is_empty(): return
	for i in data.cart:
		data.inbox[i]=data.inbox.get(i,0)+data.cart[i]*PACK[i]
	clear_cart()
	data.deliveries+=1
	g.s.history.append(g.clock_text()+"   Доставка ждёт в A06")
	g.notify("Груз прибыл    /    A06   Приёмная грузов")
	g.play("bell1_alt",null,-12.)
	if g.station.dock: g.station.dock.dispatch()
	if g.ui.page=="orders": g.ui.open("orders")

func receive(i,stock=false):
	if data.inbox.get(i,0)<1: return
	if i==BOT:
		if not g.station.dock or not g.power() or data.bot_owned: return
		if not g.station.dock.unload(i):
			g.notify("Освободите место перед лентой")
			return
	elif i==12: data.cans+=5.
	elif i==11: data.smokes+=20
	elif i==10: data.diesel+=50.
	elif i>=7:
		if not g.station.dock.unload(i):
			g.notify("Освободите место перед лентой")
			return
	elif stock: g.s.stock[i]+=1
	elif not g.acquire(i): return
	data.inbox[i]-=1
	if data.inbox[i]<=0: data.inbox.erase(i)
	mark("received")
	if i==2: mark("battery")
	if i==4: mark("fuse")
	g.play("ammopickup2",null,-14.)
	if i==BOT:
		g.notify("БАНКА-07   /   Уборка включена   •   Управление в журнале J")
		return
	g.notify(label(i)+"   /   "+("Запас бензина   %.1f л"%data.cans if i==12 else "В кармане" if i==11 else "Резерв C05" if i==10 else "Перед лентой" if i>=7 else ("На складе" if stock else "В рюкзаке")))

func morning():
	var s=g.s
	if data.last_day==s.day: return
	data.last_day=s.day
	data.work_step=0
	data.breaks=0
	data.storm=0.
	data.storm_length=0.
	data.weather_wait=randf_range(85.,195.)
	data.field={}
	s.channel=1 if cycle()==7 else 0
	if data.parcel_stage==5:
		data.parcel_stage=0
		data.disk_index=-1
	elif data.disk_index>=0:
		var disk=s.disk[data.disk_index]
		s.wells=disk.wells.duplicate(true)
		data.field=disk.field.duplicate(true)
	if g.station.dock: g.station.dock.parcel.sync(data.parcel_stage)
	data.filter_step=0
	data.horror=s.time+randf_range(28.,68.)
	data.flags.clear()
	data.claimed=false
	data.memo=NEWS[cycle()]
	data.quake=0.
	match cycle():
		1:
			if s.day==2: data.inbox[0]=data.inbox.get(0,0)+2
			else: data.memo="Закажите и примите любой груз в A06."
		2:
			data.memo="Сетевая атака. Изолируйте узлы в B04."
			g.incidents.attack()
		3:
			if g.life.vent_can_fail() and not g.UPGRADES.protected_from_fault(g,"vent"):
				g.life.vent_fault()
			elif s.vent:
				data.memo="Плановый обход. Проверьте насос C03 и вытяжку C04."
		4:
			s.offset[0]=4
			s.offset[2]=-4
		6:
			if g.UPGRADES.protected_from_fault(g,"gen"):
				data.memo="Уплотнения бака выдержали. Проверьте запас топлива в C05."
			else:
				s.fuel=minf(s.fuel,15.)
				g.life.trip("Утечка топлива. Дизель заглушён")
		7: s.freq=7
		8: s.event=s.time+150.
		9:
			s.outage=true
			s.pump=false
			s.offset[1]=5
			s.event=s.time+165.
			if data.mast==2:
				data.mast=1
				data.dial=0
				data.memo+=" Сбилась частота Р–7."
			data.quake=11.
			pulse=0.
			phase=0.
	s.history.append(g.clock_text()+"   "+data.memo)
	arrive()
	if g.station.dock and not data.inbox.is_empty(): g.station.dock.dispatch()
	if cycle() in [4,8,9] or (cycle()==6 and not s.gen) or (cycle()==3 and not s.vent): g.incidents.alarm(data.memo)
	status_time=9.
	g.station.refresh()

func tick(dt):
	if g.power() and not data.cart.is_empty() and g.s.time>=data.due: arrive()
	status_time=maxf(0.,status_time-dt)
	if data.quake<=0: return
	phase+=dt
	pulse-=dt
	data.quake=maxf(0.,data.quake-dt)
	var force=smoothstep(0.,3.5,data.quake)*(.6+.4*sin(phase*2.)**2)
	g.rumble=maxf(g.rumble,force*5.7)
	if pulse<=0:
		if phase<.4:
			g.play("bigrumble",null,-5.)
			var bed=g.play("broken_tram2",null,-17.)
			g.create_tween().tween_property(bed,"volume_db",-55.,3.).set_delay(7.)
			g.play("alert",null,-12.)
			if g.s.level!=4 and not Input.is_physical_key_pressed(KEY_CTRL): g.life.hurt("Ушиб от толчка",14.)
			else: g.notify("СИЛЬНЫЕ ТОЛЧКИ   /   Отойдите от штабелей")
		elif data.quake>1.2:
			g.play(["bustceiling","spark3","concrete2"].pick_random(),g.body.position+Vector3(randf_range(-2.,2.),2.35,randf_range(-3.,3.)),-13.)
		pulse=randf_range(.85,1.54)
		g.station.props.jolt(force)
		g.station.dust()
	if data.quake<=0:
		g.station.refresh()
		g.notify("Толчки стихли   /   J   Задание начальника")


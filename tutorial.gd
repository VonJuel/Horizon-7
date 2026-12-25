extends RefCounted

# The lesson follows the same state as the equipment. No second set of
# completed objectives to synchronise when loading, detouring or using F1.
const STEPS=9
const DESTINATIONS={
	"server":[2,"B04","Восстановите сеть","серверную стойку",Vector3(5.63,1.25,-19.76)],
	"case":[1,"A01","Оставьте чемодан","стол с чемоданом",Vector3(-4,.85,-8.55)],
	"mail":[2,"B01","Прочтите задание","компьютер ГЕОС",Vector3(-6,1.12,-8.65)],
	"store":[3,"C01","Возьмите предохранитель","серый шкаф с ящиками",Vector3(-8.22,1.02,-9.22)],
	"grid":[4,"C01","Восстановите питание","щит под красной лампой",Vector3(-6,1.29,-8.22)],
	"well/0":[5,"D01","Измерьте первую скважину","цилиндр с голубой лампой",Vector3(-6,1.36,-7.46)],
	"well/1":[6,"D02","Измерьте вторую скважину","цилиндр с голубой лампой",Vector3(6,1.36,-7.46)],
	"scope":[7,"B02","Запишите сигнал","компьютер ГЕОС",Vector3(6,1.12,-8.65)],
	"report":[8,"B02","Отправьте отчёт","компьютер ГЕОС",Vector3(6,1.12,-8.65)],
	"bed":[9,"A01","Завершите смену","кровать у стола",Vector3(-6,.69,-7.26)],
	"vent":[4,"C04","Восстановите вытяжку","привод вытяжки",Vector3(6,1.29,-20.22)],
	"gen":[3,"C05","Запустите дизель","стойку генератора",Vector3(-6,1.29,-32.22)],
	"pump":[3,"C03","Включите откачку","стойку насоса",Vector3(-6,1.29,-20.22)]
}
const PC_TASKS=["mail","scope","report"]

func objective(g):
	var s=g.s
	if not g.power(): return "gen"
	if not s.vent or not s.heat_on: return "vent"
	if s.sent: return "bed"
	if g.ops.data.attack: return "server"
	if not s.unpacked and not s.registered: return "case"
	if s.water>.18:
		if not g.power(): return "gen"
		return "pump"
	if not s.grid or s.failure: return "grid" if s.bag[4]>0 else "store"
	if not s.registered: return "mail"
	if s.wells.size()<2: return "well/1" if s.wells.has(0) else "well/0"
	return "report" if g.good_trace() else "scope"

func goal(g):
	var key=objective(g)
	if key=="report" and g.field_next()<3:
		var i=g.field_next()
		return {"id":"field","step":8,"code":"П","title":g.FIELD_NAMES[i],"point":g.FIELD_POINTS[i],"level":4,"room":-1,"on_route":false,"object":"прибор"}
	var d=DESTINATIONS[key]
	var step=d[0]
	var title=d[2]
	if key=="well/0" and g.s.wells.size()==1:
		step=6
		title="Измерьте вторую скважину"
	var level="ABCD".find(d[1][0])
	var room=int(d[1].substr(1))-1
	var point=d[4]
	var code=d[1]
	var on_route=false
	if level==g.s.level:
		var device=g.station.props.destinations.get(("pc" if key in PC_TASKS else key)+str(room))
		if device and device.position.distance_to(device.get_meta("home").origin)>.22:
			point=device.position
			room=room_at(point)
			on_route=room<0
			code="ХОЛЛ" if on_route else "ABCD"[level]+"%02d"%(room+1)
	return {"id":key,"step":step,"code":code,"title":title,"object":d[3],"point":point,
		"level":level,"room":room,"on_route":on_route}

func room_at(p):
	if absf(p.x)<=2. or p.z< -34. or p.z>2.: return -1
	return clampi(floori((2.-p.z)/12.),0,2)*2+int(p.x>0)

func waypoint(point,tip,action=""):
	return {"point":point,"tip":tip,"action":action}

# The next reachable waypoint goes through the doorway, even if the
# destination would be closer in a straight line through a wall.
func route(g,d):
	var p=g.body.position
	if g.s.level==4:
		var q=g.station.polar.quad
		if q.riding:
			var dest=q.goal()
			return waypoint(dest[0],"W / S — ход, A / D — поворот.\nПробел — тормоз, E — сойти.")
		if d.level==4 and p.z< -4. and q.bike.position.distance_to(d.point)>18.:
			return waypoint(q.bike.position+Vector3.UP*.84,"Наведитесь на квадроцикл и нажмите E.\nПодвезите комплект к прибору на 18 м.","quad")
		if d.level!=4 and p.z< -48.:
			return waypoint(q.bike.position+Vector3.UP*.84,"Садитесь на квадроцикл.\nСледуйте к воротам.","quad")
		if d.level==4:
			if p.z> -4.: return waypoint(Vector3(0,1.3,-4),"E у шлюза. Наденьте тёплый комплект.\nПройдите по колее мимо мачты.","door/airlock")
			if p.z> -38.: return waypoint(Vector3(0,1.4,-39),"Идите к двум жёлтым огням.\nПройдите за ограду.")
			return waypoint(d.point,"E у прибора. После замера откройте J,\nчтобы сверить показания.",["field_filter","scan/0","scan/1"][g.field_next()])
		if p.z< -39.: return waypoint(Vector3(0,1.4,-37),"Пройдите обратно через ворота.\nВ конце двора тёплый шлюз.")
		if p.z< -4.: return waypoint(Vector3(0,1.2,-4.),"Вернитесь в тёплый шлюз.\nИдите к оранжевым фонарям.")
		return waypoint(Vector3(0,1.2,5.2),"Вернитесь в лифт.\nВыберите этаж "+"ABCDП"[d.level]+".","lift")
	var s=g.s
	var here=room_at(p)
	var other_floor=s.level!=d.level
	var floor_name="ABCDП"[d.level]
	var focus=g.target.get_meta("action","") if is_instance_valid(g.target) else ""
	if g.intro>0:
		return waypoint(null,"Выясните, что вызвало сигнал в шахте.\nИгра подскажет путь до отчёта.")
	if other_floor and p.z>1.7:
		var panel=Vector3(0,1.12,5.2)
		return waypoint(panel,"Наведитесь на пульт в глубине лифта.\nНажмите E и выберите уровень "+floor_name+".","lift")
	if p.z>1.6 and not s.doors.get("lift",false):
		return waypoint(Vector3(0,1.35,2),"Наведитесь на створки лифта.\nНажмите E, чтобы открыть их.","door/lift")
	if here>=0 and not other_floor and here==d.room and absf(p.x)<2.65 and absf(p.z+4+12*floori(here/2.))<.8:
		return waypoint(Vector3(signf(p.x)*3.6,1.4,-4.-12*floori(here/2.)),"Пройдите через дверь "+d.code+".\nНайдите "+d.object+".")
	if here>=0 and (other_floor or here!=d.room):
		var side=1. if here%2 else -1.
		var z=-4.-12.*floori(here/2.)
		var code="ABCD"[s.level]+"%02d"%(here+1)
		if not s.doors.get(code,false):
			return waypoint(Vector3(2.*side,1.37,z),"Откройте дверь "+code+" клавишей E.\nВыйдите в коридор.","door/"+code)
		var x=2.*side if absf(p.x)>2.85 or absf(p.z-z)>.48 else 0.
		return waypoint(Vector3(x,1.38,z),"Выйдите в коридор через проём.\n"+("Вернитесь в лифт. Нужен уровень "+floor_name+"." if other_floor else "Идите к двери "+d.code+"."))
	if other_floor and absf(p.x)>1.22 and p.z<0. and absf(fposmod(p.z+10.,12.)-6.)<1.35:
		return waypoint(Vector3(0,1.38,p.z),"Выйдите в середину коридора.\nВернитесь в лифт. Нужен уровень "+floor_name+".")
	if other_floor:
		if not s.doors.get("lift",false):
			return waypoint(Vector3(0,1.37,2),"Откройте лифт клавишей E.\nВам нужен уровень "+floor_name+".","door/lift")
		return waypoint(Vector3(0,1.32,2.65),"Войдите в лифт в начале коридора.\nПульт внутри, на задней стене.")
	if d.on_route and p.z<2. and d.point.z>2. and not s.doors.get("lift",false):
		return waypoint(Vector3(0,1.37,2),"Откройте лифт клавишей E.","door/lift")
	if here!=d.room:
		var z=-4.-12.*floori(d.room/2.)
		var side=1. if d.room%2 else -1.
		var door="door/"+d.code
		var opened=s.doors.get(d.code,false)
		if absf(p.z-z)>1.55 and focus!=door:
			var info=("Первая дверь "+("справа" if side>0 else "слева")+" от лифта." if d.room<2 else "Идите по коридору к "+d.code+".")
			if d.step==1: info="Идите к первой двери слева."
			return waypoint(Vector3(0,1.03,z),("WASD — ходьба. Мышь — осмотр." if d.step==1 else "M — карта. Shift — бег.")+"\n"+info)
		if not opened:
			return waypoint(Vector3(2.*side,1.36,z),"Наведите точку на дверь "+d.code+".\nНажмите E, когда появится рука.",door)
		var x=2.*side if absf(p.z-z)>.45 or side*p.x<1.1 else 3.35*side
		return waypoint(Vector3(x,1.4,z),"Пройдите через дверь "+d.code+".\nНайдите "+d.object+".")
	var action="pc" if d.id in PC_TASKS else d.id
	var tip="Найдите "+d.object+".\nПодойдите, наведите точку и нажмите E."
	if focus==action:
		tip="Нажмите E, чтобы "+{"case":"оставить вещи","pc":"открыть ГЕОС","store":"открыть склад","grid":"открыть щит","bed":"отдохнуть","server":"открыть защиту","gen":"открыть щит","pump":"открыть щит","vent":"проверить вытяжку"}.get(action,"начать замер")+".\nEsc — выйти из меню."
	elif d.id=="pump" and s.pump:
		tip="Насос работает. Дождитесь откачки.\nУровень воды %.0f см, нужно 18 см."%(s.water*100)
	return waypoint(d.point,tip,action)

# Each panel returns the current instruction and, where applicable, the
# identifier of its next control. Re-evaluate after the page changes state.
func help_for(ui,d):
	var g=ui.g
	var s=g.s
	var dest=d.code+"  /  "+d.title
	if d.id=="field" and ui.page in ["report","files","scope","pc"]:
		return ["Esc — выйдите из ГЕОС. В лифте выберите П.\nНужны два замера за воротами.","back"]
	match ui.page:
		"field_filter","scanner":
			for id in ["service","log_scan"]:
				if ui.controls.has(id): return ["Нажмите подсвеченную кнопку.\nЗатем следуйте указателю.",id]
			return ["Esc — выйти.\n"+dest,"back"]
		"cold","wardrobe": return ["Наденьте полный комплект.\nЗа шлюзом %.0f °C."%g.climate.temperature,""]

		"offline": return ["Esc — выйти. В B04 нажмите E у стойки.","back"]
		"server": return ["Запомните порядок подсветки узлов.","defend"]
		"isolate": return ["Повторяйте вспышки по порядку.\nОшиблись — повторите сектор.",""]
		"protected": return ["Esc — вернуться на станцию.","back"]
		"lift":
			if not g.power(): return ["До уровня C используйте лестницу в шахте.\nВ C05 вручную запустите дизель.",""]
			if d.level==4 and s.level!=4: return ["Выберите П. За шлюзом полярная ночь.","floor4"]
			if s.level==d.level: return ["Вы уже на нужном уровне. Esc — выйти.\n"+dest,"back"]
			return ["Выберите "+"ABCDП"[d.level]+"  /  "+g.STATION.FLOORS[d.level]+".\nДальше идите к двери "+d.code+".","floor"+str(d.level)]
		"map": return ["Бирюзовая рамка — цель. Жёлтая точка — вы.\n"+dest,"back" if ui.section==d.level else "floor"+str(d.level)]
		"case": return ["Чемодан оставлен. Esc — выйти в каюту.\n"+dest,"back"]
		"mail":
			return ["Задание получено. Дважды нажмите Esc.\n"+dest,"back"]
		"pc":
			if d.id=="mail": return ["Откройте «Почту» мышью.\nИнститут прислал задание на смену.","mail"]
			if d.id=="scope": return ["Откройте «Сейсмограф».\nНайдите сигнал на частоте %d Гц."%s.freq,"scope"]
			if d.id=="report": return ["Обе точки и запись готовы.\nОткройте «Отчёт».","report"]
			return ["Esc — выйти из ГЕОС.\n"+dest,"back"]
		"store":
			if d.id=="store":
				if not s.stock[4]: return ["Запас исчерпан. Подберите оставленный\nпредохранитель или закажите его в ГЕОС.","back"]
				if g.weight()+g.WEIGHT[4]>9 or s.bag.reduce(func(a,b):return a+b)>=16:
					return ["Верните на склад лишний предмет.\nОсвободите место для предохранителя.","return"]
				if g.selected!=4: return ["Нажмите 5 или выберите пятый слот.\nТам лежат предохранители.","slot4"]
				return ["Нажмите «Взять» один раз.\nПредохранитель попадёт в рюкзак.","take"]
			if d.id=="grid": return ["Предохранитель в рюкзаке. Esc — выйти.\nПодойдите к щиту в C01 и нажмите E.","back"]
		"grid":
			if d.id=="grid": return ["Нажмите «Заменить предохранитель».\nЩит возьмёт его из рюкзака.","repair"]
			if d.id=="store": return ["Сначала нужен предохранитель.\nEsc — выйти. Откройте серый шкаф в C01.","back"]
		"gen":
			if d.id=="gen":
				if s.fuel<=0 and g.ops.data.diesel<=0: return ["Прокачайте ручной насос пять раз.\nПосле запуска закажите дизтопливо.","prime"]
				if s.fuel<=0: return ["Заправьте бак из резерва.","refuel"]
				return ["Запустите дизель для питания насоса.","repair"]
		"pump":
			if d.id=="pump" and not s.pump: return ["Подтяните муфту ключом из рюкзака.","repair"]
		"vent": return ["Включите обогрев. Если вытяжка стоит,\nнужен ключ и ремонт привода.","repair" if not s.vent else ""]
		"well":
			if g.life.well_fault()!="": return [g.life.well_fault(),""]
			if d.id.begins_with("well/") and not s.wells.has(ui.index):
				var diff=s.offset[ui.index]
				if diff!=0:
					return ["Доведите выход до 10.00 мВ.\nНажмите «%s 0.25 мВ». Осталось нажатий — %d."%["−" if diff>0 else "+",absi(diff)],"minus" if diff>0 else "plus"]
				return ["Эталон совпал. Внесите замер в журнал.\nЭто точка %d из 2."%(s.wells.size()+1),"measure"]
		"scope":
			if d.id=="scope": return scope_help(s)
			if d.id=="report": return ["Годная трасса уже сохранена. Esc — назад.\nПодготовьте отчёт на этом компьютере.","back"]
		"files":
			if d.id=="report": return ["Запись годна. Дискета не нужна.\nEsc — назад, затем «Подготовить отчёт».","back"]
			if d.id=="scope": return ["Нужна годная запись за сегодня.\nEsc — назад, затем «Сейсмограф».","back"]
		"report":
			if d.id=="report": return ["Пачки с паузами — геологическое событие.\nРовный тон — техническая наводка.",""]
		"sent":
			if s.sent: return [("Пачки с паузами выдали сдвиг пород." if s.origin==0 else "Ровный тон выдал наводку.")+"\nДважды Esc, затем F — включить фонарь.","back"]
		"bed":
			if s.sent: return ["Ложитесь спать. Игра сохранится.\nУтром начнётся свободная смена.","sleep"]
		"bag","inspect": return ["1–5 — выбор. ЛКМ в игре — использовать.\nВода, паёк, батарея, аптечка, предохранитель.","back"]
		"receiving": return ["Заберите заказ. Вещи с ленты можно двигать\nклавишей G. Esc — вернуться.",""]
		"orders": return ["Заказ придёт в A06 после сна. Для доставки\nпо часам выключите обучение через F1 в игре.",""]
		"brief": return ["Наряды можно выполнять по желанию.\nЗа сдачу вы получите припасы.",""]
		"journal": return ["Здесь видны замеры и состояние персонажа.\n"+dest,"back"]
		"pause": return ["В обучении время и расход запасов на паузе.\nF1 — вернуться к обычной игре.",""]
		"settings","save","load","credits","dead","complete": return []
	return ["Esc — вернуться.\n"+dest,"back"]

func scope_help(s):
	if not s.online: return ["Включите питание прибора.\nЗатем проверьте датчик.","online"]
	if not s.sensor: return ["Нажмите «Датчик / тест».\nПосле проверки появится галочка.","sensor"]
	if s.band!=int(s.freq>4): return ["Пик %d Гц не попадает в полосу.\nПереключите диапазон на %s Гц."%[s.freq,"1–4" if s.freq<=4 else "5–9"],"band"]
	if not s.filter: return ["Пик %d Гц в полосе. Включите фильтр,\nчтобы убрать шум."%s.freq,"filter"]
	if s.amplitude*s.gain>1.: return ["Сигнал обрезан. Смените усиление на ×1.\nАмплитуда должна быть не выше 1 мВ.","gain"]
	if s.trace.is_empty(): return ["Запишите 3 секунды сигнала.\nИщите паузы между группами волн.","record"]
	return ["Сохраните жёлтую трассу.\nЗапомните, есть ли на графике паузы.","save_trace"]

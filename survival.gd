extends RefCounted

# All persistent fields live in operations.data, including partial repairs.
const DEFAULTS={
	"room_temp":20., "filter_age":0., "exposure":0., "illness":"",
	"injury":"", "frost":false, "cold_time":0., "symptom_time":0.,
	"vent_grace":0., "vent_day":0, "vent_stage":0, "pulley":[0,0], "tension":0, "belt_goal":0, "needle":0.,
	"manual_prime":0
}
const MIN_TEMP=18.
const MAX_TEMP=22.
const RISK=.03
const EXPOSED_AFTER=120.
const SHAFT=[4,0,1,2,3]
const ELECTRIC=["mast","pc","server","isolate","protected","offline","eat","receiving","well","scanner","scan","wind","pump","grid","vent","belt","heal"]
var g

func _init(game):
	g=game

func requires_power(name):
	return name in ELECTRIC or name in g.ui.live

func vent_can_fail():
	var d=g.ops.data
	return g.s.vent and d.vent_grace<=0. and d.vent_day!=g.s.day

func vent_fault():
	g.s.vent=false
	g.ops.data.vent_stage=0
	g.ops.data.vent_day=g.s.day

func trip(reason):
	var s=g.s
	s.gen=false
	s.online=false
	s.sensor=false
	s.trace=[]
	s.record={}
	s.vent=false
	g.ops.data.vent_stage=0
	g.music.stop()
	g.station.refresh()
	if requires_power(g.ui.page): g.ui.open("")
	if is_instance_valid(g.incidents.siren): g.incidents.siren.stop()
	g.ops.data.alarm=0.
	report(reason+"   /   К шахте, затем в C05. F — фонарь")

func report(text):
	g.s.history.append(g.clock_text()+"   "+text)
	g.notify(text)

func climb(to):
	var s=g.s
	if g.power() or abs(SHAFT.find(to)-SHAFT.find(s.level))!=1: return
	g.station.props.snapshot()
	s.doors.lift=true
	s.run=maxf(0.,s.run-25.)
	if not g.tutorial: s.energy=maxf(0.,s.energy-3.)
	g.build(to)
	g.body.position=g.station.free_position(g.body.position,g.capsule.radius)
	g.ui.open("")
	g.play("breath")
	g.notify("Лестница    /    "+"ABCDП"[to]+"    •    C05 — третий проём слева на уровне C")

func prime():
	var s=g.s
	var d=g.ops.data
	if g.power() or s.fuel>0. or d.diesel>0.: return
	d.manual_prime+=1
	if d.manual_prime>=5:
		d.manual_prime=0
		s.fuel=9.
		s.energy=maxf(0.,s.energy-12.)
		s.drink=maxf(0.,s.drink-8.)
	g.play("pwrench_hit1",null,-15.)
	g.ui.open("gen")

func valid_temperature():
	var t=g.ops.data.room_temp
	return t>=MIN_TEMP and t<=MAX_TEMP

func well_fault():
	var s=g.s
	if not g.power(): return "C05   Запустите генератор"
	if s.water>.18: return "C03   Откачайте воду до 18 см"
	if not s.grid or s.failure: return "C01   Замените предохранитель линии D"
	if not s.vent: return "C04   Восстановите вытяжку и охлаждение"
	if not s.heat_on and not valid_temperature(): return "Включите обогрев в ГЕОС или C04"
	if not valid_temperature():
		return "Дождитесь стабилизации температуры"
	return ""

func climate_text():
	var fault=well_fault()
	return "Скважины D    %.1f °C    /    норма 18–22 °C     •     %s"%[g.ops.data.room_temp,"Замеры разрешены" if fault=="" else fault]

func regulate(dt):
	var s=g.s
	var d=g.ops.data
	var ok=valid_temperature()
	var target=20.
	var rate=.34
	if not g.power() or not s.grid or not s.heat_on or s.water>.18:
		target=3. if s.water>.18 else 7.
		rate=.12
	elif not s.vent:
		target=34.
		rate=.15
	d.room_temp=move_toward(d.room_temp,target,dt*rate)
	if ok!=valid_temperature() and not g.tutorial:
		if not ok and well_fault()=="": report("D   Температура стабилизировалась. Можно работать")
		elif ok and g.power(): report("D   Замеры заблокированы   /   "+well_fault())

func filter_dirty():
	var d=g.ops.data
	return d.filter_step<3 and d.filter_age>=EXPOSED_AFTER

func health_text():
	var d=g.ops.data
	var issues=[]
	if d.illness!="": issues.append(d.illness)
	if d.frost: issues.append("Обморожение")
	if d.injury!="": issues.append(d.injury)
	if g.s.heat<35.4: issues.append("Переохлаждение")
	if g.s.level!=4 and g.s.air<30.: issues.append("Нехватка воздуха")
	return "Состояние    /    "+("Норма" if issues.is_empty() else "   •   ".join(issues))

func filter_text():
	var d=g.ops.data
	if d.filter_step>=3: return "Фильтр чист"
	if filter_dirty(): return "Фильтр забит   /   Риск болезни 3% в минуту внутри"
	return "До загрязнения фильтра %d с    •    Очистка на северной поляне"%ceili(EXPOSED_AFTER-d.filter_age)

func hurt(cause,damage):
	if g.tutorial or g.was_menu: return
	g.ops.data.injury=cause
	g.s.hp=maxf(0.,g.s.hp-damage)
	g.s.run=maxf(0.,g.s.run-36.)
	report(cause+"   /   Аптечка или медпункт A03")
	g.play("breath")

func treat(clinic):
	var s=g.s
	var d=g.ops.data
	if clinic:
		if not g.power(): return
		if s.stock[3]<1:
			g.notify("В A03 нет аптечек. Закажите в ГЕОС и отправьте из A06 на склад.")
			return
		if s.hp>=100. and s.heat>=36.6 and d.injury=="" and d.illness=="" and not d.frost: return
		s.stock[3]-=1
	s.hp=100. if clinic else minf(100.,s.hp+45.)
	d.injury=""
	if clinic:
		s.heat=36.6
		d.cold_time=0.
	if s.heat>=35.6:
		d.illness=""
		d.frost=false
		d.symptom_time=0.
	report("Лечение завершено   /   "+health_text() if s.heat>=35.6 else "Раны обработаны. Согрейтесь до 35,6 °C и повторите лечение в A03")

func symptoms(dt):
	var s=g.s
	var d=g.ops.data
	var inside=s.level!=4
	if d.filter_step<3:
		var was_dirty=filter_dirty()
		d.filter_age+=dt
		if filter_dirty():
			if not was_dirty: report("Забит воздушный фильтр   /   Северная поляна, 180 м")
			if inside and d.illness=="":
				# One roll per complete minute of exposure, independent of frame rate.
				d.exposure+=dt if was_dirty else d.filter_age-EXPOSED_AFTER
				while d.exposure>=60.:
					d.exposure-=60.
					if g.rng.randf()<RISK:
						d.illness="Бронхит"
						report("Бронхит   /   Грязный фильтр. Нужна аптечка или A03")
						break
	if s.heat<35.4:
		d.cold_time+=dt
		if d.cold_time>=18. and d.illness=="":
			d.illness="Простуда"
			report("Простуда   /   Согрейтесь и используйте аптечку")
		if s.heat<33.8 and not d.frost:
			d.frost=true
			s.hp=maxf(0.,s.hp-12.)
			report("Обморожение   /   Двигаться труднее. Вернитесь в A03")
	else: d.cold_time=maxf(0.,d.cold_time-dt*.65)
	if d.illness!="":
		s.drink=maxf(0.,s.drink-dt*.065)
		s.energy=maxf(0.,s.energy-dt*.055)
		d.symptom_time-=dt
		if d.symptom_time<=0.:
			d.symptom_time=19.
			g.play("breath")
			s.run=maxf(0.,s.run-16.)
			s.hp=maxf(0.,s.hp-(2.5 if d.illness=="Бронхит" else 1.))
	if inside and s.air<30.:
		s.run=minf(s.run,38.)
		if s.air<15.: s.hp=maxf(0.,s.hp-dt*1.18)
	if inside and s.heat<35.4: s.hp=maxf(0.,s.hp-dt*.62)

func mobility():
	var d=g.ops.data
	return (.77 if d.injury!="" else 1.)*(.79 if d.frost else 1.)*(.89 if d.illness!="" else 1.)

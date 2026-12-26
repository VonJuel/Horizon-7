extends Node

const ITEMS=["Вода","Паёк","Батарея","Аптечка","Предохранитель","Ключ","Дискета"]
const WEIGHT=[.75,.45,.25,.4,.12,1.2,.05]
const STATION=preload("res://station.gd")
var s:Dictionary
var rng=RandomNumberGenerator.new()
var log_text=""
var notice_time=0.
var opt={"fov":76.,"sens":.0026,"bob":.8,"res":4,"brightness":1.0,"aa":true,"fx":true,"volume":.65,"echoes":.85,"ambience":.65,"guide":false}
var station
var body:CharacterBody3D
var cam:Camera3D
var torch:SpotLight3D
var ui
var intro=0.
var seat
var standing=Vector3.ZERO
var selected=0
var rumble=0.
var menu_fan
var save_prefix="user://"
var wave_time=0.
var tutorial=false
const SURVIVAL=preload("res://survival.gd")
const UPGRADES=preload("res://upgrades.gd")
var life=SURVIVAL.new(self)
var mind=preload("res://psyche.gd").new(self)
var atmosphere=preload("res://ambience.gd").new(self)
var echoes=preload("res://haunt.gd").new(self)
var incidents=preload("res://incidents.gd").new(self)
var ops=preload("res://operations.gd").new(self)
var climate=preload("res://climate.gd").new()
var tutor=preload("res://tutorial.gd").new()

func reset():
	tutorial=false
	incidents.reset()
	ops.reset()
	atmosphere.reset()
	rumble=0.
	rng.randomize()
	s={"day":1,"time":480.,"level":0,"doors":{},"lights":[true,true,true,true],"water":0.,"air":100.,"grid":true,"pump":true,"vent":true,"gen":true,"fuel":100.,"outage":false,"event":520.,"history":[],"hp":100.,"food":88.,"drink":90.,"energy":100.,"run":100.,"heat":36.6,"stress":0.,"battery":100.,"bag":[1,1,1,0,0,1,0],"stock":[3,3,4,2,4,1,1],"drops":[],"unpacked":false,"registered":false,"wells":{},"previous":{},"offset":[2,-3,1,0,0,-2],"channel":0,"gain":1,"band":0,"filter":false,"trace":[],"record":{},"files":[],"disk":[],"reports":[],"sent":false,"score":0,"order":-1,"diary":"","sensor":false,"online":false,"origin":rng.randi_range(0,1),"freq":rng.randi_range(2,8),"amplitude":rng.randf_range(.28,.72),"choice":"","failure":false,"heat_on":true}

func power():
	return s.gen and s.fuel>0.

func notify(t):
	log_text=t
	notice_time=4.

func clock_text():
	return "СУТКИ %02d     %02d∶%02d"%[s.day,int(s.time/60)%24,int(s.time)%60]

func weight():
	var w=0.
	for i in ITEMS.size(): w+=s.bag[i]*WEIGHT[i]
	return w

func acquire(i):
	if weight()+WEIGHT[i]>9 or s.bag.reduce(func(a,b): return a+b)>=16:
		notify("Рюкзак заполнен")
		return false
	s.bag[i]+=1
	return true

func use(i):
	if s.bag[i]<1:
		notify("Нет в рюкзаке")
		return
	match i:
		0: s.drink=min(100,s.drink+55)
		1: s.food=min(100,s.food+48)
		2: s.battery=100.
		3: life.treat(false)
		_:
			notify("Используйте у оборудования")
			return
	s.bag[i]-=1
	if i!=3: notify("Использовано • "+ITEMS[i])

func good_trace():
	return not s.files.is_empty() and s.files[-1].day==s.day and s.files[-1].ok

const FIELD_POINTS=[Vector3(3,1.2,-180),Vector3(-145,1.2,-305),Vector3(145,1.2,-305)]
const FIELD_NAMES=["На квадроцикле к фильтру","Запишите западный сканер","Запишите восточный сканер","Вернитесь в A06"]

func field_next():
	for i in 2:
		if not ops.data.field.has(i): return i+1
	return 3

func task():
	if not power(): return "Нет питания   /   F — фонарь. Через шахту в C05, третий проём слева"
	if not s.vent: return "C04   Ремонт вытяжки. Нужен ключ из шкафа C06"
	if not s.pump and s.water>.1: return "C03   Включите откачку, уровень воды %.0f см"%(s.water*100)
	if not tutorial:
		if not s.heat_on: return "Включите обогрев в ГЕОС или C04"
		if life.well_fault()!="": return life.well_fault()
	if ops.data.attack: return "B04   Отразить атаку у серверных стоек"
	if tutorial:
		var d=tutor.goal(self)
		return "%02d / %02d    %s    %s"%[d.step,tutor.STEPS,d.code,d.title]
	if not s.unpacked and not s.registered: return "A01   Оставить вещи у стола с чемоданом"
	if not s.registered: return "B01   Войти в ГЕОС и открыть почту"
	if s.sent: return "Отчёт отправлен. Отдых в A01 или свободное исследование"
	return ui.parcel.hint(self)

func roll_event():
	var n=rng.randi_range(0,8)
	# Leave a quiet interval instead of substituting another fault.
	if n==2 and (not life.vent_can_fail() or rng.randf()>=.25): return -1
	return n

func event():
	var n=roll_event()
	s.event=s.time+rng.randf_range(95,205)/min(2.,1.+s.day*.035)
	if n<0: return
	if n==5 and s.day<3: n=3
	if n in [6,7] and ops.data.attack: n=1
	if n in [0,5] and UPGRADES.protected_from_fault(self,"grid"): return
	if n==1 and UPGRADES.protected_from_fault(self,"pump"): return
	if n==2 and UPGRADES.protected_from_fault(self,"vent"): return
	var t=""
	match n:
		0:
			s.outage=true
			t="Сбой реле коридоров • C01"
		1:
			s.pump=false
			t="Падение давления • C03"
		2:
			life.vent_fault()
			t="Вытяжка остановлена • C04"
		3,4:
			rumble=4.
			station.props.jolt(.38)
			var i=rng.randi_range(0,2)
			s.offset[i]+=rng.randi_range(1,3)
			t="Подземный толчок • проверить D0"+str(i+1)
		5:
			s.grid=false
			t="Отключение линии скважин • C01"
		6,7:
			incidents.attack()
			t="Атака на сеть • B04"
		8:
			s.heat_on=false
			t="Отключение обогрева • ГЕОС / Станция и питание"
	if n not in [6,7]: incidents.alarm(t)
	s.history.append(clock_text()+"   "+t)
	station.refresh()
	notify(t)

func simulate(dt):
	if tutorial:
		wave_time+=dt
		if power() and s.grid and s.vent and s.heat_on: life.regulate(dt*4.)
		# Let an existing flooded save recover without introducing new faults.
		if power() and s.vent: s.air=minf(100.,s.air+dt*2.)
		if power() and s.pump and s.water>0:
			s.water=maxf(0.,s.water-dt*.006)
			if station.water: station.set_water(s.water)
		return
	s.time+=dt*1.4
	ops.data.vent_grace=maxf(0.,ops.data.vent_grace-dt)
	ops.tick(dt)
	incidents.tick(dt)
	if s.gen:
		var old_fuel=s.fuel
		var consumption := .125 * (1.0 - .1 * UPGRADES.level(self,"gen"))
		s.fuel=maxf(0.,s.fuel-dt*consumption)
		if s.fuel<=0.:
			life.trip("Бак пуст. Станция обесточена")
		elif old_fuel>20. and s.fuel<=20.:
			incidents.alarm("Осталось 20 л   /   Дизтопливо в ГЕОС или C05")
	s.water=clamp(s.water+dt*(-.006 if power() and s.pump else .0017),0.,.68)
	if s.water>.52 and s.grid:
		s.grid=false
		incidents.alarm("Затопление   /   C05   Дизель и C03   Насос")
	life.regulate(dt)
	var last_air=s.air
	s.air=clampf(s.air+dt*((.38 if life.filter_dirty() else 1.15) if power() and s.vent else -.48),0.,100.)
	if last_air>=30. and s.air<30.: life.report("Мало воздуха   /   Восстановите C05 и C04 или выйдите на поверхность")
	s.food=max(0.,s.food-dt*.095)
	s.drink=max(0.,s.drink-dt*.142)
	s.energy=max(0.,s.energy-dt*.091)
	if s.level!=4:
		var wet=s.level==3 and s.water>.18
		var cold=wet or not power() or not s.heat_on or (s.level==3 and ops.data.room_temp<15.)
		s.heat=move_toward(s.heat,(33. if wet else 34.2) if cold else 36.6,dt*((.041 if wet else .016) if cold else .094))
	mind.tick(dt)
	if min(s.food,s.drink,s.energy)<=0: s.hp=max(0,s.hp-dt*.56)
	if torch.visible:
		s.battery=max(0.,s.battery-dt*.18)
		if s.battery==0: torch.hide()
	if station.water: station.set_water(s.water)
	if s.time>=s.event and power(): event()
	wave_time+=dt

func next_day():
	s.day+=1
	s.time=420.
	s.event=510.
	s.energy=100.
	s.food=max(0,s.food-9)
	s.drink=max(0,s.drink-12)
	mind.restore(35.,8.)
	s.previous.merge(s.wells,true)
	s.wells={}
	s.trace=[]
	s.record={}
	s.sensor=false
	s.sent=false
	s.online=false
	s.origin=rng.randi_range(0,1)
	s.freq=rng.randi_range(2,8)
	s.amplitude=rng.randf_range(.28,.72)
	for i in 3: s.offset[i]=rng.randi_range(-4,4)
	ops.morning()
	atmosphere.reset()
	climate.sample(s,ops.data)
	station.refresh()
	torch.hide()

func signal_at(t):
	var f=s.freq
	var base=sin(TAU*f*(t-.04*s.channel if s.origin==0 else t))
	var envelope=exp(-2.5*pow(fmod(t+60.,3.)-1.5,2)) if s.origin==0 else 1.
	var noise=.17*sin(119*t)+.09*sin(167*t)
	if s.filter: noise*=.08
	var passband=(f<=4)==(s.band==0)
	return s.gain*(s.amplitude*base*envelope*(1. if passband else .12)+noise)

func sample(i):
	var drift=s.offset[i]
	var temp=21.+i*2.1+sin(s.day*.35+i)+s.day*.045+drift*.8
	var shift=1.4+i*.35+s.day*.09+drift*.19
	return [temp,shift]

func save_slot(slot):
	station.props.snapshot()
	var path=save_prefix+slot+".sav"
	var data={"version":1,"driving":driving(),"operations":ops.data,"tutorial":tutorial,"state":s,"p":standing if seat else body.position,"yaw":body.rotation.y,"pitch":cam.rotation.x,"flash":torch.visible,"rng":rng.state,"selected":selected}
	var file=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file: return notify("Ошибка записи")
	file.store_var(data)
	file.flush()
	var ok=file.get_error()==OK
	file.close()
	if not ok: return notify("Ошибка записи")
	if FileAccess.file_exists(path):
		if DirAccess.copy_absolute(path,path+".bak")!=OK: return notify("Ошибка копирования")
	if DirAccess.rename_absolute(path+".tmp",path)!=OK: return notify("Ошибка сохранения")
	notify("Смена сохранена")

func read_slot(slot):
	var path=save_prefix+slot.trim_suffix(".bak")+".sav"+(".bak" if slot.ends_with(".bak") else "")
	var file=FileAccess.open(path,FileAccess.READ)
	if not file: return null
	var data=file.get_var()
	if not data is Dictionary or data.get("version")!=1 or not data.get("state") is Dictionary: return null
	for key in s:
		if not data.state.has(key): return null
	return data

func driving():
	return station and station.polar and station.polar.quad and station.polar.quad.riding

extends RefCounted

const START=Vector3(1.15,.025,-9.2)
const PAINT="dc531d"
const BLACK="171d22"
const STEEL="687178"
var g
var world
var bike=CharacterBody3D.new()
var frame=Node3D.new()
var bars=Node3D.new()
var wheels=[]
var meter=[]
var can=Node3D.new()
var riding=false
var speed=0.
var steer=0.
var phase=0.
var engine=AudioStreamPlayer.new()
var lamp=SpotLight3D.new()
var look=Vector2.ZERO

func _init(w):
	world=w
	g=w.g
	w.add_child(bike)
	bike.name="Tundra"
	bike.motion_mode=CharacterBody3D.MOTION_MODE_FLOATING
	bike.set_meta("action","quad")
	bike.set_meta("title","Квадроцикл   /   Сесть    •    R  Заправить")
	var c=CollisionShape3D.new()
	bike.add_child(c)
	c.shape=CylinderShape3D.new()
	c.shape.radius=.88
	c.shape.height=1.05
	c.position.y=.57
	bike.transform=g.ops.data.get("atv",Transform3D(Basis.IDENTITY,START))
	bike.add_child(frame)
	frame.add_child(bars)
	bars.position=Vector3(0,1.11,-.37)
	build()
	bike.add_child(engine)
	engine.stream=idle()
	engine.volume_db=-15
	bike.add_child(lamp)
	lamp.position=Vector3(0,.94,-1.1)
	lamp.rotation.x=-.115
	lamp.spot_range=36
	lamp.spot_angle=29
	lamp.light_color=Color("ffebbf")
	lamp.light_energy=4.
	lamp.visible=false

func part(root,p,sz,color,lit=false):
	var obj=world.box(p,sz,color,root)
	if lit: obj.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	return obj

func rod(root,a,b,r,col):
	var obj=part(root,(a+b)*.5,Vector3(r,a.distance_to(b),r),col)
	obj.quaternion=Quaternion(Vector3.UP,(b-a).normalized())

func build():
	part(frame,Vector3(0,.47,0),Vector3(.66,.41,1.8),BLACK)
	part(frame,Vector3(0,.68,0),Vector3(.67,.3,1.84),PAINT)
	part(frame,Vector3(0,.84,.19),Vector3(.46,.19,.9),BLACK)
	part(frame,Vector3(0,.87,-.52),Vector3(.64,.23,.68),PAINT).rotation.x=.18
	part(frame,Vector3(0,.57,-.965),Vector3(1.,.42,.16),BLACK)
	for j in 4: part(frame,Vector3(0,.44+.072*j,-1.055),Vector3(.52,.024,.036),STEEL)
	for end in [-1,1]:
		part(frame,Vector3(0,.36,end*.68),Vector3(1.19,.12,.12),STEEL)
		part(frame,Vector3(0,.36,end*1.1),Vector3(1.19,.1,.1),BLACK)
		for side in [-1,1]:
			var pivot=Node3D.new()
			bike.add_child(pivot)
			pivot.position=Vector3(.565*side,.35,.68*end)
			var wheel=MeshInstance3D.new()
			pivot.add_child(wheel)
			wheel.mesh=preload("res://assets/garage/wheel.res")
			wheels.append(wheel)
			for k in 18:
				var a=TAU*k/18.
				part(wheel,Vector3(0,.342*cos(a),.342*sin(a)),Vector3(.351,.041,.073),BLACK).rotation.x=a
			part(wheel,Vector3(.17*side,0,0),Vector3(.028,.135,.135),STEEL)
			part(frame,Vector3(.47*side,.788,.677*end),Vector3(.56,.12,.66),PAINT)
			part(frame,Vector3(.47*side,.717,.985*end),Vector3(.54,.16,.18),PAINT).rotation.x=end*.49
			part(frame,Vector3(.47*side,.729,1.092*end),Vector3(.31,.1,.04),"ffe6a0" if end<0 else "ff2711",true)
			rod(frame,Vector3(.48*side,.36,end*1.1),Vector3(.48*side,.6,.93*end),.072,BLACK)
	for side in [-1,1]:
		part(frame,Vector3(.49*side,.29,0),Vector3(.39,.09,.68),BLACK)
		rod(bars,Vector3(0,-.24,0),Vector3(.34*side,.045,.04),.045,STEEL)
		part(bars,Vector3(.42*side,.045,.04),Vector3(.21,.058,.066),BLACK)
		part(bars,Vector3(.31*side,.05,.04),Vector3(.07,.092,.12),BLACK)
		part(bars,Vector3(.31*side,.07,.104),Vector3(.04,.03,.02),"ff4f23")
	part(bars,Vector3.ZERO,Vector3(.31,.17,.15),BLACK)
	part(bars,Vector3(0,.01,.078),Vector3(.237,.085,.01),"91c399",true)
	for j in 9: meter.append(part(bars,Vector3(-.092+.023*j,.016,.086),Vector3(.012,.034,.005),BLACK))
	part(frame,Vector3(0,.926,.79),Vector3(1.22,.086,.55),BLACK)
	part(frame,Vector3(0,1.14,.79),Vector3(1.03,.36,.49),"515f42")
	part(frame,Vector3(0,1.32,.79),Vector3(1.06,.073,.53),"798266")
	for side in [-1,1]: part(frame,Vector3(side*.32,1.16,.79),Vector3(.07,.408,.55),BLACK)
	frame.add_child(can)
	can.position=Vector3(0,1.155,1.144)
	part(can,Vector3.ZERO,Vector3(.39,.32,.168),"a32d1a")
	part(can,Vector3(-.139,.18,0),Vector3(.083,.05,.09),BLACK)
	for side in [-1,1]:
		rod(can,Vector3(-.148,.117*side,.089),Vector3(.148,-.117*side,.089),.024,"cc4326")
		part(can,Vector3(.066+.086*side,.195,0),Vector3(.032,.084,.055),"ac3927")
	part(can,Vector3(.066,.236,0),Vector3(.202,.034,.055),"ad3624")
	can.visible=g.ops.data.cans>0.
	for j in 4: part(frame,Vector3(0,.944,-.67-.11*j),Vector3(1.09,.04,.047),BLACK)

func idle():
	var audio=AudioStreamWAV.new()
	audio.mix_rate=22050
	audio.format=AudioStreamWAV.FORMAT_16_BITS
	audio.loop_mode=AudioStreamWAV.LOOP_FORWARD
	audio.loop_end=22050
	var samples=PackedByteArray()
	samples.resize(44100)
	for i in 22050:
		var a=TAU*i/22050.
		var p=a*33.+.14*sin(a*4.)
		var v=sin(p)+.64*sin(2*p)+.35*sin(4*p)+.16*sin(7*p)+randf_range(-.12,.12)
		samples.encode_s16(i*2,int(v*11300))
	audio.data=samples
	return audio


func seat():
	if riding or g.station.props.held: return
	g.body.collision_layer=0
	g.body.collision_mask=0
	g.body.velocity=Vector3.ZERO
	g.cam.rotation=Vector3.ZERO
	g.torch.visible=false
	g.smoking=0.
	g.target=null
	g.arms.reach=0.
	g.arms.raise_light=0.
	g.arms.lifted=0.
	riding=true
	look=Vector2.ZERO
	lamp.show()
	if g.ops.data.petrol>0.: engine.play()
	follow()
	if g.ops.data.petrol<=0.: return g.notify("Бак пуст. Сойдите и заправьте квадроцикл клавишей R")
	g.notify("W / S   Ход      A / D   Руль      Пробел   Тормоз      E   Сойти")

func leave():
	if absf(speed)>.65: return g.notify("Сначала остановитесь   /   Пробел")
	for v in [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]:
		var p=bike.position+bike.basis*v*1.56
		if not world.position_clear(p,.34): continue
		var query=PhysicsShapeQueryParameters3D.new()
		query.shape=g.capsule
		query.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*(g.capsule.height*.5+.04))
		if not bike.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty(): continue
		riding=false
		speed=0.
		engine.stop()
		lamp.hide()
		g.body.position=p
		g.body.collision_layer=1
		g.body.collision_mask=1
		g.cam.rotation=Vector3.ZERO
		g.cam.position=Vector3(0,1.62,0)
		g.cooldown=.3
		return
	g.notify("Нет места для выхода. Сдайте назад.")

func follow():
	g.body.position=bike.position
	g.body.rotation.y=bike.rotation.y
	g.cam.position=Vector3(0,1.56+.012*sin(phase*1.9),.24)
	g.cam.rotation=Vector3(-.21+look.y,look.x,steer*speed*.002)

func drive(dt,gas,turn,brake):
	var d=g.ops.data
	if d.petrol<=0.: gas=0.
	var goal=gas*(18. if gas>0 else 6.)
	var rate=20. if brake else (12. if gas*speed<0 else (4.8 if gas==0 else 6.4))
	speed=move_toward(speed,0. if brake else goal,rate*dt)
	steer=move_toward(steer,turn,dt*4.6)
	var yaw=-steer*signf(speed)*minf(1.55,absf(speed)*.52)
	var previous=bike.transform
	bike.rotate_y(yaw*dt)
	bike.velocity=-bike.basis.z*speed
	var prev=bike.position
	bike.move_and_slide()
	if d.petrol>0.:
		var before=d.petrol
		d.petrol=maxf(0.,before-prev.distance_to(bike.position)*.0036-dt*(.001+.007*absf(gas)))
		if d.petrol==0.:
			engine.stop()
			g.notify("Бензин кончился   /   Остановитесь, сойдите и нажмите R у машины")
		elif before>1.5 and d.petrol<=1.5: g.notify("В баке осталось 1,5 л   /   R у машины для заправки")
	if bike.get_slide_collision_count()>0:
		var hit=bike.get_slide_collision(0)
		if absf(speed)>5.: g.play("steel")
		var impact=absf(speed*hit.get_normal().dot(bike.basis.z))
		if impact>=8.: g.life.hurt("Травма при столкновении",minf(34.,impact*1.7))
		speed*=clampf(1.-absf(hit.get_normal().dot(bike.basis.z)),0.,.86)
	bike.position.y=.025
	g.tracks.roll(previous,bike.transform)
	g.ops.data.atv=bike.transform
	phase+=dt*speed
	engine.pitch_scale=.89+absf(speed)*.095+.14*absf(gas)
	frame.rotation.z=steer*speed*.005
	frame.position.y=sin(phase*2.3)*.015
	bars.rotation.y=-steer*.39
	for i in meter.size(): meter[i].visible=i<=roundi(absf(speed)*8./18.)
	for wheel in wheels:
		wheel.rotation.x=-phase/.35
		if wheel.get_parent().position.z<0: wheel.get_parent().rotation.y=-steer*.39
	if absf(speed)>1.: look=look.move_toward(Vector2.ZERO,dt*1.1)
	follow()

func goal():
	var p=g.body.position
	var i=g.field_next()
	if i==3 or g.ops.data.navigation==2:
		return [Vector3(0,1,-38),"Ворота"]
	if p.z> -37. and absf(p.x)<18.: return [Vector3(0,1,-39),"Ворота"]
	return [g.FIELD_POINTS[i],["Фильтр","Запад","Восток"][i]]

func guidance():
	if g.ops.data.navigation==1:
		var compass=["С","СЗ","З","ЮЗ","Ю","ЮВ","В","СВ"][posmod(roundi(bike.rotation.y*4./PI),8)]
		return "%02d км/ч   •   %.1f л   •   Курс %s   •   Тайга %d / %d   •   N  Домой"%[absf(speed)*3.6,g.ops.data.petrol,compass,g.ops.data.found.size(),world.polar.forest.SITES.size()]
	var dest=goal()
	var local=bike.to_local(dest[0])
	var turn=atan2(local.x,-local.z)
	var dir="прямо" if absf(turn)<.13 else ("назад" if absf(turn)>2.78 else ("вправо" if turn>0 else "влево"))
	if local.length()<17. and (dest[1]!="Ворота" or g.field_next()==3): dir="тормозите"
	return "%02d км/ч    •    %.1f л    •    %s   %d м   %s     •     Пробел  Тормоз     E  Сойти"%[absf(speed)*3.6,g.ops.data.petrol,dest[1],local.length(),dir]

func recover():
	if riding: return
	var query=PhysicsShapeQueryParameters3D.new()
	query.shape=bike.get_child(0).shape
	query.exclude=[bike.get_rid()]
	for point in [START,Vector3(-1.25,.025,-9.2),Vector3(0,.025,-13.4)]:
		query.transform=Transform3D(Basis.IDENTITY,point+Vector3.UP*.57)
		if not bike.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty(): continue
		bike.transform=Transform3D(Basis.IDENTITY,point)
		g.ops.data.atv=bike.transform
		g.ui.open("")
		g.notify("Квадроцикл у шлюза")
		return
	g.ui.open("")
	g.notify("Освободите место на дорожке у шлюза")

func refuel():
	var d=g.ops.data
	if riding: return
	if d.petrol>=10.: return g.notify("Бак полон   /   10 л")
	if d.cans<=0.: return g.notify("Закажите бензин в ГЕОС и заберите канистру в A06")
	var litres=minf(10.-d.petrol,d.cans)
	d.cans-=litres
	d.petrol+=litres
	can.visible=d.cans>0.
	g.arms.action("use")
	g.play("clipinsert1")
	g.notify("Залито %.1f л    /    Бак %.1f л    /    В канистрах %.1f л"%[litres,d.petrol,d.cans])

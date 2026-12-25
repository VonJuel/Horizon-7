extends RefCounted

# Coordinates in metres, north is -Z. The atlas only shows visited places.
const SITES=[
	[Vector3(-94,0,-112),"Зимовье","В печке ещё тепло. На полях календаря карандашом обведено одно и то же число за три разных года.\n\n«У западного края озера торчит бур. Отсюда до него двести метров на запад, чуть севернее».",true],
	[Vector3(-307,0,-203),"Ледовая станция","Самописец вынули из проруби. Подо льдом записаны три коротких удара и один длинный. С интервалом в сорок секунд кто-то отвечает с берега.\n\n«Проверьте старую лесосеку в трёхстах метрах к северу».",false],
	[Vector3(-348,0,-503),"Лесосека","Пила брошена в пропиле. На последнем бревне нацарапан позывной «Иней».\n\n«Уходили на северо-восток, к антенне. Сигнал слышно даже на выключенном приёмнике».",false],
	[Vector3(-137,0,-685),"Радиоузел «Иней»","На катушке голос начальника смены читает завтрашнюю сводку. После паузы слышен ваш голос.\n\n«Восточнее, через две сотни метров, буровики запечатали устье. Обходить стороной».",true],
	[Vector3(112,0,-692),"Скважина № 0","Стальной люк покрыт инеем с внутренней стороны. В наряде за 1974 год указано, что бур остановили на глубине 3 200 метров.\n\n«Дубликаты лент отправлены на склад к юго-востоку».",false],
	[Vector3(344,0,-484),"Склад геологов","Вместо плёнки в коробках лежат слепки следов. Все одного размера. Такой же рисунок у ваших зимних сапог.\n\n«Последняя вахта ушла на юг. Ищите красный огонь над вышкой».",false],
	[Vector3(268,0,-135),"Пожарная вышка","Дежурный считал светящиеся окна станции. Вчера в журнале появилась строка «На поверхности двое».\n\n«Последний раз второго видели у палаток к северо-западу, за восточным сканером».",false],
	[Vector3(20,0,-435),"Лагерь «Север»","На столе две кружки. Одна ещё дымится. У рации лежит карта, где все точки обхода подписаны вашим почерком.\n\n«Ключ от зимовья под поленницей. От станции идти на северо-запад».",true],
	[Vector3(285,0,-688),"Полярск","Журнал дежурного по городу. На обложке оттиск ключа, в переплёте застрял автобусный билет.\n\n«22 ноября. Последний автобус ушёл в 16:20. Обошёл дома, опечатал все подъезды. В 18:00 с девятого этажа позвонила девочка. Спросила, когда вернётся мама. Я сам посадил их обеих у окна в первом ряду».",false]
]
const CITY=8
const CITY_HALF_SIZE=Vector2(90.,84.)
const CITY_ENTRY=Vector3(0,.04,81)
const CITY_LOG=Vector3(-8,0,9)

func in_city(offset,margin=0.):
	return absf(offset.x)<=CITY_HALF_SIZE.x+margin and absf(offset.z)<=CITY_HALF_SIZE.y+margin

var w
var g
var count=0
var rng=RandomNumberGenerator.new()
var caches=[]

func _init(polar):
	w=polar.w
	g=w.g
	rng.seed=71897
	woods()
	for i in SITES.size(): landmark(polar,i)
	# Snow-covered ridges close the perimeter without boxing in the yard.
	for side in [-1,1]:
		for j in 41:
			var x=-460.+j*23.
			polar.mountain(Vector3(side*459,-3.,x-360.),0.,rng.randf_range(21.,59.))
			polar.mountain(Vector3(x,-3.,-360.+side*459),0.,rng.randf_range(21.,59.))
		w.solid(Vector3(450.*side,2,-360),Vector3(2,6,906))
		w.solid(Vector3(0,2,-360+side*450),Vector3(906,6,2))

func woods():
	var src=preload("res://assets/industrial/snow_tree.glb").instantiate()
	var mesh=src.mesh if src is MeshInstance3D else src.find_children("*","MeshInstance3D",true,false)[0].mesh
	src.free()
	var bank=SphereMesh.new()
	bank.radial_segments=8
	bank.rings=4
	bank.material=StandardMaterial3D.new()
	bank.material.albedo_texture=preload("res://assets/industrial/snow.png")
	var noise=FastNoiseLite.new()
	noise.seed=43911
	noise.frequency=.013
	var trunk=CylinderShape3D.new()
	trunk.radius=.35
	trunk.height=3.4
	for cx in range(-7,7):
		for cz in range(-13,2):
			var trees=[]
			var banks=[]
			var body=StaticBody3D.new()
			w.add_child(body)
			for j in 100:
				var x=cx*68.+(j%10+rng.randf_range(.08,.92))*6.8
				var z=cz*68.+(floori(j/10.)+rng.randf_range(.08,.92))*6.8
				if absf(x)>466. or absf(z+360)>468.: continue
				if absf(x)<24. and z> -48. and z<13.: continue
				if absf(x-1.15)<1.55 and z> -181.: continue
				if noise.get_noise_2d(x,z)+rng.randf_range(-.39,.39)< -.16: continue
				var pos=Vector3(x,0,z)
				var clear=false
				for i in SITES.size():
					if i!=CITY and pos.distance_to(SITES[i][0])<(44. if i==1 else 19.): clear=true
				for point in g.FIELD_POINTS:
					if pos.distance_to(point)<15.: clear=true
				if clear: continue
				var size=rng.randf_range(1.3,3.95)
				var basis=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(size*.88,size,size*.88))
				# Consume the same random values as old saves before clearing this district.
				if in_city(pos-SITES[CITY][0],8.): continue
				if preload("res://shift_cache.gd").near_path(pos): continue
				trees.append(Transform3D(basis,pos-Vector3.UP*.11))
				if j%5==0:
					banks.append(Transform3D(Basis.IDENTITY.scaled(Vector3(size*1.4,size*.47,size)),pos-Vector3.UP*.17))
				if j%4==0:
					var sapling=pos+Vector3(1.3,-.15,1.1)
					trees.append(Transform3D(basis.scaled(Vector3.ONE*.27),sapling))
				var hit=CollisionShape3D.new()
				hit.shape=trunk
				hit.position=pos+Vector3.UP*1.6
				body.add_child(hit)
			if trees.is_empty(): continue
			count+=trees.size()
			batch(trees,mesh,225.)
			if not banks.is_empty(): batch(banks,bank,120.)

func batch(transforms,mesh,distance):
	var m=MultiMeshInstance3D.new()
	w.add_child(m)
	m.multimesh=MultiMesh.new()
	m.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	m.multimesh.mesh=mesh
	m.multimesh.instance_count=transforms.size()
	for t in transforms.size(): m.multimesh.set_instance_transform(t,transforms[t])
	m.visibility_range_end=distance

func shelter(p,a,skin):
	g.tracks.bare.append(Rect2(a.x-3.5,a.z-3.,7.,6.))
	# A walk-in hut with an open south doorway, stove and glowing flue.
	for side in [-1,1]:
		p.block(a+Vector3(side*3.5,1.6,0),Vector3(.23,3.2,6),skin,Vector2(3,2))
		p.block(a+Vector3(side*2.27,1.6,3),Vector3(2.5,3.2,.22),skin,Vector2(2,2))
		p.block(a+Vector3(side*1.87,3.78,0),Vector3(4.16,.32,7.1),"rust",Vector2(3,3),"snow",false).rotation.z=-side*.32
	p.block(a+Vector3(0,1.6,-3),Vector3(7.2,3.2,.22),skin,Vector2(4,2))
	p.block(a+Vector3(0,2.91,3),Vector3(2.12,.61,.22),skin)
	p.block(a+Vector3(-2.52,.54,-1.82),Vector3(1.05,1.08,1.18),"rust")
	p.bar(a+Vector3(-2.52,1,-1.82),a+Vector3(-2.52,5.5,-1.82),.29,"metal")
	p.bulb(a+Vector3(-2.52,.57,-1.21),"ff8636",Vector3(.68,.43,.04))
	w.light(a+Vector3(-2.15,1.37,-.78),"ff9a40",3.,6.,"red")
	p.bulb(a+Vector3(0,2.95,3.16),"ffe7a0",Vector3(.94,.17,.17))
	w.light(a+Vector3(0,2.78,3.67),"ffbf67",2.,7.,"red")

func landmark(p,i):
	var a=SITES[i][0]
	if SITES[i][3]: shelter(p,a,"wood" if i==0 else "iceplate")
	match i:
		0:
			logs(p,a+Vector3(-6,0,2))
			p.pole(a+Vector3(5,0,4))
		1:
			var ice=p.f.drum(w,a+Vector3(10,-.112,-2),30.,.24,"icewall")
			g.tracks.lake=Vector2(ice.position.x,ice.position.z)
			ice.visibility_range_end=160
			var frost=StandardMaterial3D.new()
			frost.albedo_color=Color("81b7d5")
			frost.albedo_texture=preload("res://assets/industrial/snow.png")
			frost.uv1_scale=Vector3(6.,6.,1.)
			frost.roughness=.19
			frost.metallic=.28
			ice.material_override=frost
			for j in 14:
				var t=j*TAU/14.
				p.drift(a+Vector3(10+cos(t)*31.,-.4,-2+sin(t)*31.),6.,1.9)
			for side in [-1,1]:
				p.bar(a+Vector3(6+3*side,0,-3),a+Vector3(6,9,-3),.24,"rust")
			w.solid(a+Vector3(6,.45,-3),Vector3(2,.9,2))
			p.bar(a+Vector3(6,0,-3),a+Vector3(6,9,-3),.21,"metal")
			p.f.drum(w,a+Vector3(6,.04,-3),1.8,.07,"metal")
			p.pole(a+Vector3(-3,0,0))
		2:
			for j in 4: logs(p,a+Vector3(-8+j*5,0,-5))
			var loader=w.model("forklift",a+Vector3(5,0,1),-1.2)
			loader.scale=Vector3.ONE*1.35
			w.solid(loader.position+Vector3.UP,Vector3(2.3,2,1.6))
		3:
			var old=p.beacon
			p.mast(a+Vector3(7,0,-3))
			p.beacon=old
			for j in 4:
				p.bar(a+Vector3(-6,2.+2*j,-4),a+Vector3(7,7.+2*j,-3),.055)
			p.bar(a+Vector3(-6,0,-4),a+Vector3(-6,9,-4),.17)
		4:
			var shaft=a+Vector3(0,0,-6)
			for j in 3: p.f.drum(w,shaft+Vector3.UP*(.25+j*.48),3.2-j*.35,.5,"ventsteel" if j!=1 else "hazard")
			w.solid(shaft+Vector3.UP*.7,Vector3(5.,1.4,5.))
			for j in 8:
				var t=j*PI*.25
				var b=shaft+Vector3(cos(t)*5,0,sin(t)*5)
				p.bar(b,b+Vector3.UP*5,.2,"rust")
				p.bulb(b+Vector3.UP*5,"ff4225",Vector3(.28,.4,.28))
			w.light(shaft+Vector3.UP*3.5,"ff4433",3.,11.,"red")
		5:
			for j in 6:
				var b=a+Vector3((j%3-1)*7.,1.6,-5.-floori(j/3.)*9.)
				p.block(b,Vector3(5,3.2,6),"steelcase",Vector2(2,2))
				p.f.panel(w,b+Vector3(0,0,3.012),1.2,.95,"hazard_sign")
			p.pole(a+Vector3(-5,0,0))
		6:
			for x in [-1,1]:
				for z in [-1,1]:
					var b=a+Vector3(x*2.5,0,-5+z*2.5)
					p.block(b+Vector3.UP*5,Vector3(.34,10,.34),"wood",Vector2(1,6))
					p.bar(b,b+Vector3(-5*x,10,0),.22,"wood")
			p.block(a+Vector3(0,10,-5),Vector3(6,.4,6),"wood")
			p.block(a+Vector3(0,11.6,-5),Vector3(4,3,4),"iceplate")
			p.bulb(a+Vector3(0,11.6,-2.98),"ffb747",Vector3(3.3,.75,.04))
			p.bulb(a+Vector3(0,13.6,-5),"ff3115",Vector3(.44,.86,.44))
		7:
			for side in [-1,1]:
				for k in [-1,1]:
					p.block(a+Vector3(side*9+k*1.18,1.25,1),Vector3(.16,3.6,5.2),"rust",Vector2(1,3),"steel",false).rotation.z=k*.76
				w.solid(a+Vector3(side*9,.84,1),Vector3(3.25,1.8,5.1))
				p.pole(a+Vector3(side*6,0,5))
		CITY:
			preload("res://city.gd").new(p,a)
	var b=a+Vector3.UP*.59+(CITY_LOG if i==CITY else Vector3(0,0,-.95))
	p.block(b,Vector3(1.72,1.18,1.02),"steelcase",Vector2.ONE,"steel",false)
	w.solid(b+Vector3.UP*.12,Vector3(1.75,1.42,1.05),"expedition/"+str(i),"Полевой журнал   /   "+SITES[i][1])
	p.f.panel(w,b+Vector3(0,.19,.522),.71,.42,"console_wave",true)
	caches.append(p.bulb(b+Vector3(0,.64,0),"ffd268",Vector3(.78,.09,.44)))
	w.light(b+Vector3(0,2,.55),"ffbd69",1.5,5.,"red")

func logs(p,a):
	for j in 6:
		var b=a+Vector3(0,.31+floori(j/3.)*.62,j%3*.61)
		p.f.drum(w,b,.31,4.,"wood").rotation.z=PI*.5
	w.solid(a+Vector3(0,.63,.6),Vector3(4.,1.26,1.9))

func visit():
	var d=g.ops.data
	var warm=false
	for i in SITES.size():
		var diff=g.body.position-SITES[i][0]
		if SITES[i][3] and absf(diff.x)<3.5 and absf(diff.z)<3.: warm=true
		var nearby=in_city(diff) if i==CITY else diff.length()<18.
		if nearby and not d.found.has(i):
			d.found[i]=true
			g.notify("Открыто   /   Полярск    •    Журнал у остановки" if i==CITY else "Открыто   /   "+SITES[i][1]+"    •    Найдите полевой журнал")
			g.play("ok")
		caches[i].material_override.albedo_color=Color("66edcc" if d.notes.has(i) else "ffd268")
	return warm

func read_note(i):
	var d=g.ops.data
	d.found[i]=true
	if not d.notes.has(i):
		d.notes[i]=true
		g.s.history.append(g.clock_text()+"   Найден журнал   /   "+SITES[i][1])
		g.play("ok")
	g.ui.index=i
	g.ui.open("expedition")

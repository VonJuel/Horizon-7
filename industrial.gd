extends "res://fixtures.gd"

const WALL=["living","lab","service","shaft"]
const GATE=["green_gate","blue_gate","amber_gate","shutter"]
const FLOOR=["tiles","stone","worn","flake"]
const PIPE=["gray","gray","red","rust"]
var audio=[]
var modules={}

func material(id,kind,repeat=1.,strength=1.,other="housing"):
	var key=str([id,kind,repeat,strength,other])
	if materials.has(key): return materials[key]
	var m=ShaderMaterial.new()
	m.shader=preload("res://industrial.gdshader")
	m.set_shader_parameter("surface_map",load(PATH+id+".png"))
	m.set_shader_parameter("secondary",load(PATH+other+".png"))
	m.set_shader_parameter("repeats",float(repeat))
	m.set_shader_parameter("mapping",kind)
	m.set_shader_parameter("gain",strength)
	materials[key]=m
	return m

# The local origin of a module stays on its grid point. All three parts
# around the doorway therefore sample one continuous wall texture.
func slab(root,p,yaw,size,offset,mat):
	var key=str([size,offset])
	if not modules.has(key):
		var primitive=BoxMesh.new()
		primitive.size=size
		var arrays=primitive.get_mesh_arrays()
		var v=arrays[Mesh.ARRAY_VERTEX]
		for i in v.size(): v[i]+=offset
		arrays[Mesh.ARRAY_VERTEX]=v
		var shape=ArrayMesh.new()
		shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		modules[key]=shape
	var item=MeshInstance3D.new()
	root.add_child(item)
	item.mesh=modules[key]
	item.material_override=mat
	item.position=p
	item.rotation.y=yaw
	item.visibility_range_end=41.
	return item

func tile(p,lit):
	var elevator=p.z>=2 and abs(p.x)<2.1
	var floor_mat=material("worn",1,1.,.94) if elevator else material(FLOOR[level],1,2. if level==0 else 1.,[.77,.91,1.08,1.12][level])
	slab(station,p,0.,Vector3(4,.1,4),Vector3.DOWN*.05,floor_mat)
	slab(station,p,0.,Vector3(4,.1,4),Vector3.UP*3.05,material("grille" if level<2 and not elevator else "worn",2,2.,.71))
	if lit:
		brush(station,p+Vector3.UP*2.977,Vector3(1.75,.064,.7),"cargo_rail")
		return brush(station,p+Vector3.UP*2.939,Vector3(1.63,.018,.588),"steel","steel","tube",2.3,Vector2(2,1))

func wall(p,yaw,vent=false,opening=false):
	var skin=WALL[level]
	if p.z>=2 and abs(p.x)<2.1: skin="housing"
	elif vent: skin=["vent","panel","cables","cables"][level]
	elif level>=2 and abs(p.x)==2. and int(-p.z/4)%6==3: skin="service_panel" if level==2 else "shaft_panel"
	elif level==3 and int(-p.z/4)%5==2 and not opening: skin="trunk"
	elif level==1 and abs(p.x)>9.: skin="instrument"
	var m=material(skin,0,2. if skin in ["living","vent","lab","instrument","housing"] else 1.,.91 if level<2 or p.z>=2. else 1.1)
	if not opening:
		slab(station,p,yaw,Vector3(4,3,.19),Vector3.UP*1.5,m)
		return
	for s in [-1,1]:
		slab(station,p,yaw,Vector3(1.2,2.4,.2),Vector3(1.4*s,1.2,0),m)
		slab(station,p,yaw,Vector3(.132,2.4,.3),Vector3(.866*s,1.2,0),material("worn",4,1.1,1.15,"service"))
	slab(station,p,yaw,Vector3(4,.6,.2),Vector3.UP*2.7,m)
	slab(station,p,yaw,Vector3(1.86,.128,.31),Vector3.UP*2.464,material("worn",4))
	brush(station,p+Vector3.UP*.006,Vector3(1.6,.012,.27),"metal","metal","hazard",0.,Vector2(6,1)).rotation.y=yaw

func leaf(root,d,lift):
	slab(root,Vector3(-d*.4,-1.2,0),0.,Vector3(.8,2.4,.169),Vector3(.4*d,1.2,0),material("lift" if lift else GATE[level],3,1.,1.12))

func reader(p,yaw):
	var q=group_at(station,p,yaw)
	brush(q,Vector3.ZERO,Vector3(.27,.36,.14),"ventsteel","steel")
	panel(q,Vector3(0,.032,.073),.207,.209,"contact",true)
	panel(q,Vector3(0,-.118,.074),.17,.027,"glowgreen",true)

func pillar(p):
	slab(station,p,0.,Vector3(.182,3,.235),Vector3.UP*1.5,material("housing",7,1.,1.18))

func pipe(p,yaw=0.):
	var root=group_at(station,p,yaw)
	drum(root,Vector3.ZERO,.104,4.,PIPE[level] if p.x<0 else "gray").rotation.z=HALF
	drum(root,Vector3(1.1,0,0),.128,.081,"cargo_rail").rotation.z=HALF

func emergency(p):
	var root=group_at(station,p,-HALF)
	brush(root,Vector3(0,0,-.079),Vector3(.29,.339,.177),"metal")
	brush(root,Vector3(0,0,.027),Vector3(.257,.293,.035),"warning","metal","metal",2.)

const LOOSE={
	"chair":[8.,"metal","Кресло",Vector3(.63,1.04,.59)],
	"filecabinet":[37.,"metal","Картотека",Vector3(.53,1.46,.67)],
	"forklift":[370.,"metal","Погрузчик",Vector3(1.19,2.22,3.65)],
	"w_isotopebox":[4.,"case","Чемодан",Vector3(.46,.31,.38)],
	"w_flashlight":[.46,"metal","Ручной фонарь",Vector3(.1,.1,.34)],
	"tool_box":[5.5,"metal","Инструменты",Vector3(.62,.38,.33)],
	"tool_box_sm":[1.45,"case","Футляр",Vector3(.51,.31,.27)],
	"w_pipe_wrench":[1.4,"metal","Трубный ключ",Vector3(.15,.075,.61)],
	"w_medkit":[.6,"soft","Аптечка",Vector3(.335,.088,.44)],
	"qmeal":[.42,"soft","Обед",Vector3(.47,.24,.28)]
}

func furniture(id,pos,scale_factor,angle=0.,extent=Vector3.ZERO,action="",caption=""):
	var spec=LOOSE[id]
	if extent==Vector3.ZERO: extent=spec[3]
	if id=="chair": action="seat"
	var b=station.props.make(pos+Vector3.UP*extent.y*.5,extent,spec[0],spec[1],spec[2] if caption=="" else caption,action,angle)
	var mesh=station.model(id,Vector3.DOWN*extent.y*.5,0.,b)
	mesh.scale=Vector3.ONE*scale_factor
	return mesh

func add_sound(id,point,db,source):
	var a=AudioStreamPlayer3D.new()
	station.add_child(a)
	a.stream=load(PATH+id+".wav")
	a.position=point
	a.max_distance=10
	a.unit_size=2.4
	a.volume_db=db
	audio.append([a,source])
	a.finished.connect(a.play)
	return a

func sync_audio():
	var g=station.g
	for quad in screens: quad.visible=g.power()
	for pair in audio:
		var a=pair[0]
		var on=g.power()
		match pair[1]:
			"pump": on=on and g.s.pump
			"vent": on=on and g.s.vent
			"lamp": on=on and g.s.lights[level] and not g.s.outage
			"lift": on=g.intro>2.
		if on and not a.playing: a.play()
		elif not on and a.playing: a.stop()

func corridor():
	add_sound("fluorescent",Vector3(0,2.78,-8),-26.,"lamp")
	add_sound("freezer_fan",Vector3(1,2,-22),-24.,"vent")
	if level==0: add_sound("main_elevator",Vector3(0,2.5,4),-18.,"lift")
	if level==3:
		add_sound("industrial5",Vector3(1,2,-46),-27.,"vent")
		for n in range(2,9):
			var d=1 if n%2==0 else -1
			var z=-24*n
			var a=-d*HALF
			var b=brush(station,Vector3(1.83*d,1.38,z),Vector3(.47,.81,.16),"metal")
			b.rotation.y=a
			panel(station,Vector3(1.738*d,1.38,z),.435,.745,"breaker",false,a)
			station.solid(Vector3(1.82*d,1.38,z),Vector3(.47,.81,.19),"","",a)

func cactus(pos):
	var plant=fixture(pos,Vector3(.195,.378,.195),"move","Кактус",0.,.71,"soft",true)
	station.model("plant_cactus",Vector3.UP*.069,0.,plant).scale=Vector3.ONE*.21
	for part in [[.115,.067,.089,.0575,"87442b"],[.033,.097,.097,.103,"be7449"],[.007,.085,.085,.121,"392f24"]]:
		var pot=MeshInstance3D.new()
		plant.add_child(pot)
		pot.position=Vector3.UP*part[3]
		pot.mesh=CylinderMesh.new()
		pot.mesh.radial_segments=10
		pot.mesh.height=part[0]
		pot.mesh.bottom_radius=part[1]
		pot.mesh.top_radius=part[2]
		var m=StandardMaterial3D.new()
		m.albedo_color=Color(part[4])
		pot.material_override=m

func drawer(pos,angle=0.):
	furniture("filecabinet",pos,.92,angle,Vector3(.53,1.46,.67),"store","Картотека  /  Запасы")

func tool_table(x,z):
	table(x,z,"store","Инструменты")
	furniture("tool_box",Vector3(x-.45,.94,z-.06),.61,-.12,Vector3(.62,.38,.33),"store","Инструменты")
	furniture("w_pipe_wrench",Vector3(x+.41,.95,z+.08),.53,1.25,Vector3(.16,.09,.61),"store","Инструменты")

# Mount specific WAD signs directly on the wall, clear of pipes and controls.
const WALL_SIGNS={
	"A02":["work_safe",1.04,.52],
	"A03":["infirmary",.73,.584],
	"A04":["route",1.21,1.],
	"A06":["delivery",.7,.7],
	"C01":["power_unit",.99,.495],
	"C02":["maintenance",1.,.4],
	"C03":["pumps",.775,.4],
	"C04":["air_system",1.,.4],
	"C05":["auxiliary",.95,.475],
	"D05":["pipe_room",.78,.47]
}

func room(code,x,z):
	if WALL_SIGNS.has(code):
		var sign_data=WALL_SIGNS[code]
		var back=code in ["A02","A04","A06","D05"]
		var sign_pos=Vector3(x+2.52 if code=="A06" else (x if back else x+1.88),1.81,z+(5.892 if back else -5.892))
		panel(station,sign_pos,sign_data[1],sign_data[2],sign_data[0],false,PI if back else 0.)
	match code:
		"A01","A05","A03":
			bed(x,z-4,code=="A03")
			table(x+2,z-4.8,"case","Личное дело")
			furniture("w_isotopebox",Vector3(x+2,.944,z-4.8),.46,-.13,Vector3.ZERO,"case","Личное дело")
			station.light(Vector3(x+1.82,1.96,z-3.65),"ffe6ad",1.04,2.65,"room")
			furniture("w_flashlight",Vector3(x+1.42,.944,z-4.77),.85,-.25)
			furniture("chair",Vector3(x+2.9,0,z-3.55),.77,.6,Vector3(.61,1.02,.56))
			drawer(Vector3(x-2.98,0,z+4.86),PI)
			if code=="A01": wardrobe(Vector3(-9.44,0,-6.52),HALF)
			if code=="A01": cactus(Vector3(x+2.64,.942,z-4.83))
			if code=="A05": furniture("tool_box_sm",Vector3(x+2.55,.946,z-4.73),.84,.15)
			if code=="A03": furniture("w_medkit",Vector3(x+2.57,.945,z-4.74),.51,-.29)
		"A02","A04":
			var p=Vector3(x-1.68,0,z-5.36)
			var vending=fixture(p,Vector3(1.1,1.96,.75),"eat","Автомат  /  Напитки",0.)
			brush(vending,Vector3.UP*.98,Vector3(1.1,1.96,.75),"cargo_rail","metal")
			panel(vending,Vector3(0,1.05,.381),1.01,1.69,"gauge",true)
			add_sound("freezer_fan",p+Vector3.UP,-24.,"grid")
			table(x,z-4,"eat","Кухня  /  вода")
			furniture("qmeal",Vector3(x-.12,.945,z-4),.87,.1)
			console(x+2.4,z-5,"radio","Магнитофон")
			for j in [-1,1]:
				table(x+j*1.8,z+3)
				furniture("chair",Vector3(x+j*1.8,0,z+2),.77,PI+.16*j,Vector3(.61,1.02,.56))
				furniture("qmeal",Vector3(x+j*1.8,.944,z+2.89),.87,PI-.25*j)
		"B01","B02","B05","B06","D04":
			furniture("chair",Vector3(x+.97,0,z-3.53),.78,-.53,Vector3(.62,1.02,.54))
			drawer(Vector3(x+2.97,0,z+5.36),PI)
			if code=="B01":
				cactus(Vector3(x-.68,.785,z-4.94))
				add_sound("electrical_hum1",Vector3(x+2,1,z-5),-25.,"grid")
			for j in 3: rack(x+1.31+j*.8,z-5.24,"","",j)
			table(x-2.5,z+3,"disk","Дискета")
			furniture("w_isotopebox",Vector3(x-2.7,.94,z+2.94),.5,.38)
			var disk=preload("res://item.gd").new()
			var disk_body=station.props.make(Vector3(x-2.08,.966,z+3.02),Vector3(.224,.042,.224),.07,"soft","Дискета","disk")
			disk_body.add_child(disk)
			disk.make(6)
			disk.rotation=Vector3(-HALF,.25,0)
		"B03":
			table(x,z-4,"archive","Архив  /  1974")
			for j in 3:
				var binder=station.props.make(Vector3(x-.57+j*.56,.994,z-3.99),Vector3(.44,.101,.41),.68,"wood","Архив  /  1974","archive",.18*(1-j))
				brush(binder,Vector3.ZERO,Vector3(.44,.101,.41),"wood","metal","data")
			for k in 7: drawer(Vector3(x-3.45,0,z-3.5+k*.84),HALF)
			furniture("chair",Vector3(x-.95,0,z-2.97),.77,-.7,Vector3(.63,1.02,.57))
		"B04":
			for row in [-1,1]:
				for j in 5:
					rack(x-1.31+j*.94,z+row*4.18,"server","B04   Защита сети",j)
		"C01","C03","C04","C05":
			if code=="C03":
				var water_tank=fixture(Vector3(x-1.37,0,z-4.81),Vector3(.968,1.76,1.02))
				brush(water_tank,Vector3.UP*.88,Vector3(.96,1.76,1.02),"tank","tank_side","tank_top")
			var action={"C01":"grid","C03":"pump","C04":"vent","C05":"gen"}[code]
			rack(x,z-4.6,action,station.ROOMS[level][int(code.substr(1))-1])
			for j in [-1,1]: sensor(x+j*2,z+3)
			station.light(Vector3(x,1.8,z-3.8),"ff632b",1.1,3,"red")
			tool_table(x+2,z-4.54)
			add_sound({"C01":"electrical_hum1","C03":"water_flowing1","C04":"freezer_fan","C05":"industrial5"}[code],Vector3(x,1.,z-4.12),-17.,{"C03":"pump","C04":"vent"}.get(code,"grid"))
		"C02","A06","C06","D05":
			freight(code,x,z)
			if code=="C02":
				tool_table(x,z+1.)
				drawer(Vector3(x+3.37,0,z-1),-HALF)
			elif code=="C06":
				furniture("forklift",Vector3(x+1.87,0,z+.48),.77,PI-.21,Vector3(1.19,2.22,3.65))
		"D01","D02","D03","D06":
			var i=int(code.substr(1))-1
			sensor(x,z-4,"well/"+str(i),station.ROOMS[level][i])
			for j in [-1,1]: barrel(Vector3(x+j*2,0,z+3),"coolant")
			add_sound("littlemachine2",Vector3(x,1,z-4),-25.,"grid")


func spawn_delivery(entry):
	station.props.serial="delivered"+str(entry[2])
	var p=entry[1]
	match entry[0]:
		7: furniture("chair",p,.77,-.36)
		8: barrel(p,"barrel_yellow")
		9: furniture("tool_box",p,.61,0.,Vector3.ZERO,"store","Инструменты")
	station.props.bodies[station.props.serial].set_meta("delivery",entry[2])
	station.props.serial=""



func wardrobe(p,yaw):
	var locker=fixture(p,Vector3(1.29,2.24,.67),"wardrobe","Зимнее снаряжение",yaw)
	brush(locker,Vector3(0,1.11,0),Vector3(1.29,2.22,.66),"ventsteel","metal")
	for side in [-1,1]:
		brush(locker,Vector3(side*.313,1.11,.346),Vector3(.593,2.092,.043),"icewall","steel")
		brush(locker,Vector3(side*.128,1.065,.412),Vector3(.042,.29,.066),"steel")
		panel(locker,Vector3(side*.313,1.78,.377),.42,.23,"ventsteel")
		brush(locker,Vector3(side*.313,1.49,.381),Vector3(.42,.079,.018),"barrel_yellow")

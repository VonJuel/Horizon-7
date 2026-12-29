extends Node3D

const FLOORS = ["Жилой комплекс","Научный корпус","Технический блок","Глубинный массив","Поверхность"]
const ROOMS = [
["Каюта 07","Столовая","Медпункт","Комната отдыха","Общежитие","Приёмная грузов"],
["Диспетчерская","Сейсмология","Архив","Серверная","Связь","Лаборатория"],
["Электрощитовая","Мастерская","Насосная","Вентиляция","Генераторная","Склад"],
["Скважина 01","Скважина 02","Скважина 03","Старая лаборатория","Галерея","Центральный массив"]]
var g
var level:int
var lamps=[]
var hall_lights=[]
var isolated=false
var leaves={}
var readers={}
var water:Node3D
var water_material:ShaderMaterial
var signs=[]
var finish
var props
var dock
var bot
var polar
var scenes={}
var obstacles=[]
var fan
var fans=[]

var accent
const HALF=PI/2

func model(id,p,a=0.0,parent=self):
	if not scenes.has(id): scenes[id]=load("res://assets/industrial/"+id+".glb")
	var m=scenes[id].instantiate()
	parent.add_child(m)
	m.position=p
	m.rotation.y=a
	for n in [m]+m.find_children("*","MeshInstance3D",true,false):
		if n is MeshInstance3D:
			n.visibility_range_end=34.
			for i in n.mesh.get_surface_count():
				var mat=n.mesh.surface_get_material(i)
				if mat is StandardMaterial3D:
					mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

func solid(p,size,action="",title="",angle=0.0):
	var b=StaticBody3D.new()
	add_child(b)
	b.position=p
	b.rotation.y=angle
	var c=CollisionShape3D.new()
	b.add_child(c)
	c.shape=BoxShape3D.new()
	c.shape.size=size
	if p.y>0. and p.y-size.y*.5<1.75 and action!="pick": obstacles.append(b)
	if action!="":
		b.set_meta("action",action)
		b.set_meta("title",title)
	return b

# Older saves can place the player in a new stack of crates. Check the
# rotated footprints immediately, before this floor enters the physics world.
func position_clear(p,r):
	for obstacle in obstacles:
		var q=obstacle.to_local(p).abs()
		var half=obstacle.get_meta("extent")*.5 if obstacle.has_meta("extent") else obstacle.get_child(0).shape.size*.5
		if Vector2(maxf(0.,q.x-half.x),maxf(0.,q.z-half.z)).length_squared()<r*r: return false
	return true

func free_position(p,r):
	if position_clear(p,r-.005): return p
	for ring in range(1,17):
		for step in 16:
			var candidate=p+Vector3.FORWARD.rotated(Vector3.UP,TAU*step/16.)*(ring*.18)
			if level==4:
				if (abs(candidate.x)<448. and candidate.z<88. and candidate.z> -808.) and position_clear(candidate,r+.02): return candidate
				continue
			if abs(candidate.x)>9.55 or candidate.z>5.56: continue
			if abs(candidate.x)>1.99 and (candidate.z>1.56 or candidate.z< -33.56): continue
			if abs(p.x)>2. and abs(candidate.x)<2.: continue
			if position_clear(candidate,r+.02): return candidate
	return Vector3(0,.04,4.16)

func box(p,size,color,parent=self):
	var b=MeshInstance3D.new()
	parent.add_child(b)
	b.mesh=BoxMesh.new()
	b.mesh.size=size
	b.position=p
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	b.material_override=mat
	return b

# Thin steel backing on the door jamb. The face is lit with the wall,
# with the room name and number printed together on one texture.
func door_sign(index,center,yaw):
	var sign=finish.group_at(self,center,yaw)
	sign.name="DoorSign_"+"ABCD"[level]+"%02d"%(index+1)
	finish.brush(sign,Vector3.ZERO,Vector3(.969,.345,.027),"cargo_rail","steel")
	var face=MeshInstance3D.new()
	sign.add_child(face)
	face.mesh=QuadMesh.new()
	face.mesh.size=Vector2(.958,.334)
	face.position.z=.015
	face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://door_sign.gdshader")
	mat.set_shader_parameter("sign_face",preload("res://assets/industrial/room_sign.png"))
	mat.set_shader_parameter("patina",preload("res://assets/industrial/junction.png"))
	mat.set_shader_parameter("lettering",preload("res://assets/industrial/door_ink.png"))
	mat.set_shader_parameter("cell",Vector2(level,index))
	face.material_override=mat
	signs.append(mat)

func build_water(end):
	water=Node3D.new()
	water.name="Flood"
	add_child(water)
	water_material=ShaderMaterial.new()
	water_material.shader=preload("res://flood.gdshader")
	water_material.set_shader_parameter("ripples",preload("res://assets/industrial/fluid.png"))
	# Compatibility assigns lights per mesh. Split the tunnel into bays so
	# a nearby light or torch always reaches the current water surface.
	var plane=PlaneMesh.new()
	plane.size=Vector2(3.81,4.)
	for z in range(0,end,-4):
		var section=MeshInstance3D.new()
		water.add_child(section)
		section.position.z=z
		section.mesh=plane
		section.material_override=water_material
		section.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		section.visibility_range_end=41.

func set_water(h):
	if not water: return
	water.visible=h>.003
	water.position.y=h
	water_material.set_shader_parameter("water_level",h)

func light(p,col,power,radius,kind="normal"):
	var l=OmniLight3D.new()
	add_child(l)
	l.position=p
	l.light_color=Color(col)
	l.omni_range=radius
	l.light_energy=power
	l.distance_fade_enabled=true
	l.distance_fade_begin=28
	l.distance_fade_length=11
	lamps.append([l,power,kind])
	return l

func tile(x,z,lit=false):
	var p=Vector3(x,0,z)
	var roof=finish.tile(p,lit)
	if not lit: return
	var hall=x==0
	var col=accent
	if hall and level==3 and int(-z/8)%4==3: col="f5c198"
	var bulb=light(p+Vector3.UP*2.61,col,.98 if hall else .79,5.65 if hall else 4.95,"hall" if hall else "room")
	bulb.set_meta("bulb",roof)
	var spot=SpotLight3D.new()
	bulb.add_child(spot)
	bulb.set_meta("downlight",spot)
	spot.position.y=.21
	spot.rotation.x=-HALF
	spot.light_color=Color(col)
	spot.spot_angle=63 if hall else 66
	spot.spot_attenuation=.82
	spot.spot_range=6.15 if hall else 5.6
	spot.light_energy=1.83 if hall else 1.57
	spot.shadow_enabled=true
	spot.shadow_bias=.052
	spot.shadow_normal_bias=.9
	# Compatibility can skip whole tiles after turning back into the shadow
	# fade range. Keep spot shadows active and let camera culling handle them.
	spot.distance_fade_enabled=false

func wall(x,z,a=0.0,vent=false):
	finish.wall(Vector3(x,0,z),a,vent)
	solid(Vector3(x,1.5,z),Vector3(4,3,0.2),"","",a)

func door(p,a,key,title):
	finish.wall(p,a,false,true)
	var axis=Vector3.RIGHT.rotated(Vector3.UP,a)
	var front=Vector3.BACK.rotated(Vector3.UP,a)
	solid(p+Vector3.UP*2.7,Vector3(1.6,.6,.2),"","",a)
	leaves[key]=[]
	readers[key]={"center":p,"front":front}
	for d in [-1,1]:
		solid(p+axis*d*1.4+Vector3.UP*1.5,Vector3(1.2,3,0.22),"","",a)
		var b=solid(p+axis*d*0.4+Vector3.UP*1.2,Vector3(0.8,2.4,0.17),"door/"+key,title,a)
		finish.leaf(b,d,key=="lift")
		leaves[key].append([b,b.position,axis*d*0.86])
	for side in [-1,1]:
		var q=p+front*0.19*side+axis*1.21*side+Vector3.UP*1.36
		finish.reader(q,a if side>0 else a+PI)
		# Center of the luminous contact plate on the outside of this reader.
		readers[key][side]=q+front*(.073*side)+Vector3.UP*.032
		solid(q,Vector3(0.33,0.45,0.17),"door/"+key,title,a)
	set_door(key,false)

func reader_contact(key,eye):
	var panel=readers[key]
	var side=1 if (to_local(eye)-panel.center).dot(panel.front)>=0. else -1
	return to_global(panel[side])

func set_door(key,animate=true):
	var opened=g.s.doors.get(key,false)
	for part in leaves[key]:
		if part[0].has_meta("slide"): part[0].get_meta("slide").kill()
		var dest=part[1]+part[2] if opened else part[1]
		if animate:
			var slide=create_tween().set_trans(Tween.TRANS_SINE)
			part[0].set_meta("slide",slide)
			slide.tween_property(part[0],"position",dest,.86 if g.power() else 1.55)
		else: part[0].position=dest

func room(i,z,d):
	var x=d*6
	var nameplate=ROOMS[level][i]
	var code="ABCD"[level]+"%02d"%(i+1)
	door_sign(i,Vector3(1.89*d,1.845,z+d*1.446),-d*HALF)
	door(Vector3(2*d,0,z),-d*HALF,code,code+"   "+nameplate)
	for j in [-4,0,4]:
		for k in [4,8]: tile(k*d,z+j,k==8 and j!=4 or k==4 and j==4)
		wall(10*d,z+j,-d*HALF,j==4)
		if j!=0: wall(2*d,z+j,-d*HALF)
	for k in [4,8]:
		wall(k*d,z-6,0)
		if i<2: wall(k*d,z+6,PI)
	finish.pillar(Vector3(9.68*d,0,z-5.68))
	for j in 2:
		var pos=Vector3(x-2.8+j*.574,0,z-5.46)
		finish.drawer(pos)
	finish.pipe(Vector3(x,2.81,z-5.52))
	match code:
		"B01","B02","B05","B06","D04":
			finish.console(x,z-4.9,"pc","ГЕОС–98")
			desk_details(x,z-4.9)
			light(Vector3(x,1.16,z-4.28),"60ffaf",1.28,2.6,"pc")
			var stand=finish.fixture(Vector3(x-1.43,0,z-5.1),Vector3(.36,1.68,.35),"move","Вентилятор",0.,7.)
			fan=Node3D.new()
			stand.add_child(fan)
			fan.position=Vector3(0,1.32,0)
			finish.brush(stand,Vector3.UP*.61,Vector3(.09,1.22,.09),"metal")
			finish.drum(stand,Vector3.UP*.046,.177,.092,"cargo_rail")
			finish.drum(fan,Vector3.ZERO,.124,.13,"cargo_rail").rotation.x=HALF
			for j in 3:
				var a=j*TAU/3
				finish.brush(fan,Vector3(.22,0,0).rotated(Vector3.BACK,a),Vector3(.39,.11,.05),"steel").rotation.z=a
			if code=="B01": g.menu_fan=fan
			fans.append(fan)
	finish.room(code,x,z)
	if level>1:
		for j in [-4,0,4]: finish.pipe(Vector3(9.58*d,1.9,z+j),HALF)

func build(game):
	g=game
	level=g.s.level
	props=preload("res://props.gd").new(self)
	finish=preload("res://industrial.gd").new(self)
	accent=["ffe0b4","bfe7ec","ffce8a","aad2dd","c6deff"][level]
	if level==4:
		finish.level=0
		polar=preload("res://polar.gd").new(self)
	else: underground()
	cabin()
	populate()
	if g.ops.data.bot_owned and level!=4: spawn_bot()

func spawn_bot():
	if bot or level==4: return
	bot=preload("res://bot_drive.gd").new()
	add_child(bot)
	bot.setup(g)

func _physics_process(dt):
	if bot: bot.step(dt)

func underground():
	var length=51 if level==3 else 9
	solid(Vector3(0,3.13,3-length*2),Vector3(21,.26,length*4+6))
	solid(Vector3(0,-.17,3-length*2),Vector3(21,.34,length*4+6))
	for j in length:
		var z=-4*j
		tile(0,z,j%2==0)
		for d in [-1,1]:
			finish.pipe(Vector3(1.77*d,2.84,z),HALF)
			if j>=9: wall(2*d,z,-d*HALF,j%5==0)
			if j%3==0:
				finish.pillar(Vector3(1.88*d,0,z+1.5))
		if j%3==2:
			finish.emergency(Vector3(1.75,2.1,z))
			light(Vector3(1.55,2.08,z),"ff411e",1.35,3.85,"red")
			if j%6==2:
				finish.panel(self,Vector3(-1.892,1.715,z),1.035,.207,"elevator_return",false,HALF)
	if level==3:
		finish.panel(self,Vector3(1.892,1.75,-35.8),1.05,.525,"flood_warning",false,-HALF)
		finish.panel(self,Vector3(-1.892,1.75,-74.),1.,.667,"hot_pipes",false,HALF)
	for i in 6: room(i,-4-12*int(i/2),1 if i%2 else -1)
	var end=2-length*4
	wall(0,end)
	if level==3:
		finish.console(0,end+1,"pc","Пост Д–7")
		finish.panel(self,Vector3(0,2.19,end+.108),1.05,.525,"flood_warning")
		build_water(end)
	finish.corridor()

func cabin():
	# Give the car its own lighting layer. Hall and yard fixtures must not
	# illuminate the inside through the closed steel hull.
	hall_lights=find_children("*","Light3D",true,false)
	for source in hall_lights: source.light_cull_mask=1
	var begin=get_child_count()
	door(Vector3(0,0,2),PI,"lift","ЛИФТ   /   "+"ABCDП"[level])
	finish.tile(Vector3(0,.012,4),false)
	if level==4: solid(Vector3(0,-.07,4),Vector3(4,.14,4))
	light(Vector3(0,2.5,4),"ffc581",1.6,4,"red")
	finish.brush(self,Vector3(0,2.935,4),Vector3(1.14,.125,.59),"metal","metal","lightcover",2.)
	for d in [-1,1]: wall(2*d,4,-d*HALF)
	wall(0,6,PI)
	finish.panel(self,Vector3(-1.4,1.852,1.889),.88,.44,"elevator",false,PI)
	finish.panel(self,Vector3(0,2.04,5.892),1.03,.515,"lift_control",false,PI)
	finish.console(0,5.45,"lift","Выбор уровня",PI)
	finish.lift_case()
	g.elevator.furnish(self)
	for i in range(begin,get_child_count()):
		var root=get_child(i)
		if root is MeshInstance3D: root.layers=2
		for mesh in root.find_children("*","MeshInstance3D",true,false): mesh.layers=2

func populate():
	g.cleanup.build(self)
	for entry in g.ops.data.goods:
		if entry[3]==level: finish.spawn_delivery(entry)
	for item in g.s.drops:
		if item[0]==level:
			var point=Vector3(item[1],0,item[2]) if item.size()>4 else free_position(Vector3(item[1],0,item[2]),.14)
			item[1]=point.x
			item[2]=point.z
			drop(item)
	refresh()

func drop(item):
	var i=g.ITEMS.find(item[3])
	var ext=[Vector3(.18,.22,.1),Vector3(.19,.16,.07),Vector3(.18,.245,.145),Vector3(.23,.18,.1),Vector3(.075,.28,.075),Vector3(.145,.36,.07),Vector3(.225,.222,.044)][i]
	var b=props.make(Vector3(item[1],ext.y*.5+.018,item[2]),ext,g.WEIGHT[i],"metal" if i in [2,4,5] else "soft",item[3],"pick")
	if item.size()>4: b.transform=item[4]
	b.set_meta("item",item)
	var prop_mesh=preload("res://item.gd").new()
	b.add_child(prop_mesh)
	prop_mesh.make(i)
	b.collision_layer=2
	return b


func isolate_car(on):
	if isolated!=on:
		isolated=on
		refresh()
	if on and polar:
		polar.sun.hide()
		polar.moon.hide()

func refresh():
	finish.sync_audio()
	for material in finish.emissive_materials:
		material.set_shader_parameter("glow",finish.emissive_materials[material] if g.power() else 0.)
	if polar:
		for b in polar.powered_bulbs: b.visible=g.power()
	for entry in lamps:
		var on=g.power() and (entry[2] in ["red","pc"] or (g.s.lights[level] and (entry[2]!="hall" or not g.s.outage)))
		entry[0].visible=on
		if entry[0].has_meta("bulb"): entry[0].get_meta("bulb").visible=on
	if isolated:
		for source in hall_lights:
			if not source.get_parent() is Light3D: source.hide()
	var powered=g.power() and g.s.lights[level] and not g.s.outage
	for sign in signs: sign.set_shader_parameter("light_level",1. if powered else .12)
	if water: water_material.set_shader_parameter("ceiling_on",1. if powered else 0.)
	set_water(g.s.water)

func _process(dt):
	if dock: dock.tick(dt)
	if polar: polar.tick(dt)
	if g.power() and g.s.vent:
		for rotor in fans: rotor.rotate_z(dt*4.)
	if lamps.size():
		var t=Time.get_ticks_msec()*.001
		for entry in lamps:
			if entry[2]=="red": entry[0].light_energy=entry[1]*(1.95+.92*sin(t*4.2) if g.ops.data.alarm>0. and not g.tutorial else 1.)
		if g.ops.data.quake>0. and not g.tutorial:
			for j in lamps.size():
				var l=lamps[j]
				if l[2]!="red": l[0].light_energy=l[1]*(.12 if sin(t*34+j*.27)>.45 else 1.12)
		for k in range(0,lamps.size(),5):
			lamps[k][0].light_energy=lamps[k][1]*(.87 if fmod(t+k*.4,11.3)<.085 else .99+.01*sin(21*t))




func desk_details(x,z):
	# Desk surface is 0.78 m above the floor.
	var can=props.make(Vector3(x+.566,.86,z+.159),Vector3(.088,.15,.088),.34,"metal","Банка","move",.24,true)
	var drink=model("can",Vector3.ZERO,0.,can)
	drink.scale=Vector3.ONE*.427
	drink.position.y=0.
	drink.rotation.z=-HALF
	var base=Vector3(x+.66,.785,z-.184)
	var stand=finish.fixture(base,Vector3(.222,.49,.203),"move","Лампа",0.,.82,"metal")
	var foot=Vector3(0,.017,0)
	box(foot,Vector3(.19,.035,.17),"273432",stand)
	box(foot+Vector3.UP*.196,Vector3(.025,.4,.025),"44473f",stand)
	box(foot+Vector3(-.075,.436,.03),Vector3(.21,.025,.027),"44473f",stand).rotate_z(-.43)
	var shade=foot+Vector3(-.185,.45,.03)
	box(shade,Vector3(.255,.08,.16),"345047",stand)
	var emitter=box(shade-Vector3.UP*.05,Vector3(.222,.026,.13),"ffda86",stand)
	emitter.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var lamp=light(shade-Vector3.UP*.098,"ffb965",.86,1.23,"room")
	lamp.reparent(stand,false)
	lamp.set_meta("bulb",emitter)



func dust():
	var cloud=CPUParticles3D.new()
	add_child(cloud)
	cloud.position=Vector3(g.body.position.x,2.83,g.body.position.z)-g.body.global_basis.z*2.1
	cloud.amount=52
	cloud.one_shot=true
	cloud.lifetime=1.72
	cloud.explosiveness=.67
	cloud.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	cloud.emission_box_extents=Vector3(2.2,.035,2.2)
	cloud.gravity=Vector3(0,-4.6,0)
	cloud.direction=Vector3.DOWN
	cloud.spread=56.
	cloud.initial_velocity_min=.3
	cloud.initial_velocity_max=1.26
	cloud.angular_velocity_max=245.
	cloud.scale_amount_min=.22
	cloud.scale_amount_max=1.
	var grit=BoxMesh.new()
	grit.size=Vector3(.036,.018,.04)
	grit.material=StandardMaterial3D.new()
	grit.material.albedo_color=Color("a49a83")
	cloud.mesh=grit
	cloud.finished.connect(cloud.queue_free)
	cloud.emitting=true

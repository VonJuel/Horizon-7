extends RefCounted

var w
var f
var g
var rng=RandomNumberGenerator.new()
var flakes
var radio_lamps=[]
var beacon
var rotor
var wind
var forest
var sun
var moon
var streetlights=[]
var powered_bulbs=[]
var sheltered=false
var squall=0.
var gust
var gauge
var sensor_text=""
var elapsed=0.
var witness=preload("res://witness.gd").new()
var cache=preload("res://shift_cache.gd").new()

func block(p,size,skin,repeat=Vector2.ONE,cap="snow",collision=true):
	var obj=f.brush(w,p,size,skin,skin,cap,0.,repeat)
	obj.visibility_range_end=0
	if collision: w.solid(p,size)
	return obj

func bar(a,b,r,skin="steel"):
	var v=b-a
	var n=f.brush(w,(a+b)*.5,Vector3(r,v.length(),r),skin)
	n.quaternion=Quaternion(Vector3.UP,v.normalized())
	n.visibility_range_end=0
	return n

func bulb(p,col,size):
	var n=w.box(p,size,col)
	powered_bulbs.append(n)
	n.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	return n

func _init(station):
	w=station
	f=w.finish
	g=w.g
	g.tracks.bare.clear()
	g.tracks.bare.append(Rect2(-2.5,-4.,5.,10.5))
	rng.seed=72956
	var env=g.cam.environment
	env.background_mode=Environment.BG_SKY
	if not env.sky:
		env.sky=Sky.new()
		var sky=ShaderMaterial.new()
		sky.shader=preload("res://polar_sky.gdshader")
		env.sky.sky_material=sky
	env.fog_density=.009
	env.fog_sky_affect=.23
	env.ambient_light_color=Color("b6d5ff")
	g.cam.far=245
	sun=DirectionalLight3D.new()
	w.add_child(sun)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=64.
	moon=DirectionalLight3D.new()
	w.add_child(moon)
	moon.rotation_degrees=Vector3(-32,-146,0)
	moon.light_energy=.49
	moon.light_color=Color("aacaff")
	moon.shadow_enabled=true
	moon.directional_shadow_max_distance=48
	block(Vector3(0,-.14,-360),Vector3(980,.28,980),"snow",Vector2(350,350))
	# Heated lift head and airlock.
	block(Vector3(0,.013,-1),Vector3(4,.026,6),"metal",Vector2(2,5),"worn",false)
	block(Vector3(0,3.29,1),Vector3(4.95,.48,10.86),"iceplate",Vector2(2,4))
	for side in [-1,1]:
		block(Vector3(2.16*side,1.5,-1),Vector3(.32,3,6),"icewall",Vector2(3,1))
	block(Vector3(0,1.5,6.1),Vector3(4.56,3,.21),"iceplate")
	w.door(Vector3(0,0,-4),0.,"airlock","Наружный шлюз")
	f.wardrobe(Vector3(1.61,0,-1.56),-PI*.5)
	for z in [-1.]:
		f.brush(w,Vector3(0,2.96,z),Vector3(1.38,.08,.42),"steel","metal","tube",1.85)
		w.light(Vector3(0,2.54,z),"ffdc98",1.24,4.6,"red")
	f.panel(w,Vector3(-1.96,1.55,-1.61),1.39,.74,"work_safe",false,PI*.5)
	bulb(Vector3(0,2.65,-4.18),"ffcb67",Vector3(1.72,.14,.15))
	w.light(Vector3(0,2.56,-4.65),"ffad52",2.,5.,"red")
	# Perimeter and irregular banks of wind-blown snow.
	for side in [-1,1]:
		fence(Vector3(18*side,0,-2),Vector3(18*side,0,-38))
		fence(Vector3(2.45*side,0,-38),Vector3(18*side,0,-38))
		fence(Vector3(2*side,0,-2),Vector3(18*side,0,-2))
		for k in 12:
			var p=Vector3(side*rng.randf_range(16.,19.),-.32,-4.-k*2.87)
			drift(p,rng.randf_range(1.8,3.7),rng.randf_range(.52,1.33))
	for side in [-1,1]:
		for z in [-10.,-23.,-34.]: pole(Vector3(side*3.86,0,z))
		for z in [-10.,-28.]:
			hut(Vector3(side*11.4,0,z),-side*PI*.5)
		for j in 3:
			var p=Vector3(7.45*side,0,-12.-j*1.36)
			f.barrel(p,["barrel_yellow","barrel_red","barrel_blue"][j])
		f.furniture("chair",Vector3(6.*side,0,-15.),.8,-side*PI*.5)
	mast(Vector3(-2.5,0,-31.6))
	# Heated weather instrument with a rotating anemometer.
	var base=Vector3(4.8,0,-20.1)
	var ext=Vector3(1.,1.58,.74)
	block(base+Vector3.UP*.79,ext,"ventsteel",Vector2.ONE,"snow",false)
	w.solid(base+Vector3.UP*.79,ext,"wind","Анемометр")
	f.panel(w,base+Vector3(0,1.09,.38),.79,.52,"console_wave",true)
	w.box(base+Vector3(0,1.1,.398),Vector3(.66,.328,.021),"07191b")
	gauge=Label3D.new()
	w.add_child(gauge)
	gauge.position=base+Vector3(0,1.10,.414)
	gauge.font_size=52
	gauge.pixel_size=.00177
	gauge.outline_size=0
	gauge.modulate=Color("8cffe0")
	gauge.text="ВЕТЕР"
	gauge.visibility_range_end=12.
	bar(base+Vector3.UP,base+Vector3.UP*3.4,.092)
	rotor=f.group_at(w,base+Vector3.UP*3.44)
	for i in 3:
		var a=TAU*i/3.
		var v=Vector3(cos(a),0,sin(a))
		f.brush(rotor,v*.37,Vector3(.76,.039,.04),"metal").rotation.y=-a
		f.drum(rotor,v*.74,.13,.23,"barrel_yellow")
	for i in 2:
		var a=Vector3(-3.86,4.,-10.-13*i)
		for j in 8:
			var b=Vector3(-3.86,4.-.6*sin((j+1)*PI/8.),-10.-13*i-(j+1)*(13.-2.*i)/8.)
			bar(a,b,.036,"metal")
			a=b
	field_site()
	cache.build(self)
	cache.prints=cache.trail(self,cache.PATH)
	cache.second=cache.trail(self,cache.NEXT)
	witness.setup(self,forest.SITES[0][0])
	quad=preload("res://quad.gd").new(w)
	snow()
	wind=AudioStreamPlayer.new()
	w.add_child(wind)
	wind.stream=g.sounds.polar_wind
	wind.volume_db=-30.
	wind.play()
	apply_sky()

func fence(a,b):
	var count=ceili(a.distance_to(b)/3.)
	for i in count+1:
		var p=a.lerp(b,float(i)/count)
		bar(p,p+Vector3.UP*1.79,.133,"rust")
	for y in [.47,1.24,1.52]:
		bar(a+Vector3.UP*y,b+Vector3.UP*y,.069)
	w.solid((a+b)*.5+Vector3.UP*.89,(a-b).abs()+Vector3(.13,1.78,.13))

func drift(p,r,h):
	var m=MeshInstance3D.new()
	w.add_child(m)
	m.mesh=SphereMesh.new()
	m.mesh.radial_segments=12
	m.mesh.rings=5
	m.position=p
	m.scale=Vector3(r*2.,h,r*2.5)
	var mat=StandardMaterial3D.new()
	mat.albedo_texture=load("res://assets/industrial/snow.png")
	mat.roughness=1.
	m.material_override=mat

func pole(p):
	block(p+Vector3.UP*2.,Vector3(.145,4.,.145),"rust",Vector2(1,4))
	var v=Vector3(-signf(p.x),0,0)
	bar(p+Vector3.UP*3.87,p+Vector3.UP*3.87+v,.09)
	var q=p+Vector3.UP*3.76+v*.84
	f.brush(w,q,Vector3(.65,.22,.43),"cargo_rail")
	var glass=bulb(q-Vector3.UP*.13,"ffe59c",Vector3(.61,.054,.388))
	var light=w.light(q-Vector3.UP*.3,"ffaf58",1.48,7.7,"red")
	streetlights.append([glass,light])

func hut(p,yaw):
	var t=f.group_at(w,p,yaw)
	f.brush(t,Vector3.UP*1.67,Vector3(7.6,3.34,4.8),"icewall","iceplate","snow",0.,Vector2(3,1))
	w.solid(p+Vector3.UP*1.67,Vector3(4.8,3.34,7.6))
	f.brush(t,Vector3.UP*3.44,Vector3(8,.29,5.17),"snow","snow","snow",0.,Vector2(3,1))
	for i in [-2.4,0.,2.4]:
		f.brush(t,Vector3(i,1.91,2.434),Vector3(1.81,1.17,.1),"metal")
		for k in [-1,1]:
			f.brush(t,Vector3(i+k*.411,1.91,2.5),Vector3(.755,.95,.049),"tube","metal","metal",.98)
	w.light(t.to_global(Vector3(0,1.92,2.91)),"ffa15b",1.09,5.3,"red")
	f.drum(t,Vector3(2.,4.,0),.29,1.41,"rust")

func mast(p):
	var sides=[Vector3(-1,0,-1),Vector3(1,0,-1),Vector3(1,0,1),Vector3(-1,0,1)]
	for j in 6:
		for i in 4:
			var a=p+sides[i]*(1.54-j*.206)+Vector3.UP*j*2.7
			var b=p+sides[(i+1)%4]*(1.54-j*.206)+Vector3.UP*j*2.7
			var c=p+sides[i]*(1.54-(j+1)*.206)+Vector3.UP*(j+1)*2.7
			bar(a,c,.15,"red" if j%2==0 else "steel")
			bar(a,b,.11)
			bar(b,c,.078,"rust")
			if j==0: w.solid(a+Vector3.UP,Vector3(.28,2,.28))
	var box_pos=p+Vector3(0,.95,1.96)
	block(box_pos,Vector3(1.12,1.9,.6),"steelcase",Vector2.ONE,"snow",false)
	w.solid(box_pos,Vector3(1.12,1.9,.6),"mast","Р–7   /   Ретранслятор")
	f.panel(w,box_pos+Vector3(0,.29,.31),.93,.62,"console_wave",true)
	for color in ["ff482b","ffae33","54ffd4"]:
		var lamp=w.box(box_pos+Vector3(0,.72,.32),Vector3(.82,.085,.06),color)
		lamp.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		lamp.hide()
		radio_lamps.append(lamp)
	f.brush(w,box_pos+Vector3(0,-.4,.31),Vector3(.87,.37,.05),"grille")
	bar(box_pos+Vector3(0,.64,-.12),p+Vector3(0,3.,1.31),.1,"steel")
	w.light(box_pos+Vector3(0,1.,1.1),"ffdcad",.82,3.8,"red")
	bar(p+Vector3.UP*16.,p+Vector3.UP*18.,.11)
	beacon=bulb(p+Vector3.UP*18.,"ff3422",Vector3(.51,.61,.51))
	for h in [6.,12.]:
		bar(p+Vector3.UP*h,p+Vector3(2.,h,0),.15)
		f.drum(w,p+Vector3(2.,h,0),.56,.41,"steel").rotation.x=PI*.5

func snow():
	flakes=CPUParticles3D.new()
	w.add_child(flakes)
	flakes.amount=2200
	flakes.lifetime=4.
	flakes.preprocess=4.
	flakes.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	flakes.emission_box_extents=Vector3(21,2.,16.)
	flakes.direction=Vector3(.62,-1.,0)
	flakes.spread=21.
	flakes.initial_velocity_min=2.7
	flakes.initial_velocity_max=4.3
	flakes.gravity=Vector3(.25,-.75,.12)
	flakes.scale_amount_min=.35
	flakes.mesh=BoxMesh.new()
	flakes.mesh.size=Vector3(.032,.051,.029)
	flakes.mesh.material=StandardMaterial3D.new()
	flakes.mesh.material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	flakes.mesh.material.albedo_color=Color("d4e5f4")
	flakes.position=Vector3(-4,9,-21)
	gust=flakes.duplicate()
	w.add_child(gust)
	gust.amount=3400
	gust.lifetime=1.2
	gust.preprocess=1.2
	gust.emission_box_extents=Vector3(9,4,8)
	gust.mesh=flakes.mesh.duplicate()
	gust.mesh.size=Vector3(.16,.018,.023)
	gust.direction=Vector3(1,-.22,0)
	gust.initial_velocity_min=14.
	gust.initial_velocity_max=22.
	gust.spread=9.
	gust.visible=false
	for layer in [flakes,gust]:
		var material=ShaderMaterial.new()
		material.shader=preload("res://snowfall.gdshader")
		material.set_shader_parameter("tint",Color("eaf6ff") if layer==flakes else Color("ffffffbc"))
		layer.mesh.material=material

func tick(dt):
	cache.update(self,dt)
	witness.tick(dt)
	elapsed+=dt
	flakes.position=g.body.position+Vector3(-4,9,0)
	flakes.visible=g.climate.snow>.04
	gauge.visible=g.power()
	var reading="ВЕТЕР\n%.1f м/с"%g.climate.wind
	if reading!=sensor_text:
		sensor_text=reading
		gauge.text=reading
	flakes.scale_amount_max=.35+.65*g.climate.snow
	gust.position=g.body.position+Vector3(-9,4,0)
	gust.visible=squall>.04
	gust.scale_amount_min=.18+squall*.35
	var d=g.ops.data
	cartridge.position.z=move_toward(cartridge.position.z,-179.06 if d.filter_step in [1,2] else -179.46,dt*1.8)
	for i in 3:
		var done=d.filter_step==3 if i==0 else d.field.has(i-1)
		indicators[i].material_override.albedo_color=Color("54ffd4" if done else "ffab39")
	if g.power():
		for antenna in antennas: antenna.rotate_y(dt*.92)
	rotor.rotate_y(dt*g.climate.wind*.76)
	for i in radio_lamps.size(): radio_lamps[i].visible=g.power() and d.mast==i
	beacon.visible=g.power() and fmod(elapsed,1.5)<.82
	wind.volume_db=lerpf(wind.volume_db,-18.+g.climate.wind*.75 if g.outdoors() and not sheltered else -29.,1.-exp(-dt*2.))



func mountain(p,ang,h):
	var mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var peak=Vector3(rng.randf_range(-4.,4.),h,rng.randf_range(-3.,3.))
	var rings=[]
	for layer in 3:
		var rim=[]
		for i in 11:
			var theta=TAU*i/11.+ang
			var radius=[20.,10.,4.][layer]*rng.randf_range(.82,1.18)
			var level=[0.,.38,.77][layer]+rng.randf_range(-.09,.09)
			rim.append(Vector3(cos(theta)*radius,0,sin(theta)*radius)+peak*level)
		rings.append(rim)
	for layer in 3:
		for i in 11:
			var j=(i+1)%11
			var a=rings[layer][i]
			var b=rings[layer][j]
			var c=peak if layer==2 else rings[layer+1][i]
			var tri=[a,b,c]
			if layer<2: tri.append_array([b,rings[layer+1][j],c])
			for v in tri:
				mesh.set_uv(Vector2(v.x*.11+v.z*.069,v.y*.13))
				mesh.set_color(Color("64728b").lerp(Color("f2f9ff"),smoothstep(.46,.84,v.y/h)))
				mesh.add_vertex(v)
	mesh.generate_normals()
	var m=MeshInstance3D.new()
	w.add_child(m)
	m.position=p
	m.mesh=mesh.commit()
	var mat=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	mat.albedo_texture=load("res://assets/industrial/crag.png")
	m.material_override=mat


var quad
var indicators=[]
var antennas=[]
var cartridge

func field_site():
	for side in [-1,1]:
		var post=Vector3(2.45*side,0,-38)
		block(post+Vector3.UP*1.64,Vector3(.44,3.28,.5),"hazard",Vector2(1,3))
		bulb(post+Vector3.UP*3.45,"ffac43",Vector3(.28,.32,.28))
		w.light(post+Vector3.UP*3.55,"ff9035",1.6,5.,"red")
		pole(Vector3(side*148,0,-305))
	forest=preload("res://taiga.gd").new(self)
	for i in 3:
		var p=g.FIELD_POINTS[i]
		var size=Vector3(1.72 if i==0 else 1.22,1.6,1.)
		w.solid(p-Vector3.UP*.4,size,"field_filter" if i==0 else "scan/"+str(i-1),["Фильтр продувки","Сканер 01   /   Запад","Сканер 02   /   Восток"][i])
		block(p-Vector3.UP*.4,size,"ventsteel" if i==0 else "steelcase",Vector2.ONE,"snow",false)
		block(p-Vector3.UP*.95,Vector3(size.x+.08,.23,1.08),"hazard",Vector2.ONE,"steel",false)
		indicators.append(bulb(p+Vector3(0,.27,.515),"ffab39",Vector3(size.x*.78,.062,.05)))
		w.light(p+Vector3(0,1.4,1.6),"b5eaff",1.35,5.,"red")
		if i==0:
			cartridge=f.brush(w,p+Vector3(0,-.25,.54),Vector3(1.32,.78,.12),"grille","rust")
			for side in [-1,1]:
				var a=p+Vector3(.58*side,.85,0)
				f.drum(w,a,.2,1.,"steel")
				f.drum(w,a+Vector3.UP*.47,.26,.15,"rust")
			pole(Vector3(5.35,0,-180))
		else:
			f.panel(w,p+Vector3(0,-.17,.515),.94,.59,"console_wave",true)
			bar(p,p+Vector3.UP*2.4,.14)
			var head=f.group_at(w,p+Vector3.UP*2.38)
			antennas.append(head)
			for j in range(-2,3):
				var x=j*.36
				f.brush(head,Vector3(x,0,x*x*.53),Vector3(.39,.65,.1),"grille","steel").rotation.y=-x*.78
			bulb(p+Vector3.UP*2.82,"73eeff",Vector3(.14,.19,.14))



func weather(dt):
	g.climate.advance(g,dt)
	sheltered=forest.visit()
	squall=g.climate.storm
	var center=Vector3(0,1.,1.)
	var bounds=Vector3(2.45,2.55,5.04)
	for site in forest.SITES:
		if site[3] and g.body.position.distance_to(site[0])<21.:
			center=site[0]+Vector3.UP
			bounds=Vector3(3.64,3.,3.1)
			break
	for layer in [flakes,gust]:
		layer.mesh.material.set_shader_parameter("shelter",center)
		layer.mesh.material.set_shader_parameter("extent",bounds)
	apply_sky()

func apply_sky():
	var c=g.climate
	var env=g.cam.environment
	var shader=env.sky.sky_material
	shader.set_shader_parameter("daylight",c.daylight)
	shader.set_shader_parameter("twilight",c.sunset)
	shader.set_shader_parameter("sun_dir",c.sky_direction)
	shader.set_shader_parameter("moon_dir",c.moon_direction)
	shader.set_shader_parameter("cloud_cover",c.cover)
	shader.set_shader_parameter("drift",Vector2(-.019,.004)*g.s.time)
	sun.look_at(-c.sky_direction,Vector3.UP)
	moon.look_at(-c.moon_direction,Vector3.UP)
	sun.light_color=Color("fff5e0").lerp(Color("ff9850"),c.sunset)
	sun.light_energy=.86*smoothstep(-.04,.18,c.sky_direction.y)*(1.-.88*c.cover)
	moon.light_energy=.087*(1.-c.daylight)*(1.-.82*c.cover)
	var inside_car=g.body.position.z>2. and g.body.position.z<6. and absf(g.body.position.x)<1.96
	sun.visible=sun.light_energy>.002
	moon.visible=moon.light_energy>.002
	var outdoors=g.outdoors() and not sheltered
	var haze=c.mist
	var density=.007+c.snow*.012+haze*.065+pow(squall,2.)*(.61+.12*sin(elapsed*1.6))
	# The opening remains visible, but the exterior fades to white behind it.
	if not outdoors and squall>.02 and (sheltered or g.s.doors.get("airlock",false)) and ((g.cam.global_basis.z.z<0.) if sheltered else (g.cam.global_basis.z.z>0.)):
		var entrance=-4.
		if sheltered:
			for site in forest.SITES:
				if site[3] and g.body.position.distance_to(site[0])<6.: entrance=site[0].z+3.
		if env.fog_mode!=Environment.FOG_MODE_DEPTH: env.fog_mode=Environment.FOG_MODE_DEPTH
		env.fog_depth_begin=absf(g.body.position.z-entrance)
		env.fog_depth_end=env.fog_depth_begin+lerpf(28.,4.6,squall)
		env.fog_density=squall
	else:
		if env.fog_mode!=Environment.FOG_MODE_EXPONENTIAL: env.fog_mode=Environment.FOG_MODE_EXPONENTIAL
		env.fog_density=density if outdoors else .009
	env.fog_sky_affect=clampf(.13+.62*haze+.17*c.snow+.87*squall,0.,1.)
	var horizon=Color("101929").lerp(Color("add2ef"),c.daylight).lerp(Color("ffb389"),c.sunset*.52)
	# Fog scatters the available light. Midnight snow must not glow like daylight.
	var snow_light=Color("23354a").lerp(Color("d4e5f2"),c.daylight)
	env.fog_light_color=horizon.lerp(snow_light,maxf(squall,haze*.58))
	env.ambient_light_color=Color("97b7eb").lerp(Color("d8e8ff"),c.daylight).lerp(Color("f4c6bf"),c.sunset*.43)
	env.ambient_light_energy=lerpf(.061-.028*c.cover,.56+.08*c.cover,c.daylight)
	if inside_car:
		var weight=smoothstep(2.,2.76,g.body.position.z)
		env.ambient_light_color=env.ambient_light_color.lerp(Color("aabbbb"),weight)
		env.ambient_light_energy=lerpf(env.ambient_light_energy,.19 if g.power() else .026,weight)
	var lamp=1.-smoothstep(.35,.87,c.daylight*(1.-.35*c.cover-.55*haze-.7*squall))
	if not g.power(): lamp=0.
	for pair in streetlights:
		pair[1].light_energy=1.48*lamp
		pair[0].material_override.albedo_color=Color("60666a").lerp(Color("ffe59c"),lamp)


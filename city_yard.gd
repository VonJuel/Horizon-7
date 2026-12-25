extends RefCounted

var w
var polar
var center:Vector3
var rng=RandomNumberGenerator.new()
var meshes={}
var instances={}
var cars={}
var road_material=ShaderMaterial.new()

func _init(surface,origin):
	polar=surface
	w=polar.w
	center=origin
	rng.seed=688285
	read_cars()
	streets()
	square()
	for x in [-1,1]:
		for z in [-1,1]:
			yard(x,z)
	flush()

# Repeated street props share meshes and draw calls across the settlement.
func stamp(id,p,angle=0.,scale=Vector3.ONE):
	if not meshes.has(id):
		var src=load("res://assets/city/"+id+".glb").instantiate()
		var part=src if src is MeshInstance3D else src.find_children("*","MeshInstance3D",true,false)[0]
		meshes[id]=part.mesh
		src.free()
	if not instances.has(id): instances[id]=[]
	instances[id].append(Transform3D(Basis(Vector3.UP,angle)*Basis.from_scale(scale),p))

func flush():
	for id in instances:
		var node=MultiMeshInstance3D.new()
		w.add_child(node)
		node.name="Yard_"+id
		node.position=center
		node.multimesh=MultiMesh.new()
		node.multimesh.transform_format=MultiMesh.TRANSFORM_3D
		node.multimesh.mesh=meshes[id]
		node.multimesh.instance_count=instances[id].size()
		for i in instances[id].size():
			node.multimesh.set_instance_transform(i,instances[id][i])
		node.visibility_range_end=190.
		if id in ["wire","snow"]: node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func hit(p,size,angle=0.):
	w.solid(center+p+Vector3.UP*size.y*.5,size,"","",angle)

func drift(p,x,h,z,angle=0.):
	if not meshes.has("snow"):
		var bank=SphereMesh.new()
		bank.radial_segments=10
		bank.rings=4
		bank.material=StandardMaterial3D.new()
		bank.material.albedo_texture=preload("res://assets/industrial/snow.png")
		bank.material.roughness=1.
		meshes.snow=bank
	stamp("snow",p-Vector3.UP*.045,angle,Vector3(x,h,z)*2.)

func cap(p,size,angle=0.):
	var m=polar.f.brush(w,center+p,size,"snow")
	m.rotation.y=angle
	m.visibility_range_end=126.

func tree(p,h):
	if not meshes.has("spruce"):
		var src=preload("res://assets/industrial/snow_tree.glb").instantiate()
		var part=src if src is MeshInstance3D else src.find_children("*","MeshInstance3D",true,false)[0]
		meshes.spruce=part.mesh
		src.free()
	stamp("spruce",p-Vector3.UP*.08,rng.randf()*TAU,Vector3(.84,1.,.84)*h)
	hit(p,Vector3(.47,2.9,.47))
	drift(p,1.55,.52,1.02)

func road(p,width,length,angle):
	var plane=MeshInstance3D.new()
	w.add_child(plane)
	plane.position=center+p
	var size=Vector2(width,length) if is_zero_approx(angle) else Vector2(length,width)
	w.g.tracks.bare.append(Rect2(Vector2(plane.position.x,plane.position.z)-size*.5,size))
	plane.rotation.y=angle
	plane.mesh=PlaneMesh.new()
	plane.mesh.size=Vector2(width,length)
	plane.material_override=road_material
	plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func streets():
	# Snow fills the shoulders and covers irregular portions of the paint.
	var shader=Shader.new()
	shader.code="""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tar:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D ice:source_color,filter_linear_mipmap,repeat_enable;
varying vec2 road_pos;
void vertex(){road_pos=VERTEX.xz;}
void fragment(){
	vec2 p=road_pos;
	vec3 base=texture(tar,p*.29).rgb;
	vec3 snow=texture(ice,p*.21).rgb;
	float wind=sin(.95*p.x+.54*p.y)+sin(.32*p.x-.17*p.y)+.5*sin(2.4*p.y+.51*p.x);
	float edge=smoothstep(2.55,4.93,abs(p.x)+.47*wind);
	float tracks=smoothstep(.09,.37,abs(abs(abs(p.x)-2.05)-.73));
	float paint=(1.-smoothstep(.05,.082,abs(p.x)))*step(.49,fract(.18*p.y))*step(5.5,abs(p.y));
	paint+=1.-smoothstep(.045,.079,abs(abs(p.x)-3.76));
	float crosswalk=step(6.,abs(p.y))*step(abs(p.y),8.6)*step(.52,fract(p.x*1.14))*step(abs(p.x),3.55);
	base=mix(base,vec3(.85,.82,.63),clamp(paint+crosswalk,0.,1.)*.65);
	float dust=clamp(.35+.10*wind+.18*tracks+.62*edge,0.,1.);
	ALBEDO=mix(base,snow,dust);
	ROUGHNESS=.84;
}"""
	road_material.shader=shader
	road_material.set_shader_parameter("tar",preload("res://assets/city/GroundTile_Asphalt_asphalt.png"))
	road_material.set_shader_parameter("ice",preload("res://assets/industrial/snow.png"))
	road(Vector3(0,.025,0),10.,164.,0.)
	for s in [-1,1]:
		road(Vector3(45*s,.025,0),10.,80.,PI*.5)
		for k in range(-10,11):
			if abs(k)<2: continue
			var shift=rng.randf_range(-.52,.52)
			if s>0 or k> -9:
				drift(Vector3(s*(5.51+shift),0,k*7.5),1.33,rng.randf_range(.17,.59),rng.randf_range(2.,4.),shift*.4)
			drift(Vector3(k*8.,0,s*(5.75-shift)),3.7,.38,1.28,shift*.4)
		var last=null
		for z in [-73,-48,-25,-9,12,35,58,77]:
			if s<0 and z==-73: continue
			var pos=Vector3(6.74*s,0,z)
			lamp(pos,-s*PI*.5,(z+s)%3==0 or z==-9)
			var post=pos+Vector3.UP*7.86
			if last!=null: wire(last,post,z==35 and s==1)
			last=post
		for x in [-72,-43,-21,21,43,72]:
			lamp(Vector3(x,0,s*7.1),PI if s>0 else 0.,x==-21 or x==43)

func lamp(p,angle,live):
	var front=Vector3.BACK.rotated(Vector3.UP,angle)
	stamp("StreetLamp",p+front*.873,angle)
	hit(p,Vector3(.22,7.85,.22))
	if live:
		var bulb=p+front*1.56+Vector3.UP*7.42
		var glass=polar.bulb(center+bulb,"ffe6aa",Vector3(.265,.055,.52))
		glass.rotation.y=angle
		var light=w.light(center+bulb-Vector3.UP*.3,"ffb25f",1.48,13.,"red")
		polar.streetlights.append([glass,light])

func wire(a,b,broken):
	if not meshes.has("wire"):
		var cable=BoxMesh.new()
		cable.material=StandardMaterial3D.new()
		cable.material.albedo_color=Color("1a2228")
		meshes.wire=cable
		instances.wire=[]
	var last=a
	for k in range(1,9):
		var t=k/8.
		var point=a.lerp(b,t)-Vector3.UP*(1.22*sin(PI*t))
		if broken: point=a.lerp(b,t*.26)-Vector3.UP*(6.34*t*t)
		var vec=point-last
		var basis=Basis(Quaternion(Vector3.UP,vec.normalized()))*Basis.from_scale(Vector3(.035,vec.length(),.035))
		instances.wire.append(Transform3D(basis,(last+point)*.5))
		last=point

func square():
	# Bus shelter and kiosk face the crossroads. Keep the shelter accessible.
	var stop=Vector3(-10.,0.,8.)
	var turn=PI*.5
	stamp("BusStop",stop,turn)
	cap(stop+Vector3.UP*2.53,Vector3(4.23,.10,2.04),turn)
	hit(stop+Vector3(-.69,0,0),Vector3(.16,2.36,3.74))
	hit(stop+Vector3(-.39,0,0),Vector3(.44,.50,3.4))
	for d in [-1,1]:
		hit(stop+Vector3(0,0,d*1.83),Vector3(1.48,2.39,.12))
		drift(stop+Vector3(-.72,0,d*2.1),1.15,.67,.83)
	var shop=Vector3(10.,0.,-8.)
	stamp("Kiosk",shop,-turn)
	hit(shop,Vector3(2.,2.53,2.6))
	cap(shop+Vector3.UP*2.66,Vector3(2.33,.11,2.94))
	polar.bulb(center+shop+Vector3(-1.08,2.07,-.31),"ffe1a1",Vector3(.085,.063,1.42))
	w.light(center+shop+Vector3(-1.57,1.91,-.31),"ffb76b",1.25,4.2,"red")
	drift(shop+Vector3(.64,0,-1.64),2.21,.81,.87,-.3)
	stamp("tire_planters",shop+Vector3(-.91,0,2.33),-turn)
	tub(shop+Vector3(3.05,0,1.68),.09)
	for s in [-1,1]:
		bench(Vector3(11*s,0,9*s),-s*turn)
		tree(Vector3(14*s,0,10*s),2.37)
		tree(Vector3(12*s,0,-13*s),2.88)
		tree(Vector3(15*s,0,-12*s),1.78)
	park(Vector3(5.54,0,18.),1.37,0)
	park(Vector3(-5.29,0,-19.),-1.42,1)
	park(Vector3(-26.,0,4.48),.17,2)
	park(Vector3(37.,0,-5.24),-.09,0)

func bench(p,angle):
	stamp("Bench",p,angle)
	hit(p,Vector3(1.78,.79,.48),angle)
	cap(p+Vector3.UP*.48,Vector3(1.76,.067,.36),angle)

func tub(p,angle):
	stamp("waste_container",p,angle)
	hit(p,Vector3(1.61,1.14,1.12),angle)
	drift(p+Vector3(.7,0,.31),.89,.46,1.21)

func yard(s,t):
	var face=PI if t==1 else 0.
	for j in (5 if s==t else 3):
		var garage=Vector3(s*(45.+j*3.45),0,60.*t)
		stamp("Garage",garage,face)
		hit(garage,Vector3(3.2,2.6,6.))
		cap(garage+Vector3.UP*2.71,Vector3(3.42,.16,6.22))
		drift(garage+Vector3(1.42*s,0,-3.*t),.78,rng.randf_range(.48,1.04),1.45)
	var wall=Vector3(45*s,0,60*t)
	stamp("mailbox_bank",wall+Vector3(-1.62*s,1.04,-.63*s),-s*PI*.5)
	tub(Vector3(68*s,0,53*t),face)
	var bin=Vector3(70*s,0,53*t)
	stamp("TrashContainer",bin,face)
	hit(bin,Vector3(1.45,1.22,.95))
	for j in 3:
		var pos=Vector3(s*(46+j*10),0,t*(19+rng.randf_range(-2.,2.)))
		tree(pos,rng.randf_range(1.88,3.43))
		tree(pos+Vector3(s*2.2,0,t*1.7),1.35)
		tree(Vector3(s*(16+rng.randf_range(-1.4,2.5)),0,t*(22+j*15)),rng.randf_range(1.9,3.3))
	for x in [12,19,34,69]:
		tree(Vector3(s*x,0,t*rng.randf_range(59.,64.)),rng.randf_range(1.84,3.78))
	bench(Vector3(s*20.,0,t*41.),-s*PI*.5)
	stamp("tire_planters",Vector3(s*20.,0,t*43.),-s*PI*.5)
	park(Vector3(s*14.,0,t*32.),1.42+t*.21,1 if s==t else 2)
	park(Vector3(s*49.,0,t*51.),1.31+t*.23,0)
	if s!=t:
		for x in [54,59]:
			var rack=Vector3(x*s,0,t*36.)
			stamp("CarpetBeater",rack)
			hit(rack,Vector3(2.87,2.,.11))
		for x in [52,54,56]:
			var gym=Vector3(x*s,0,t*28.)
			stamp("PullUpBar",gym)
			for dx in [-.6,.6]: hit(gym+Vector3.RIGHT*dx,Vector3(.095,2.4,.095))
		bench(Vector3(63*s,0,33*t),-s*PI*.5)
	else:
		for j in 3:
			park(Vector3(s*(51.+j*4.),0,33*t),1.59+rng.randf_range(-.19,.19),j)
	# Raised utility line across one entry to each courtyard.
	var arch=Vector3(60*s,0,44*t)
	stamp("GasPipe_Arch",arch)
	for d in [-1,1]:
		hit(arch+Vector3.RIGHT*(2*d),Vector3(.12,4.,.12))
		for n in 3:
			stamp("GasPipe_Straight",arch+Vector3.RIGHT*(4*d*(n+1)))
		hit(arch+Vector3.RIGHT*14*d,Vector3(.11,2.52,.11))
		polar.bar(center+arch+Vector3.RIGHT*14*d,center+arch+Vector3(14*d,2.5,0),.11,"rust")
		drift(arch+Vector3.RIGHT*14*d,1.45,.58,1.22)

func read_cars():
	# The provided FBX is a single vehicle sheet. Preserve wheel/body transforms.
	var source=preload("res://assets/garage/cars.fbx").instantiate()
	w.add_child(source)
	for node in source.find_children("*","MeshInstance3D",true,false):
		var pose=w.global_transform.affine_inverse()*node.global_transform
		var bounds=pose*node.get_aabb()
		var p=bounds.get_center()
		if absf(p.x-8.2)>1.: continue
		for i in 3:
			if absf(p.z-[-44.44,-28.14,-23.64][i])>.6: continue
			if not cars.has(i): cars[i]=[]
			cars[i].append([node.mesh,pose])
	source.free()

func park(p,angle,id):
	if not cars.has(id): return
	var rotation=Basis(Vector3.UP,angle)
	var base=Vector3(8.20,-.84,[-44.44,-28.14,-23.64][id])
	var pose=Transform3D(rotation.scaled(Vector3.ONE*.54),center+p)
	for part in cars[id]:
		var obj=MeshInstance3D.new()
		w.add_child(obj)
		obj.mesh=part[0]
		obj.transform=pose*part[1].translated(-base)
		obj.visibility_range_end=136.
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	hit(p,Vector3(3.28,1.28,1.86),angle)
	drift(p+rotation*Vector3(.36,[1.49,1.77,1.29][id],0.),.98,.17,.78,angle)
	drift(p+rotation*Vector3(1.,0.,.77),1.37,.54,.76,angle)

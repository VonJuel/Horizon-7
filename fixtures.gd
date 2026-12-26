extends RefCounted

const PATH="res://assets/industrial/"
const HALF=PI*.5
var station
var level:int
var materials={}
var unit=BoxMesh.new()
var cylinders={}
var screens=[]
var emissive_materials={}
var cargo=[]
var workbenches=[]

func _init(world):
	station=world
	level=station.level
	unit.size=Vector3.ONE

func brush(root,p,size,front,side="",top="",glow=0.,repeat=Vector2.ONE):
	if side=="": side=front
	if top=="": top=side
	var key=str([front,side,top,glow,repeat])
	if not materials.has(key):
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://fixtures.gdshader")
		mat.set_shader_parameter("face_map",load(PATH+front+".png"))
		mat.set_shader_parameter("side_map",load(PATH+side+".png"))
		mat.set_shader_parameter("cap_map",load(PATH+top+".png"))
		mat.set_shader_parameter("glow",glow)
		if glow>0.: emissive_materials[mat]=glow
		mat.set_shader_parameter("repeats",repeat)
		materials[key]=mat
	var b=MeshInstance3D.new()
	root.add_child(b)
	b.mesh=unit
	b.position=p
	b.scale=size
	b.material_override=materials[key]
	b.visibility_range_end=34.
	return b

func drum(root,p,r,h,skin,segments=16):
	var key=str([r,h,skin,segments])
	if not cylinders.has(key):
		var mesh=CylinderMesh.new()
		mesh.radial_segments=segments
		mesh.rings=0
		mesh.height=h
		mesh.top_radius=r
		mesh.bottom_radius=r
		var a=mesh.get_mesh_arrays()
		var uv=a[Mesh.ARRAY_TEX_UV]
		for i in uv.size():
			var v=a[Mesh.ARRAY_VERTEX][i]
			if abs(a[Mesh.ARRAY_NORMAL][i].y)>.5:
				uv[i]=Vector2(v.x,v.z)/r*.5+Vector2.ONE*.5
			else:
				uv[i]=Vector2(uv[i].x*3.,.5-v.y/h)
		a[Mesh.ARRAY_TEX_UV]=uv
		var m=StandardMaterial3D.new()
		m.albedo_texture=load(PATH+skin+".png")
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.roughness=.9
		var result=ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		result.surface_set_material(0,m)
		cylinders[key]=result
	var b=MeshInstance3D.new()
	root.add_child(b)
	b.mesh=cylinders[key]
	b.position=p
	b.visibility_range_end=34.
	return b

func panel(root,p,w,h,skin,lit=false,angle=0.):
	var b=brush(root,p,Vector3(w,h,.012),skin,"metal","metal",.49 if lit else 0.)
	b.rotation.y=angle
	if lit: screens.append(b)
	return b

func group_at(root,p,angle=0.):
	var obj=Node3D.new()
	root.add_child(obj)
	obj.position=p
	obj.rotation.y=angle
	return obj

# Physical bounds refer to the whole prefab. Its local origin is at the foot.
func fixture(pos,ext,action="",label="",yaw=0.,kg=0.,surface="metal",round_body=false):
	var b
	if kg>0.:
		b=station.props.make(pos+Vector3.UP*ext.y*.5,ext,kg,surface,label,action,yaw,round_body)
	else: b=station.solid(pos+Vector3.UP*ext.y*.5,ext,action,label,yaw)
	if action not in ["","store","move","server","wardrobe"]: workbenches.append(b)
	return group_at(b,Vector3.DOWN*ext.y*.5)

# Keep the point in the physics body's space even when a desk is moved.
func hand_contact(root,point):
	root.get_parent().set_meta("hand_contact",root.transform*point)

func barrel(p,skin):
	var b=fixture(p,Vector3(.623,.92,.623),"move","Бочка",0.,13.,"metal",true)
	drum(b,Vector3.UP*.455,.3,.89,skin)
	for height in [.036,.31,.61,.89]:
		drum(b,Vector3.UP*height,.312,.032,"cargo_rail")
	drum(b,Vector3.UP*.908,.302,.015,"barrel_cap")
	return b.get_parent()

const CASES={
	"field":["military","military_end","military_lid"],
	"transit":["casefront","case_end","case_top"],
	"alloy":["steelcase","steelcase_end","steelcase_top"],
	"blue":["blue_long","blue_end","blue_long"],
	"orange":["loading","loading_end","loading"],
	"small":["greenbox","metal","greenbox"],
	"spare":["orangebox","metal","orangebox"],
	"cold":["bluebox","metal","bluebox"]
}

func crate(root,p,ext,kind,yaw=0.):
	var t=CASES[kind]
	var pos=root.to_global(p)
	var mass=clampf(ext.x*ext.y*ext.z*21.,6.,77.)
	var pivot=fixture(pos,ext,"store","Грузовой ящик",root.rotation.y+yaw,mass,"case")
	brush(pivot,Vector3.UP*ext.y*.5,ext,t[0],t[1],t[2])
	if kind=="field":
		brush(pivot,Vector3(-ext.x*.23,ext.y*.46,ext.z*.5+.006),Vector3(.2,.134,.012),"hazard_sign","metal")
	# Rolled steel edges and inset latches break up the silhouette.
	if kind in ["blue","orange"]:
		for edge in [-1,1]:
			for side in [-1,1]:
				brush(pivot,Vector3(edge*(ext.x*.5-.02),ext.y*.5,side*ext.z*.5),Vector3(.055,ext.y,.04),"cargo_rail")
	else:
		var rail="cargo_rail" if kind=="field" else "steel"
		for height in [.019,ext.y-.019]:
			brush(pivot,Vector3.UP*height,Vector3(ext.x+.018,.04,ext.z+.018),rail)
		if kind in ["transit","field","alloy"]:
			for d in [-1,1]:
				brush(pivot,Vector3(d*ext.x*.33,ext.y*.75,ext.z*.5),Vector3(.078,.146,.032),"cargo_rail")
				brush(pivot,Vector3(d*ext.x*.33,ext.y*.73,ext.z*.5+.02),Vector3(.051,.054,.017),"steel")
	cargo.append(pivot)
	return pivot

func pallet(anchor,w,d):
	var root=fixture(anchor.position,Vector3(w,.141,d),"move","Поддон",anchor.rotation.y,8.,"wood")
	brush(root,Vector3.UP*.118,Vector3(w,.046,d),"wood","wood","plank")
	for x in [-1,0,1]:
		brush(root,Vector3(x*(w*.5-.085),.049,0),Vector3(.118,.095,d),"wood")
	for z in [-1,1]:
		brush(root,Vector3(0,.011,z*(d*.5-.078)),Vector3(w,.022,.148),"wood")

func lift_case():
	var b=group_at(station,Vector3(-1.31,0,4.97),-.045)
	station.light(Vector3(-1.06,1.72,4.02),"ffdfad",.98,2.34,"red")
	var props=station.props
	var location=station.g.ops.data.cargo_car
	for key in ["car_pallet","car_case"]:
		var state=location.get(key,{})
		if state.get("level",-1) not in [-1,station.level]: continue
		props.serial=key
		if key=="car_pallet": pallet(b,.98,.8)
		else: crate(b,Vector3.UP*.145,Vector3(.916,.69,.73),"field")
		props.serial=""
		var part=props.bodies[key]
		part.set_meta("car_part",true)
		if state.has("pose"): part.transform=state.pose

func freight(code,x,z):
	var lower="orange" if code in ["C06","D05"] else "blue"
	var lit=station.light(Vector3(x+.14,2.46,z-2.07),"ffe2af" if level==0 else "d6edff",2.35,4.13,"room")
	var fixture_pos=Vector3(x,2.785,z-2.265)
	brush(station,fixture_pos,Vector3(2.08,.149,.363),"metal","metal","cargo_rail")
	var lamp=brush(station,fixture_pos-Vector3.UP*.083,Vector3(1.92,.032,.291),"tube","metal","tube",1.95,Vector2(3,1))
	lit.set_meta("bulb",lamp)
	for d in [-1,1]:
		brush(station,fixture_pos+Vector3(d*.789,.121,0),Vector3(.04,.195,.04),"steel")
		brush(station,Vector3(x+.57+d*2.455,.007,z-3.98),Vector3(.105,.014,3.33),"metal","metal","hazard",0.,Vector2(1,13))
	brush(station,Vector3(x+.57,.008,z-2.268),Vector3(5.015,.016,.141),"metal","metal","hazard",0.,Vector2(17,1))
	panel(station,Vector3(x+3.862,1.76,z-3.28),1.11,.611,"machinery" if level==0 else "hazard_sign",false,-HALF)
	var a=group_at(station,Vector3(x-.61,0,z-4.28),.025)
	pallet(a,2.12,1.23)
	crate(a,Vector3.UP*.145,Vector3(2.04,1.02,1.08),lower)
	crate(a,Vector3(-.49,1.17,0),Vector3(.94,.86,.95),"cold" if level==0 else "spare")
	crate(a,Vector3(.50,1.17,.05),Vector3(.935,.65,.79),"transit" if level==0 else "alloy",-.06)
	var b=group_at(station,Vector3(x+1.74,0,z-4.48),-.075)
	pallet(b,2.07,1.38)
	for d in [-1,1]:
		crate(b,Vector3(d*.5,.145,0),Vector3(.96,.84,1.08),"small" if d<0 else "spare")
	crate(b,Vector3(-.13,.99,0),Vector3(1.53,.58,.95),"field",.045)
	var c=group_at(station,Vector3(x-.44,0,z-2.77),-.14)
	crate(c,Vector3.ZERO,Vector3(1.17,.62,.82),"alloy" if code=="A06" else "field")
	if code=="A06":
		station.dock=preload("res://receiving.gd").new(station,x,z)
		return
	for j in 3:
		barrel(Vector3(x-1.8+j*.75,0,z+3.76-.33*(j%2)),["barrel_red","barrel_blue","barrel_yellow","barrel_green"][(j+level)%4])


func bench(root,height,width,depth):
	brush(root,Vector3(0,height-.064,0),Vector3(width,.128,depth),"steel","metal","bench")
	for d in [-1,1]:
		var x=d*(width*.5-.118)
		for s in [-1,1]:
			brush(root,Vector3(x,(height-.128)*.5,s*(depth*.5-.086)),Vector3(.074,height-.128,.074),"metal")
		brush(root,Vector3(x,.18,0),Vector3(.077,.081,depth-.113),"steel")
	brush(root,Vector3(0,.18,-depth*.5+.092),Vector3(width-.19,.075,.068),"metal")
	brush(root,Vector3(-width*.24,height-.217,0),Vector3(width*.41,.18,depth-.04),"drawer","metal")

func table(x,z,action="",caption=""):
	var b=fixture(Vector3(x,0,z),Vector3(1.81,.94,.82),action,caption if caption!="" else "Стол",0.,25.,"wood")
	bench(b,.94,1.81,.82)
	return b

func console(x,z,action,label,angle=0.):
	var fixed=action=="lift"
	var b=fixture(Vector3(x,0,z),Vector3(1.65,1.38 if fixed else .78,.77),action,label,angle,0. if fixed else 42.)
	if not fixed:
		var monitor=CollisionShape3D.new()
		b.get_parent().add_child(monitor)
		monitor.shape=BoxShape3D.new()
		monitor.shape.size=Vector3(1.2,.45,.46) if action=="radio" else Vector3(.65,.6,.54)
		monitor.position=Vector3(0,.63,0) if action=="radio" else Vector3(0,.69,-.097)
	bench(b,.78,1.65,.77)
	if action=="radio":
		brush(b,Vector3(0,1.014,0),Vector3(1.2,.45,.46),"cargo_rail","metal")
		for d in [-1,1]: panel(b,Vector3(d*.395,1.02,.237),.36,.36,"optic")
		panel(b,Vector3(0,1.02,.238),.39,.34,"gauge_power",true)
		return b
	brush(b,Vector3(0,.832,-.072),Vector3(.55,.104,.38),"drawer","steel")
	brush(b,Vector3(0,1.125,-.14),Vector3(.55,.43,.405),"ventsteel","steel")
	brush(b,Vector3(0,1.122,.08),Vector3(.642,.515,.138),"cargo_rail","steel")
	panel(b,Vector3(0,1.123,.158),.611,.485,"crt" if action=="pc" else "console_wave",true)
	var keyboard=brush(b,Vector3(0,.805,.278),Vector3(.54,.047,.181),"metal","steel","cargo_rail")
	keyboard.rotation.x=.095
	for i in 4:
		brush(b,Vector3(0,.837-i*.003,.215+.037*i),Vector3(.466,.014,.026),"steel","drawer","drawer",0.,Vector2(12,1))
	if action=="lift":
		brush(b,Vector3(-.57,1.049,-.07),Vector3(.32,.53,.3),"console","metal")
		panel(b,Vector3(-.57,1.276,.089),.23,.059,"buttons",true)
		panel(b,Vector3(0,1.14,.173),.417,.255,"route",true)
		hand_contact(b,Vector3(-.57,1.276,.095))
	else:
		brush(b,Vector3(-.54,.81,.011),Vector3(.273,.055,.28),"wood","metal","data").rotation.y=-.12
		if action=="pc": hand_contact(b,Vector3(.13,.838,.289))

func rack(x,z,action="",label="",index=0):
	var b=fixture(Vector3(x,0,z),Vector3(.734,2.01,.88),action,label,0.)

	brush(b,Vector3.UP,Vector3(.71,1.998,.85),"cargo_rail","ventsteel","metal")
	var skin=["rack","bank","transducer","redbank"][index%4]
	if action not in ["","store","server"]: skin={"grid":"console","pump":"tank","vent":"source","gen":"redbank"}[action]
	panel(b,Vector3(0,1.13,.441),.642,1.52,skin,true)
	panel(b,Vector3(0,.215,.442),.636,.223,"ventsteel")
	for d in [-1,1]:
		brush(b,Vector3(.344*d,1.011,.44),Vector3(.035,1.953,.058),"metal")
	if action not in ["","store","server"]:
		panel(b,Vector3(0,1.156,.47),.454,.385,"gauge_power",true)
		panel(b,Vector3(0,1.92,.45),.56,.044,"amber_light",true)
		var mount=Vector3(0,1.5,.447)
		match action:
			"pump","vent":
				drum(b,mount+Vector3.BACK*.009,.086,.018,"cargo_rail").rotation.x=HALF
				drum(b,mount+Vector3.BACK*.04,.06,.044,"steel",6).rotation.x=HALF
				drum(b,mount+Vector3.BACK*.065,.025,.006,"metal").rotation.x=HALF
				hand_contact(b,mount+Vector3.BACK*.04)
			"grid":
				brush(b,mount+Vector3.BACK*.01,Vector3(.116,.178,.02),"cargo_rail")
				brush(b,mount+Vector3.BACK*.022,Vector3(.042,.097,.01),"metal")
				for side in [-1,1]:
					brush(b,mount+Vector3(0,.048*side,.032),Vector3(.065,.021,.035),"steel")
				hand_contact(b,mount+Vector3.BACK*.039)
			"gen":
				drum(b,mount+Vector3.BACK*.012,.074,.024,"steel").rotation.x=HALF
				drum(b,mount+Vector3.BACK*.04,.052,.032,"red").rotation.x=HALF
				hand_contact(b,mount+Vector3.BACK*.056)
	return b

func bed(x,z,medical):
	var b=fixture(Vector3(x,0,z),Vector3(.9,.83,2.29),"heal" if medical else "bed","Лечение • 1 аптечка со склада" if medical else "Сон до утра",0.,46.)
	for d in [-1,1]:
		for s in [-1,1]:
			brush(b,Vector3(.366*d,.323,s*.904),Vector3(.064,.646,.064),"metal")
		brush(b,Vector3(.366*d,.164,0),Vector3(.062,.066,1.86),"steel")
	brush(b,Vector3(0,.559,0),Vector3(.834,.095,1.974),"ventsteel","metal")
	station.model("stretcher",Vector3(0,.607,0),HALF,b).scale=Vector3.ONE*.94
	if medical:
		var kit=station.props.make(Vector3(x,.871,z+.32),Vector3(.28,.074,.376),.45,"soft","Лечение • 1 аптечка со склада","heal",-.22)
		station.model("w_medkit",Vector3.DOWN*.037,0.,kit).scale=Vector3.ONE*.43
	else:
		brush(b,Vector3(0,.732,0),Vector3(.773,.119,1.911),"metal","metal","fabric")
		var roll=fixture(Vector3(x,.832,z-.687),Vector3(.62,.125,.345),"move","Подушка",-.06,.51,"soft")
		station.model("bedroll",Vector3.ZERO,0.,roll).scale=Vector3(.92,2.32,.98)

func sensor(x,z,action="",label=""):
	var b=fixture(Vector3(x,0,z),Vector3(1.44,2.69,1.44),action,label,0.)
	drum(b,Vector3.UP*1.32,.587,2.31,"silo")
	if action!="":
		station.light(Vector3(x,1.62,z+1.51),"6ed2e8",.98,2.54,"pc")
	for h in [.19,.49,2.23,2.5]:
		drum(b,Vector3.UP*h,.7,.182,"cargo_rail")
	for d in [-1,1]:
		drum(b,Vector3(.581*d,1.35,.299),.064,2.25,"barrel_yellow")
		brush(b,Vector3(.36*d,1.35,.529),Vector3(.099,1.79,.093),"steel")
	brush(b,Vector3(0,1.35,.585),Vector3(.61,.824,.237),"ventsteel","metal")
	panel(b,Vector3(0,1.42,.71),.483,.48,"chart" if action!="" else "monitor",true)
	panel(b,Vector3(0,1.078,.71),.492,.113,"buttons",true)
	if action.begins_with("well/"):
		sound_drill(b)
	drum(b,Vector3.UP*2.788,.229,.447,"metal")

func sound_drill(root):
	# The recorder stays inside the cylinder's existing collision bounds.
	var deck=group_at(root,Vector3(0,.765,.61))
	brush(deck,Vector3.ZERO,Vector3(.6,.31,.16),"steel","metal")
	panel(deck,Vector3(-.137,0,.098),.244,.232,"console_wave",true)
	panel(deck,Vector3(.124,.003,.098),.241,.026,"grille")
	panel(deck,Vector3(.032,-.059,.098),.034,.017,"amber_light",true)
	for x in [.119,.205]:
		drum(deck,Vector3(x,-.068,.102),.031,.016,"cargo_rail").rotation.x=HALF
	panel(deck,Vector3(.124,.075,.098),.241,.073,"buttons",true)

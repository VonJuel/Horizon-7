extends RefCounted

const CAPACITY=6
const MODELS=[
	preload("res://assets/litter_bottles.glb"),
	preload("res://assets/litter_boxes.glb"),
	preload("res://assets/litter_papers.glb"),
	preload("res://assets/litter_dumpster_open.glb")
]
const LABELS=["Пустые бутылки","Мятые коробки","Макулатура"]
const SIZES=[1.12,.56,.30]
# x, z and type. Keep the center of each egress route clear.
const SITES=[
	[[-.94,-1.68,0],[1.12,-2.2,2],[1.37,-7.74,1],[4.3,-1.43,0],[-1.24,-13.,2],[-5.16,-14.,1],[1.32,-20.,0],[-1.31,-25.,1],[1.1,-31.3,2]],
	[[1.25,-.76,1],[-1.25,-2.05,2],[1.36,-6.63,0],[-4.2,-2.53,2],[1.33,-12.7,1],[-1.3,-19.,0],[1.24,-24.,2],[-1.3,-32.,1]],
	[[-1.33,-1.84,1],[1.26,-5.8,0],[-1.27,-10.5,2],[4.1,-13.4,1],[-1.31,-18.8,1],[1.38,-22.,0],[-1.29,-25.5,2],[1.29,-31.,0]],
	[[1.37,-1.02,0],[-1.17,-6.29,2],[1.31,-10.5,1],[-1.19,-13.,0],[1.25,-18.6,2],[-1.23,-24.,1],[1.29,-34.29,1],[-1.21,-47.,0]],
	[[-3.17,-7.24,0],[-4.65,-6.08,1],[7.25,-9.2,2],[-6.71,-14.6,0],[6.88,-16.37,1],[-3.1,-24.,1]]
]
var g
var meshes=[]
var bin_body
var pieces={}

func _init(game):
	g=game
	for file in MODELS:
		var model=file.instantiate()
		var part=model.find_children("*","MeshInstance3D",true,false)[0]
		var mesh=part.mesh
		meshes.append(mesh)
		model.free()

func visual(kind,scale_factor):
	var mesh=MeshInstance3D.new()
	mesh.mesh=meshes[kind]
	mesh.scale=Vector3.ONE*scale_factor
	mesh.visibility_range_end=42.
	return mesh

func build(world):
	pieces.clear()
	var d=g.ops.data
	var outdoors=world.level==4
	var k=.86 if outdoors else .715
	var center=Vector3(-4.85,0,-7.96) if outdoors else Vector3(-1.31,0,-.1)
	var bounds=Vector3(1.16,1.23,1.94)*k
	bin_body=world.solid(center+Vector3.UP*bounds.y*.5,bounds,"bin","Контейнер")
	var box=visual(3,k)
	bin_body.add_child(box)
	box.position.y=-bounds.y*.5
	# One extra collision surface for the raised lid, leaving the mouth open.
	world.solid(center+Vector3(-.59,1.78,0)*k,Vector3(.14,1.13,1.92)*k,"bin","Контейнер")
	for origin in SITES.size():
		for n in SITES[origin].size():
			var id="refuse_%d_%d"%[origin,n]
			var loc=d.litter.get(id,{})
			if loc.get("level",origin)!=world.level: continue
			var site=SITES[origin][n]
			var kind=site[2]
			var factor=SIZES[kind]
			var v=visual(kind,factor)
			var a=v.mesh.get_aabb()
			var extent=a.size*factor
			extent.y=maxf(.065,extent.y)
			var point=Vector3(site[0],extent.y*.5+.009,site[1])
			var b=world.props.make(point,extent,[.56,.72,.12][kind],"metal" if kind==0 else "soft",LABELS[kind],"litter",sin(n*4.+origin)*.74,false,id)
			if loc.has("pose"): b.transform=loc.pose
			b.set_meta("refuse",kind)
			b.add_child(v)
			v.position=-a.get_center()*factor
			pieces[id]=b

func describe(b):
	var n=g.ops.data.sack.size()
	if b==bin_body or b.get_meta("action")=="bin":
		return "Выбросить мусор   × %d"%n if n else "Контейнер   /   Мешок пуст"
	return "Собрать   /   "+b.get_meta("title")+"   •   %d / %d"%[n,CAPACITY]

func summary():
	var d=g.ops.data
	return "Мусор    %d / %d   •   Выброшено %d   •   Контейнер %s"%[d.sack.size(),CAPACITY,d.disposed,"слева во дворе" if g.s.level==4 else "слева при выходе из лифта"]

func remove_piece(b):
	var key=b.get_meta("key")
	g.ops.data.litter[key]={"level":-1}
	pieces.erase(key)
	g.station.props.bodies.erase(key)
	if g.target==b: g.target=null
	b.queue_free()

func collect(b):
	if not is_instance_valid(b) or b.is_queued_for_deletion(): return
	if g.ops.data.sack.size()>=CAPACITY: return g.notify("Мешок полон   /   "+summary())
	g.ops.data.sack.append(b.get_meta("refuse"))
	remove_piece(b)
	g.arms.action("collect")
	g.play("ammopickup2",null,-17.)
	g.notify(summary())

func empty():
	var d=g.ops.data
	if d.sack.is_empty(): return g.notify("E   Собрать бутылки, коробки и бумагу   /   G   Взять в руки")
	var count=d.sack.size()
	for i in count:
		var kind=d.sack[i]
		var prop=visual(kind,SIZES[kind]*.65)
		g.station.add_child(prop)
		var start=g.cam.to_global(Vector3(.13,-.21,-.52))
		var end=bin_body.position+Vector3(.0,.46,-.3+cos(i*4.)*.1)
		prop.position=start
		prop.visible=false
		var action=prop.create_tween()
		action.tween_interval(.13+i*.09)
		action.tween_callback(prop.show)
		action.tween_method(fly.bind(prop,start,end,prop.scale),0.,1.,.49)
		action.tween_callback(prop.queue_free)
	g.arms.action("throw")
	g.play("weapondrop1",null,-10.)
	d.disposed+=count
	d.sack.clear()
	g.notify("В контейнер   × %d    /    Всего выброшено %d"%[count,d.disposed])

func fly(t,prop,start,end,initial_scale):
	prop.position=start.lerp(end,t)+Vector3.UP*(1.6*t*(1.-t))
	prop.rotation=Vector3(t*3.1,t*2.,.35)
	if t>.7: prop.scale=initial_scale*(1.-smoothstep(.7,1.,t))

func tick():
	if g.ui.page!="" or not is_instance_valid(bin_body): return
	for b in pieces.values():
		if not is_instance_valid(b) or b==g.station.props.held: continue
		var v=bin_body.to_local(b.position)
		var half=bin_body.get_child(0).shape.size*.5
		if absf(v.x)<half.x and absf(v.z)<half.z and v.y>half.y-.015 and v.y<half.y+.30 and b.linear_velocity.y<.12:
			remove_piece(b)
			g.ops.data.disposed+=1
			g.play("metal1",null,-18.)
			g.notify("Мусор выброшен   /   Всего %d"%g.ops.data.disposed)
			break

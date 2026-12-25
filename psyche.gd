extends RefCounted

const DEFAULTS={
	"sanity":100., "vision_wait":6., "last_vision":"",
	"mast":0, "dial":0, "channel":5, "chat":{}, "chat_wait":0., "contact":0,
	"quest":{}, "clears":0
}
const FIGURES={"Researcher":"VoidPulse","Hazmat":"Scan","Subject":"Cower",
	"Crawler":"Rise","Stillman":"Frozen","PaleTall":"Idle"}
const THRESHOLD=60.
var g
var rng=RandomNumberGenerator.new()
var figure
var age=0.
var lifetime=0.
var stare=0.
var skins=[]
var radio=preload("res://radio_link.gd").new()

func _init(game):
	g=game
	rng.randomize()

func clear():
	preview=false
	encounter=''
	pending={}
	animator=null
	if is_instance_valid(figure):
		figure.hide()
		figure.queue_free()
	figure=null
	skins.clear()

func restore(calm,clarity):
	var d=g.ops.data
	g.s.stress=maxf(0.,g.s.stress-calm)
	d.sanity=minf(100.,d.sanity+clarity)
	if d.sanity>=THRESHOLD: clear()

func tick(dt):
	var s=g.s
	var d=g.ops.data
	d.chat_wait=maxf(0.,d.chat_wait-dt)
	var danger=not g.power() or s.outage or s.air<50 or not s.vent
	var tense=s.level==3 or (g.outdoors() and (g.climate.storm>.2 or g.climate.daylight<.3))
	var rate=.30 if danger else (.085 if tense else -.095)
	if s.heat<35.6 or s.energy<20. or d.illness!="": rate+=.12
	if not g.seat and g.ui.page not in ["rpg","arcade","chat"]: rate+=.025
	s.stress=clampf(s.stress+dt*rate,0.,100.)
	# Sustained low calm erodes clarity. An isolated alarm is not enough.
	var previous=d.sanity
	var strain=clampf((s.stress-32.)/68.,0.,1.)
	var relief=.04 if s.stress<20. and not danger else 0.
	d.sanity=clampf(previous+dt*(relief-.48*strain),0.,100.)
	if previous>=THRESHOLD and d.sanity<THRESHOLD:
		g.notify("Трудно сосредоточиться   /   J — рассудок. Отдохните за ПК.")
	if d.sanity>=THRESHOLD: d.vision_wait=6.
	elif g.ui.page=="" and not g.driving() and not g.elevator.active: d.vision_wait-=dt

func strain():
	return clampf((THRESHOLD-g.ops.data.sanity)/THRESHOLD,0.,1.)

# Sample a real, unobstructed floor patch. No physics bodies are added.
func find_place(rear=false):
	var space=g.body.get_world_3d().direct_space_state
	var eye=g.cam.global_position
	var outside=g.outdoors()
	var shape=BoxShape3D.new()
	shape.size=Vector3(1.28,2.55,1.1)
	var check=PhysicsShapeQueryParameters3D.new()
	check.shape=shape
	check.collision_mask=3
	var forward=-g.body.global_basis.z
	if rear: forward=-forward
	for i in 9:
		var distance=rng.randf_range(8.,15.) if outside else rng.randf_range(4.4,9.5)
		var p=g.body.position+forward*distance+g.body.global_basis.x*rng.randf_range(-1.2,1.2)
		if rear: p=g.body.position+forward*rng.randf_range(3.5,5.4)+g.body.global_basis.x*rng.randf_range(-.58,.58)
		elif not g.cam.is_position_in_frustum(p+Vector3.UP*1.2): continue
		var ray=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.6,p-Vector3.UP*1.4,1,[g.body.get_rid()])
		var ground=space.intersect_ray(ray)
		if ground.is_empty() or ground.normal.y<.9: continue
		p=ground.position
		check.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*1.32)
		if not space.intersect_shape(check,1).is_empty(): continue
		ray.from=eye
		ray.to=p+Vector3.UP*1.25
		ray.collision_mask=3
		if space.intersect_ray(ray).is_empty(): return p
	return null

func manifest(id,point):
	clear()
	var d=g.ops.data
	d.last_vision=id
	d.vision_wait=lerpf(47.,16.,strain())+rng.randf_range(2.,12.)
	age=0.
	stare=0.
	lifetime=2.8+strain()*2.
	figure=load("res://assets/psyche/PSX_"+id+".glb").instantiate()
	g.station.add_child(figure)
	figure.position=point
	var dir=g.body.position-point
	figure.rotation.y=atan2(dir.x,dir.z)
	for mesh in figure.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mesh.mesh.get_surface_count():
			var m=mesh.get_active_material(i).duplicate()
			m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
			m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
			m.albedo_color=Color(.78,.88,.92,0.)
			m.emission_enabled=true
			m.emission_texture=m.albedo_texture
			m.emission=Color("779697")
			m.emission_energy_multiplier=.15
			mesh.set_surface_override_material(i,m)
			skins.append(m)
	var anim=figure.find_children("*","AnimationPlayer",true,false)[0]
	anim.play(FIGURES[id])
	anim.speed_scale=.72

func watch(dt):
	var d=g.ops.data
	if g.was_menu or g.intro>0. or g.ui.page!="" or g.elevator.active or g.driving() or (not preview and (g.tutorial or d.sanity>=THRESHOLD or d.alarm>0. or d.quake>0.)):
		if figure!=null or not pending.is_empty(): clear()
		return
	if not is_instance_valid(figure):
		if not pending.is_empty():
			pending.wait-=dt
			if pending.wait>0.: return
			var q=pending
			pending={}
			if g.s.doors.get(q.key,false) and visible_path(q.p) and g.cam.is_position_in_frustum(q.p+Vector3.UP*1.1):
				var forced=preview
				ambush("door",q.p)
				preview=forced
				return
			if preview:
				clear()
				g.notify("Проём закрыт или вне поля зрения")
				return
		if d.vision_wait>0.: return
		if rng.randf()<.37+.33*strain():
			var rear=find_place(true)
			if rear!=null:
				ambush("rear",rear)
				return
		var point=find_place()
		if point==null:
			d.vision_wait=1.2
			return
		var ids=FIGURES.keys()
		ids.erase(d.last_vision)
		manifest(ids[rng.randi_range(0,ids.size()-1)],point)
	age+=dt
	if encounter!='':
		pursue(dt)
		return
	var p=figure.global_position+Vector3.UP*1.35
	if not g.cam.is_position_in_frustum(p) or g.cam.global_position.distance_to(p)<2.6 or age>=lifetime:
		clear()
		return
	if -g.cam.global_basis.z.dot(g.cam.global_position.direction_to(p))>.983:
		stare+=dt
		if stare>1.65: lifetime=minf(lifetime,age+.47)
	else: stare=0.
	var opacity=smoothstep(0.,.36,age)*smoothstep(0.,.47,lifetime-age)
	for mat in skins: mat.albedo_color.a=opacity


const ATTACKS={"Crawler":["Skitter","Lunge"],"Stillman":["JerkyWalk","Snap"],"PaleTall":["Walk","LongReach"]}
var encounter=""
var pending={}
var step_time=0.
var step_index=0
var strike=-1.
var animator

func door_opened(key,forced=false):
	var d=g.ops.data
	if not forced:
		if key=="lift" or d.sanity>=THRESHOLD or figure!=null or not pending.is_empty(): return
		if d.vision_wait>12. or rng.randf()>.16+.42*strain(): return
	var leaves=g.station.leaves[key]
	var center=(leaves[0][1]+leaves[1][1])*.5-Vector3.UP*1.2
	var normal=leaves[0][2].cross(Vector3.UP).normalized()
	if (g.body.position-center).dot(normal)>0.: normal=-normal
	pending={"key":key,"p":center+normal*.62,"wait":.43 if g.power() else .78}

func visible_path(p):
	var ray=PhysicsRayQueryParameters3D.create(g.cam.global_position,p+Vector3.UP*1.12,3,[g.body.get_rid()])
	return g.body.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func ambush(kind,p):
	var ids=ATTACKS.keys()
	if kind=='door': ids.erase('Crawler')
	ids.erase(g.ops.data.last_vision)
	var id=ids[rng.randi_range(0,ids.size()-1)]
	manifest(id,p)
	encounter=kind
	step_index=0
	step_time=0.
	strike=-1.
	animator=figure.find_children("*","AnimationPlayer",true,false)[0]
	animator.play(ATTACKS[id][0])
	animator.speed_scale=1.45
	if g.echoes.scene!="": g.echoes.stop()

func pursue(dt):
	var p=figure.position
	var delta=g.body.position-p
	delta.y=0.
	var dist=delta.length()
	var door=encounter=="door"
	if dist<.53 or age>4.5 or dist>10. or not visible_path(p):
		clear()
		return
	figure.rotation.y=atan2(delta.x,delta.z)
	var seen=-g.cam.global_basis.z.dot(g.cam.global_position.direction_to(p+Vector3.UP*1.25))>.68
	if strike<0. and ((door and age>.16) or (seen and age>.25 and dist<3.4) or dist<1.45):
		strike=0.
		animator.play(ATTACKS[g.ops.data.last_vision][1],.055)
		animator.speed_scale=animator.current_animation_length/.74
		step_time=0.
	if age>=step_time and strike<.01:
		var sound=g.play("boots"+str(1+step_index%4),p+Vector3.UP*.14,-8. if strike<0 else -4.)
		sound.bus=&"Echoes"
		sound.unit_size=2.5
		sound.pitch_scale=rng.randf_range(.77,.96)
		step_time=age+rng.randf_range(.31,.46)
		step_index+=1
	var speed=0. if door else 1.65
	var alpha=smoothstep(0.,.09,age)
	if strike>=0.:
		strike+=dt
		speed=5.2*smoothstep(.04,.28,strike)
		alpha*=1.-smoothstep(.41,.66,strike)
		if strike>=.66:
			clear()
			return
	figure.position+=delta.normalized()*minf(maxf(dist-.76,0.),dt*speed)
	for mat in skins: mat.albedo_color.a=alpha

# Debug requests are resolved in a physics tick, where floor queries are safe.
var preview=false
func preview_vision(kind):
	clear()
	if kind=="door":
		var key=""
		var best=3.6
		for id in g.station.leaves:
			if id in ["lift","airlock"]: continue
			var parts=g.station.leaves[id]
			var center=(parts[0][1]+parts[1][1])*.5
			var dist=g.cam.global_position.distance_to(center)
			if dist<best and g.cam.is_position_in_frustum(center):
				best=dist
				key=id
		if key=="":
			g.notify("Встаньте перед дверью комнаты   /   goto A01")
			return
		g.s.doors[key]=true
		g.station.set_door(key)
		g.play("door",g.station.leaves[key][0][1])
		door_opened(key,true)
	else:
		var p=find_place(kind=="rear")
		if p==null:
			g.notify("Нет свободного места   /   goto A для проверки в коридоре")
			return
		if kind=="rear": ambush("rear",p)
		else: manifest("PaleTall",p)
	preview=true

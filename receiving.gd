extends RefCounted

# A06 — the hatch faces into the room. All animated parts use the same
# local frame so the front of the belt and the interaction volume coincide.
var world
var g
var root
var beacon
var light
var shutter
var box
var lid
var rollers=[]
var time=0.
var running=false
var activated=false
var opened=false
var in_room=false
var zone
var base
var parcel
var gate
var settled=0.
const TRAVEL=3.25

func _init(station,x,z):
	world=station
	parcel=preload("res://parcel_mesh.gd").new(world,x,z)
	parcel.sync(world.g.ops.data.parcel_stage)
	g=world.g
	var f=world.finish
	base=Vector3(x-.84,0,z+5.88)
	root=f.group_at(world,base,PI)
	zone=Vector3(x+2.12,.014,z+2.86)
	for side in [-1,1]:
		f.brush(world,zone+Vector3(side*1.12,0,0),Vector3(.128,.02,2.36),"metal","metal","hazard",0.,Vector2(1,9))
		f.brush(world,zone+Vector3(0,0,side*1.12),Vector3(2.36,.02,.128),"metal","metal","hazard",0.,Vector2(9,1))
		f.brush(root,Vector3(side*.994,1.29,.115),Vector3(.21,2.58,.21),"cargo_rail","metal")
		f.brush(root,Vector3(side*.829,.68,1.47),Vector3(.128,.16,2.93),"cargo_rail","metal","hazard",0.,Vector2(1,12))
		for a in [.32,1.34,2.77]:
			f.brush(root,Vector3(side*.72,.295,a),Vector3(.115,.59,.115),"steel")
		f.panel(root,Vector3(side*.994,1.65,.23),.184,1.162,"hazard")
	f.brush(root,Vector3(0,2.49,.13),Vector3(2.19,.336,.27),"ventsteel","metal")
	f.panel(root,Vector3(0,2.49,.274),1.62,.231,"machinery")
	f.brush(root,Vector3(0,1.16,.05),Vector3(1.88,2.32,.075),"grille","metal")
	shutter=f.brush(root,Vector3(0,1.54,.152),Vector3(1.79,1.545,.057),"shutter","metal")
	f.brush(root,Vector3(0,.625,1.481),Vector3(1.54,.085,2.927),"metal")
	for i in 17:
		var axle=f.group_at(root,Vector3(0,.708,.24+i*.156))
		f.drum(axle,Vector3.ZERO,.071,1.52,"steel").rotation.z=PI/2
		f.brush(axle,Vector3(0,.068,0),Vector3(1.45,.009,.026),"cargo_rail")
		rollers.append(axle)
	f.brush(root,Vector3(0,.539,2.88),Vector3(1.74,.268,.137),"cargo_rail","steel")
	f.panel(root,Vector3(0,.538,2.956),1.65,.123,"hazard")
	beacon=f.brush(root,Vector3(0,2.73,.17),Vector3(.43,.134,.18),"warning","metal","warning",2.3)
	light=world.light(base+Vector3(0,2.44,-.482),"ff952a",1.3,2.64,"red")
	gate=world.solid(base+Vector3(0,.387,-1.51),Vector3(1.79,.775,2.93),"receiving","A06   Лента выдачи")
	box=f.group_at(root,Vector3.ZERO)
	f.brush(box,Vector3(0,.02,0),Vector3(1.24,.06,.868),"steel")
	for side in [-1,1]:
		f.brush(box,Vector3(0,.32,.423*side),Vector3(1.24,.606,.052),"military","steel")
		f.brush(box,Vector3(.597*side,.32,0),Vector3(.052,.606,.817),"military_end","steel")
		f.brush(box,Vector3(.432*side,.51,.456),Vector3(.13,.22,.046),"cargo_rail")
		f.brush(box,Vector3(.432*side,.51,.488),Vector3(.098,.069,.029),"steel")
	f.panel(box,Vector3(0,.324,.46),.368,.242,"hazard_sign")
	f.brush(box,Vector3(0,.29,0),Vector3(.98,.485,.62),"wood","metal","data")
	lid=f.group_at(box,Vector3(0,.632,-.448))
	f.brush(lid,Vector3(0,.025,.446),Vector3(1.28,.092,.925),"steel","steel","military_lid")
	for side in [-1,1]: f.brush(lid,Vector3(.582*side,.076,.448),Vector3(.066,.027,.94),"cargo_rail")
	box.visible=false

func dispatch():
	activated=false
	running=false
	time=0.
	opened=false
	box.visible=false

func open_crate():
	opened=true
	g.play("main_elevator_catch",base+Vector3(0,1,-2.),-13.)

func ready_to_open():
	if running:
		g.notify("Идёт разгрузка…")
		return false
	return true

func unload(i):
	# Distinct original coordinates also keep identities stable after saving.
	for offset in [Vector3(0,0,-3.68),Vector3(1.45,0,-3.63),Vector3(-1.49,0,-3.62),Vector3(1.7,0,-2.41)]:
		var p=base+offset
		p.y=.025
		var free=g.body.position.distance_to(p)>.98
		for b in world.props.bodies.values():
			if is_instance_valid(b) and Vector2(p.x-b.position.x,p.z-b.position.z).length()<1.: free=false
		if not free: continue
		if i==g.ops.BOT:
			if not world.position_clear(p,.33): continue
			var data=g.ops.data
			data.bot_owned=true
			data.bot_enabled=true
			data.bot_floor=world.level
			data.bot_pose=Transform3D(Basis(Vector3.UP,PI),Vector3(p.x,.012,p.z))
			world.spawn_bot()
			return true
		var entry=[i,p,g.ops.data.goods.size(),world.level]
		g.ops.data.goods.append(entry)
		world.finish.spawn_delivery(entry)
		return true
	return false

func tick(dt):
	if g.ops.data.parcel_stage==4: parcel.carry()
	if g.was_menu or not g.power(): return
	var p=g.body.position
	var near=p.x>1.88 and p.z< -22. and p.z> -34.
	var full=not g.ops.data.inbox.is_empty()
	if near and not in_room and g.ops.cycle()==5 and not g.ops.done("moved"):
		g.notify("G   Возьмите ящик и поставьте в жёлтый квадрат")
	in_room=near
	if near and full and not activated and g.ui.page=="":
		running=true
		activated=true
		g.play("machine_on",base,-8.)
		g.play("main_elevator_catch",base,-7.)
	if running and g.ui.page=="":
		time=minf(TRAVEL,time+dt)
		for axle in rollers: axle.rotate_x(dt*12.)
		if time>=TRAVEL:
			running=false
			g.play("doors_shut",base,-13.)
			g.play("bell1_alt",base+Vector3(0,1,-2.5),-7.)
			g.notify("A06   Груз на ленте   /   E   Забрать")
	var aperture=smoothstep(0.,.77,time)*(1.-smoothstep(2.43,TRAVEL,time))
	shutter.scale.y=1.545-aperture*1.47
	shutter.position.y=.768+1.545-shutter.scale.y*.5
	box.visible=activated and time>.56 and (full or g.ui.page=="receiving")
	box.position=Vector3(0,.785,lerpf(.65,2.399,smoothstep(.55,2.98,time)))
	box.scale.y=maxf(.01,smoothstep(.56,1.,time))
	lid.rotation.x=lerpf(lid.rotation.x,-1.79 if opened else 0.,1.-exp(-dt*8.))
	if g.ui.page!="receiving" and g.cooldown<=0.: opened=false
	beacon.visible=full and (not running or fmod(time,.36)<.23)
	light.light_color=Color("ff8139" if running else ("9befbd" if full else "8ba0ac"))
	light.light_energy=1.66 if beacon.visible else .22
	gate.set_meta("title","A06   Получить груз" if full else "A06   Проверить доставку")
	if box.visible and not gate.has_meta("cargo"):
		var shape=CollisionShape3D.new()
		shape.shape=BoxShape3D.new()
		shape.shape.size=Vector3(1.28,.72,.93)
		gate.add_child(shape)
		gate.set_meta("cargo",shape)
	if gate.has_meta("cargo"):
		var shape=gate.get_meta("cargo")
		shape.disabled=not box.visible
		shape.position=Vector3(0,.75,1.51-box.position.z)
	if not near or g.ops.cycle()!=5 or g.ops.done("moved"): return
	var placed=false
	for pivot in world.finish.cargo:
		var diff=(pivot.global_position-zone).abs()
		var b=pivot.get_parent()
		if diff.x<.92 and diff.z<.92 and diff.y<.3 and world.props.held!=b and b.linear_velocity.length()<.22:
			placed=true
	settled=settled+dt if placed else 0.
	if settled>.35:
		g.ops.mark("moved")
		g.notify("Ящик принят   /   Сдайте наряд в ГЕОС")
		g.play("ok")

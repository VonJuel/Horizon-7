extends RefCounted

# World-space rigid bodies. Every identity is derived from its original
# mounting position, independent of creation order or current orientation.
var world
var g
var bodies={}
var destinations={}
var held
var range_m=1.6
var attitude=Basis.IDENTITY
var twist=Basis.IDENTITY
var sound_delay=0.
var drag_delay=0.
var elapsed=0.
var tension=0.
var serial=""
var paused={}
const HIT={"wood":["wood1","wood2","wood3"],"metal":["metal1","metal3","metal4","metal7"],"soft":["concrete1","concrete2"],"case":["wood2","metal3","wood3"]}

func _init(station):
	world=station
	g=world.g

func make(p,size,kg,material,title,action="move",yaw=0.,round_body=false,id=""):
	var b=RigidBody3D.new()
	var key=id if id!="" else title+"@"+str(p.snapped(Vector3.ONE*.001))
	if serial!="": key=serial
	if action=="pick": key="drop"+str(b.get_instance_id())
	b.set_meta("key",key)
	b.set_meta("extent",size)
	b.set_meta("action",action if action!="" else "move")
	b.set_meta("title",title)
	b.set_meta("surface",material)
	b.set_meta("home",Transform3D(Basis(Vector3.UP,yaw),p))
	b.transform=b.get_meta("home")
	b.mass=kg
	b.angular_damp=.88
	b.linear_damp=.15
	b.collision_layer=2 if kg<2.2 else 1
	b.collision_mask=3
	b.continuous_cd=true
	b.contact_monitor=true
	b.max_contacts_reported=5
	b.physics_material_override=PhysicsMaterial.new()
	b.physics_material_override.friction=.61 if material=="metal" else .74
	b.physics_material_override.bounce=.105 if kg<3. else .027
	var shape=CollisionShape3D.new()
	if round_body:
		shape.shape=CylinderShape3D.new()
		shape.shape.height=size.y
		shape.shape.radius=size.x*.5
	else:
		shape.shape=BoxShape3D.new()
		shape.shape.size=size
	b.add_child(shape)
	if action!="pick":
		var stored=g.ops.data.layout.get(world.level,{}).get(key)
		if stored is Transform3D: b.transform=stored
	b.freeze=g.was_menu
	world.add_child(b)
	if b.collision_layer==1: world.obstacles.append(b)
	bodies[key]=b
	if action in ["bed","case","pc","store"]:
		var room=g.tutor.room_at(p)
		var slot=action+str(room)
		if not destinations.has(slot): destinations[slot]=b
	b.body_entered.connect(impact.bind(b))
	return b

func snapshot(destination=-1):
	var floor_data={}
	var travel=destination>=0 and destination!=world.level
	if travel and not g.ops.data.layout.has(destination): g.ops.data.layout[destination]={}
	for key in bodies:
		var b=bodies[key]
		if not is_instance_valid(b) or b.is_queued_for_deletion(): continue
		var ride=travel and b.position.z>2.4 and absf(b.position.x)<1.82
		if b.has_meta("car_part"):
			var in_car=b.position.z>2.1 and b.position.z<6. and absf(b.position.x)<2.
			g.ops.data.cargo_car[key]={"level":-1 if in_car else world.level,"pose":b.transform}
			continue
		if b.has_meta("refuse"):
			g.ops.data.litter[key]={"level":destination if ride else world.level,"pose":b.transform}
			continue
		if ride and b.has_meta("delivery"):
			var record=g.ops.data.goods[b.get_meta("delivery")]
			record[3]=destination
			record[1]=Vector3(b.position.x,.02,b.position.z)
			g.ops.data.layout[destination][key]=b.transform
			continue
		if b.has_meta("item"):
			var item=b.get_meta("item")
			if ride: item[0]=destination
			item[1]=b.position.x
			item[2]=b.position.z
			if item.size()<5: item.append(b.transform)
			else: item[4]=b.transform
		else:
			floor_data[key]=b.transform
	g.ops.data.layout[world.level]=floor_data

func impact(other,b):
	if elapsed<.6 or sound_delay>0 or g.was_menu or not world.is_inside_tree(): return
	var speed=b.get_meta("speed",0.)
	if other is RigidBody3D: speed=maxf(speed,other.get_meta("speed",0.))
	if speed<1.05 or g.body.position.distance_squared_to(b.position)>150: return
	var clips=HIT[b.get_meta("surface")]
	g.play(clips.pick_random(),b.position,clampf(-25.+speed*2.4+log(b.mass+1.),-24.,-6.)).pitch_scale=randf_range(.93,1.09)*clampf(1.11-b.mass*.006,.72,1.1)
	sound_delay=.065

func grab(b):
	if held:
		release()
		return
	if not b is RigidBody3D or not b.has_meta("extent"): return
	held=b
	range_m=clampf(g.cam.global_position.distance_to(b.position)*.69,minimum(),2.45)
	attitude=g.body.global_basis.inverse()*b.global_basis
	twist=Basis.IDENTITY
	b.sleeping=false
	g.arms.action("grab")
	var grab_fx=g.play("grab_rope",null,-15.)
	var fade=g.create_tween()
	fade.tween_property(grab_fx,"volume_db",-50.,.42).set_delay(.12)
	if b.mass>32.: g.notify("Тяжёлый груз   /   Тяните по полу, поворачивайте мышью с R")

func minimum():
	var ext=held.get_meta("extent")
	return minf(2.25,.65+ext.length()*.48)

func release(throwing=false,silent=false):
	if not is_instance_valid(held): return
	var b=held
	held=null
	tension=0.
	if throwing:
		var dir=-g.cam.global_basis.z
		if b.mass>32.: dir.y=0
		b.linear_velocity=b.linear_velocity*.3+dir*clampf(15./sqrt(b.mass+1.),2.,12.)
		b.angular_velocity+=g.cam.global_basis.x*(-minf(4.,6./b.mass))
		if not silent:
			g.arms.action("throw")
			g.play("pwrench_miss1",null,-11.)
	else:
		b.linear_velocity*=.34
		b.angular_velocity*=.35
		if not silent:
			g.arms.action("place")
			g.play("weapondrop1",null,-21.)

func rotate_held(delta):
	twist=(Basis(Vector3.UP,-delta.x*.009)*Basis(Vector3.RIGHT,-delta.y*.009)*twist).orthonormalized()

func pull(dt):
	var b=held
	var forward=-g.cam.global_basis.z
	var aim=g.cam.global_position+forward*range_m
	var heavy=b.mass>32.
	if heavy:
		aim=g.body.position-g.body.global_basis.z*range_m
		aim.y=b.position.y
	# The servo may lag behind a wall, never teleport through it.
	var err=aim-b.position
	if err.length()>2.65 or b.position.distance_to(g.body.position)>4.5:
		release()
		return
	tension=lerpf(tension,clampf(err.length(),0.,1.),1.-exp(-dt*10))
	var desired=(err*10.).limit_length(3.1 if heavy else 9.2)
	if heavy: desired.y=b.linear_velocity.y
	else: desired.y+=.41
	b.linear_velocity=b.linear_velocity.lerp(desired,1.-exp(-dt*(11. if heavy else 23.)))
	var turn=(g.body.global_basis*twist*attitude*b.global_basis.inverse()).orthonormalized().get_rotation_quaternion()
	if turn.w<0.: turn=-turn
	var spin=Vector3(turn.x,turn.y,turn.z)*16.
	if heavy: spin=Vector3(0,spin.y,0)
	b.angular_velocity=b.angular_velocity.lerp(spin.limit_length(6.),1.-exp(-dt*16.))
	if drag_delay<=0 and b.mass>9. and b.linear_velocity.length()>.45 and b.get_contact_count()>0:
		g.play(["pushbox1","pushbox2","pushbox3"].pick_random(),b.position,-17.)
		drag_delay=1.1

func push():
	for i in g.body.get_slide_collision_count():
		var hit=g.body.get_slide_collision(i)
		var b=hit.get_collider()
		if b is RigidBody3D and b!=held and absf(hit.get_normal().y)<.36:
			var dir=-hit.get_normal()
			if b.linear_velocity.dot(dir)<2.:
				b.apply_impulse(dir*minf(1.25,b.mass*.17),(hit.get_position()-b.position)*.4)

func jolt(scale):
	for b in bodies.values():
		if not is_instance_valid(b) or b.freeze: continue
		var power=clampf(4./sqrt(b.mass),.21,1.)*scale
		b.apply_central_impulse(Vector3(randf_range(-1.55,1.55),randf_range(.6,1.8),randf_range(-1.55,1.55))*power*b.mass)
		b.angular_velocity+=Vector3(randf_range(-2.,2.),.35,randf_range(-2.,2.))*power

func tick(dt):
	if g.was_menu: return
	elapsed+=dt
	sound_delay-=dt
	drag_delay-=dt
	var stop=g.ui.page!="" and not g.ui.page in g.ui.live
	if stop:
		if held: release(false,true)
		for b in bodies.values():
			if is_instance_valid(b) and not paused.has(b):
				paused[b]=[b.linear_velocity,b.angular_velocity,b.sleeping]
				b.freeze=true
		return
	if not paused.is_empty():
		for b in paused:
			if not is_instance_valid(b): continue
			b.freeze=false
			b.linear_velocity=paused[b][0]
			b.angular_velocity=paused[b][1]
			b.sleeping=paused[b][2]
		paused.clear()
	if held: pull(dt)
	for b in bodies.values():
		if not is_instance_valid(b) or b.sleeping: continue
		b.set_meta("speed",b.linear_velocity.length())
		if b.position.y< -1. or b.position.y>4. or absf(b.position.x)>(450 if world.level==4 else 11) or b.position.z>(90. if world.level==4 else 6.5) or b.position.z< (-810. if world.level==4 else -203.):
			if b==held: release(false,true)
			b.transform=b.get_meta("home")
			b.linear_velocity=Vector3.ZERO
			b.angular_velocity=Vector3.ZERO

extends Node3D

var g
var speed = 0.0
var queue: Array[Vector3] = []
var sphere: SphereShape3D
var query: PhysicsShapeQueryParameters3D
var cd = 0.0
var motor:AnimationPlayer

func setup(game):
	g=game
	name="Banka07"
	var robot=preload("res://assets/banka07.glb").instantiate()
	add_child(robot)
	robot.scale=Vector3.ONE*.20
	robot.rotation.y=PI
	var glow=OmniLight3D.new()
	glow.position=Vector3(0,.51,-.33)
	glow.light_color=Color("ffd783")
	glow.light_energy=.55
	glow.omni_range=.85
	add_child(glow)
	motor=robot.find_children("*","AnimationPlayer",true,false)[0]
	motor.get_animation("Drive").loop_mode=Animation.LOOP_LINEAR
	motor.play("Drive")
	motor.speed_scale=0.
	var data=g.ops.data
	if data.bot_floor==g.s.level:
		transform=data.bot_pose
	else:
		# Enter the next underground floor with the freight lift.
		position=Vector3(1.02,.012,3.33)
		save_pose()

func save_pose():
	g.ops.data.bot_floor=g.s.level
	g.ops.data.bot_pose=transform

func recall():
	var player=g.body.global_position
	player.y=g.station.global_position.y+.012
	for i in 12:
		var point=player+Vector3.FORWARD.rotated(Vector3.UP,g.body.global_rotation.y+i*TAU/12.)*1.42
		if not g.station.position_clear(g.station.to_local(point),.33): continue
		var ray=PhysicsRayQueryParameters3D.create(player+Vector3.UP*.31,point+Vector3.UP*.31,1,[g.body.get_rid()])
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): continue
		global_position=point
		look_at(player)
		queue.clear()
		g.ops.data.bot_enabled=true
		save_pose()
		g.notify("БАНКА-07   /   На месте")
		return
	g.notify("БАНКА-07   /   Нужно свободное место рядом с вами")

func step(dt):
	if g.was_menu or not g.ops.data.bot_enabled or g.ui.page!="" or g.elevator.active or g.intro>0:
		motor.speed_scale=0.
		return
	tick(dt)
	motor.speed_scale=minf(speed/.30,4.)
	if speed>0.: save_pose()

func tick(dt):
	if query == null:
		sphere = SphereShape3D.new()
		sphere.radius = 0.245
		query = PhysicsShapeQueryParameters3D.new()
		query.shape = sphere
		query.collision_mask = 1
		query.exclude = [g.body.get_rid()]
	dt = minf(dt, 0.1)
	cd -= dt
	if cd <= 0.0:
		cd = 0.45
		collect()
	var p: Vector3 = g.body.global_position
	p.y=g.station.global_position.y+.012
	if queue.is_empty() or p.distance_to(queue.back()) > 0.35:
		queue.append(p)
	while queue.size() > 24:
		queue.pop_front()
	speed = 0.0
	while not queue.is_empty():
		if global_position.distance_to(queue[0]) < 0.30:
			queue.pop_front()
		else:
			break
	if queue.is_empty() or p.distance_to(global_position) < 1.38:
		return
	var to: Vector3 = queue[0]
	query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3(0.0, 0.3, 0.0))
	query.motion = to - global_position
	var frac: float = get_world_3d().direct_space_state.cast_motion(query)[0]
	if frac < 1.0:
		# Skip a blocked breadcrumb only if a later point has a clear sweep.
		for j in range(1,queue.size()):
			query.motion=queue[j]-global_position
			if get_world_3d().direct_space_state.cast_motion(query)[0]>=1.:
				to=queue[j]
				queue=queue.slice(j)
				frac=1.
				break
		if frac<1.: return
	var dir: Vector3 = (to - global_position).normalized()
	var d: float = global_position.distance_to(to)
	global_position += dir * minf(2.85 * dt, d)
	speed = minf(2.85, d / maxf(dt, 0.001))
	global_rotation.y = lerp_angle(global_rotation.y, atan2(-dir.x, -dir.z), minf(9.0 * dt, 1.0))


func collect():
	if g.ops.data.sack.size() >= g.cleanup.CAPACITY:
		return
	var best: RigidBody3D = null
	var bd: float = 1.62
	for b in g.cleanup.pieces.values():
		if not is_instance_valid(b) or b.is_queued_for_deletion() or b==g.station.props.held: continue
		var d=b.global_position.distance_to(global_position)
		if d>=bd: continue
		var ray=PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*.32,b.global_position,1,[g.body.get_rid()])
		var hit=get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty() or hit.collider==b:
			bd=d
			best=b
	if best == null:
		return
	g.ops.data.sack.append(best.get_meta("refuse"))
	g.cleanup.remove_piece(best)
	g.play("ammopickup2", position, -18.0)
	g.notify("БАНКА-07   /   " + g.cleanup.summary())


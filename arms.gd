extends TextureRect

# Separate depth buffer and a fixed lens for the hands. No wall clipping,
# no hands in surveillance feeds, and a stable pose at every world FOV.
var view=SubViewport.new()
var lens=Camera3D.new()
var skeleton:Skeleton3D
var lamp=Node3D.new()
var key_light=DirectionalLight3D.new()
var rim=DirectionalLight3D.new()
var field=Environment.new()
var joints=[]
var bind=[]
var sleeves=[]
var held_item
var rig:Transform3D
var turn=Vector2.ZERO
var sway=Vector2.ZERO
var phase=0.
var breath=0.
var speed=0.
var momentum=Vector3.ZERO
var lag=Vector3.ZERO
var action_side=1
var reach=0.
var raise_light=0.
var brace=0.
var duck=0.

var cone
var lamp_glass
var watch=preload("res://wristwatch.gd").new()
var checking=false
var lifted=0.
var wrench=preload("res://assets/industrial/w_pipe_wrench.glb").instantiate()
var fuse=Node3D.new()
var motion=""
var cigarette=Node3D.new()
var ember
var smoke
var exhale=CPUParticles3D.new()
var smoke_weight=0.
var inhale=0.
var winter=false
var grip_weight=0.
var load_factor=0.

# Flexion of each finger from knuckle to fingertip around the torch barrel.
const FLASH_WRAP=[[.68,1.10,1.09],[.70,1.12,1.08],[.60,1.18,1.10],[.48,1.13,1.12]]
const FLASH_THUMB_SWING=[.74,-.43,-.91]
const FLASH_THUMB_BEND=[.19,.61,-.42]

func setup():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.transparent_bg=true
	view.msaa_3d=Viewport.MSAA_2X
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	add_child(view)
	texture=view.get_texture()
	view.add_child(lens)
	lens.fov=64
	lens.near=.012
	lens.current=true
	lens.environment=field
	field.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	field.ambient_light_color=Color("c1ced3")
	field.ambient_light_energy=.4
	view.add_child(key_light)
	key_light.rotation_degrees=Vector3(-48,-22,0)
	view.add_child(rim)
	rim.rotation_degrees=Vector3(-18,145,0)
	rim.light_color=Color("adc6d4")
	rim.light_energy=.46
	var model=preload("res://assets/fps_hands_psx.glb").instantiate()
	view.add_child(model)
	skeleton=model.get_node("FieldRig/Skeleton3D")
	skeleton.reset_bone_poses()
	rig=skeleton.global_transform
	for mesh in skeleton.find_children("*","MeshInstance3D",true,false):
		mesh.extra_cull_margin=2.
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var skin=mesh.get_active_material(0).duplicate()
		skin.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		skin.roughness=.83
		mesh.material_override=skin
	for i in skeleton.get_bone_count(): bind.append(rig*skeleton.get_bone_global_rest(i).origin)
	for side in [".L",".R"]:
		var joint={"upper_arm":skeleton.find_bone("Upper"+side),"forearm":skeleton.find_bone("Fore"+side),"hand":skeleton.find_bone("Hand"+side)}
		joint.fingers=[]
		for n in ["Index","Middle","Ring","Little","Thumb"]:
			var chain=[]
			for k in 3: chain.append(skeleton.find_bone(n+"."+str(k+1)+side))
			joint.fingers.append(chain)
		joint.upper=rest(joint.upper_arm).distance_to(rest(joint.forearm))
		joint.lower=rest(joint.hand).distance_to(rest(joint.forearm))
		var along=rest(joint.fingers[1][0])-rest(joint.hand)
		var across=rest(joint.fingers[0][0])-rest(joint.fingers[3][0])
		joint.hand_frame=frame(along,across)
		joints.append(joint)
		var anchor=preload("res://work_sleeve.gd").new()
		anchor.setup(joint.lower)
		view.add_child(anchor)
		sleeves.append(anchor)
	view.add_child(lamp)
	flashlight()
	make_cigarette()
	# The watch rides on the left sleeve even while the hands are down.
	sleeves[0].add_child(watch)
	watch.position=Vector3(0,-.037,.055)
	watch.basis=Basis(Vector3.UP,Vector3.LEFT,Vector3.BACK).scaled(Vector3.ONE*.55)
	view.add_child(wrench)
	view.add_child(fuse)
	for j in [-1,0,1]:
		var tube=MeshInstance3D.new()
		fuse.add_child(tube)
		tube.mesh=CylinderMesh.new()
		tube.mesh.top_radius=.011
		tube.mesh.bottom_radius=.011
		tube.mesh.height=.051 if j==0 else .016
		tube.position.y=j*.033
		tube.material_override=StandardMaterial3D.new()
		tube.material_override.albedo_color=Color("dfbd75" if j==0 else "a3a8a4")
	wrench.hide()
	fuse.hide()

func rest(i):
	return bind[i]

func frame(forward,up):
	var z=forward.normalized()
	var x=up.cross(z).normalized()
	return Basis(x,z.cross(x),z)

func segment(radius,depth,z,color,front=-1.):
	var m=MeshInstance3D.new()
	lamp.add_child(m)
	var cylinder=CylinderMesh.new()
	cylinder.radial_segments=12
	cylinder.bottom_radius=radius
	cylinder.top_radius=radius if front<0 else front
	cylinder.height=depth
	m.mesh=cylinder
	m.rotation.x=-PI/2
	m.position.z=z
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	mat.roughness=.57
	m.material_override=mat
	return m

func flashlight():
	var shell=preload("res://assets/industrial/w_flashlight.glb").instantiate()
	lamp.add_child(shell)
	shell.scale=Vector3.ONE*.68
	shell.rotation.y=PI
	shell.position=Vector3(0,-.038,-.008)
	lamp_glass=segment(.031,.004,-.146,"eaffff")
	lamp_glass.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	segment(.018,.009,.128,"202626")
	segment(.011,.005,.134,"545954")
	cone=OmniLight3D.new()
	lamp.add_child(cone)
	cone.light_color=Color("ffe0a1")
	cone.position=Vector3(0,.055,-.19)
	cone.omni_range=.45
	cone.light_energy=.68

var solver=preload("res://hand_contact.gd").new()
var aim_point=null
var palm_point=null
var pick_side=1
var point_weight=0.

var aim_body
var aim_local=Vector3.ZERO

func aim_at(point:Vector3,source=null):
	aim_point=point
	aim_body=source
	if is_instance_valid(source): aim_local=source.to_local(point)

func clear_aim():
	aim_body=null
	aim_point=null
	palm_point=null
	point_weight=0.


# project_contact: точка игрового мира -> точка мира lens (SubViewport рук) на глубине depth.
func project_contact(g, point: Vector3, depth: float) -> Vector3:
	if g.vp.size.x <= 0 or g.vp.size.y <= 0 or view.size.x <= 0 or view.size.y <= 0:
		return Vector3.ZERO
	if g.cam.is_position_behind(point):
		return lens.project_position(Vector2(view.size) * 0.5, depth)
	var uv: Vector2 = g.cam.unproject_position(point) / Vector2(g.vp.size)
	return lens.project_position(uv * Vector2(view.size), depth)


func on_screen(g, point: Vector3) -> bool:
	if g.vp.size.x <= 0 or g.vp.size.y <= 0 or g.cam.is_position_behind(point):
		return false
	var sp: Vector2 = g.cam.unproject_position(point)
	return Rect2(Vector2.ZERO, Vector2(g.vp.size)).has_point(sp)


func contact_target(g,held,fixing):
	if is_instance_valid(held):
		# Project the support extent in the current view, even while rotating the object.
		var up=g.cam.global_basis.y
		var half=held.get_meta("extent")*.5
		var radius=(held.global_basis.inverse()*up).abs().dot(half)
		var bottom=held.global_position-up*radius
		if not g.cam.is_position_behind(bottom):
			palm_point=project_contact(g,bottom,.41)
			palm_point.y=clampf(palm_point.y,-.248,.21)
			palm_point.x=clampf(palm_point.x,-.31,.31)
		return palm_point
	if motion in ["grab","place","throw"] and (grip_weight>0. or reach>0.):
		return palm_point
	if reach<=0. or aim_point==null or motion in ["use","drop"]: return null
	if is_instance_valid(aim_body) and aim_body.is_inside_tree():
		aim_point=aim_body.to_global(aim_local)
		if motion in ["pick","collect"] and aim_body.has_meta("extent"):
			var up=g.cam.global_basis.y
			var half=aim_body.get_meta("extent")*.5
			aim_point=aim_body.global_position-up*(aim_body.global_basis.inverse()*up).abs().dot(half)
	if not on_screen(g,aim_point):
		reach=0.
		wrench.hide()
		fuse.hide()
		return null
	var depth=.51 if fixing else .41 if motion in ["pick","collect"] else .49
	var goal=project_contact(g,aim_point,depth)
	if absf(goal.x)>.28: goal*=.28/absf(goal.x)
	return goal

func action(kind):
	checking=false
	motion=kind
	action_side=0 if raise_light>.35 or kind=="use" else 1
	if kind=="grab":
		pick_side=action_side
		palm_point=null
	if kind in ["place","throw"] and grip_weight<=0.: palm_point=null
	reach=1.

func mouse(delta):
	turn=(turn+delta*.00023).limit_length(.035)

func pose_bone(idx,position,rot):
	var rest_pose=skeleton.get_bone_global_rest(idx)
	var axes=rig.basis.orthonormalized()
	var b=axes.inverse()*rot*axes*rest_pose.basis
	var local=skeleton.get_bone_global_pose(skeleton.get_bone_parent(idx)).affine_inverse()*Transform3D(b,rig.affine_inverse()*position)
	skeleton.set_bone_pose_position(idx,local.origin)
	skeleton.set_bone_pose_rotation(idx,local.basis.orthonormalized().get_rotation_quaternion())

func pose(i,wrist,direction,up,curl,fist=0.):
	var j=joints[i]
	var side=2*i-1
	# Two-link arm, elbow guided down and slightly out from the torso.
	# Let the shoulder follow a long reach rather than locking the elbow.
	var extend=smoothstep(.34,.55,-wrist.z)
	var shoulder=Vector3(.215*side,-.276+.018*extend,.045-.047*extend)
	var arm=wrist-shoulder
	var length=clampf(arm.length(),absf(j.upper-j.lower)+.001,j.upper+j.lower-.001)
	var axis=arm.normalized()
	var pole=Vector3(side*.45,-1,.12)
	if i==0: pole=pole.lerp(Vector3(-1,.6,-.65),smoothstep(0.,1.,lifted))
	var along=(j.upper*j.upper-j.lower*j.lower+length*length)/(2.*length)
	var lateral=pole.slide(axis)
	if lateral.length_squared()<.0001: lateral=Vector3.BACK.slide(axis)
	var elbow=shoulder+axis*along+lateral.normalized()*sqrt(max(0.,j.upper*j.upper-along*along))
	wrist=shoulder+axis*length
	sleeves[i].position=wrist
	var axis_arm=(wrist-elbow).normalized()
	var top=Vector3(.12,.93,.38).lerp(Vector3.BACK,smoothstep(0.,1.,lifted) if i==0 else 0.)
	var face=top.slide(axis_arm)
	if face.length_squared()<.0001: face=Vector3.RIGHT.slide(axis_arm)
	face=face.normalized()
	sleeves[i].basis=Basis(axis_arm.cross(face),axis_arm,face)
	var upper=Basis(Quaternion((rest(j.forearm)-rest(j.upper_arm)).normalized(),(elbow-shoulder).normalized()))
	var lower=Basis(Quaternion((rest(j.hand)-rest(j.forearm)).normalized(),(wrist-elbow).normalized()))
	pose_bone(j.upper_arm,shoulder,upper)
	pose_bone(j.forearm,elbow,lower)
	var target=frame(direction,up)
	# The handle runs from little finger to index. Bind it in palm space,
	# so the lens, tail switch and fingers travel together throughout the draw.
	var reverse_grip=i==1 and lamp.visible
	var smoking=i==1 and cigarette.visible
	var index_contact=Vector3.ZERO
	if reverse_grip:
		lamp.transform=Transform3D(Basis(target.z,target.x,target.y*.87),wrist+target*Vector3(.040,-.037,.102))
	var rot=target*j.hand_frame.inverse()
	pose_bone(j.hand,wrist,rot)
	# Move each proximal phalanx with the palm, then bend each successive
	# knuckle from its parent's transformed tip, preserving segment lengths.
	for digit in 5:
		var chain=j.fingers[digit]
		var point=wrist+rot*(rest(chain[0])-rest(j.hand))
		var bend=rot
		var pinch=digit==4
		# Close the natural finger spread before wrapping a cylindrical grip.
		if not pinch:
			var close=1. if reverse_grip else smoothstep(.08,.64,curl)
			if smoking and digit<2: close=1.
			if digit==0: close*=1.-point_weight
			var axis_digit=(rot*(rest(chain[1])-rest(chain[0]))).normalized()
			var align=Quaternion(axis_digit,target.z)
			bend=Basis(Quaternion.IDENTITY.slerp(align,close*.94))*rot
		var amount=curl*[.69,.91,1.,1.09,.48][digit]
		# Fingers settle in succession as the grip closes.
		if not reverse_grip and not pinch and motion in ["pick","grab","door","collect"]:
			amount+=.09*sin(PI*reach)*sin(PI*reach-digit*.42)
		if digit==0 and i==action_side: amount=lerpf(amount,-.16,point_weight)
		if smoking:
			amount=[.045,.075,.54,.69,.23][digit]+curl*[.03,.02,.19,.25,.12][digit]
		if i==0 and digit==0: amount+=.20*smoothstep(0.,1.,lifted)
		var hinge=target.y if not pinch else (target.y*.45+target.x*side).normalized()
		for k in 3:
			if reverse_grip:
				if pinch:
					bend=Basis(target.z,FLASH_THUMB_SWING[k])*Basis(target.y,FLASH_THUMB_BEND[k])*bend
				else:
					bend=Basis(target.y,FLASH_WRAP[digit][k])*bend
			elif fist>0. and not smoking:
				var relaxed=Basis(hinge,side*amount*[.75,1.,.58][k])
				var folded:Basis
				if pinch:
					folded=Basis(target.z,side*[.43,-.55,-.96][k])*Basis(target.y,side*[.32,.72,-.18][k])
				else:
					var fold=[1.24,1.52,.92][k]+.026*(digit-1)
					folded=Basis(target.y,side*fold)
				bend=relaxed.slerp(folded,fist)*bend
			else:
				bend=Basis(hinge,side*amount*[.75,1.,.58][k])*bend
			pose_bone(chain[k],point,bend)
			if smoking and k==1 and digit<2:
				var finger=bend*(rest(chain[2])-rest(chain[1]))
				var contact=point+finger*.39
				if digit==0:
					index_contact=contact
				else:
					# The filter points through the palm towards the lips.
					var filter=(index_contact-contact).cross(finger).normalized()
					cigarette.transform=Transform3D(frame(filter,index_contact-contact),(index_contact+contact)*.5)
			if k<2: point+=bend*(rest(chain[k+1])-rest(chain[k]))

func animate(g,dt,bracing):
	visible=g.ui.page==""
	if not visible:
		checking=false
		lifted=0.
		reach=0.
		momentum=Vector3.ZERO
		lag=Vector3.ZERO
		sway=Vector2.ZERO
		turn=Vector2.ZERO
		return
	if view.size!=g.vp.size: view.size=g.vp.size
	var coat=(g.ops.data.outfit&1)!=0
	if winter!=coat:
		winter=coat
		for sleeve in sleeves: sleeve.wear(coat)
	var pace=Vector2(g.body.velocity.x,g.body.velocity.z).length()
	var ease=1.-exp(-dt*12.)
	var props=g.station.props
	var holding=is_instance_valid(props.held)
	grip_weight=move_toward(grip_weight,1. if holding else 0.,dt*(6.5 if holding else 5.4))
	if holding:
		load_factor=lerpf(load_factor,clampf(props.held.mass/38.+props.tension*.42,0.,1.),ease)
	speed=lerpf(speed,pace,1.-exp(-dt*8.))
	# Follow the footfall clock; damp the discrete physics ticks at high frame rates.
	phase=lerp_angle(phase,g.walking,1.-exp(-dt*28.))
	breath=fposmod(breath+dt*(1.52+speed*.32),TAU*2.)
	var local=g.body.basis.inverse()*Vector3(g.body.velocity.x,0.,g.body.velocity.z)
	momentum=momentum.lerp(local,1.-exp(-dt*6.))
	var drift=(momentum-local).limit_length(3.)*.009*g.opt.bob
	lag=lag.lerp(drift,1.-exp(-dt*16.))
	turn=turn.lerp(Vector2.ZERO,1.-exp(-dt*7.))
	sway=sway.lerp(turn,ease)
	duck=lerp(duck,clamp((1.8-g.capsule.height)*1.7,0.,1.),ease)
	brace=move_toward(brace,1. if bracing else 0.,dt*3.6)
	var fixing=motion in ["wrench","fuse","service"]
	var free_right=(not holding or pick_side==0) and not bracing and not (fixing and reach>.015) and g.smoking<=0.
	raise_light=move_toward(raise_light,1. if g.torch.visible and free_right else 0.,dt*(3.6 if free_right else 5.6))
	if holding or bracing or g.smoking>0: checking=false
	lifted=move_toward(lifted,1. if checking else 0.,dt*(2.12 if checking else 2.38))
	var reading=smoothstep(0.,1.,lifted)
	watch.update_face(g)
	var last=reach
	var action_rate=.56 if fixing else 1.24 if motion=="use" else 1.45 if motion=="door" else 1.95
	reach=maxf(0.,reach-dt*action_rate)
	if fixing and last>.52 and reach<=.52: g.play("pwrench_hit1" if motion=="wrench" else "clipinsert1",null,-12.)
	wrench.visible=motion=="wrench" and reach>0. and raise_light<=.15
	fuse.visible=motion=="fuse" and reach>.34 and raise_light<=.15
	if held_item: held_item.visible=motion=="use" and reach>0.
	var carry=smoothstep(0.,1.,raise_light)
	var progress=1.-reach
	# Reach the reader at 317 ms, then briefly hold contact.
	var contact=.46 if motion=="door" else .44 if motion in ["pick","collect","use","throw","place"] else .34
	var impulse=smoothstep(.02,contact,progress)*(1.-smoothstep(.55,1.,progress))
	g.torch.follow(dt,g.s.battery,phase,g.gait,breath,g.opt.bob)
	if g.torch.visible and g.smoking>0.:
		g.torch.rotation.x-=1.35*(1.-carry)*smoothstep(0.,.22,g.smoking)
	var stride=g.gait*g.opt.bob
	var run=smoothstep(3.,5.5,speed)
	var sprint=smoothstep(3.15,5.35,speed)*(1.-reading)*(1.-brace)*(1.-grip_weight)
	sprint*=1.-smoothstep(0.,.14,reach)*(1.-smoothstep(.84,1.,reach))
	var settle=sin(breath)*.0038+.0011*sin(2.*breath-.64)
	var bounce=(.005+.004*run)*stride*cos(phase*2.-.52)
	var dark=not g.power() or not g.s.lights[g.s.level] or (g.s.outage and abs(g.body.position.x)<2.)
	var tone=Color(g.station.accent)
	if g.outdoors():
		dark=g.climate.daylight<.22
		tone=g.cam.environment.ambient_light_color
	if dark and not g.outdoors(): tone=Color("db836c") if not g.torch.visible else Color("dfe8f5")
	key_light.light_color=key_light.light_color.lerp(tone,ease)
	key_light.light_energy=lerp(key_light.light_energy,(.16 if dark else 1.05)+.25*carry,ease)
	rim.light_energy=.18 if dark else .66
	field.ambient_light_energy=.09 if dark else .44
	cone.light_energy=.18*g.torch.light_energy/g.torch.E_MAIN
	lamp.visible=raise_light>.15
	cone.visible=g.torch.visible and lamp.visible
	var t=9.-g.smoking
	var smoking=g.smoking>0. and not holding and not bracing and reach<=0. and not g.driving() and raise_light<=0.
	smoke_weight=move_toward(smoke_weight,1. if smoking else 0.,dt*4.5)
	cigarette.visible=smoking and t>.19 and g.smoking>.12
	smoke.emitting=cigarette.visible
	exhale.emitting=smoking and t>6.45 and t<7.54
	inhale=smoothstep(4.21,5.12,t)*(1.-smoothstep(6.2,7.18,t))
	ember.material_override.albedo_color=Color("ac4621").lerp(Color("ffde80"),inhale*(.96+.04*sin(24.*t)))
	if g.driving():
		var q=g.station.polar.quad
		var eye=Vector3(0,1.56,.24)
		lens.transform=q.bike.global_transform.affine_inverse()*g.cam.global_transform
		lens.position-=eye
		lens.fov=g.cam.fov
		var grips=q.bike.global_transform.affine_inverse()*q.bars.global_transform
		for i in 2:
			var side=2*i-1
			var wrist=grips*Vector3(.42*side,.09,.145)-eye
			pose(i,wrist,grips.basis*Vector3(-.04*side,.14,-1.),grips.basis*Vector3(-side,0.,0.),.65)
		cigarette.hide()
		smoke.emitting=false
		return
	lens.transform=Transform3D.IDENTITY
	lens.fov=64
	point_weight=0.
	var goal_point=contact_target(g,props.held,fixing)
	if fixing and goal_point==null:
		wrench.hide()
		fuse.hide()
	for i in 2:
		var side=i*2-1
		var cycle=phase-.32+.1*side
		var wave=side*cos(cycle)*stride
		var swing=wave*(.029+.042*run)
		var wrist=Vector3(side*.228,-.455+settle+duck*.01,-.235)
		if i==0: wrist+=Vector3(-.012,-.024,.008)
		wrist+=Vector3(-sway.x*.58-side*swing*.34,sway.y*.48+swing*.63+bounce,-swing)
		wrist+=Vector3(-side*.054,.193,-.084)*run+lag
		wrist+=Vector3(.009*stride*sin(cycle),.014*run*wave*wave,0.)
		var forward=Vector3(-side*(.16+.18*run),-.54+.64*run+.11*wave,-.84)
		var up=Vector3(-side,.13 if i==0 else .48,.18)
		var curl=.29+.026*sin(breath+.18*side)+.25*run+.045*wave
		# The elbow leads the rising wrist. Let the knuckles follow a little
		# later, tracing a loop instead of retracing the same line on return.
		var fist=sprint*(1.-carry if i==1 else 1.)
		if i==1: fist*=1.-smoke_weight
		if fist>0.:
			var amplitude=minf(1.16,stride*1.23)
			var lift=side*cos(cycle-.08)*amplitude
			var trail=side*sin(cycle-.08)*amplitude
			var apex=side*cos(cycle-.27)*amplitude
			var pump=Vector3(side*(.239-.035*lift+.012*trail),-.267+.114*lift+.006*side,-.274-.072*lift+.028*trail)
			pump+=lag+Vector3(-sway.x*.48,settle+bounce*.55+sway.y*.42,0.)
			wrist=wrist.lerp(pump,fist)
			forward=forward.lerp(Vector3(-side*(.38+.14*apex),.22+.18*apex,-.82),fist)
			up=up.lerp(Vector3(-side*(.12+.12*trail),1.,.12),fist)
			curl=lerpf(curl,1.05,fist)
		var busy=i==action_side
		if busy and motion in ["use","drop"]:
			var a=impulse
			var using_item=motion=="use"
			wrist=wrist.lerp(Vector3(side*.073,-.085,-.244 if using_item else -.469),a)
			var arc=(2.2 if motion=="door" else 4.)*a*(1.-a)
			wrist+=Vector3(side*.038,.038,.065)*arc
			var align=smoothstep(.055,contact+.02,progress)*(1.-smoothstep(.58,.97,progress))
			forward=forward.lerp(Vector3(-side*.26,.35 if using_item else .13,-1.),align)
			curl=lerpf(curl,.04 if not using_item else .78,align)
			if using_item and held_item:
				held_item.position=wrist+Vector3(.04,-.14+.20*a,-.06)
				held_item.rotation=Vector3(.68*a,0,-.21*a)
				forward=forward.lerp(Vector3(.24,.21,-1.),a)
				up=up.lerp(Vector3(.25,1,0),a)
		var grasp=smoothstep(0.,1.,grip_weight)
		if goal_point!=null:
			point_weight=0.
			var solved=solver.apply(self,g,i,wrist,forward,up,curl,goal_point,grasp,impulse,fixing)
			wrist=solved[0]
			forward=solved[1]
			up=solved[2]
			curl=solved[3]
		elif motion=="throw" and i==pick_side:
			wrist=wrist.lerp(Vector3(side*.127,-.07,-.533),impulse)
			forward=forward.lerp(Vector3(-side*.09,.05,-1),impulse)
			curl=lerpf(curl,-.12,impulse)
		var guard=smoothstep(0.,1.,brace)
		wrist=wrist.lerp(Vector3(side*.19,-.098,-.41),guard)
		forward=forward.lerp(Vector3(-side*.33,.88,-1.),guard)
		curl=lerpf(curl,.03,guard)
		if i==1 and raise_light>0.:
			var grip=Vector3(.286-sway.x*.68,-.148+settle+swing*.18+sway.y*.4+bounce,-.438-swing*.31)+lag*.72
			grip+=Vector3(.012,-.041,.036)*run
			grip+=Vector3(-.014*wave,.018*wave,-.013*wave)*sprint
			grip+=Vector3(.051,-.055,.009)*reading
			wrist=wrist.lerp(grip,carry)
			wrist+=Vector3(.045,-.041,.049)*4.*carry*(1.-carry)
			var draw=1.-carry
			var tilt=Basis(Vector3.RIGHT,-.52*draw+swing*.6+settle+sway.y)*Basis(Vector3.UP,sway.x+.15*draw)
			var grip_up=tilt*Vector3(.54,.575,.62).normalized()
			var grip_frame=frame((tilt*Vector3(-.57,.82,-.12)).rotated(grip_up,.07),grip_up)
			var drawn=frame(forward,up).slerp(grip_frame,smoothstep(.0,.48,raise_light))
			up=drawn.y
			forward=drawn.z
		if i==1 and cigarette.visible:
			var blend=smoothstep(.2,1.25,t)*smoothstep(.13,.93,g.smoking)*smoothstep(0.,1.,smoke_weight)
			var roll=smoothstep(1.36,2.72,t)*(1.-smoothstep(2.94,4.47,t))
			var tap=smoothstep(7.36,7.58,t)-1.45*smoothstep(7.58,7.72,t)+.45*smoothstep(7.72,8.03,t)
			var arc=4.*inhale*(1.-inhale)
			var low=Vector3(.257+.03*sin(1.8*t),-.143+settle+.015*tap,-.316-.036*roll)
			low+=lag*.55+Vector3(-sway.x*.34,bounce*.65+sway.y*.32,-swing*.18)
			var lips=Vector3(.165,-.095+.28*settle,-.11)
			wrist=wrist.lerp(low.lerp(lips,inhale)+Vector3(-.027,.012,-.02)*arc,blend)
			var aim=Vector3(-.9,.18+.31*tap,-.45).lerp(Vector3(-1,.14,-.08),inhale)
			var palm=frame(aim,Vector3.UP).rotated(aim.normalized(),.91-2.04*roll-.94*inhale-.2*tap)
			var draw=frame(forward,up).slerp(palm,smoothstep(.0,.65,blend))
			up=draw.y
			forward=draw.z
			curl=.25+.65*roll+.24*inhale+.18*tap
		if i==0 and reading>0.:
			wrist=wrist.lerp(Vector3(.012,.006+settle,-.285),reading)
			var arc_scale=.36 if fixing and reach>0. else 1.
			wrist+=Vector3(-.051,.05,-.096)*4.*reading*(1.-reading)*arc_scale
			var rotate_watch=smoothstep(.12,.93,lifted)
			var read_frame=frame(forward,up).slerp(frame(Vector3(.86,-.16,-.48),Vector3(.06,-1.,.23)),rotate_watch)
			forward=read_frame.z
			up=read_frame.y
			curl=lerpf(curl,.63,reading)
		pose(i,wrist,forward,up,curl,fist)

func item_action(i):
	if held_item: held_item.queue_free()
	held_item=preload("res://item.gd").new()
	view.add_child(held_item)
	held_item.make(i)
	held_item.scale=Vector3.ONE*.56
	action("use")



func make_cigarette():
	view.add_child(cigarette)
	for part in [[.064,-.025,"e7decb"],[.019,.016,"bd7636"],[.007,-.061,"ff7524"]]:
		var tube=MeshInstance3D.new()
		cigarette.add_child(tube)
		tube.mesh=CylinderMesh.new()
		tube.mesh.height=part[0]
		tube.mesh.top_radius=.0048
		tube.mesh.bottom_radius=.0048
		tube.mesh.radial_segments=10
		tube.rotation.x=PI/2
		tube.position.z=part[1]
		tube.material_override=StandardMaterial3D.new()
		tube.material_override.albedo_color=Color(part[2])
		ember=tube
	ember.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke=CPUParticles3D.new()
	cigarette.add_child(smoke)
	smoke.emitting=false
	smoke.position=Vector3(0,0,-.066)
	smoke.amount=28
	smoke.lifetime=1.16
	smoke.direction=Vector3(.16,1.,-.18)
	smoke.initial_velocity_min=.073
	smoke.initial_velocity_max=.117
	smoke.gravity=Vector3(-.026,.045,0)
	smoke.spread=16
	smoke.mesh=QuadMesh.new()
	smoke.mesh.size=Vector2(.042,.042)
	var tex=GradientTexture2D.new()
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(.5,.5)
	tex.fill_to=Vector2(.96,.5)
	tex.gradient=Gradient.new()
	tex.gradient.colors=PackedColorArray([Color(.9,.93,1,.19),Color(.7,.76,.9,0)])
	var mat=StandardMaterial3D.new()
	mat.albedo_texture=tex
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke.mesh.material=mat
	smoke.scale_amount_min=.25
	smoke.color_ramp=Gradient.new()
	smoke.color_ramp.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	view.add_child(exhale)
	exhale.emitting=false
	exhale.position=Vector3(0,-.078,-.09)
	exhale.amount=70
	exhale.lifetime=1.35
	exhale.direction=Vector3(-.22,.14,-1.)
	exhale.initial_velocity_min=.37
	exhale.initial_velocity_max=.55
	exhale.gravity=Vector3(-.065,.16,0)
	exhale.spread=15.
	exhale.mesh=smoke.mesh
	exhale.color_ramp=Gradient.new()
	exhale.color_ramp.colors=PackedColorArray([Color(1,1,1,0),Color(1,1,1,.92),Color(1,1,1,0)])
	exhale.color_ramp.offsets=PackedFloat32Array([0.,.24,1.])
	exhale.scale_amount_curve=Curve.new()
	exhale.scale_amount_curve.max_value=5.
	exhale.scale_amount_curve.add_point(Vector2(0.,.52))
	exhale.scale_amount_curve.add_point(Vector2(1.,4.85))

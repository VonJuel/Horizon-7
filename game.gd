extends "res://simulation.gd"

var vp:SubViewport
var screen:TextureRect
var psx=preload("res://psx_fx.gd").new()
var ray:RayCast3D
var capsule:CapsuleShape3D
var walking=0.
var gait=0.
var step_index=0
var tracks=preload("res://snow_tracks.gd").new()
var target
var amb
var music
var motor
var sounds={}
var cooldown=0.
var was_menu=true
var ticker=0.
var testing=false
var dev=preload("res://dev_console.gd").new()
var debug_request=""
var arms
var elevator=preload("res://elevator.gd").new(self)
var cleanup=preload("res://sanitation.gd").new(self)
var smoking=0.
var cold_warning=0.
var seated=0.

func _ready():
	testing="--test" in OS.get_cmdline_user_args()
	if testing: save_prefix="user://test_" if OS.has_feature("template") else "res://.godot/test_"
	if FileAccess.file_exists(save_prefix+"prefs"):
		var prefs=FileAccess.open(save_prefix+"prefs",FileAccess.READ).get_var()
		if prefs is Dictionary: opt.merge(prefs,true)
		opt.erase("industrial")
	reset()
	screen=TextureRect.new()
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	screen.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	screen.material=ShaderMaterial.new()
	screen.material.shader=preload("res://screen.gdshader")
	vp=SubViewport.new()
	# 16-bit spotlight depth produces diagonal bands on distant walls.
	vp.positional_shadow_atlas_16_bits=false
	vp.audio_listener_enable_3d=true
	add_child(vp)
	vp.add_child(tracks)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	screen.texture=vp.get_texture()
	apply_options()
	get_viewport().size_changed.connect(apply_options)
	body=CharacterBody3D.new()
	vp.add_child(body)
	var shape=CollisionShape3D.new()
	body.add_child(shape)
	capsule=CapsuleShape3D.new()
	capsule.radius=.31
	capsule.height=1.8
	shape.shape=capsule
	shape.position.y=.9
	cam=Camera3D.new()
	body.add_child(cam)
	cam.near=.09
	cam.far=55
	cam.current=true
	arms=preload("res://arms.gd").new()
	add_child(arms)
	arms.setup()
	cam.doppler_tracking=Camera3D.DOPPLER_TRACKING_DISABLED
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("11191a")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("aabbbb")
	env.ambient_light_energy=.27
	env.fog_enabled=true
	env.fog_light_color=Color("192323")
	env.fog_density=.026
	cam.environment=env
	torch=preload("res://handheld_light.gd").new()
	cam.add_child(torch)
	torch.hide()
	ray=RayCast3D.new()
	cam.add_child(ray)
	ray.add_exception(body)
	ray.collision_mask=3
	ray.target_position=Vector3(0,0,-3.15)
	ui=preload("res://interface.gd").new()
	add_child(ui)
	ui.setup(self)
	add_child(dev)
	dev.setup(self)
	for key in ["step","steel","door","hum","click","quake","breath"]:
		sounds[key]=synth(key)
	sounds.hum.loop_end=sounds.hum.mix_rate
	sounds.hum.loop_mode=AudioStreamWAV.LOOP_FORWARD
	for id in ["machine_on","machine_off","main_elevator_stop","tuner_blip1"]:
		sounds[id]=load("res://assets/industrial/"+id+".wav")
	for id in ["metal1","metal3","metal4","metal7","wood1","wood2","wood3","concrete1","concrete2","pushbox1","pushbox2","pushbox3","bustceiling","bigrumble","bell1_alt","main_elevator_catch","doors_shut","spark3","grab_rope","weapondrop1","clipinsert1","ammopickup2","pwrench_miss1","pwrench_hit1","broken_tram2"]:
		sounds[id]=load("res://assets/industrial/"+id+".wav")
	for i in range(1,5):
		for surface in ["step","tile"]:
			var id=surface+str(i)
			sounds[id]=load("res://assets/industrial/pl_"+id+".wav")
	sounds.ok=load("res://assets/confirmation_signal_smx_1.ogg")
	sounds.alert=load("res://assets/warning_signal_smx_1.ogg")
	amb=loop_audio(load("res://assets/pressure_mp_emh_1.wav"),-30)
	music=loop_audio(load("res://assets/super_retro_game_ost_1_dirty.ogg"),-17)
	music.stop()
	incidents.setup()
	echoes.setup()
	atmosphere.setup()
	for i in range(1,5): sounds["snow"+str(i)]=load("res://assets/industrial/pl_snow%d.wav"%i)
	sounds.polar_wind=wind_track()
	title()
	if testing: run_tests()

func apply_options():
	vp.size=[Vector2i(320,240),Vector2i(426,240),Vector2i(640,360),Vector2i(854,480),Vector2i(get_window().size)][opt.res]
	screen.material.set_shader_parameter("effects",opt.fx)
	echoes.apply_volume()
	AudioServer.set_bus_volume_db(0,linear_to_db(opt.volume))
	if cam and not was_menu: cam.fov=opt.fov
	if arms: arms.view.msaa_3d=Viewport.MSAA_2X if opt.aa else Viewport.MSAA_DISABLED
	screen.material.set_shader_parameter("brightness",opt.brightness)
	vp.msaa_3d=Viewport.MSAA_2X if opt.aa else Viewport.MSAA_DISABLED

func synth(key):
	var wav=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=22050
	var data=PackedByteArray()
	var length={"step":.22,"steel":.26,"door":.98,"click":.08,"quake":4.,"hum":1.,"breath":.65}[key]
	var n=int(22050*length)
	data.resize(n*2)
	var noise=0.
	for i in n:
		var t=i/22050.
		noise=lerp(noise,randf_range(-1.,1.),.21)
		var v=0.
		match key:
			"step","steel": v=(sin(t*420)+noise*2.5+(.3*sin(3211*t) if key=="steel" else 0.))*exp(-21*t)
			"door": v=(noise+.32*sin(400*t+18*sin(4*t)))*sin(PI*t/length)+sin(t*490)*exp(-28*abs(t-.9))
			"hum": v=.38*sin(TAU*50*t)+.19*sin(TAU*102*t)+.08*noise
			"click": v=(noise+sin(3800*t))*exp(-55*t)
			"quake": v=(noise+sin(190*t)+.7*sin(237*t))*sin(PI*t/4.)
			"breath": v=noise*sin(PI*t/length)
		data.encode_s16(i*2,clampi(int(v*13500),-32760,32760))
	wav.data=data
	return wav

func loop_audio(stream,db):
	var player=AudioStreamPlayer.new()
	add_child(player)
	player.stream=stream
	player.volume_db=db
	player.finished.connect(player.play)
	player.play()
	return player

func play(key,pos=null,db=-9.):
	var a
	if pos==null: a=AudioStreamPlayer.new()
	else: a=AudioStreamPlayer3D.new()
	vp.add_child(a)
	if pos!=null:
		a.position=pos
		a.max_distance=26.
	a.stream=sounds[key]
	a.volume_db=db
	a.finished.connect(a.queue_free)
	a.play()
	return a

func build(floor_id,in_transit=false):
	gait=0.
	walking=0.
	arms.clear_aim()
	mind.clear()
	echoes.stop()
	if not in_transit: elevator.reset()
	body.collision_layer=1
	body.collision_mask=1
	seat=null
	seated=0.
	target=null
	if station:
		vp.remove_child(station)
		station.queue_free()
	s.level=floor_id
	tracks.visible=floor_id==4
	climate.sample(s,ops.data)
	if s.lights.size()<5: s.lights.append(true)
	cam.environment.fog_enabled=true
	cam.environment.background_mode=Environment.BG_COLOR
	cam.environment.fog_sky_affect=1.
	cam.environment.fog_mode=Environment.FOG_MODE_EXPONENTIAL
	cam.environment.fog_density=.026
	cam.environment.ambient_light_color=Color("aabbbb")
	cam.far=55
	smoking=0.
	cold_warning=0.
	arms.reach=0.
	arms.checking=false
	arms.lifted=0.
	arms.brace=0.
	arms.grip_weight=0.

	station=STATION.new()
	vp.add_child(station)
	station.build(self)
	motor=AudioStreamPlayer3D.new()
	station.add_child(motor)
	motor.position=Vector3(1,2,-7)
	motor.stream=sounds.hum
	motor.volume_db=-22.
	motor.play()
	body.velocity=Vector3.ZERO
	if in_transit: return
	body.position=Vector3(0,.04,4.25)
	body.rotation=Vector3.ZERO
	cam.position=Vector3.UP*1.6
	cam.rotation=Vector3.ZERO
	cam.fov=opt.fov

func title():
	was_menu=true
	intro=0.
	torch.hide()
	music.stop()
	reset()
	build(1)
	body.position=Vector3(-7.42,0,-6.16)
	body.rotation.y=-.095
	cam.position.y=1.39
	cam.rotation.x=-.15
	cam.fov=56
	ui.open("title")

func toggle_tutorial():
	tutorial=not tutorial
	ui.open("")
	notify("Обучение включено   /   Время остановлено" if tutorial else "Свободная смена   /   Время идёт")

func start(learn=false):
	reset()
	tracks.clear()
	tutorial=learn
	torch.hide()
	was_menu=false
	build(0)
	intro=10.
	station.finish.sync_audio()
	ui.open("")
	play("quake",null,-16)
	notify("1998   /   НИИ прикладной геофизики     •     Спуск")

func restore(slot):
	var data=read_slot(slot)
	if not data: return notify("Нет исправного сохранения")
	s=data.state
	tracks.clear()
	tutorial=data.get("tutorial",false)
	incidents.reset()
	ops.reset(data.get("operations",{}))
	atmosphere.reset()
	if not power():
		s.vent=false
		s.online=false
		s.sensor=false
	rumble=0.
	if s.order>=0:
		ops.order(s.order)
		s.order=-1
	rng.state=data.rng
	was_menu=false
	intro=0.
	music.stop()
	build(s.level)
	body.position=station.free_position(data.p,capsule.radius)
	body.rotation.y=data.yaw
	cam.rotation.x=data.pitch
	torch.visible=data.flash
	if data.get("driving",false) and station.polar: station.polar.quad.seat()
	selected=data.selected
	ui.open("")
	notify("Смена восстановлена" if power() else "Нет питания   /   F — фонарь. У пульта лифта спуститесь или поднимитесь к C05")

func _input(e):
	if dev.opened: return
	if not ui: return
	if ui.page=="inspect" and e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		ui.preview.rotate_y(e.relative.x*.012)
		ui.preview.rotate_object_local(Vector3.RIGHT,e.relative.y*.012)
	if e is InputEventMouseMotion and not testing and ui.page=="" and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		if station.props.held and Input.is_physical_key_pressed(KEY_R):
			station.props.rotate_held(e.relative)
			return
		if driving():
			var q=station.polar.quad
			q.look=(q.look-e.relative*opt.sens).clamp(Vector2(-1.6,-.72),Vector2(1.6,.78))
			return
		arms.mouse(e.relative)
		body.rotate_y(-e.relative.x*opt.sens)
		cam.rotation.x=clamp(cam.rotation.x-e.relative.y*opt.sens,-1.47,1.47)
	if elevator.active and ui.page=="" and not (e is InputEventKey and e.physical_keycode in [KEY_ESCAPE,KEY_F]): return
	if e is InputEventKey and e.pressed and not e.echo:
		var k=e.physical_keycode
		if k==KEY_F1 and ui.page in ["","pause"]:
			toggle_tutorial()
			return
		if ui.page!="":
			if k==KEY_ESCAPE or (k==KEY_TAB and ui.page=="bag") or (k==KEY_M and ui.page=="map"): ui.back()
			elif ui.page in ["rpg","arcade"]: ui.adventure.key(k)
			elif ui.page in ["bag","store"] and k>=KEY_1 and k<=KEY_5: ui.select_item(k-KEY_1)
			return
		if k==KEY_ESCAPE:
			ui.open("pause")
			return
		if intro>0:
			if k==KEY_E: intro=.01
			return
		if k==KEY_T:
			if driving(): return notify("Чтобы посмотреть часы, сойдите с квадроцикла")
			if station.props.held or smoking>0. or arms.reach>0.: return notify("Руки заняты")
			arms.checking=not arms.checking
			return
		if s.level==4 and k==KEY_N:
			ops.data.navigation=(ops.data.navigation+1)%3
			notify(["Навигация   /   Полевые приборы","Навигация   /   Свободный поиск","Навигация   /   Ворота станции"][ops.data.navigation])
			return
		if driving() and k not in [KEY_M,KEY_J,KEY_F5,KEY_F9]:
			if k==KEY_E: station.polar.quad.leave()
			return
		if seat and k in [KEY_SPACE,KEY_G,KEY_W,KEY_S,KEY_A,KEY_D,KEY_Q]:
			stand_up()
			return
		var props=station.props
		if props.held and k in [KEY_E,KEY_G,KEY_R,KEY_Q]:
			if k!=KEY_R: props.release()
			return
		match k:
			KEY_C: smoke_break()
			KEY_G:
				if is_instance_valid(target) and target.get_meta("action","")=="packing":
					ui.parcel.insert(self)
				elif is_instance_valid(target) and target is RigidBody3D: props.grab(target)
				else: notify("G   Наведитесь на свободный предмет")
			KEY_E,KEY_R:
				if k==KEY_R and is_instance_valid(target) and target.get_meta("action","")=="quad":
					station.polar.quad.refuel()
				else: interact()
			KEY_F:
				torch.visible=not torch.visible and s.battery>0
				play("click")
				notify("Фонарь   %d%%"%s.battery)
			KEY_M: ui.open("map")
			KEY_J: ui.open("journal")
			KEY_TAB: ui.open("bag")
			KEY_F5: save_slot("quick")
			KEY_F9: restore("quick")
			KEY_Q: discard()
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:
				selected=k-KEY_1
				notify(ITEMS[selected]+"   × "+str(s.bag[selected]))
	if e is InputEventMouseButton and e.pressed and ui.page=="" and intro<=0 and not driving():
		var props=station.props
		if props.held:
			match e.button_index:
				MOUSE_BUTTON_LEFT: props.release(true)
				MOUSE_BUTTON_RIGHT: props.release()
				MOUSE_BUTTON_WHEEL_UP: props.range_m=minf(2.84,props.range_m+.15)
				MOUSE_BUTTON_WHEEL_DOWN: props.range_m=maxf(props.minimum(),props.range_m-.15)
			return
		if e.button_index==1:
			if selected<4 and s.bag[selected]>0: arms.item_action(selected)
			use(selected)
		if e.button_index==2: ui.open("inspect")

func discard():
	if s.bag[selected]<=0: return notify("Слот пуст")
	var p=body.position
	var end=p-body.basis.z*.86
	var space=body.get_world_3d().direct_space_state
	var check=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.3,end+Vector3.UP*.3,1,[body.get_rid()])
	if space.intersect_ray(check).is_empty(): p=end
	var item=[s.level,p.x,p.z,ITEMS[selected]]
	arms.action("drop")
	s.drops.append(item)
	s.bag[selected]-=1
	var dropped=station.drop(item)
	dropped.position.y=cam.position.y*.74
	dropped.linear_velocity=-cam.global_basis.z*1.4
	play("weapondrop1",null,-17.)

func stand_up():
	if not is_instance_valid(seat): return
	seat.freeze=false
	body.remove_collision_exception_with(seat)
	seat.remove_collision_exception_with(body)
	seat=null
	body.position=station.free_position(standing,capsule.radius)
	play("pushbox1",null,-23.)

func sit(b):
	if b.basis.y.y<.81 or b.position.y>1.1: return notify("Поставьте кресло на пол")
	if b.position.distance_to(body.position)>2.25: return notify("Подойдите к креслу")
	standing=body.position
	seat=b
	seat.freeze=true
	seat.linear_velocity=Vector3.ZERO
	seat.angular_velocity=Vector3.ZERO
	body.add_collision_exception_with(b)
	b.add_collision_exception_with(body)
	body.velocity=Vector3.ZERO
	play("pushbox2",null,-21.)
	notify("Вы сидите   /   Пробел или движение — встать")

func interact():
	if seat and (not is_instance_valid(target) or target==seat):
		stand_up()
		return
	if not is_instance_valid(target) or cooldown>0: return
	var a=target.get_meta("action")
	var parts=a.split("/")
	if not power() and life.requires_power(parts[0]): return notify("Нет питания   /   К шахте, затем по лестнице в C05")
	if parts[0]=="expedition":
		station.polar.forest.read_note(int(parts[1]))
		return
	if a=="wind":
		return notify("Анемометр   /   %.1f м/с"%climate.wind)
	if a=="quad":
		station.polar.quad.seat()
		return
	if parts[0]=="field_filter":
		if station.polar.quad.bike.position.distance_to(target.position)>18.:
			return notify("Нужен комплект с квадроцикла. Припаркуйтесь в радиусе 18 м.")
	if a=="seat":
		if seat: stand_up()
		else: sit(target)
		return
	if a=="move":
		if seat: return stand_up()
		station.props.grab(target)
		return
	var point=target.global_position
	if parts[0]=="door" and station.readers.has(parts[1]):
		point=station.reader_contact(parts[1],cam.global_position)
	elif ray.is_colliding() and ray.get_collider()==target:
		point=ray.get_collision_point()
	if target.has_meta("hand_contact"):
		var contact=target.to_global(target.get_meta("hand_contact"))
		if cam.is_position_in_frustum(contact): point=contact
	arms.aim_at(point,target if target is RigidBody3D else null)
	arms.action(parts[0])
	cooldown=.25
	if parts[0]!="door": play("click")
	if parts[0] in ["lift","pc","case","well","store","eat","bed","archive","grid","gen","pump","vent","receiving","shift_cache"]:
		var current=target
		await get_tree().create_timer(.19).timeout
		if ui.page!="" or not is_instance_valid(current) or current.position.distance_to(body.position)>4.2: return
	match parts[0]:
		"packing","outbox": ui.parcel.interact(ui,a)
		"shift_cache":
			if ops.data.case_stage==0:
				ops.data.case_stage=1
				s.history.append(clock_text()+"   Чужая смена • Журнал Серова скопирован")
				station.polar.cache.echo_pending=true
			ui.open("shift_copy")
		"litter": cleanup.collect(target)
		"bin": cleanup.empty()
		"door":
			var key=parts[1]
			if key=="airlock" and not s.doors.get(key,false) and body.position.z> -4. and ops.data.outfit!=3:
				ui.open("cold")
				return
			var reader=target
			cooldown=.34
			await get_tree().create_timer(.317,false).timeout
			if ui.page!="" or not is_instance_valid(reader) or not reader.is_inside_tree(): return
			if body.position.distance_to(reader.position)>4.2: return
			play("click")
			if s.doors.get(key,false) and abs((reader.to_local(body.position)).z)<.55: return notify("Отойдите от створок")
			s.doors[key]=not s.doors.get(key,false)
			station.set_door(key)
			if s.doors[key]: mind.door_opened(key)
			cooldown=.60
			play("door" if power() else "pwrench_hit1",reader.position)
		"mast": ui.open("mast")
		"field_filter": ui.open("field_filter")
		"scan":
			ui.index=int(parts[1])
			ui.open("scanner")
		"wardrobe": ui.open("wardrobe")
		"server": ui.open("server")
		"receiving":
			if station.dock.ready_to_open():
				var room=station
				station.dock.open_crate()
				cooldown=.59
				await get_tree().create_timer(.41).timeout
				if room==station and ui.page=="": ui.open(a)
		"lift","store","eat","archive","bed","grid","gen","vent","pump":
			if a=="archive": ops.mark("archive")
			ui.open(a)
		"case":
			s.unpacked=true
			ui.open("case")
		"pick":
			# Keep the physical object visible until the hand reaches it.
			var pickup=target
			await get_tree().create_timer(.22,false).timeout
			if ui.page!="" or not is_instance_valid(pickup) or not pickup.is_inside_tree() or pickup.is_queued_for_deletion(): return
			if station.props.held or arms.motion!="pick" or cam.global_position.distance_to(pickup.global_position)>3.55: return
			var item=pickup.get_meta("item")
			if not s.drops.has(item): return
			if acquire(ITEMS.find(item[3])):
				s.drops.erase(item)
				play("ammopickup2",null,-14.)
				station.props.bodies.erase(pickup.get_meta("key"))
				pickup.queue_free()
				if target==pickup: target=null
		"pc":
			if power():
				play("tuner_blip1",null,-14.)
				ui.open("pc")
			else: notify("Нет питания • C01 / C05")
		"radio":
			if music.playing: music.stop()
			elif power(): music.play()
		"heal":
			life.treat(true)
		"disk":
			if s.stock[6] and acquire(6):
				s.stock[6]-=1
				notify("Дискета получена")
			else: notify("Проверьте рюкзак и склад")
		"well":
			ui.index=int(parts[1])
			ui.open("well")

func footstep():
	var key="steel"
	if outdoors() and tracks.on_snow(body.position):
		key="snow"+str(step_index+1)
		if body.is_on_floor() and absf(body.position.y)<.08:
			tracks.step(body.position,body.rotation.y,-1. if step_index%2==0 else 1.)
	elif s.level<=1:
		key=("tile" if s.level==0 else "step")+str([1,3,2,4][step_index])
	step_index=(step_index+1)%4
	play(key,null,-14 if s.level>1 else -10).pitch_scale=randf_range(.97,1.03)

func _physics_process(dt):
	station.props.tick(dt)
	cleanup.tick()
	if debug_request!="":
		mind.preview_vision(debug_request)
		debug_request=""
	mind.watch(dt)
	if elevator.active:
		target=null
		cam.position.y=lerpf(cam.position.y,1.62+elevator.heave,1.-exp(-dt*22.))
		return
	if ui.page!="":
		if station.props.held: station.props.release(false,true)
		return
	if driving():
		var gas=int(Input.is_physical_key_pressed(KEY_W))-int(Input.is_physical_key_pressed(KEY_S))
		var turn=int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A))
		station.polar.quad.drive(dt,gas,turn,Input.is_physical_key_pressed(KEY_SPACE))
		return
	var axis=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).normalized()
	var crouch=Input.is_physical_key_pressed(KEY_CTRL)
	var sprint=Input.is_key_pressed(KEY_SHIFT) and not crouch and s.run>1 and axis.length()>0
	var speed=1.5 if crouch else (5.6 if sprint else 3.1)
	if station.props.held: speed*=clampf(1.-station.props.held.mass*.012,.38,.96)
	if s.energy<18: speed*=.7
	speed*=life.mobility()
	if outdoors(): speed*=clampf(.98-(36.6-s.heat)*.16,.48,.98)
	if s.level==3: speed*=1.-s.water*.68
	var fatigue=1. if tutorial else 1.+.55*mind.strain()
	s.run=clamp(s.run+dt*(-8.*fatigue/life.mobility() if sprint else 5.*life.mobility()/fatigue),0,100)
	var direction=body.basis*Vector3(axis.x,0,axis.y)*speed
	body.velocity=body.velocity.move_toward(direction,dt*17)
	body.velocity.y=-2
	seated=move_toward(seated,1. if seat else 0.,dt*2.7)
	if seat:
		seat.freeze=true
		body.position=standing.lerp(Vector3(seat.position.x,standing.y,seat.position.z),smoothstep(0.,1.,seated))
		body.velocity=Vector3.ZERO
		s.stress=maxf(0.,s.stress-dt*.55)
	else:
		body.move_and_slide()
		station.props.push()
	capsule.height=move_toward(capsule.height,1.22 if crouch else 1.8,dt*3)
	body.get_child(0).position.y=capsule.height/2
	# One full stride per turn. Footfalls and hand swing share ground contact.
	var delta_pos=Vector3.ZERO if seat else body.get_position_delta()
	var distance=Vector2(delta_pos.x,delta_pos.z).length()
	var pace=distance/maxf(dt,.001)
	var running=smoothstep(3.1,5.6,pace)
	gait=lerpf(gait,smoothstep(.1,2.8,pace),1.-exp(-dt*12.))
	var stride=lerpf(.77,1.23,smoothstep(1.,3.1,pace))+.38*running
	var previous_half=int(walking/PI)
	walking=fposmod(walking+minf(distance,.22)*PI/stride,TAU)
	if int(walking/PI)!=previous_half and pace>.5: footstep()
	var amp=gait*opt.bob
	var tremor=0. if tutorial else smoothstep(0.,4.,ops.data.quake)
	var head_height=lerpf(capsule.height-.18,1.19,smoothstep(0.,1.,seated))
	var rise=-cos(2.*walking)*(.014+.009*running)+.002*sin(4.*walking)
	cam.position.y=head_height+rise*amp+randf_range(-.009,.009)*rumble
	cam.position.x=tremor*.035*sin(ops.phase*27.)+(.009+.005*running)*sin(walking)*amp
	cam.rotation.z=tremor*(.022*sin(ops.phase*21.)+.014*sin(ops.phase*12.3))
	ray.force_raycast_update()
	target=ray.get_collider()
	if target and not target.has_meta("action"): target=null

func _process(dt):
	incidents.animate(ui,dt)
	cooldown-=dt
	notice_time-=dt
	rumble=max(0.,rumble-dt)
	motor.stream_paused=s.level==4 or not power() or not s.vent
	if not power(): music.stop()
	var dark=not power() or not s.lights[s.level] or (s.outage and abs(body.position.x)<2.)
	var env=cam.environment
	if s.level!=4:
		var ambiance=(.027 if power() else .014) if dark else [.21,.199,.188,.163][s.level]
		env.ambient_light_energy=lerp(env.ambient_light_energy,ambiance,1.-exp(-dt*5.))
		env.fog_light_color=env.fog_light_color.lerp(Color("04070c" if dark else "1b282c"),1.-exp(-dt*4.))
	if ui.page=="" or ui.page in ui.live or ui.page in ["well","belt","isolate","mast"]:
		cam.fov=move_toward(cam.fov,49. if ui.page in ui.live else opt.fov,dt*76)
		if intro>0:
			intro-=dt
			if intro<=2. and intro+dt>2.:
				station.finish.sync_audio()
				play("main_elevator_stop",null,-15.)
			if intro<3.5: notify("Горизонт-7   /   −3200 м     •     +14 °C     •     Сотрудников на станции… один.")
			if intro<=0:
				station.finish.sync_audio()
				s.doors.lift=true
				station.set_door("lift")
				play("door")
				if tutorial: notice_time=0.
				else: notify("A01   Первая дверь слева. Оставьте вещи на столе.     J   Журнал")
		else:
			var last=s.history.size()
			simulate(dt)
			personal_tick(dt)
			tracks.tick(dt,climate.snow,climate.storm)
			if not tutorial: life.symptoms(dt)
			if s.history.size()!=last and ops.data.alarm<=0: play("quake" if rumble>0 else "alert",body.position+Vector3(1,0,-4))
			if s.hp<=0: ui.open("dead")
			elif life.requires_power(ui.page) and not power(): ui.open("")
			ticker-=dt
			if ticker<0:
				ticker=2.
				if s.run<30 or s.air<35: play("breath")
				if notice_time<0 and min(s.food,s.drink,s.air,s.energy)<20: notify("Критическое состояние   /   J")
	if ui.page=="": elevator.tick(dt)
	echoes.tick(dt)
	amb.stream_paused=not was_menu
	atmosphere.tick(dt)
	var sealed=body.position.z>2. and body.position.z<6. and absf(body.position.x)<1.96 and not s.doors.get("lift",false)
	var in_shaft=elevator.active and elevator.elapsed>=elevator.GATE and sealed
	station.isolate_car(in_shaft)
	if s.level==4: env.background_mode=Environment.BG_COLOR if in_shaft else Environment.BG_SKY
	env.fog_enabled=not sealed
	if sealed:
		env.ambient_light_color=Color("aabbbb")
		env.ambient_light_energy=.19 if power() else .026
	var bracing=ui.page=="" and (rumble>.5 or (intro>0 and intro<2.5))
	if driving(): arms.checking=false
	arms.animate(self,dt,bracing)
	mind.radio.tick(self,dt)
	psx.update(self,dt)
	ui.parcel.tick(ui,dt)
	ui.update_hud()


func capture_frame(id):
	await get_tree().process_frame
	await get_tree().process_frame
	if DisplayServer.get_name()!="headless" and not OS.has_feature("template"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.godot/"+id+".png")

# Recreate the C06 turn. Looking toward the lift from a fixed spawn point
# misses the shadow fading bug, so render the approach before sampling.
func test_corridor():
	if DisplayServer.get_name()=="headless":
		print("C06 skipped: no renderer")
		return true
	set_physics_process(false)
	s.outage=false
	s.grid=true
	s.lights[2]=true
	s.event=99999.
	build(2)
	body.position.y=.01
	cam.rotation.x=-.024
	cam.fov=76.
	notice_time=0.
	var clear_color=cam.environment.background_color.to_rgba32()
	var longest=0
	var samples=0
	for frame in 270:
		if frame<140:
			body.position.z=3.-frame*.228
		elif frame<175:
			body.rotation.y=(frame-140)*PI/35.
		else:
			body.rotation.y=PI+.025*sin(frame*.081)
			body.position.z=-28.92+(frame-175)*.222
		await RenderingServer.frame_post_draw
		if frame<175 or frame%5!=0: continue
		var img=vp.get_texture().get_image()
		var gap=0
		var px=roundi(img.get_width()*.506)
		for y in range(45,128):
			var py=roundi(img.get_height()*(.5+y/720.))
			gap=gap+1 if img.get_pixel(px,py).to_rgba32()==clear_color else 0
			longest=maxi(longest,gap)
		samples+=1
		if frame==180 and not OS.has_feature("template"):
			get_viewport().get_texture().get_image().save_png("res://.godot/c06_return.png")
	print("C06 return: ",samples," samples, longest background gap ",longest)
	return longest<6

# Check both the simulation and the rendered floor. A fully opaque black
# flood used to cover the whole tunnel as soon as the water reached 6 cm.
func test_flood():
	var old_h=s.water
	var old_pump=s.pump
	var old_cam=cam.rotation.x
	var origin=body.position
	var ok=true
	body.position=Vector3(0,.01,-41.63)
	cam.rotation.x=-.052
	s.pump=false
	var dry=0.
	for h in [0.,.16,.47]:
		s.water=h
		station.set_water(h)
		ok=ok and station.water.visible==(h>.003)
		await capture_frame("water_%02d"%int(h*100))
		if DisplayServer.get_name()=="headless": continue
		await RenderingServer.frame_post_draw
		var img=vp.get_texture().get_image()
		var light_sum=0.
		for y in range(60,83,2):
			for x in range(41,60,2):
				light_sum+=img.get_pixel(int(img.get_width()*x*.01),int(img.get_height()*y*.01)).get_luminance()
		if h==0.: dry=light_sum
		ok=ok and light_sum>maxf(1.,dry*.26)
	s.pump=old_pump
	s.water=old_h
	station.set_water(old_h)
	cam.rotation.x=old_cam
	body.position=origin
	print("Flood surface ",ok)
	return ok

func run_tests():
	await capture_frame("menu")
	var tutorial_ok=await preload("res://tutorial_test.gd").new().run(self)
	start()
	intro=.01
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().create_timer(1.1).timeout
	await capture_frame("entry")
	arms.item_action(0)
	await get_tree().create_timer(.34).timeout
	await capture_frame("drink")
	await get_tree().create_timer(.52).timeout
	rumble=3.8
	await get_tree().create_timer(.32).timeout
	await capture_frame("brace")
	rumble=0.
	await get_tree().create_timer(.36).timeout
	print("lift ",s.doors)
	body.position=Vector3(0,.02,-4)
	body.rotation.y=PI/2
	await get_tree().physics_frame
	await get_tree().physics_frame
	print("Door target: ",target.get_meta("title") if target else "MISS")
	await capture_frame("room")
	interact()
	await get_tree().create_timer(.21).timeout
	await capture_frame("reach")
	await get_tree().create_timer(.92).timeout
	print("door ",s.doors," grounded ",body.is_on_floor())
	var can_enter=not body.test_move(body.transform,Vector3(-4,0,0))
	print("A01 clear ",can_enter)
	body.position=Vector3(-4,.02,-6.72)
	body.rotation.y=0
	cam.rotation.x=-.31
	await get_tree().physics_frame
	await get_tree().physics_frame
	print("case hit ",target.get_meta("title") if target else "MISS")
	interact()
	await get_tree().create_timer(.26).timeout
	await capture_frame("file")
	print("unpacked ",s.unpacked)
	for p in ["pause","load","save","map","journal","inspect","bag","credits","settings","case","eat","lift","store","dead","archive"]:
		ui.open(p)
		if p in ["inspect","bag","journal","pause","map","settings","store"]: await capture_frame(p)
	ui.travel(1)
	ui.open("mail")
	print("fault ",s.failure)
	ui.travel(2)
	ui.open("store")
	ui.transfer(4,1)
	ui.open("grid")
	ui.repair("grid")
	print("repaired ",s.grid and not s.failure)
	ui.travel(3)
	body.position=Vector3(0,.02,-38)
	await get_tree().create_timer(.35).timeout
	await capture_frame("tunnel")
	var water_ok=await test_flood()
	s.outage=true
	station.refresh()
	await get_tree().create_timer(.6).timeout
	await capture_frame("dark")
	torch.show()
	await get_tree().create_timer(.45).timeout
	await capture_frame("beam")
	arms.animate(self,.015,false)
	var rig_ok=arms.visible and arms.lamp.visible and arms.skeleton.get_bone_count()==47 and arms.skeleton.find_bone("Index.3.R_end")>=0 and arms.skeleton.find_bone("Thumb.3.L_end")>=0
	var fingers=arms.joints[1].fingers
	var index_tip=arms.rig*arms.skeleton.get_bone_global_pose(fingers[0][2]).origin
	var pinky_tip=arms.rig*arms.skeleton.get_bone_global_pose(fingers[3][2]).origin
	rig_ok=rig_ok and arms.lamp.to_local(index_tip).z>arms.lamp.to_local(pinky_tip).z and arms.lamp.basis.z.z>.3
	print("Hands / reverse flashlight grip ",rig_ok)
	ui.open("bag")
	ui.select_item(4)
	var slot_ok=selected==4 and is_instance_valid(ui.preview)
	for item_id in ITEMS.size():
		ui.select_item(item_id)
		slot_ok=slot_ok and is_instance_valid(ui.preview)
		await capture_frame("gear"+str(item_id))
	ui.open("map")
	ui.map_floor(2)
	var map_ok=ui.section==2 and s.level==3
	print("Inventory and map ",slot_ok and map_ok)
	ui.open("")
	selected=0
	torch.hide()
	s.outage=false
	station.refresh()
	for i in 2:
		ui.index=i
		ui.open("well")
		ui.calibrate(-s.offset[i])
		ui.measure()
	ui.travel(2)
	for p in ["pump"]:
		ui.open(p)
		ui.repair(p)
		ui.repair(p)
	ui.travel(1)
	for p in ui.live:
		ui.open(p)
		if p in ["cctv","pc"]: await capture_frame(p)
	ui.open("scope")
	ui.parcel.start(ui)
	ui.parcel.tick(ui,5.)
	await capture_frame("scope")
	ui.parcel.confirm(ui,s.origin)
	if s.sent: push_error("Premature report")
	ui.open("field_filter")
	for i in 3: ui.service_filter()
	for i in 2:
		ui.index=i
		ui.open("scanner")
		ui.log_scan()
	ui.open("")
	ui.travel(0)
	ui.parcel.insert(self)
	ui.parcel.interact(ui,"packing")
	ui.parcel.sign_sheet(ui)
	for i in 2: ui.parcel.interact(ui,"packing")
	ui.parcel.interact(ui,"outbox")
	print("report ",s.reports," wells ",s.wells," trace ",s.files[0].data.size()," ok ",s.files[0].ok)
	discard()
	save_slot("quick")
	save_slot("quick")
	restore("quick.bak")
	print("restore ",s.score," drops ",s.drops," backup ",read_slot("quick.bak")!=null)
	ui.travel(0)
	ui.open("eat")
	ui.meal(1)
	ui.open("bed")
	ui.sleep_day()
	restore("auto")
	print("TEST DONE day ",s.day," history ",s.previous)
	var saved_pos=body.position
	var saved_floor=s.level
	var finish_ok=true
	if s.level!=0: build(0)
	body.position=Vector3(-1.14,.02,3.13)
	body.rotation.y=PI
	cam.rotation.x=-.58
	cooldown=0.
	await get_tree().physics_frame
	await get_tree().physics_frame
	interact()
	await get_tree().create_timer(.27).timeout
	finish_ok=ui.page=="store"
	print("Lift case opens ",finish_ok)
	ui.open("")
	body.rotation.y=0.
	cam.rotation.x=0.
	s.outage=false
	station.refresh()
	arms.raise_light=0.
	for point in [[0,Vector3(0,.02,2.61),PI-.27,"freightlift"],[0,Vector3(0,.02,.69),0.,"foyer"],[0,Vector3(5.13,.02,-28.8),-.14,"cases"],[0,Vector3(5.35,.02,-3.32),-.11,"canteen"],[0,Vector3(-4.17,.02,-4.4),.28,"quarters"],[0,Vector3(3.1,.02,-25.2),-.5,"cargo"],[1,Vector3(0,.02,.5),0.,"science"],[1,Vector3(-6.3,.02,-5.28),-.16,"geos"],[1,Vector3(-5.85,.02,-12.5),.35,"archive"],[2,Vector3(0,.02,.5),0.,"services"],[2,Vector3(-6,.02,-4.2),-.1,"power"],[2,Vector3(5.55,.02,-28.6),-.1,"orange"],[3,Vector3(-6.1,.02,-4.28),.03,"wellroom"],[3,Vector3(0,.02,.5),0.,"mine"]]:
		if s.level!=point[0]: build(point[0])
		body.position=point[1]
		body.rotation.y=point[2]
		cam.rotation.x=-.316 if point[3] in ["cases","freightlift","orange"] else -.115
		notice_time=0.
		await capture_frame(point[3])
	var cleared=0
	var sign_count=0
	var total_cases=0
	var checked_cases=0
	var checked_devices=0
	var total_devices=0
	for f in 4:
		build(f)
		sign_count+=station.signs.size()
		finish_ok=finish_ok and station.signs.size()==6 and station.find_children("*","Label3D",true,false).is_empty()
		total_cases+=station.finish.cargo.size()
		finish_ok=finish_ok and station.finish.cargo.size()==[8,1,15,8][f]
		for k in 6:
			var code="ABCD"[f]+"%02d"%(k+1)
			s.doors[code]=true
			station.set_door(code,false)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var space=body.get_world_3d().direct_space_state
		for device in station.finish.workbenches:
			total_devices+=1
			var eye=device.global_position+device.basis.z*1.94
			eye.y=1.61
			var aim=device.global_position
			aim.y=minf(1.27,device.get_child(0).shape.size.y-.08)
			var test=space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,aim,1,[body.get_rid()]))
			if test.get("collider")==device and station.position_clear(eye,.31):
				checked_devices+=1
			else: print("Blocked device ",f," ",device.get_meta("title")," at ",eye)
		var safe=station.free_position(Vector3(-1.31,0,4.97),.31)
		finish_ok=finish_ok and station.position_clear(safe,.31)
		for piece in station.finish.cargo:
			var center=piece.global_position+Vector3.UP*.28
			var origin=center+Vector3(0,.18,.82)
			var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(origin,center,1,[body.get_rid()]))
			if not hit.is_empty() and hit.collider.get_meta("action","")=="store":
				checked_cases+=1
			else: print("No storage ray ",f," ",center)
		for k in 6:
			var start_point=Transform3D(Basis.IDENTITY,Vector3(0,.045,-4-12*int(k/2)))
			if body.test_move(start_point,Vector3(-4.8 if k%2==0 else 4.8,0,0)):
				print("Blocked: ","ABCD"[f],k+1)
			else: cleared+=1
	print("Door signs ",sign_count,"/24")
	print("Doorways clear ",cleared,"/24")
	build(saved_floor)
	body.position=saved_pos
	print("Cargo storage ",checked_cases,"/",total_cases)
	print("Workstations ",checked_devices,"/",total_devices)
	finish_ok=finish_ok and checked_cases==total_cases and checked_devices==total_devices
	var corridor_ok=await test_corridor()
	var ok=tutorial_ok and corridor_ok and water_ok and cleared==24 and finish_ok and rig_ok and slot_ok and map_ok and can_enter and s.unpacked and s.day==2 and s.score==1 and s.previous.size()==2 and s.drops.size()==1 and read_slot("quick.bak")!=null
	var shift_ok=await preload("res://shift_test.gd").new().run(self)
	ok=ok and shift_ok
	# The accelerated test can finish while the mixer still owns active voices.
	set_process(false)
	set_physics_process(false)
	station.set_process(false)
	for source in find_children("*","AudioStreamPlayer",true,false): source.stop()
	for source in find_children("*","AudioStreamPlayer3D",true,false): source.stop()
	if DisplayServer.get_name()=="headless": OS.delay_msec(200)
	await get_tree().process_frame
	print("RESULT ",ok)
	if not ok:
		get_tree().quit(1)
		return
	await get_tree().process_frame
	get_tree().quit()











func next_day():
	tracks.clear()
	ui.acoustic.sleep_shift(self)
	super.next_day()

func outdoors():
	return s.level==4 and (body.position.z< -4. or absf(body.position.x)>2.5 or body.position.z>6.5)

func personal_tick(dt):
	var d=ops.data
	if s.level==4:
		var polar=station.polar
		polar.weather(dt)
		if outdoors() and not polar.sheltered:
			var loss=[.054,.019,.032,.0018][d.outfit]
			s.heat=maxf(29.,s.heat-dt*loss*climate.cooling)
			cold_warning-=dt
			if s.heat<35.4:
				if not tutorial: s.hp=maxf(0.,s.hp-dt*minf(3.,.72+35.4-s.heat))
				if cold_warning<=0:
					notify("Переохлаждение   /   Вернитесь к освещённому шлюзу")
					play("breath")
					cold_warning=13.
		else: s.heat=move_toward(s.heat,36.6 if power() and s.heat_on else 34.2,dt*(.135 if power() and s.heat_on else .016))
	else: climate.advance(self,dt)
	smoking=maxf(0.,smoking-dt)

func smoke_break():
	var d=ops.data
	if smoking>0.: return
	if not outdoors(): return notify("Перекур только на улице   /   Лифт → П")
	if d.breaks>=2: return notify("Оба перекура за сегодня использованы")
	if d.smokes<=0: return notify("Пачка пуста   /   Закажите через ГЕОС")
	if station.props.held: return notify("Освободите руки   /   G")
	if s.heat<35.5: return notify("Сначала согрейтесь в тамбуре")
	smoking=9.
	d.smokes-=1
	d.breaks+=1
	play("click")
	notify("Перекур   %d / 2    •    В пачке %d"%[d.breaks,d.smokes])

func wind_track():
	var a=AudioStreamWAV.new()
	a.mix_rate=22050
	a.format=AudioStreamWAV.FORMAT_16_BITS
	var n=22050*8
	var buf=PackedByteArray()
	buf.resize(2*n)
	var low=0.
	var high=0.
	for i in n:
		var t=TAU*i/n
		var v=randf_range(-1.,1.)
		low=lerpf(low,v,.025)
		high=lerpf(high,v,.17)
		buf.encode_s16(2*i,clampi(int((low+high*.32+.024*sin(t*937.+7.*sin(t*3.)))*24500*(.65+.21*sin(t*2.)+.11*sin(t*5.))),-32000,32000))
	a.data=buf
	a.loop_mode=AudioStreamWAV.LOOP_FORWARD
	a.loop_end=n
	return a


func debug_action(cmd,arg)->String:
	if cmd=="vision" and arg=="off":
		debug_request=""
		mind.clear()
		ops.data.vision_wait=45.
		return "Видение снято. Пауза 45 с."
	if driving() or seat or elevator.active:
		return "Сначала встаньте, слезьте с квадроцикла или дождитесь остановки лифта."
	if intro>0.:
		intro=0.
		s.doors.lift=true
		station.set_door("lift",false)
		station.finish.sync_audio()
	if cmd=="vision":
		debug_request=arg
		return "!Видение "+arg
	if cmd!="goto": return "Неизвестная команда"
	if station.props.held: station.props.release(false,true)
	debug_request=""
	mind.clear()
	echoes.stop()
	var floor_id=4 if arg in ["surface","city"] else "abcd".find(arg[0])
	if floor_id!=s.level:
		station.props.snapshot()
		s.doors.lift=true
		build(floor_id)
	var p=Vector3(0,.04,4.25 if floor_id==4 else -12.)
	var yaw=0.
	if arg=="city":
		var forest=station.polar.forest
		p=forest.SITES[forest.CITY][0]+forest.CITY_ENTRY
	elif arg.length()==3:
		var room=int(arg.substr(1))
		p.z=-4.-12.*floori((room-1)/2.)
		yaw=PI*.5 if room%2 else -PI*.5
	body.position=station.free_position(p,capsule.radius)
	body.velocity=Vector3.ZERO
	body.rotation=Vector3(0,yaw,0)
	cam.rotation=Vector3.ZERO
	target=null
	return "!Полярск  /  Южный въезд" if arg=="city" else "!Переход  /  "+arg.to_upper()


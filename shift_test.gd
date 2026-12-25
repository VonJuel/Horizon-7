extends RefCounted

var ok=true
var g
var ui
func check(value,message):
	if not value:
		ok=false
		print("Shift failed: ",message)

func wait(seconds):
	await g.get_tree().create_timer(seconds).timeout

func press(key):
	if not ui.controls.has(key) or ui.controls[key].disabled:
		check(false,"control "+key+" on "+ui.page)
		return
	ui.controls[key].pressed.emit()

func look(p,point):
	g.body.position=p
	g.body.rotation.y=atan2(p.x-point.x,p.z-point.z)
	var delta=point-p-Vector3.UP*1.61
	g.cam.rotation.x=atan2(delta.y,Vector2(delta.x,delta.z).length())
	g.notice_time=0.

func run(game):
	g=game
	ui=g.ui
	g.set_physics_process(true)
	g.start()
	g.intro=.001
	await wait(.24)
	var state=g.rng.state
	g.rng.seed=2026
	var failures=0
	for i in 36000:
		if g.roll_event()==2: failures+=1
	check(failures>850 and failures<1150,"vent chance 1/36")
	print("C04 random draws ",failures," / 36000")
	g.rng.state=state
	ambient_test()
	await cleanup_test()
	await mind_test()
	g.start()
	g.intro=.001
	await wait(.24)
	ui.open("pc")
	await g.capture_frame("ops_pc")
	press("shell")
	ui.controls.command.text="status"
	var wm=ui.session
	var shell=wm.windows.shell
	var normal=shell.get_rect()
	wm.command("shell","max")
	check(shell.maximized and shell.position==Vector2.ZERO,"maximize")
	wm.command("shell","max")
	check(shell.get_rect()==normal,"restore bounds")
	ui.launch_program("account")
	check(wm.windows.size()==2 and shell.visible,"parallel windows")
	wm.command("account","min")
	check(ui.page=="shell" and ui.controls.command.text=="status","restore typed command")
	wm.tasks.get_node("task_account").pressed.emit()
	check(ui.page=="account" and wm.windows.account.visible,"taskbar restore")
	ui.show_desktop()
	check(ui.page=="pc" and not shell.visible,"show desktop")
	press("shell")
	check(wm.windows.size()==2 and ui.controls.command.text=="status","reuse minimized window")
	wm.command("shell","close")
	wm.command("account","close")
	check(wm.windows.is_empty() and wm.tasks.get_child_count()==0,"remove task buttons")
	press("orders")
	press("order10")
	check(g.ops.data.cash==650 and g.ops.data.paid==550,"diesel price")
	press("cancel_order")
	g.ops.cancel()
	check(g.ops.data.cash==1200 and g.ops.data.paid==0,"refund once")
	press("order2")
	press("order7")
	g.ops.order(9)
	check(g.ops.data.cash==410 and not g.ops.data.cart.has(9),"insufficient funds")
	press("order4")
	await g.capture_frame("ops_orders")
	check(g.ops.count_in(g.ops.data.cart)==3 and ui.controls.order3.disabled,"capacity")
	g.save_slot("dispatch")
	g.restore("dispatch")
	check(g.ops.count_in(g.ops.data.cart)==3,"pending order persisted")
	check(g.ops.data.cash==250 and g.ops.data.paid==950,"payment persisted")
	ui.open("bed")
	ui.sleep_day()
	var s=g.s
	check(s.day==2 and g.ops.data.inbox.get(2)==2 and g.ops.data.cart.is_empty(),"next morning")
	var dock=g.station.dock
	look(Vector3(3.47,.02,-28.8),Vector3(5.52,1.18,-23.55))
	await wait(1.5)
	await g.capture_frame("dock_move")
	await wait(2.1)
	await g.capture_frame("dock_full")
	check(dock.activated and not dock.running and dock.box.visible,"belt")
	look(Vector3(5.16,.02,-26.84),Vector3(5.16,1.03,-24.66))
	await wait(.15)
	check(is_instance_valid(g.target) and g.target.get_meta("action")=="receiving","dock ray")
	g.interact()
	await wait(.47)
	await g.capture_frame("dock_lid")
	await wait(.33)
	await g.capture_frame("ops_collect")
	press("take2")
	press("take7")
	press("stock4")
	check(s.bag[2]==2 and s.stock[4]==5 and g.ops.data.goods.size()==1 and g.ops.data.inbox.get(2)==1,"receive and keep remainder")
	ui.open("brief")
	await g.capture_frame("ops_job")
	press("claim")
	g.ops.claim()
	check(g.ops.data.cleared==1 and s.stock[2]==4 and g.ops.data.cash==950 and g.ops.data.paid==0,"no duplicate pay")
	ui.open("receiving")
	for step in 5:
		ui.dock_sort(["C01","A03","C05"].find(ui.dock_deck()[step].dest),step)
	ui.dock_sort(0,4)
	check(g.ops.data.cash==1550 and g.ops.data.work_step==5,"dock wages once")
	ui.open("")
	await wait(.31)
	var b=g.station.props.bodies.get("delivered0")
	if b:
		var source=b.position
		look(Vector3(3.22,.02,-27.4),source)
		await wait(.12)
		check(g.target==b,"unloaded prop ray")
		var key=InputEventKey.new()
		key.physical_keycode=KEY_G
		key.pressed=true
		g._input(key)
		await wait(.43)
		g.cam.rotation.x=-.06
		g.body.rotation.y=-PI*.5
		g.station.props.rotate_held(Vector2(53,14))
		await wait(.54)
		check(g.station.props.held==b and b.position.distance_to(source)>.5 and b.position.y>.7,"grip")
		await g.capture_frame("ops_hold")
		var click=InputEventMouseButton.new()
		click.pressed=true
		click.button_index=MOUSE_BUTTON_LEFT
		g._input(click)
		check(not g.station.props.held and b.linear_velocity.length()>2.,"throw")
		await wait(.18)
		await g.capture_frame("ops_throw")
		await wait(1.3)
		check(b.position.x<10. and b.position.y>0.,"wall and floor")
		var where=b.position
		ui.travel(2)
		ui.travel(0)
		b=g.station.props.bodies.get("delivered0")
		check(b and b.position.distance_to(where)<.12,"floor memory")
		b.position=Vector3(.91,.545,3.16)
		b.linear_velocity=Vector3.ZERO
		b.angular_velocity=Vector3.ZERO
		b.rotation=Vector3.ZERO
		g.selected=0
		g.discard()
		var pickup=s.drops.back()
		ui.travel(1)
		check(g.station.props.bodies.has("delivered0") and pickup[0]==1 and g.ops.data.goods[0][3]==1,"ride with delivery and backpack item")
		ui.travel(0)
		check(g.station.props.bodies.has("delivered0") and pickup[0]==0 and g.ops.data.goods[0][3]==0,"lift return")
	else: check(false,"missing delivered prop")
	g.ops.order(8)
	s.time=g.ops.data.due
	g.ops.tick(.016)
	check(g.ops.data.inbox.has(8),"timed delivery")
	g.save_slot("freight")
	g.restore("freight")
	s=g.s
	check(g.ops.data.claimed and g.ops.data.inbox.has(8) and g.station.props.bodies.has("delivered0"),"saved cargo")
	var jobs={}
	s.event=99999.
	for day in range(1,11):
		if day<3:
			jobs[g.ops.JOBS[day-1][0]]=true
			continue
		g.next_day()
		jobs[g.ops.job()[0]]=true
		check(g.s.day==day,"day advance")
		if day==3: await incidents_test()
		if day==6:
			var cargo=g.station.finish.cargo.back().get_parent()
			cargo.position=g.station.dock.zone+Vector3.UP*.33
			cargo.linear_velocity=Vector3.ZERO
			cargo.angular_velocity=Vector3.ZERO
			g.body.position=Vector3(3.4,.02,-27.5)
			await wait(.74)
			check(g.ops.done("moved"),"cargo job")
	check(jobs.size()==10 and g.ops.data.quake>0 and not s.pump and s.outage,"calendar")
	look(Vector3(3.41,.02,-27.75),Vector3(6.14,1.18,-32.45))
	await wait(.47)
	await g.capture_frame("ops_quake")
	check(g.rumble>0 and g.ops.data.quake<11.,"tremors")
	var duration=g.ops.data.quake
	g.save_slot("quake")
	g.restore("quake")
	g.ops.morning()
	check(g.ops.data.quake==duration,"resume without restarting earthquake")
	ui.open("brief")
	await g.capture_frame("ops_quake_job")
	ui.open("journal")
	await g.capture_frame("ops_journal")
	ui.open("")
	g.ops.tick(15.)
	check(g.ops.data.quake==0,"aftershocks stop")
	await polar_test()
	print("Physics / deliveries / lift cargo / daily jobs / day 10 ",ok)
	return ok



func take_steps(path):
	for key in path:
		var e=InputEventKey.new()
		e.physical_keycode=key.unicode_at(0)
		e.pressed=true
		g._input(e)

func mind_test():
	g.start()
	g.intro=.001
	await wait(.25)
	var d=g.ops.data
	var m=g.mind
	var s=g.s
	s.event=99999.
	d.horror=99999.
	s.stress=100.
	for i in 120: m.tick(1.)
	check(d.sanity<60. and m.strain()>0.,"low calm affects sanity")
	look(Vector3(0,.04,-2.),Vector3(0,1.3,-12.))
	await wait(.14)
	d.vision_wait=0.
	await wait(.17)
	check(is_instance_valid(m.figure),"vision on clear floor")
	var vitals=[s.hp,s.air,s.heat,s.stress]
	for id in m.FIGURES:
		m.manifest(id,Vector3(0,.01,-7.))
		check(m.figure.find_children("*","CollisionObject3D",true,false).is_empty(),"no hostile collision "+id)
		m.watch(.4)
	check(vitals==[s.hp,s.air,s.heat,s.stress],"visions cause no damage")
	g.body.rotate_y(PI)
	m.watch(.05)
	check(m.figure==null,"look away clears vision")
	ui.open("pc")
	press("chat")
	check(ui.page=="chat" and not ui.controls.has("say0"),"chat needs antenna")
	ui.back()
	press("rpg")
	d.sanity=10.
	s.stress=95.
	take_steps("SSDDDD")
	check(d.quest.blade and d.quest.pos==Vector2i(5,3),"lighthouse sword")
	ui.back()
	press("rpg")
	take_steps("WWDDDDDDSSSSSS")
	check(d.quest.end=="won" and d.sanity==30. and s.stress==70.,"RPG recovery")
	ui.adventure.key(KEY_ENTER)
	take_steps("SSSSDDSSAADDDDDDDDDDWWAAWWDDWW")
	check(d.clears==2 and d.sanity==50. and s.stress==45.,"lighthouse chapter two")
	ui.travel(4)
	d.outfit=3
	s.bag[5]=0
	look(Vector3(-2.5,.04,-27.),Vector3(-2.5,1.2,-29.5))
	await wait(.22)
	g.cooldown=0.
	g.interact()
	check(ui.page=="mast" and ui.controls.tighten.disabled,"mast needs wrench")
	s.bag[5]=1
	ui.open("mast")
	press("tighten")
	check(ui.controls.lock_radio.disabled,"tuner needs alignment")
	for n in d.channel: press("up")
	press("lock_radio")
	check(d.mast==2 and ui.page=="","radio restored")
	ui.travel(1)
	ui.open("pc")
	press("chat")
	press("say0")
	ui.launch_program("shell")
	ui.controls.command.text="time"
	m.radio.tick(g,2.)
	check(ui.page=="shell" and ui.controls.command.text=="time" and d.chat.round==1,"background reply without focus loss")
	ui.launch_program("chat")
	press("say1")
	g.save_slot("mind")
	g.restore("mind")
	d=g.ops.data
	check(d.mast==2 and d.chat.pending!="" and d.quest.end=="won","mind save with pending answer")
	ui.open("chat")
	var sanity=d.sanity
	m.radio.tick(g,2.)
	check(d.chat.round==2 and d.sanity==sanity+24. and d.chat_wait>0.,"radio recovery")
	ui.back()
	press("chat")
	check(d.sanity==sanity+24. and not ui.controls.has("call"),"no duplicate reward")
	ui.open("")
	g.s.day=9
	g.next_day()
	check(d.mast==1 and d.channel!=d.dial,"quake knocks relay off frequency")
	print("Mind / visions / both RPG levels / courtyard / chat / restore ",ok)

func ambient_test():
	var a=g.atmosphere
	var d=g.ops.data
	var old=g.opt.ambience
	g.opt.ambience=.5
	var ids=a.DEPTHS.duplicate()
	for period in a.PERIODS:
		g.climate.phase=period
		check(a.choose() in a.PERIODS[period],"soundtrack "+period)
		ids.append_array(a.PERIODS[period])
	g.climate.sample(g.s,d)
	for id in ids:
		var clip=load("res://assets/ambience/"+id+".ogg")
		check(clip!=null and not clip.loop and absf(clip.get_length()-36.)<.1,"ambient clip "+id)
	check(not a.player.playing and d.ambient_wait>0.,"quiet opening")
	d.ambient_wait=.01
	a.tick(.1)
	check(a.player.playing and a.player.volume_db<=-70. and d.ambient_wait>=50. and d.ambient_wait<=90.,"fade and gap")
	a.tick(5.)
	var full=a.player.volume_db
	check(full< -2.9 and full> -3.1 and a.choose()!=d.recent_tracks[0],"quiet music and no repeat")
	g.echoes.start("pipes")
	a.tick(.55)
	check(a.player.volume_db<full-9.,"music dips under footsteps and pipes")
	g.echoes.stop()
	d.alarm=2.
	a.tick(.5)
	check(a.player.stream_paused,"alarm pauses music")
	var phrase=a.elapsed
	a.tick(2.)
	check(a.elapsed==phrase,"alarm keeps playback position")
	d.alarm=0.
	a.tick(.2)
	check(a.player.playing and not a.player.stream_paused and a.elapsed>phrase,"music resumes")
	ui.open("settings")
	press("audition")
	a.tick(1.)
	check(a.preview.playing and a.player.stream_paused and is_equal_approx(a.preview.volume_db,full),"preview in settings")
	ui.open("")
	a.tick(.1)
	check(not a.preview.playing and not a.player.stream_paused,"preview stops on exit")
	a.player.stop()
	var gap=d.ambient_wait
	g.save_slot("ambience")
	var saved=g.read_slot("ambience")
	check(saved.operations.ambient_wait==gap and saved.operations.recent_tracks==d.recent_tracks,"save soundtrack gap")
	a.tick(4.)
	check(not a.player.playing and d.ambient_wait==gap-4.,"no constant loop")
	a.begin(a.choose())
	g.opt.ambience=0.
	a.tick(.1)
	check(not a.player.playing,"independent music mute")
	g.opt.ambience=old
	print("Ambient / phases / clips / gaps / volume / interruption ",ok)

func incidents_test():
	var ev=g.incidents
	check(g.ops.data.attack and g.ops.data.alarm>0,"scheduled network attack")
	await g.capture_frame("emergency")
	ui.open("pc")
	check(ui.page=="offline","network isolation")
	ui.travel(1)
	look(Vector3(4.69,.02,-18.),Vector3(4.69,1.,-20.18))
	await wait(.23)
	check(is_instance_valid(g.target) and g.target.get_meta("action")=="server","B04 rack")
	g.interact()
	press("defend")
	await wait(.8)
	await g.capture_frame("defend")
	ev.preview=0.
	ev.choose((ev.grid[0]+1)%9)
	check(ev.preview>0 and ev.entered==0,"wrong node")
	for round_id in 3:
		ev.preview=0.
		ev.animate(ui,0.)
		for code in ev.grid.duplicate():
			press("cell"+str(code))
	check(ui.page=="protected" and not g.ops.data.attack,"network restored")
	ui.open("pc")
	check(ui.page=="pc","GEOS back")
	ui.open("")
	var chair
	for b in g.station.props.bodies.values():
		if b.get_meta("action")=="seat":
			chair=b
			break
	look(chair.position+Vector3(0,-.47,1.38),chair.position)
	await wait(.16)
	g.sit(chair)
	await wait(.56)
	check(g.seat==chair and g.cam.position.y<1.35,"sit")
	g.stand_up()
	var h=g.echoes
	var d=g.ops.data
	var before=[g.s.hp,g.s.stress,g.s.heat,g.s.air,g.s.doors.duplicate()]
	d.alarm=0.
	d.horror=0.
	h.quiet=0.
	h.tick(.01)
	check(h.scene!="" and d.horror>g.s.time and h.choose()!=h.scene,"scheduled sound without repetition")
	h.start("steps")
	h.tick(.1)
	check(h.voices.size()==1 and h.cues.size()==6 and g.vp.audio_listener_enable_3d,"spatial footsteps")
	g.body.rotate_y(PI)
	h.tick(.1)
	check(h.cues.is_empty(),"turning around stops footsteps")
	g.body.rotate_y(-PI)
	for id in ["pipes","ceiling","cables","interference","shaft"]:
		h.start(id)
		h.tick(.4)
		check(h.voices.size()>0 and h.voices[0].bus==h.BUS,"echo "+id)
	check(before==[g.s.hp,g.s.stress,g.s.heat,g.s.air,g.s.doors],"no survival cost")
	d.alarm=1.
	h.tick(.1)
	check(h.scene=="" and h.voices.is_empty(),"alarm interrupts echoes")
	d.alarm=0.
	h.start("pipes")
	h.tick(.15)
	var volume=g.opt.echoes
	g.opt.echoes=0.
	h.apply_volume()
	check(h.voices.is_empty() and AudioServer.is_bus_mute(AudioServer.get_bus_index(h.BUS)),"mute echoes")
	g.opt.echoes=volume
	h.apply_volume()
	h.start("cables")
	ui.travel(2)
	check(h.scene=="" and h.cues.is_empty(),"floor change clears echoes")
	print("Haunt / spatial cues / turn / no harm / mute ",ok)
	# An intact instrument line cannot supply a dead station.
	g.s.grid=true
	g.s.fuel=.001
	ui.open("pc")
	g.simulate(.05)
	check(not g.power() and ui.page=="" and not g.s.vent,"power loss closes live terminal")
	for device in ["server","well","eat","pump","monitor","receiving","scanner","vent"]:
		ui.open(device)
		check(ui.page=="","blackout "+device)
	for entry in g.station.lamps: check(not entry[0].visible,"blackout lighting")
	ui.open("lift")
	check(not ui.controls.has("floor0") and not ui.safe_night(),"no lift or sleep")
	press("ladder1")
	check(g.s.level==1,"manual ascent")
	ui.open("lift")
	press("ladder2")
	check(g.s.level==2,"manual descent")
	g.ops.data.diesel=0.
	ui.open("gen")
	check(ui.controls.radio.disabled,"radio needs electricity")
	for n in 5: press("prime")
	check(g.s.fuel==9. and not g.power(),"hand prime")
	press("repair")
	check(g.power() and not g.s.vent,"generator restarts, extractor locked")
	ui.open("gen")
	press("radio")
	await g.capture_frame("diesel")
	g.s.time=g.ops.data.due
	g.ops.tick(.01)
	ui.travel(0)
	ui.open("receiving")
	press("take10")
	ui.travel(2)
	ui.open("gen")
	press("refuel")
	check(g.power() and g.s.fuel>58. and g.ops.data.diesel==0.,"fuel blackout")
	ui.repair("gen")
	check(not g.power(),"manual shutdown")
	ui.repair("gen")
	await survival_test()
	ui.travel(0)
	print("B04 / alarm / chair / footsteps / emergency diesel ",ok)



func survival_test():
	var d=g.ops.data
	var s=g.s
	s.event=999999.
	s.bag[5]=1
	g.life.regulate(50.)
	check(d.room_temp>22. and g.life.well_fault()!="","room overheats")
	ui.open("vent")
	press("repair")
	check(ui.page=="belt" and d.vent_stage==1 and not s.vent,"vent overhaul")
	await g.capture_frame("vent_alignment")
	for i in 2:
		for n in d.pulley[i]: press("wheel%d_-1"%i)
	press("mount")
	check(d.vent_stage==2 and not s.vent,"belt mounted")
	ui.open("")
	g.save_slot("overhaul")
	var saved=g.read_slot("overhaul")
	check(saved.operations.vent_stage==2 and saved.operations.room_temp==d.room_temp,"save repair state")
	ui.open("vent")
	press("repair")
	check(d.vent_stage==2 and ui.controls.has("lock"),"resume repair")
	await g.capture_frame("vent_tension")
	if d.belt_goal%2==1: press("adjust3")
	for n in (d.belt_goal-d.tension)/2: press("adjust2")
	press("lock")
	d.needle=.10
	press("engage")
	check(d.vent_stage==2 and not s.vent,"slipped belt")
	press("adjust3")
	press("lock")
	await g.capture_frame("vent_start")
	d.needle=.65
	press("engage")
	check(s.vent and d.vent_stage==0 and ui.page=="","vent repaired")
	check(d.vent_grace==300. and not g.life.vent_can_fail(),"five minute repair protection")
	g.save_slot("service")
	check(g.read_slot("service").operations.vent_grace==300.,"service grace saved")
	ui.index=0
	ui.open("well")
	var old=s.offset[0]
	ui.calibrate(2)
	ui.measure()
	check(s.offset[0]==old and s.wells.is_empty(),"hot interlock")
	g.life.regulate(60.)
	check(g.life.well_fault()=="","well recovers")
	s.heat_on=false
	g.life.regulate(75.)
	check(d.room_temp<18. and g.life.well_fault()!="","cold interlock")
	s.heat_on=true
	g.life.regulate(60.)
	ui.open("")
	s.heat=33.5
	g.life.symptoms(19.)
	check(d.frost and d.illness=="Простуда" and g.life.mobility()<1.,"frost and cold")
	g.life.hurt("Ушиб",8.)
	s.bag[3]=1
	g.use(3)
	check(d.injury=="" and d.frost,"first aid in cold")
	g.life.treat(true)
	check(s.hp==100 and not d.frost and d.illness=="","clinic")
	d.filter_age=120.
	d.exposure=0.
	var state=g.rng.state
	for seed_id in 2000:
		g.rng.seed=seed_id
		var start=g.rng.state
		if g.rng.randf()<g.SURVIVAL.RISK:
			g.rng.state=start
			break
	g.life.symptoms(59.5)
	check(d.illness=="","no roll before minute")
	g.life.symptoms(.5)
	check(d.illness=="Бронхит","filter exposure")
	g.rng.state=state
	ui.open("field_filter")
	for i in 3: ui.service_filter()
	check(not g.life.filter_dirty() and d.exposure==0. and d.illness!="","cleaning removes risk only")
	g.life.treat(true)
	g.life.symptoms(125.)
	check(d.exposure==0. and d.illness=="","clean supply")
	print("Blackout / extraction / well climate / illness / first aid ",ok)

func polar_test():
	g.start()
	g.intro=.01
	await wait(.12)
	ui.open("lift")
	ui.open("pc")
	press("orders")
	press("order12")
	check(g.ops.data.cart.get(12)==1,"petrol order")
	g.s.time+=46.
	g.ops.tick(.1)
	ui.open("receiving")
	press("take12")
	check(g.ops.data.cans==5. and g.ops.data.diesel==50.,"petrol separate from diesel")
	ui.open("lift")
	press("floor4")
	for i in 80:
		if not g.elevator.active: break
		g.elevator.tick(.1)
	check(g.s.level==4 and g.s.doors.lift,"lift to surface")
	var d=g.ops.data
	d.weather_wait=500.
	var original_time=g.s.time
	var original_seed=d.sky_seed
	var conditions={}
	d.sky_seed=1
	for hour in 24:
		g.s.time=hour*60.
		g.station.polar.weather(0.)
		conditions[g.climate.condition]=true
		if hour==12: check(g.climate.phase=="День" and g.station.polar.sun.visible,"daylight")
		if hour==8: check(g.climate.phase=="Рассвет","sunrise")
		if hour==16: check(g.climate.phase=="Закат","sunset")
		if hour==0: check(g.climate.phase=="Ночь" and g.station.polar.moon.visible,"night")
	check(conditions.size()==4,"four weather fronts")
	g.s.time=120.
	g.station.polar.weather(0.)
	var night_temp=g.climate.temperature
	g.s.time=840.
	g.station.polar.weather(0.)
	check(g.climate.temperature>night_temp+6.,"day warms")
	g.s.time=original_time
	d.sky_seed=original_seed
	g.station.polar.weather(0.)
	g.s.event=99999.
	d.horror=99999.
	look(Vector3(0,.04,.64),Vector3(1.6,1.3,-1.5))
	await wait(.18)
	await g.capture_frame("parka")
	look(Vector3(0,.04,-2),Vector3(0,1.42,-4))
	await wait(.25)
	g.cooldown=0.
	g.interact()
	check(ui.page=="cold","airlock warning")
	ui.airlock(false)
	await wait(.96)
	look(Vector3(0,.04,-6.9),Vector3(-.8,4.,-24))
	await wait(.36)
	var prints=g.tracks
	prints.clear()
	check(not prints.on_snow(Vector3.ZERO) and not prints.on_snow(Vector3(-94,0,-112)) and not prints.on_snow(Vector3(-297,0,-205)) and not prints.on_snow(Vector3(285,0,-688)),"no prints in airlock, shelter, lake or asphalt")
	g.footstep()
	g.footstep()
	check(prints.boots.visible_instance_count==2,"snow foot contact")
	if prints.boots.visible_instance_count==2:
		# Headless dummy rendering does not store MultiMesh transforms.
		var span=prints.foot_pose(g.body.position,0.,-1.).origin.distance_to(prints.foot_pose(g.body.position,0.,1.).origin)
		if DisplayServer.get_name()!="headless":
			span=prints.boots.get_instance_transform(0).origin.distance_to(prints.boots.get_instance_transform(1).origin)
		check(absf(span-.24)<.001,"alternating feet")
	prints.tick(20.,1.,1.)
	check(prints.boots.visible_instance_count==0,"storm covers footprints")
	for id in ["snow","branches","ice"]:
		g.echoes.start(id)
		check(g.echoes.outside and g.echoes.choose() in ["snow","branches","ice"] and g.echoes.choose()!=id,"outdoor scene "+id)
		g.echoes.stop()
	d.horror=99999.
	await g.capture_frame("polar")
	var watch_key=InputEventKey.new()
	watch_key.physical_keycode=KEY_T
	watch_key.pressed=true
	g._input(watch_key)
	await wait(.55)
	check(g.arms.watch.visible and g.arms.watch.time_text.text==g.climate.clock,"wrist clock")
	g._input(watch_key)
	await wait(.48)
	check(g.arms.watch.visible and g.arms.watch.get_parent()==g.arms.sleeves[0] and g.arms.lifted==0. and g.arms.sleeves[0].position.y< -.34,"watch stays on the lowered wrist")
	look(Vector3(4.8,.04,-18.3),Vector3(4.8,1.1,-20.1))
	await wait(.17)
	check(is_instance_valid(g.target) and g.target.get_meta("action","")=="wind" and g.station.polar.gauge.text.contains("м/с"),"anemometer")

	g.personal_tick(32.)
	check(g.s.heat<35.4 and g.s.hp<100,"cold")
	await g.capture_frame("freeze")
	g.body.position=Vector3(0,.03,0)
	g.personal_tick(32.)
	ui.dress(3)
	ui.open("")
	look(Vector3(1.6,.03,-16.75),Vector3(-4.,5.,-31))
	g.personal_tick(32.)
	check(g.s.heat>36.4,"coat")
	g.s.time=601.
	g.personal_tick(.2)
	check(d.breaks==0,"no automatic smoking")
	var key=InputEventKey.new()
	key.physical_keycode=KEY_C
	key.pressed=true
	g._input(key)
	await wait(.34)
	check(d.breaks==1 and d.smokes==19,"first break")
	g.smoking=5.
	await g.capture_frame("cigarette")
	g.smoking=0.
	g.s.time=1081.
	g._input(key)
	await wait(.18)
	g.smoking=0.
	g.personal_tick(.2)
	check(d.breaks==2 and d.smokes==18,"second break")
	g._input(key)
	check(d.smokes==18,"daily cap")
	look(Vector3(0,.04,-34),Vector3(0,1.6,-44))
	await wait(.17)
	await g.capture_frame("field_gate")
	check(not g.body.test_move(g.body.global_transform,Vector3(0,0,-7)),"walk past gate")
	var q=g.station.polar.quad
	look(Vector3(-.65,.04,-7.3),q.bike.position+Vector3.UP*.65)
	await wait(.25)
	key.physical_keycode=KEY_R
	g._input(key)
	check(d.petrol==10. and d.cans==2.,"refuel and save remainder")
	await g.capture_frame("quad")
	g.cooldown=0.
	g.interact()
	check(g.driving(),"quad mount")
	if g.driving():
		await g.capture_frame("handlebars")
		check(g.arms.watch.is_visible_in_tree() and g.arms.watch.global_position.distance_to(g.arms.sleeves[0].global_position)<.12,"watch on handlebars")
		for t in 565:
			if q.bike.position.z< -151.: break
			q.drive(1./60.,1.,0.,false)
		check(q.bike.position.z< -145.,"quad passes gate")
		check(g.tracks.tires.visible_instance_count>3000,"quad snow tracks")
		var marks=g.tracks.tire_head
		g.tracks.roll(q.bike.transform,q.bike.transform)
		g.tracks.roll(q.bike.transform,q.bike.transform.translated(Vector3.RIGHT*30.))
		check(marks==g.tracks.tire_head,"no tracks at rest or teleport")
		check(d.petrol<10. and d.petrol>8.,"petrol burn")
		d.petrol=.0001
		q.drive(.1,1.,0.,false)
		for j in 60: q.drive(.1,1.,0.,false)
		check(d.petrol==0. and q.speed==0. and not q.engine.playing,"empty tank")
		g.save_slot("riding")
		g.restore("riding")
		d=g.ops.data
		q=g.station.polar.quad
		check(g.driving() and q.bike.position.z< -145.,"mounted load")
		await wait(.15)
		q.leave()
		check(not g.driving(),"dismount")
		check(d.petrol==0. and d.cans==2.,"stored petrol")
		q.refuel()
		check(d.petrol==2. and d.cans==0.,"last petrol")
	# Test the kit radius independently of the frame that ran the drive.
	q.bike.position=Vector3(3,.025,-161.)
	look(Vector3(3,.04,-178.1),g.FIELD_POINTS[0])
	await wait(.15)
	g.cooldown=0.
	g.interact()
	check(ui.page=="" and is_instance_valid(g.target) and g.target.get_meta("action","")=="field_filter","kit must be nearby")
	q.bike.position=Vector3(3,.025,-163.)
	g.cooldown=0.
	g.interact()
	check(ui.page=="field_filter","kit within 18 m")
	ui.open("")
	q.recover()
	check(q.bike.position.distance_to(q.START)<.1,"recover quad")
	for i in [2,0,1,2]:
		var p=g.FIELD_POINTS[i]
		q.bike.position=Vector3(p.x+5.,.025,p.z+2.)
		g.ops.data.atv=q.bike.transform
		look(Vector3(p.x,.04,p.z+1.9),p)
		await wait(.28)
		if i==0: await g.capture_frame("intake")
		g.cooldown=0.
		g.interact()
		if i==0:
			check(ui.page=="field_filter","intake ray")
			for j in 3: press("service")
		else:
			check(ui.page=="scanner" and ui.index==i-1,"scanner ray")
			if d.filter_step==0: check(not ui.controls.has("log_scan"),"blocked until filter")
			else: press("log_scan")
		ui.open("")
	check(g.field_next()==3,"field work")
	ui.open("journal")
	await g.capture_frame("field_log")
	ui.open("")
	var forest=g.station.polar.forest
	check(forest.count>8000,"forest loaded")
	var cache=g.station.polar.cache
	var funds=d.cash
	look(cache.SITE+Vector3(0,.04,2.),cache.SITE+Vector3.UP*.75)
	await wait(.2)
	g.cooldown=0.
	g.interact()
	await wait(.3)
	check(ui.page=="shift_copy" and d.case_stage==1,"shift log found")
	ui.open("journal")
	press("shift_reread")
	check(ui.page=="shift_reread","shift log copy")
	ui.open("mail")
	press("case0")
	check(d.cash==funds and d.case_stage==1,"wrong timestamp")
	press("case1")
	cache.send(ui,1)
	check(d.cash==funds+850 and d.case_stage==2,"case reward once")
	ui.open("")
	var site_count=forest.SITES.size()
	check(site_count==9,"nine expedition sites")
	var parked=q.bike.position
	var command=g.dev.commands.run(g,"goto city")
	await wait(.14)
	check(command.begins_with("!") and g.body.position.distance_to(Vector3(285,0,-607))<.5 and absf(g.body.rotation.y)<.01,"city south entrance")
	check(d.found.has(forest.CITY) and not d.notes.has(forest.CITY) and q.bike.position.is_equal_approx(parked),"city discovery on foot")
	for i in forest.SITES.size():
		var site=forest.SITES[i]
		var box=site[0]+(forest.CITY_LOG if i==forest.CITY else Vector3(0,0,-.95))
		look(box+Vector3(0,.04,1.9),box+Vector3.UP*.9)
		await wait(.14)
		g.cooldown=0.
		g.interact()
		check(ui.page=="expedition" and d.notes.has(i),"journal "+str(i))
		ui.open("")
		if i==7: check(g.station.polar.sheltered,"warm shelter in Camp North")
	check(d.found.size()==site_count and d.notes.size()==site_count,"complete expedition archive")
	d.weather_wait=0.
	var land=g.station.polar
	land.weather(.1)
	g.body.position=Vector3(0,.04,-140.)
	land.weather(10.)
	look(Vector3(0,.04,-2.9),Vector3(0,1.62,-8))
	land.weather(0.)
	check(g.cam.environment.fog_mode==Environment.FOG_MODE_DEPTH and land.squall>.9,"storm through airlock")
	g.body.position=Vector3(0,.04,-140.)
	land.weather(0.)
	check(land.squall>.9 and g.cam.environment.fog_density>.45,"whiteout")
	var saved_temperature=g.climate.temperature
	g.save_slot("snow")
	ui.travel(0)
	g.restore("snow")
	check(g.ops.data.case_stage==2 and g.ops.data.cash==funds+850,"shift case save")
	check(is_equal_approx(g.climate.temperature,saved_temperature),"temperature restored")
	check(g.ops.data.notes.size()==site_count and g.ops.data.found.size()==site_count and g.ops.data.storm>0.,"expedition and weather save")
	g.station.polar.weather(90.)
	check(g.station.polar.squall==0. and g.ops.data.storm==0.,"weather clears")
	check(g.field_next()==3,"field save")
	check(g.s.level==4 and g.ops.data.outfit==3 and g.ops.data.breaks==2,"outfit load")
	look(Vector3(-1,.02,-14),Vector3(0,2,-4))
	await wait(.19)
	await g.capture_frame("back_gate")
	ui.open("map")
	await g.capture_frame("polar_map")
	ui.travel(0)
	check(g.cam.environment.background_mode==Environment.BG_COLOR,"indoor return")
	print("Sun / weather / temperature / storm ",ok)
	print("Polar surface / cold / wardrobe / breaks / save ",ok)

func cleanup_test():
	var d=g.ops.data
	var bin=g.cleanup.bin_body
	var b=g.cleanup.pieces["refuse_0_0"]
	var id=b.get_meta("key")
	look(Vector3(.3,.04,.5),b.position)
	await wait(.24)
	check(g.target==b,"trash ray")
	g.cooldown=0.
	g.interact()
	check(d.sack.size()==1 and not g.cleanup.pieces.has(id),"collected once")
	g.save_slot("tidy")
	g.restore("tidy")
	d=g.ops.data
	check(d.sack.size()==1 and not g.cleanup.pieces.has(id),"bag survives load")
	bin=g.cleanup.bin_body
	look(Vector3(.3,.04,.5),bin.position)
	await wait(.15)
	g.cooldown=0.
	g.interact()
	check(d.sack.is_empty() and d.disposed==1,"empty at bin")
	b=g.cleanup.pieces["refuse_0_2"]
	b.position=bin.position+Vector3(0,.59,-.34)
	b.linear_velocity=Vector3.DOWN
	g.cleanup.tick()
	check(d.disposed==2,"physical bin")
	g.body.position=Vector3(.25,.04,3.88)
	g.body.rotation.y=1.8
	g.cam.rotation.x=.13
	var b2=g.cleanup.pieces["refuse_0_3"]
	b2.position=Vector3(1.,.16,4.1)
	var pos=g.body.position
	var case_pos=g.station.props.bodies.car_case.position
	ui.open("lift")
	press("floor3")
	g.elevator.tick(1.1)
	check(g.elevator.active and not g.s.doors.lift and g.s.level==0,"closed before movement")
	g.elevator.tick(2.5)
	check(g.s.level==3 and not g.s.doors.lift,"floor changes behind doors")
	g.elevator.tick(4.)
	check(not g.elevator.active and g.s.doors.lift and pos.is_equal_approx(g.body.position) and is_equal_approx(g.body.rotation.y,1.8) and is_equal_approx(g.cam.rotation.x,.13),"pose on arrival")
	check(g.station.props.bodies.car_case.position.distance_to(case_pos)<.01 and g.cleanup.pieces.has("refuse_0_3"),"same car and cargo")
	ui.open("lift")
	press("floor0")
	g.elevator.tick(1.3)
	g.life.trip("Проверка")
	g.elevator.tick(.1)
	check(not g.elevator.active and not g.s.doors.lift and not g.power(),"emergency brake")
	print("Trash / bag / disposal / lift continuity / brake ",ok)

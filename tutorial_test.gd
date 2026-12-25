extends RefCounted

var passed=true
func check(ok,where):
	if not ok:
		print("Tutorial check failed: ",where)
		passed=false

func press(ui,id):
	check(ui.next_control==id,"expected "+id+" got "+ui.next_control+" on "+ui.page)
	if not ui.controls.has(id) or ui.controls[id].disabled:
		check(false,"missing or disabled "+id)
		return
	var riding=ui.page=="lift" and id.begins_with("floor")
	if riding: ui.g.body.position=Vector3(0,.04,4.15)
	ui.controls[id].pressed.emit()
	if riding:
		var car=ui.g.elevator
		for i in 80:
			if not car.active: break
			car.tick(.1)
		check(not car.active and ui.g.s.level==int(id.right(1)) and ui.g.s.doors.lift,"lift "+id)

func run(g):
	var ui=g.ui
	ui.controls.tutorial.pressed.emit()
	g.intro=.01
	await g.get_tree().create_timer(1.).timeout
	var s=g.s
	check(g.tutorial and g.tutor.goal(g).step==1 and s.doors.lift,"start")
	var t=s.time
	g.simulate(180.)
	check(s.time==t and s.food==88. and s.history.is_empty(),"safe time")
	await g.capture_frame("learn")
	g.body.position=Vector3(0,.02,-4)
	g.body.rotation.y=PI/2
	await g.get_tree().physics_frame
	await g.get_tree().physics_frame
	check(g.tutor.route(g,g.tutor.goal(g)).action=="door/A01","door")
	await g.capture_frame("learn_door")
	g.interact()
	await g.get_tree().create_timer(1.).timeout
	g.body.position=Vector3(-4,.02,-5.1)
	g.body.rotation.y=0.
	g.cam.rotation.x=-.13
	await g.capture_frame("learn_desk")
	g.body.position.z=-6.72
	g.cam.rotation.x=-.31
	await g.get_tree().physics_frame
	await g.get_tree().physics_frame
	g.interact()
	await g.get_tree().create_timer(.27).timeout
	check(ui.page=="case" and s.unpacked,"case")
	press(ui,"back")
	check(g.tutor.goal(g).step==2,"mail objective")
	ui.open("map")
	await g.capture_frame("learn_map")
	press(ui,"floor1")
	await g.capture_frame("learn_target")
	ui.open("lift")
	await g.capture_frame("learn_lift")
	press(ui,"floor1")
	ui.open("pc")
	press(ui,"mail")
	await g.capture_frame("learn_mail")
	check(s.failure and g.tutor.goal(g).step==3,"fault")
	press(ui,"back")
	press(ui,"back")
	ui.open("lift")
	press(ui,"floor2")
	ui.open("store")
	await g.capture_frame("learn_store")
	press(ui,"slot4")
	press(ui,"take")
	check(g.tutor.goal(g).step==4,"fuse")
	press(ui,"back")
	ui.open("grid")
	press(ui,"repair")
	check(ui.page=="" and g.arms.motion=="fuse","fuse action")
	check(s.grid and not s.failure and g.tutor.goal(g).step==5,"repair")
	s.wells[1]=g.sample(1)
	check(g.tutor.goal(g).step==6 and g.tutor.goal(g).code=="D01","reverse well order")
	s.wells.clear()
	ui.open("lift")
	press(ui,"floor3")
	for i in 2:
		ui.index=i
		ui.open("well")
		await g.capture_frame("learn_well"+str(i))
		for n in absi(s.offset[i]): press(ui,"minus" if s.offset[i]>0 else "plus")
		press(ui,"measure")
		check(g.tutor.goal(g).step==6+i,"well "+str(i))
	g.save_slot("lesson")
	var key=InputEventKey.new()
	key.pressed=true
	key.physical_keycode=KEY_F1
	g._input(key)
	g.simulate(.1)
	check(not g.tutorial and s.time>t,"F1 resumes time")
	ui.open("pause")
	g._input(key)
	check(g.tutorial and ui.page=="" and g.tutor.goal(g).step==7,"F1 in pause")
	g._input(key)
	g.restore("lesson")
	s=g.s
	check(g.tutorial and g.tutor.goal(g).step==7,"resume")
	ui.open("lift")
	press(ui,"floor1")
	ui.open("pc")
	press(ui,"scope")
	press(ui,"online")
	press(ui,"sensor")
	s.freq=7
	s.amplitude=.67
	ui.setting("gain",2)
	press(ui,"band")
	press(ui,"filter")
	press(ui,"gain")
	press(ui,"gain")
	press(ui,"record")
	await g.capture_frame("learn_scope")
	press(ui,"save_trace")
	check(g.tutor.goal(g).step==8,"trace")
	s.files[-1].ok=false
	check(g.tutor.goal(g).step==7,"reject bad trace")
	s.files[-1].ok=true
	press(ui,"back")
	ui.controls.report.pressed.emit()
	check(ui.controls.choice0.disabled,"report needs field")
	press(ui,"back")
	press(ui,"back")
	ui.open("lift")
	press(ui,"floor4")
	ui.open("field_filter")
	for step in 3: press(ui,"service")
	for i in [1,0]:
		ui.index=i
		ui.open("scanner")
		press(ui,"log_scan")
	check(g.tutor.goal(g).id=="report","both stations")
	ui.open("lift")
	press(ui,"floor1")
	ui.open("pc")
	press(ui,"report")
	await g.capture_frame("learn_report")
	ui.controls["choice"+str(s.origin)].pressed.emit()
	press(ui,"back")
	press(ui,"back")
	check(g.tutor.goal(g).step==9 and s.score==1,"report")
	ui.open("lift")
	press(ui,"floor0")
	ui.open("bed")
	press(ui,"sleep")
	await g.capture_frame("learn_complete")
	check(g.field_next()==0 and g.ops.data.field.is_empty(),"new field shift")
	check(ui.page=="complete" and not g.tutorial and s.day==2 and not g.read_slot("auto").tutorial,"finish")
	g.simulate(.25)
	check(s.time>420.,"free play runs after completion")
	print("Tutorial 9 steps / F1 / reverse wells / resume / free play ",passed)
	return passed

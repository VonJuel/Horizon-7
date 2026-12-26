extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.start(false)
	g.intro=0.
	g.set_physics_process(false)
	g.s.registered=true
	g.s.event=99999.
	g.s.time=1500.75
	var ui=g.ui
	ui.open("scope")
	ui.controls.record.pressed.emit()
	for f in 154: await process_frame
	assert(g.s.trace.size()==600)
	await g.capture_frame("classification")
	ui.controls.choice2.pressed.emit()
	ui.open("")
	ui.parcel.insert(g)
	assert(g.ops.data.parcel_stage==0)
	for i in 3:
		ui.index=i
		ui.open("well")
		ui.measure()
		g.ops.data.samples[i].kind=i
	for i in 2:
		ui.index=i
		ui.open("scanner")
		ui.log_scan()
	ui.open("")
	assert(g.s.disk.size()==1 and g.s.disk[0].audio.size()==3 and g.s.disk[0].field.size()==2)
	g.body.position=Vector3(6.63,.02,-28.1)
	g.body.rotation.y=-PI/2
	g.cam.rotation.x=-.13
	g.notice_time=0.
	await g.capture_frame("shipping")
	g.body.position.z=-28.85
	g.cam.rotation.x=-.23
	await physics_frame
	g.ray.force_raycast_update()
	g.target=g.ray.get_collider()
	assert(g.target==g.station.dock.parcel.pack_solid)
	var key=InputEventKey.new()
	key.pressed=true
	key.physical_keycode=KEY_G
	g._input(key)
	assert(g.ops.data.parcel_stage==1)
	g.cooldown=0.
	g.interact()
	assert(ui.page=="packing")
	await g.capture_frame("manifest")
	ui.parcel.signature.text="  "
	ui.controls.sign.pressed.emit()
	assert(g.ops.data.parcel_stage==1)
	ui.parcel.signature.text="Смена 07"
	ui.controls.sign.pressed.emit()
	g.save_prefix="res://.godot/bore_test_"
	g.save_slot("packed")
	g.restore("packed")
	assert(g.ops.data.parcel_stage==2 and g.s.disk[0].note=="Смена 07")
	for j in 2: ui.parcel.interact(ui,"packing")
	g.body.position=Vector3(6.63,.02,-27.21)
	await g.capture_frame("carried")
	g.body.rotation.y=-PI/2
	g.cam.rotation.x=-.23
	await physics_frame
	g.ray.force_raycast_update()
	g.target=g.ray.get_collider()
	assert(g.target==g.station.dock.parcel.out_solid)
	var cash=g.ops.data.cash
	g.cooldown=0.
	g.interact()
	ui.parcel.deliver(ui)
	assert(g.s.sent and g.ops.data.cash==cash+500)
	ui.open("mail")
	assert(not ui.controls.has("listen_1"))
	ui.open("")
	var sent_time=g.s.time
	for rec in g.ops.data.samples: assert(is_equal_approx(rec.due,ui.acoustic.now(g)+1440.))
	g.save_prefix="res://.godot/bore_test_"
	var previous=g.ops.data.samples.duplicate(true)
	g.save_slot("delivery")
	g.ops.data.samples.clear()
	g.restore("delivery")
	assert(g.ops.data.samples==previous)
	g.next_day()
	ui.update_hud()
	ui.open("mail")
	assert(not ui.controls.has("listen_1"))
	g.s.time=sent_time-.01
	ui.update_hud()
	assert(not ui.controls.has("listen_1"))
	g.s.time=sent_time
	ui.update_hud()
	for i in 3:
		ui.controls["listen_"+str(i+1)].pressed.emit()
		var player=ui.session.windows.mail.get_node("BorePlayback")
		assert(player.playing and player.stream.get_length()>0)
		ui.controls.bore_stop.pressed.emit()
		assert(not player.playing)
	ui.open("")
	g.s.time=1980.0
	var time=ui.acoustic.now(g)
	g.next_day()
	assert(ui.acoustic.now(g)>time)
	print("BORE TEST PASSED")
	g.queue_free()
	await process_frame
	await process_frame
	quit()

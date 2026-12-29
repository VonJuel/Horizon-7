extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.save_prefix="res://.godot/banka_test_"
	g.start()
	g.intro=0.
	g.s.registered=true
	g.s.event=99999.
	g.set_physics_process(false)
	g.body.position=Vector3(5.16,.03,-28.34)
	g.body.rotation.y=PI
	g.cam.rotation.x=-.42
	var ui=g.ui
	var ops=g.ops
	ui.open("orders")
	assert(ui.controls.order13.disabled)
	ops.order(13)
	assert(ops.data.cart.is_empty())
	ops.post(3000,"Тест")
	g.notice_time=0.
	ui.open("orders")
	await g.capture_frame("banka_store")
	ui.controls.order13.pressed.emit()
	ops.order(13)
	assert(ops.data.cash==2400 and ui.controls.order13.disabled)
	ui.controls.cancel_order.pressed.emit()
	assert(ops.data.cash==4200)
	ui.controls.order13.pressed.emit()
	g.s.time=ops.data.due+.1
	ops.tick(.2)
	assert(ops.data.inbox.get(13)==1 and ui.controls.order13.disabled)
	ui.open("receiving")
	ui.controls.take13.pressed.emit()
	assert(ops.data.bot_owned and ops.data.inbox.is_empty())
	ops.order(13)
	assert(ops.data.cart.is_empty())
	ui.open("")
	g.notice_time=0.
	var robot=g.station.bot
	for f in 30: await process_frame
	print("BOT ",robot.position," player ",g.body.position)
	assert(robot.position.distance_to(g.body.position)<1.5)
	g.cam.rotation.x=-.69
	await g.capture_frame("banka_arrived")
	ui.open("journal")
	ui.controls.toggle_bot.pressed.emit()
	ui.open("")
	var stopped=robot.position
	g.body.position.x+=1.
	for f in 10: await process_frame
	assert(robot.position==stopped)
	g.save_slot("delivery")
	g.restore("delivery")
	assert(ops.data.bot_owned and not ops.data.bot_enabled)
	assert(g.station.bot.position.is_equal_approx(stopped))
	g.body.position=Vector3(0,.03,-6.32)
	g.body.rotation.y=0.
	ui.open("journal")
	ui.controls.recall_bot.pressed.emit()
	assert(ops.data.bot_enabled)
	g.station.bot.cd=0.
	for f in 8: await physics_frame
	assert(ops.data.sack.size()==1 and not g.cleanup.pieces.has("refuse_0_2"))
	var before=g.cleanup.pieces.size()
	while ops.data.sack.size()<g.cleanup.CAPACITY: ops.data.sack.append(0)
	g.station.bot.position=Vector3(0,.012,-13.)
	g.station.bot.collect()
	assert(g.cleanup.pieces.size()==before)
	g.build(1)
	assert(g.station.bot!=null)
	g.build(4)
	assert(not g.station.bot)
	g.build(0)
	assert(g.station.bot!=null)
	print("BANKA TEST PASSED")
	quit()


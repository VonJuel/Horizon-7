extends Control

# C04 mechanical service panel. The same state drives the drawing and the checks.
var g
var readout
var hint
const STEEL=Color("84a1ac")
const GOLD=Color("ffc464")
const MINT=Color("78efbe")
const DIM=Color("354a51")
const STEPS=["01    ФАЗИРОВКА","02    НАТЯЖЕНИЕ","03    ПРОБНЫЙ ПУСК"]

static func isolate(game):
	var d=game.ops.data
	if game.s.vent or not game.power() or game.s.bag[5]<1: return
	if d.vent_stage==0:
		d.vent_stage=1
		d.pulley=[game.rng.randi_range(1,7),game.rng.randi_range(1,7)]
		d.belt_goal=game.rng.randi_range(6,14)
		d.tension=0
		d.needle=0.
	game.ui.open("belt")

func setup(game):
	g=game
	var ui=g.ui
	var d=g.ops.data
	var stage=d.vent_stage
	ui.line("C04    /    ВЫТЯЖКА      •      "+STEPS[stage-1],24,ui.gold)
	readout=ui.line("",17,"a2c4cf")
	custom_minimum_size=Vector2(0,162)
	ui.col.add_child(self)
	hint=ui.line(["Совместите метки обоих шкивов с верхними рисками. Один шаг равен 45°.","Доведите натяжение до зелёной риски. Винты меняют усилие на 3 и 2 деления.","Нажмите «Пуск», когда стрелка в зелёной зоне. Срыв ослабит ремень."][stage-1],17)
	var r=ui.row()
	if stage==1:
		for wheel in 2:
			for sign in [-1,1]:
				ui.button(["Мотор","Турбина"][wheel]+("   −45°" if sign<0 else "   +45°"),turn.bind(wheel,sign),r,true,"wheel%d_%d"%[wheel,sign])
		ui.button("Установить ремень",advance,null,true,"mount")
	elif stage==2:
		for step in [-3,-2,2,3]:
			ui.button("Винт  %+d"%step,adjust.bind(step),r,true,"adjust"+str(step))
		ui.button("Затянуть контргайку",advance,null,true,"lock")
	else:
		ui.button("Пуск    /    Замкнуть привод",advance,r,true,"engage")
	refresh()

func ready_to_work():
	return g.ui.page=="belt" and g.power() and not g.s.vent and g.s.bag[5]>0

func turn(i,dir):
	if not ready_to_work() or g.ops.data.vent_stage!=1: return
	g.ops.data.pulley[i]=posmod(g.ops.data.pulley[i]+dir,8)
	refresh()

func adjust(step):
	if not ready_to_work() or g.ops.data.vent_stage!=2: return
	g.ops.data.tension=clampi(g.ops.data.tension+step,0,20)
	refresh()

func advance():
	if not ready_to_work(): return
	var d=g.ops.data
	match d.vent_stage:
		1:
			if d.pulley!=[0,0]: return
			d.vent_stage=2
		2:
			if d.tension!=d.belt_goal: return
			d.vent_stage=3
			d.needle=0.
		3:
			if absf(d.needle-.65)>.10:
				d.vent_stage=2
				d.tension=d.belt_goal-3
				g.play("spark3")
				g.notify("Срыв ремня   /   Снова натяните ремень")
			else:
				d.vent_stage=0
				g.s.vent=true
				d.vent_grace=300.
				g.station.refresh()
				g.ui.open("")
				g.arms.action("wrench")
				g.play("machine_on")
				g.life.report("C04   Вытяжка запущена. Воздух восстанавливается")
				return
	g.play("pwrench_hit1",null,-14.)
	g.ui.open("belt")

func refresh():
	var d=g.ops.data
	if d.vent_stage==1: g.ui.controls.mount.disabled=d.pulley!=[0,0]
	if d.vent_stage==2: g.ui.controls.lock.disabled=d.tension!=d.belt_goal
	readout.text="ВОЗДУХ    %02d%%      /      ПОМЕЩЕНИЯ D    %.1f °C      /      ПРИВОД    ОСТАНОВЛЕН"%[g.s.air,d.room_temp]
	queue_redraw()

func _process(dt):
	if not is_instance_valid(g) or not ready_to_work(): return
	var d=g.ops.data
	if d.vent_stage==3:
		d.needle=fposmod(d.needle+dt*.50,1.)
	refresh()

func legend(p,t,c):
	draw_string(get_theme_default_font(),p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,16,c)

func _draw():
	var d=g.ops.data
	draw_rect(Rect2(Vector2.ZERO,size),Color("081014"))
	draw_rect(Rect2(Vector2.ZERO,size),DIM,false,1.)
	if d.vent_stage==1:
		for i in 2:
			var center=Vector2(size.x*(.25+i*.5),82)
			draw_circle(center,55,DIM)
			draw_circle(center,49,Color("14232a"))
			draw_circle(center,16,STEEL,false,4,true)
			for tick in 8:
				var axis=Vector2.UP.rotated(tick*TAU/8.)
				draw_line(center+axis*33.,center+axis*47.,STEEL,3.,true)
			var dir=Vector2.UP.rotated(d.pulley[i]*TAU/8.)
			draw_line(center+dir*18.,center+dir*54.,MINT if d.pulley[i]==0 else GOLD,8.,true)
			draw_line(center+Vector2(0,-71),center+Vector2(0,-56),MINT,5.)
			legend(center+Vector2(71,6),str(d.pulley[i]*45)+"°",GOLD)
		return
	var tension=d.vent_stage==2
	var goal=d.belt_goal/20. if tension else .65
	var value=d.tension/20. if tension else d.needle
	var w=size.x-116.
	var zone=.018 if tension else .10
	legend(Vector2(58,33),"НАТЯЖЕНИЕ    %02d / %02d"%[d.tension,d.belt_goal] if tension else "ОБОРОТЫ    %04d об/мин"%int(value*2000.),GOLD)
	draw_rect(Rect2(58,58,w,36),DIM)
	draw_rect(Rect2(58+w*(goal-zone),58,w*zone*2.,36),Color("23835e"))
	for i in 21:
		var x=58+w*i/20.
		draw_line(Vector2(x,97),Vector2(x,111 if i%5==0 else 104),STEEL,2.)
		if i%5==0: legend(Vector2(x-8,137),str(i if tension else i*100),STEEL)
	var x=58+w*value
	draw_line(Vector2(x,49),Vector2(x,99),MINT if absf(value-goal)<=zone else GOLD,5.)

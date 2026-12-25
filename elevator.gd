extends RefCounted

# Floor geometry changes behind the closed doors. The car has one coordinate
# system on every level, including the surface. The player's pose stays in it.
const ORDER=[4,0,1,2,3]
const GLYPHS=[
	[14,17,17,31,17,17,17],[30,17,17,30,17,17,30],
	[15,16,16,16,16,16,15],[30,17,17,17,17,17,30],[31,17,17,17,17,17,17]
]
const GATE=.85
var g
var active=false
var destination=0
var origin=0
var elapsed=0.
var duration=0.
var shifted=false
var direction=1
var last_display=-1
var motor
var lining=ShaderMaterial.new()
var display=ImageTexture.new()
var pixels=Image.create(65,13,false,Image.FORMAT_RGB8)
var start_gap=0.
var heave=0.

func _init(game):
	g=game
	lining.shader=preload("res://shaft.gdshader")
	lining.set_shader_parameter("lining",preload("res://assets/industrial/shaft_panel.png"))
	display.set_image(pixels)

func indicator(world,point,angle):
	world.finish.brush(world,point,Vector3(1.26,.304,.035),"cargo_rail").rotation.y=angle
	var face=MeshInstance3D.new()
	world.add_child(face)
	face.mesh=QuadMesh.new()
	face.mesh.size=Vector2(1.18,.236)
	face.rotation.y=angle
	face.position=point+face.basis.z*.02
	face.material_override=StandardMaterial3D.new()
	face.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	face.material_override.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	face.material_override.albedo_texture=display

func furnish(world):
	indicator(world,Vector3(0,2.726,2.135),0.)
	indicator(world,Vector3(0,2.427,5.88),PI)
	for d in [-1,1]:
		var x=d*1.868
		for z in [3.05,4.95]:
			world.finish.brush(world,Vector3(x,1.63,z),Vector3(.086,.94,1.38),"cargo_rail")
			var window=MeshInstance3D.new()
			world.add_child(window)
			window.mesh=QuadMesh.new()
			window.mesh.size=Vector2(1.25,.79)
			window.rotation.y=-d*PI*.5
			window.position=Vector3(x-d*.049,1.63,z)
			window.material_override=lining
			for offset in [-.39,.39]:
				world.finish.brush(world,Vector3(x-d*.065,1.63,z+offset),Vector3(.045,.808,.053),"steel")
		world.finish.brush(world,Vector3(d*1.77,.96,4),Vector3(.074,.079,3.65),"metal")
		for z in [2.38,4.,5.62]:
			world.finish.brush(world,Vector3(d*1.847,.958,z),Vector3(.124,.12,.073),"steel")
	if not active: update_indicator(world.level,0)

func update_indicator(level,arrow):
	var value=level*3+arrow+2 if g.power() else 0
	if last_display==value: return
	last_display=value
	pixels.fill(Color("0a100f"))
	lining.set_shader_parameter("lamp",1. if g.power() else 0.)
	if g.power():
		var bright=Color("ffbf52")
		for k in 5:
			var code=ORDER[k]
			var tint=bright if code==level else Color("5c6662")
			for y in 7:
				for x in 5:
					if GLYPHS[code][y] & (16>>x): pixels.set_pixel(15+k*10+x,2+y,tint)
			if code==level or (arrow!=0 and code==destination):
				pixels.fill_rect(Rect2i(14+10*k,10,7,1),bright if code==level else Color("77f3ce"))
		if arrow!=0:
			for j in 4:
				for d in [-1,1]: pixels.set_pixel(7+j*d,5+arrow*(3-j),bright)
			pixels.fill_rect(Rect2i(7,2,1,7),bright)
	display.update(pixels)

func stop_motor():
	if is_instance_valid(motor):
		motor.stop()
		motor.queue_free()
	motor=null

func reset():
	stop_motor()
	active=false
	heave=0.
	lining.set_shader_parameter("travel",0.)

func request(floor_id):
	if active: return
	g.ui.open("")
	if not g.power(): return
	if g.body.position.z<2.48 or absf(g.body.position.x)>1.85:
		return g.notify("Войдите в кабину целиком")
	if floor_id==g.s.level:
		g.s.doors.lift=true
		g.station.set_door("lift")
		return
	for b in g.station.props.bodies.values():
		if is_instance_valid(b) and absf(b.position.z-2.)<.14+b.get_meta("extent").length()*.4 and absf(b.position.x)<.94:
			return g.notify("Груз мешает закрыть двери")
	origin=g.s.level
	destination=floor_id
	var spans=ORDER.find(destination)-ORDER.find(origin)
	direction=signi(spans)
	duration=2.25+abs(spans)*.72
	start_gap=1. if g.s.doors.get("lift",false) else 0.
	elapsed=0.
	shifted=false
	active=true
	g.s.doors.lift=false
	g.station.set_door("lift",false)
	gap(start_gap)
	g.body.velocity=Vector3.ZERO
	g.target=null
	g.notice_time=0.
	if start_gap>0.: g.play("door")
	update_indicator(origin,direction)

func gap(amount):
	for leaf in g.station.leaves.lift: leaf[0].position=leaf[1]+leaf[2]*amount

func tick(dt):
	if not active:
		update_indicator(g.s.level,0)
		return
	if not g.power():
		reset()
		g.s.doors.lift=false
		g.station.set_door("lift",false)
		update_indicator(g.s.level,0)
		return
	elapsed+=dt
	if elapsed<GATE:
		gap(start_gap*(1.-smoothstep(0.,GATE,elapsed)))
		return
	var t=clampf((elapsed-GATE)/duration,0.,1.)
	var distance=smoothstep(0.,1.,t)
	var speed=4.*t*(1.-t)
	if t<1. and not motor:
		motor=AudioStreamPlayer.new()
		g.add_child(motor)
		motor.stream=preload("res://assets/industrial/main_elevator.wav")
		motor.finished.connect(motor.play)
		motor.play()
		g.play("main_elevator_catch",null,-15.)
	if t>=.5 and not shifted:
		shifted=true
		g.station.props.snapshot(destination)
		g.build(destination,true)
	if t<1.:
		gap(0.)
		motor.pitch_scale=.72+speed*.34
		motor.volume_db=-21.+speed*9.
		heave=direction*.038*sin(TAU*t)+speed*.003*sin(elapsed*27.)
		lining.set_shader_parameter("travel",direction*distance*duration*2.25)
		var floor_index=roundi(lerpf(ORDER.find(origin),ORDER.find(destination),distance))
		update_indicator(ORDER[floor_index],direction)
		return
	heave=0.
	if motor:
		stop_motor()
		g.play("main_elevator_stop",null,-12.)
		g.play("door")
		g.s.doors.lift=true
		update_indicator(destination,0)
	var arrival=elapsed-GATE-duration
	gap(smoothstep(.16,GATE+.16,arrival))
	if arrival>=GATE+.16:
		active=false
		g.cooldown=.1
		g.notify("ABCDП"[destination]+"   /   "+g.STATION.FLOORS[destination])

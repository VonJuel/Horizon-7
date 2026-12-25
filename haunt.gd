extends RefCounted

# Only the next deadline and the previous scene survive a save.
# All source positions are in station coordinates, even after the player turns.
const BUS=&"Echoes"
const FOLEY=["boots1","boots2","boots3","boots4","rope1","rope3","concrete3",
	"splash_metal","airtank1","metal5","metal6","bustcrate1","static"]
var g
var rng=RandomNumberGenerator.new()
var cues=[]
var voices=[]
var room:AudioEffectReverb
var scene=""
var elapsed=0.
var quiet=0.
var outside=false
var last_step=null
var lamp
var energy=0.

func _init(game):
	g=game

func setup():
	rng.randomize()
	for id in FOLEY:
		g.sounds[id]=load("res://assets/echoes/"+id+".wav")
	if AudioServer.get_bus_index(BUS)<0:
		var bus=AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(bus,BUS)
		room=AudioEffectReverb.new()
		room.room_size=.78
		room.predelay_msec=34.
		room.damping=.56
		room.wet=.32
		AudioServer.add_bus_effect(bus,room)
	else:
		room=AudioServer.get_bus_effect(AudioServer.get_bus_index(BUS),0)
	apply_volume()

func apply_volume():
	var bus=AudioServer.get_bus_index(BUS)
	if bus<0: return
	AudioServer.set_bus_mute(bus,g.opt.echoes<=0.)
	AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(g.opt.echoes,.001)))
	if g.opt.echoes<=0.: stop()

func stop():
	for a in voices:
		if is_instance_valid(a):
			a.stop()
			a.queue_free()
	voices.clear()
	cues.clear()
	if is_instance_valid(lamp): lamp.light_energy=energy
	lamp=null
	last_step=null
	scene=""
	quiet=4.

func in_snow():
	return g.outdoors() and not g.station.polar.sheltered

func choose():
	var choices=["steps","pipes","ceiling"]
	if in_snow():
		choices=["snow","branches","ice"]
	else:
		if g.power(): choices.append("interference")
		if g.s.level in [2,3]: choices.append("shaft")
		if g.body.position.z>-12. and g.s.level!=4: choices.append("cables")
	choices.erase(g.ops.data.last_echo)
	return choices[rng.randi_range(0,choices.size()-1)]

func tick(dt):
	var d=g.ops.data
	if g.was_menu or g.tutorial or g.intro>0. or g.ui.page!="" or g.elevator.active or g.driving() or d.alarm>0. or d.quake>0. or g.opt.echoes<=0.:
		if scene!="": stop()
		quiet=4.
		return
	if scene=="":
		quiet-=dt
		if quiet<=0. and g.s.time>=d.horror: start(choose())
		return
	if outside!=in_snow() or (scene=="interference" and not g.power()):
		stop()
		return
	elapsed+=dt
	voices=voices.filter(func(a): return is_instance_valid(a))
	# Looking back cuts off the sequence. Nothing moves with the camera.
	if last_step!=null:
		var toward=g.cam.global_position.direction_to(last_step)
		if toward.dot(-g.cam.global_basis.z)>.58: cues.clear()
	if is_instance_valid(lamp):
		var dip=smoothstep(.22,.5,elapsed)*(1.-smoothstep(.61,1.35,elapsed))
		lamp.light_energy=energy*(1.-.68*dip)
	while not cues.is_empty() and elapsed>=cues[0].at:
		var c=cues.pop_front()
		var a=g.play(c.id,c.point,c.db)
		a.bus=BUS
		a.pitch_scale=c.pitch
		a.unit_size=4.
		a.max_distance=19.
		a.attenuation_filter_cutoff_hz=3900. if outside else 2150.
		a.panning_strength=1.25
		voices.append(a)
		if scene in ["steps","snow"]: last_step=c.point
	if voices.is_empty() and cues.is_empty(): stop()

func cue(at,id,point,db,pitch):
	cues.append({"at":at,"id":id,"point":point,"db":db,"pitch":pitch})

func start(id):
	stop()
	scene=id
	elapsed=0.
	outside=in_snow()
	room.wet=.075 if outside else .32
	var night=g.climate.daylight<.32 or (not outside and not g.power())
	g.ops.data.last_echo=id
	g.ops.data.horror=g.s.time+(rng.randf_range(66.,115.) if night else rng.randf_range(99.,182.))
	var p=g.body.position
	var back=g.body.global_basis.z
	var side=g.body.global_basis.x*(-1. if rng.randi()%2 else 1.)
	var wall=p+Vector3.UP*1.45+side*3.3+back*1.3
	match id:
		"steps","snow":
			var snow=id=="snow"
			var t=.08
			for i in 7:
				var pos=p+back*(7.6-.81*i)+side*(1.65+(.15 if i%2 else -.15))
				var key=("snow" if snow else "boots")+str([2,4,1,3,4,2,3][i])
				cue(t,key,pos,(-2. if snow else .5)+.18*i,rng.randf_range(.68,.81))
				t+=1.33 if i==3 else rng.randf_range(.48,.69)
		"pipes":
			for t in [.06,.33,.8]: cue(t,"metal6",wall,-15.,rng.randf_range(.49,.54))
			var far=p-side*5.+Vector3.UP*2.2
			for t in [3.46,3.73,4.2]: cue(t,"metal5",far,-8.,.44)
			cue(6.58,"concrete3",wall,-13.,.63)
		"ceiling":
			var roof=p+Vector3.UP*3.65
			cue(.04,"rope1",roof-side*3.,1.,.82)
			cue(1.53,"pushbox3",roof-side*1.8,-11.,.57)
			cue(3.74,"pushbox2",roof+side*2.,-9.,.5)
			cue(6.56,"metal7",roof+side*3.,-16.,.39)
		"interference":
			var source=wall
			var distance=9.
			for l in g.station.lamps:
				if not l[0].has_meta("downlight") or not l[0].visible: continue
				var dist=p.distance_to(l[0].position)
				if dist<distance:
					source=l[0].position
					distance=dist
					if g.opt.fx:
						lamp=l[0].get_meta("downlight")
						energy=lamp.light_energy
			cue(.02,"static",source,-7.,.79)
			cue(.31,"spark3",source,-20.,.63)
			cue(2.29,"static",source,-7.5,.42)
			cue(6.05,"doors_shut",wall,-10.,.68)
		"shaft":
			var below=p+Vector3.DOWN*4.
			cue(.01,"metal5",below-side*3.,-11.,.43)
			cue(1.84,"splash_metal",below,0.,.62)
			cue(4.53,"bigrumble",below+side*3.,-19.,.39)
			cue(7.46,"metal6",below,-15.,.48)
		"cables":
			var lift=Vector3(0,2.6,3.6)
			cue(.02,"rope1",lift,4.,.86)
			cue(2.46,"main_elevator_catch",lift,-12.,.53)
			cue(6.12,"doors_shut",lift,-5.,.81)
		"branches":
			cue(.01,"rope1",wall,1.,.96)
			cue(2.26,"bustcrate1",wall+side*2.,-14.,.61)
			cue(3.82,"snow2",wall,-2.,.59)
			cue(4.69,"snow4",wall+back,-2.,.72)
		"ice":
			cue(.03,"rope3",wall,4.,.58)
			cue(1.84,"bigrumble",wall+side*2.,-14.,.45)
			cue(4.46,"airtank1",p-side*5.,-17.,.38)
			cue(6.84,"bustcrate1",p-side*6.,-16.,.48)

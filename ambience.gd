extends RefCounted

# The clips are level-matched stereo excerpts. Only one can play at a time.
const PERIODS={
	"Рассвет":["pale_breeze","respite","dreamwell"],
	"День":["leave_it","respite","oil_rust_and_stardust"],
	"Закат":["quietly_lost","not_quite_home","eternal_suburbia"],
	"Ночь":["unholy_hall","infinite_hotel_hallway","abandoned_cinema"]
}
const DEPTHS=["underground_tunnel","infinite_storage_warehouse","water_pools"]
const OPEN_AIR=["eternal_suburbia","pale_breeze"]
var g
var rng=RandomNumberGenerator.new()
var player:AudioStreamPlayer
var elapsed=0.
var duck=1.
var preview:AudioStreamPlayer
var preview_time=0.
const GAIN_DB=3.

func _init(game):
	g=game
	rng.randomize()

func setup():
	player=AudioStreamPlayer.new()
	player.name="Ambience"
	g.add_child(player)
	preview=AudioStreamPlayer.new()
	g.add_child(preview)

func reset():
	if player:
		player.stop()
		player.stream_paused=false
		preview.stop()
	var d=g.ops.data
	if not d.has("ambient_wait") or d.ambient_wait>90.:
		d.ambient_wait=rng.randf_range(3.,6.)
	if not d.has("recent_tracks"): d.recent_tracks=[]

func choose():
	var pool=PERIODS[g.climate.phase].duplicate()
	if g.s.level in [2,3]:
		pool.append_array(DEPTHS)
	elif g.outdoors():
		for id in OPEN_AIR:
			if id not in pool: pool.append(id)
	for old in g.ops.data.recent_tracks: pool.erase(old)
	return pool[rng.randi_range(0,pool.size()-1)]

func begin(id):
	var d=g.ops.data
	player.stream=load("res://assets/ambience/"+id+".ogg")
	player.volume_db=-80.
	duck=1.
	elapsed=0.
	player.play()
	d.recent_tracks.push_front(id)
	if d.recent_tracks.size()>2: d.recent_tracks.pop_back()
	# Count this gap only after the last note, never during a menu or a ride.
	d.ambient_wait=rng.randf_range(50.,90.)

func gain(envelope):
	return GAIN_DB+linear_to_db(maxf(.00005,envelope*g.opt.ambience))

func audition():
	if preview.playing:
		preview.stop()
		return
	if g.opt.ambience<=0.: return
	preview.stream=load("res://assets/ambience/respite.ogg")
	preview.volume_db=-80.
	preview_time=0.
	preview.play(7.)

func tick(dt):
	if preview.playing:
		preview_time+=dt
		if g.ui.page!="settings" or preview_time>=12. or g.opt.ambience<=0.:
			preview.stop()
		else:
			preview.volume_db=gain(smoothstep(0.,.6,preview_time)*smoothstep(0.,1.,12.-preview_time))
	if g.ui.page=="settings" and g.ui.controls.has("audition"):
		var button=g.ui.controls.audition
		button.disabled=g.opt.ambience<=0. or g.music.playing
		button.text="Прервать прослушивание" if preview.playing else "Прослушать эмбиент"
	if g.was_menu or g.intro>0.: return
	var d=g.ops.data
	if g.opt.ambience<=0. or g.ui.page=="dead":
		player.stop()
		player.stream_paused=false
		return
	var paused=g.ui.page!="" and g.ui.page not in g.ui.live
	var blocked=paused or g.music.playing or not g.power() or d.alarm>0. or d.quake>0.
	var busy=g.elevator.active or g.driving() or g.echoes.scene!=""
	if not player.playing and not player.stream_paused:
		if blocked or busy: return
		d.ambient_wait-=dt
		if d.ambient_wait<=0.: begin(choose())
		return
	# Hold the current phrase through alarms instead of losing an entire play window.
	if blocked:
		duck=move_toward(duck,0.,dt*4.)
		if duck<=0. or g.music.playing or paused:
			duck=0.
			player.stream_paused=true
			return
	else:
		player.stream_paused=false
		var target=.32 if busy else 1.
		duck=move_toward(duck,target,dt*(1.8 if target<duck else .65))
	elapsed+=dt
	var left=player.stream.get_length()-elapsed
	var fade=smoothstep(0.,3.,elapsed)*smoothstep(0.,5.,left)
	player.volume_db=gain(fade*duck)

extends Node3D

var time_text
var weather_text
var temp_text
var date_text
var mono=SystemFont.new()

func piece(p,sz,color,lit=false):
	var b=MeshInstance3D.new()
	add_child(b)
	b.mesh=BoxMesh.new()
	b.mesh.size=sz
	b.position=p
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	mat.roughness=.56
	if lit: mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	b.material_override=mat
	return b

func inscription(y,sz,color,caption=""):
	var l=Label3D.new()
	add_child(l)
	l.font=mono
	l.font_size=64
	l.pixel_size=sz/64.
	l.position=Vector3(0,y,.018)
	l.modulate=Color(color)
	l.outline_size=0
	l.text=caption
	return l

func _ready():
	mono.font_names=PackedStringArray(["Consolas","DejaVu Sans Mono"])
	# Polymer strap, steel screws and a recessed electroluminescent dial.
	# Closed, faceted rubber band around the sleeve. The dial is the origin.
	for k in 16:
		var angle=k*TAU/16.
		var center=Vector3(0.,0.,-.100)+Vector3.BACK.rotated(Vector3.RIGHT,angle)*.086
		var link=piece(center,Vector3(.071,.035,.017),"212525" if k!=8 else "75766b")
		link.rotation.x=angle
	piece(Vector3(0,0,-.024),Vector3(.087,.149,.034),"202526")
	for side in [-1,1]:
		for j in 4: piece(Vector3(0,side*(.059+.005*j),-.005),Vector3(.09,.002,.004),"393e3d")
		piece(Vector3(side*.082,-.015,.001),Vector3(.01,.025,.012),"ce7030" if side==1 else "888577")
	piece(Vector3.ZERO,Vector3(.158,.12,.021),"171a18")
	piece(Vector3(0,0,.011),Vector3(.145,.11,.004),"676457")
	piece(Vector3(0,0,.014),Vector3(.14,.106,.003),"101918")
	piece(Vector3(0,-.004,.016),Vector3(.128,.084,.002),"a3d4b8",true)
	for side in [-1,1]:
		for edge in [-1,1]:
			piece(Vector3(.071*edge,.054*side,.015),Vector3(.005,.005,.002),"bcc4b4")
	inscription(.046,.009,"ffbf6c","ПОЛЮС   •   07")
	date_text=inscription(.029,.009,"1a3832")
	time_text=inscription(.007,.033,"0b2421")
	weather_text=inscription(-.017,.011,"0f2822")
	temp_text=inscription(-.034,.010,"0f2822")

func update_face(g):
	var c=g.climate
	time_text.text=c.clock
	date_text.text="ДЕНЬ %02d  •  %s"%[g.s.day,c.phase.to_upper()]
	weather_text.text="%s  %.0f°C"%[c.condition.to_upper(),c.temperature]
	temp_text.text="ТЕЛО %.1f°C"%g.s.heat

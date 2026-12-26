extends RefCounted
var world
var group: Node3D
var carrier=Node3D.new()
var pack_solid: StaticBody3D
var out_solid: StaticBody3D
var pack_titles: Array = ["G Вложить дискету", "E Подписать лист", "E Закрыть", "E Взять коробку", "Коробка в руках", "Отправлено"]
var out_titles: Array = ["пункт сбора", "пункт сбора", "пункт сбора", "пункт сбора", "E Поставить в пункт сбора", "отправлено"]
var box_parts: Array = []
var disk_parts: Array = []
var lid: MeshInstance3D
var scribble: MeshInstance3D
var paper=[]
var box_table: Vector3
var box_niche: Vector3

func _init(world, x: float, z: float) -> void:
	self.world = world
	group = Node3D.new()
	world.add_child(group)
	var p: Vector3 = Vector3(x + 3.22, 0, z - 0.85)
	var o: Vector3 = Vector3(x + 3.22, 0, z + 0.79)
	box_table = p + Vector3(0, 1.13, 0)
	box_niche = o + Vector3(-0.33, 0.92, 0)
	pack_solid = world.solid(p + Vector3.UP * 0.67, Vector3(1.12, 1.34, 1.43), "packing", pack_titles[0])
	out_solid = world.solid(o + Vector3.UP * 0.67, Vector3(1.12, 1.34, 1.43), "outbox", out_titles[0])
	_table(p)
	_outbox(o)
	_box()
	group.add_child(carrier)
	for part in box_parts+paper+[scribble]: part.reparent(carrier,false)
	_sign(p + Vector3(0, 1.99, 0), 0)
	_sign(o + Vector3(0, 1.99, 0), 1)
	sync(0)

func _part(pos: Vector3, size: Vector3, hex: String) -> MeshInstance3D:
	var skins={"8a6a45":"bench","6f5232":"metal","b58328":"barrel_yellow","bd942c":"hazard","bc8d2d":"cargo_rail","483f33":"steel","a97c50":"wood","b78a5a":"wood","806348":"wood"}
	if skins.has(hex): return world.finish.brush(group,pos,size,skins[hex])
	return world.box(pos,size,hex,group)

func _table(p: Vector3) -> void:
	_part(p + Vector3(0, 0.94, 0), Vector3(1.3, 0.08, 1.5), "8a6a45")
	for lp in [Vector3(-0.55, 0.45, -0.65), Vector3(-0.55, 0.45, 0.65), Vector3(0.55, 0.45, -0.65), Vector3(0.55, 0.45, 0.65)]:
		_part(p + lp, Vector3(0.1, 0.9, 0.1), "6f5232")
	var sp=p+Vector3(0,.982,.47)
	paper.append(_part(sp,Vector3(.25,.004,.31),"f2f2ea"))
	for i in 4:
		paper.append(_part(sp+Vector3(0,.004,-.09+i*.05),Vector3(.16,.002,.008),"3a3a3a"))
	scribble = _part(sp + Vector3(0.02, 0.004, 0.1), Vector3(0.08, 0.002, 0.016), "1a1a6e")

func _outbox(o: Vector3) -> void:
	_part(o+Vector3(0,.38,0),Vector3(1.03,.76,1.24),"b58328")
	_part(o+Vector3(0,1.23,0),Vector3(1.03,.1,1.24),"bd942c")
	_part(o+Vector3(.13,.97,0),Vector3(.6,.42,1.24),"262422")
	for side in [-1,1]:
		_part(o+Vector3(-.34,.97,side*.5),Vector3(.35,.42,.24),"bc8d2d")
	_part(o+Vector3(-.52,.41,0),Vector3(.03,.46,.88),"483f33")
	for i in 5:
		_part(o+Vector3(-.54,.26+.07*i,0),Vector3(.02,.021,.68),"171b1d")
	_part(o+Vector3(-.53,1.23,0),Vector3(.03,.046,.24),"5dcc9f")

func _bpart(off: Vector3, size: Vector3, hex: String) -> MeshInstance3D:
	var m: MeshInstance3D = _part(box_table + off, size, hex)
	m.set_meta("off", off)
	box_parts.append(m)
	return m

func _box() -> void:
	_bpart(Vector3(0, -0.14, 0), Vector3(0.44, 0.02, 0.52), "a97c50")
	for w in [[Vector3(-0.21, 0, 0), Vector3(0.02, 0.28, 0.52)], [Vector3(0.21, 0, 0), Vector3(0.02, 0.28, 0.52)], [Vector3(0, 0, -0.25), Vector3(0.4, 0.28, 0.02)], [Vector3(0, 0, 0.25), Vector3(0.4, 0.28, 0.02)]]:
		_bpart(w[0], w[1], "a97c50")
	lid = _bpart(Vector3(0, 0.15, 0), Vector3(0.44, 0.02, 0.52), "b78a5a")
	_bpart(Vector3(0,-.055,0),Vector3(.39,.15,.47),"806348")
	for d in [[Vector3(-0.02, 0.026, 0.03), Vector3(0.09, 0.012, 0.09), "1a4fd6"], [Vector3(-0.02, 0.034, 0.038), Vector3(0.055, 0.004, 0.03), "f5f5f5"], [Vector3(0.015, 0.030, 0.03), Vector3(0.024, 0.012, 0.032), "9aa0a6"]]:
		disk_parts.append(_part(box_table + d[0], d[1], d[2]))

func _sign(pos: Vector3, index: int) -> void:
	var root=world.finish.group_at(group,pos+Vector3(.63,0,0),-PI/2)
	world.finish.brush(root,Vector3.ZERO,Vector3(1.23,.42,.03),"cargo_rail","steel")
	var face=MeshInstance3D.new()
	root.add_child(face)
	face.mesh=QuadMesh.new()
	face.mesh.size=Vector2(1.22,.41)
	face.position.z=.018
	var ink=ShaderMaterial.new()
	ink.shader=preload("res://door_sign.gdshader")
	ink.set_shader_parameter("sign_face",preload("res://assets/industrial/room_sign.png"))
	ink.set_shader_parameter("patina",preload("res://assets/industrial/junction.png"))
	ink.set_shader_parameter("lettering",preload("res://assets/industrial/parcel_ink.png"))
	ink.set_shader_parameter("grid",Vector2(1,2))
	ink.set_shader_parameter("cell",Vector2(0,index))
	face.material_override=ink

func sync(stage: int) -> void:
	var s: int = clampi(stage, 0, 5)
	var pos: Vector3 = box_niche if s == 5 else box_table
	var open: bool = s < 3
	carrier.transform=Transform3D.IDENTITY
	for m in box_parts:
		m.position = pos + m.get_meta("off")
	lid.position = pos + (Vector3(0.3, 0.345, 0) if open else Vector3(0, 0.15, 0))
	lid.rotation.z = -1.9 if open else 0.0
	for m in disk_parts:
		m.visible = s == 1 or s == 2
	var base=pos+Vector3(0,.164,0) if s>=3 else (pos+Vector3(-.09,.126,0) if s==2 else box_table+Vector3(0,-.148,.47))
	paper[0].position=base
	for i in 4: paper[i+1].position=base+Vector3(0,.004,-.09+i*.05)
	scribble.position=base+Vector3(.02,.004,.1)
	scribble.visible = s>=2
	if s==4: carry()
	pack_solid.set_meta("title", pack_titles[s])
	out_solid.set_meta("title", out_titles[s])


func carry():
	var cam=world.g.cam
	var pose=cam.global_transform.translated_local(Vector3(0,-.29,-.52))
	pose=pose.rotated_local(Vector3.UP,PI*.5).scaled_local(Vector3.ONE*.62)
	carrier.global_transform=pose.translated_local(-box_table)

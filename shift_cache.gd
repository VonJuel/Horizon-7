extends RefCounted
# 1974: полевой ящик геофизиков на снегу, позади вешка с лампой.

const SITE := Vector3(-32, 0, -71)
var beacon
var light

func build(p):
	for side in [-1,1]:
		p.block(SITE + Vector3(side*.55,.04,0), Vector3(.18,.12,1.14),"wood",Vector2.ONE,"wood",false)
	p.block(SITE + Vector3(0, 0.14, 0), Vector3(1.6, 0.1, 0.98), "steelcase", Vector2.ONE, "steelcase", false)
	p.block(SITE + Vector3(0, 0.56, -0.45), Vector3(1.6, 0.84, 0.08), "steelcase", Vector2.ONE, "rust", false)
	p.block(SITE + Vector3(-0.76, 0.56, 0), Vector3(0.08, 0.84, 0.9), "steelcase", Vector2.ONE, "rust", false)
	p.block(SITE + Vector3(0.76, 0.56, 0), Vector3(0.08, 0.84, 0.9), "steelcase", Vector2.ONE, "rust", false)
	p.block(SITE + Vector3(0, 0.38, 0.45), Vector3(1.6, 0.48, 0.08), "steelcase", Vector2.ONE, "rust", false)
	p.w.box(SITE + Vector3(-0.3, 0.34, 0.505), Vector3(0.16, 0.14, 0.02), "6f4a33")
	p.w.box(SITE + Vector3(0.2, 0.24, 0.505), Vector3(0.1, 0.2, 0.02), "6f4a33")
	p.block(SITE + Vector3(0, 0.42, 0.02), Vector3(1.36, 0.46, 0.78), "wood", Vector2.ONE, "wood", false)
	p.w.box(SITE + Vector3(0, 0.68, 0.1), Vector3(0.44, 0.06, 0.32), "d9c89b")
	p.w.box(SITE + Vector3(0, 0.725, 0.08), Vector3(0.4, 0.02, 0.26), "e6d8ae")
	p.w.box(SITE + Vector3(0, 0.745, 0.2), Vector3(0.06, 0.06, 0.02), "b32735")
	p.w.box(SITE + Vector3(0.34, 0.66, 0.05), Vector3(0.16, 0.02, 0.24), "cfc7a6")
	p.w.box(SITE + Vector3(-0.55, 0.53, 0.5), Vector3(0.1, 0.16, 0.05), "a9863c")
	p.w.box(SITE + Vector3(0.55, 0.53, 0.5), Vector3(0.1, 0.16, 0.05), "a9863c")
	p.w.box(SITE + Vector3(-0.45, 0.38, 0.505), Vector3(0.1, 0.5, 0.03), "2b3138")
	p.w.box(SITE + Vector3(0.45, 0.38, 0.505), Vector3(0.1, 0.5, 0.03), "2b3138")
	p.w.box(SITE + Vector3(-0.45, 0.56, -0.505), Vector3(0.1, 0.84, 0.03), "2b3138")
	p.w.box(SITE + Vector3(0.45, 0.56, -0.505), Vector3(0.1, 0.84, 0.03), "2b3138")
	var lid=p.block(SITE+Vector3(0,1.423,-.54),Vector3(1.6,.075,.98),"steelcase",Vector2.ONE,"rust",false)
	lid.rotation.x=1.35
	for i in 9:
		p.w.box(SITE+Vector3(1.04,.14+i*.28,-.55),Vector3(.075,.28,.075),"bc3622" if i%2 else "e9dfcd")
	p.bar(SITE+Vector3(1.04,2.5,-.55),SITE+Vector3(1.12,3.13,-.6),.018,"rust")
	p.bar(SITE+Vector3(1.12,3.13,-.6),SITE+Vector3(1.35,2.91,-.63),.015,"rust")
	beacon=p.bulb(SITE+Vector3(1.04,2.53,-.55),"ffae52",Vector3(.18,.21,.18))
	light=p.w.light(SITE+Vector3(1.04,2.49,-.39),"ff7532",2.4,4.8,"red")
	p.w.solid(SITE + Vector3(0, 0.52, 0), Vector3(1.6, 1.04, 0.98), "shift_cache", "Чужая смена   /   Открыть журнал")

const PATH: Array[Vector3] = [
	Vector3(-0.9, 0.0, -39.2),
	Vector3(-3.0, 0.0, -45.0),
	Vector3(-7.4, 0.0, -48.8),
	Vector3(-13.2, 0.0, -55.6),
	Vector3(-21.4, 0.0, -61.8),
	SITE + Vector3(0,0,1.1),
]
var second: MultiMeshInstance3D
const NEXT: Array[Vector3] = [
	Vector3(-33,0,-70),Vector3(-39,0,-74),Vector3(-46,0,-81),
	Vector3(-57,0,-85),Vector3(-69,0,-94),Vector3(-79,0,-97),
	Vector3(-90,0,-103),Vector3(-94,0,-106),Vector3(-94,0,-108.65)]
const STEP := 0.75
const CLEAR_R := 2.4

var prints: MultiMeshInstance3D

static func near_path(pos: Vector3) -> bool:
	if pos.z> -36. or pos.z< -112. or pos.x>3. or pos.x< -97.: return false
	return close_to(pos,PATH) or close_to(pos,NEXT)

static func close_to(pos: Vector3,path:Array[Vector3]) -> bool:
	var px := pos.x
	var pz := pos.z
	var r2 := CLEAR_R * CLEAR_R
	for i in path.size() - 1:
		var a := path[i]
		var b := path[i + 1]
		if px < minf(a.x, b.x) - CLEAR_R or px > maxf(a.x, b.x) + CLEAR_R:
			continue
		if pz < minf(a.z, b.z) - CLEAR_R or pz > maxf(a.z, b.z) + CLEAR_R:
			continue
		var ex := b.x - a.x
		var ez := b.z - a.z
		var len2 := ex * ex + ez * ez
		var t := 0.0
		if len2 > 0.000001:
			t = clampf(((px - a.x) * ex + (pz - a.z) * ez) / len2, 0.0, 1.0)
		var dx := px - a.x - ex * t
		var dz := pz - a.z - ez * t
		if dx * dx + dz * dz < r2:
			return true
	return false

func trail(p,path:Array[Vector3]) -> MultiMeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE
	var mat := p.g.tracks.mat.duplicate() as ShaderMaterial
	mat.set_shader_parameter("clock", 0.0)
	mesh.material = mat

	var samples := PackedVector3Array()
	var last := path.size() - 1
	for i in last:
		var p0 := path[maxi(i - 1, 0)]
		var p1 := path[i]
		var p2 := path[i + 1]
		var p3 := path[mini(i + 2, last)]
		var sub := maxi(4, int(p1.distance_to(p2) / 0.5))
		for j in sub:
			samples.append(_cr(p0, p1, p2, p3, float(j) / float(sub)))
	samples.append(path[last])

	var cum := PackedFloat32Array([0.0])
	for i in range(1, samples.size()):
		cum.append(cum[i - 1] + samples[i - 1].distance_to(samples[i]))
	var total := cum[cum.size() - 1]

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	var count := int(total / STEP)
	var skip_i := (count - 4) if count > 8 else -1
	mm.instance_count = (count - 1) if skip_i >= 0 else count
	var n := 0
	var k := 0
	for i in count:
		if i == skip_i:
			continue
		var d := STEP * (float(i) + 0.5)
		while k < samples.size() - 2 and cum[k + 1] < d:
			k += 1
		var seg := cum[k + 1] - cum[k]
		var t := 0.0 if seg <= 0.0 else clampf((d - cum[k]) / seg, 0.0, 1.0)
		var pos := samples[k].lerp(samples[k + 1], t)
		var dir := samples[mini(k + 1, samples.size() - 1)] - samples[maxi(k - 1, 0)]
		var yaw := atan2(-dir.x, -dir.z)
		var side := -1. if i%2==0 else 1.
		mm.set_instance_transform(n, p.g.tracks.foot_pose(pos, yaw, side))
		mm.set_instance_custom_data(n, Color(0.0, side, 0.0, 1.0))
		n += 1

	var trail_node = MultiMeshInstance3D.new()
	trail_node.multimesh = mm
	trail_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail_node.visible = false
	p.w.add_child(trail_node)
	return trail_node

static func _cr(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * (2.0 * p1 + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t3)

static func slip(ui) -> void:
	var sheet := Control.new()
	sheet.custom_minimum_size = Vector2(874, 360)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.col.add_child(sheet)
	var ink := "2a2620"
	ui.rect(sheet, Vector2(0, 0), Vector2(874, 360), "8a7a58")
	ui.rect(sheet, Vector2(3, 3), Vector2(868, 354), "e9dfc6")
	ui.rect(sheet, Vector2(7, 7), Vector2(860, 346), "8a7a58")
	ui.rect(sheet, Vector2(10, 10), Vector2(854, 340), "e9dfc6")
	ui.rect(sheet, Vector2(96, 86), Vector2(2, 200), "a8352c")
	ui.overlay.text_at(sheet, "ПОЛЕВОЙ ЖУРНАЛ   /   ГОРИЗОНТ–7", Vector2(28, 16), Vector2(600, 30), 21, ink)
	ui.overlay.text_at(sheet, "17.12.1974", Vector2(724, 18), Vector2(120, 22), 16, ink)
	ui.overlay.text_at(sheet, "СМЕНА № 04", Vector2(28, 48), Vector2(240, 20), 14, ink)
	ui.rect(sheet, Vector2(24, 74), Vector2(826, 2), "8a7a58")
	ui.rect(sheet, Vector2(24, 79), Vector2(826, 1), "8a7a58")
	var rows := [
		"01:42 • Вышел к посту. На станции остался один дежурный.",
		"02:17 • Принял вызов из пустой кабины лифта. Голос мой.",
		"02:31 • Проверил кабель. Обрыв под снегом с осени.",
	]
	for i in rows.size():
		var y := 104 + i * 46
		ui.overlay.text_at(sheet, rows[i], Vector2(112, y), Vector2(704, 22), 17, ink)
		ui.rect(sheet, Vector2(112, y + 30), Vector2(704, 1), "c9b990")
	ui.rect(sheet, Vector2(24, 290), Vector2(826, 1), "8a7a58")
	ui.overlay.text_at(sheet, "Дежурный геофизик                                  И. Серов", Vector2(28, 306), Vector2(810, 22), 17, ink)
	var stamp = ui.overlay.text_at(sheet, "КОПИЯ", Vector2(596, 23), Vector2(116, 42), 34, "a8352c")
	stamp.pivot_offset = Vector2(58, 21)
	stamp.rotation = -0.09

static func mail(ui) -> void:
	var g = ui.g
	var d = g.ops.data
	var s = int(d.case_stage)
	ui.line("ЧУЖАЯ СМЕНА    /    Ночной диспетчер    •    850 руб.", 17, ui.gold)
	if s == 0:
		ui.line("На записи с камеры у северных ворот видны свежие следы.", 17, ui.gold)
		ui.line("Следы уходят влево, в тайгу. На правом ботинке нет каблука.", 17, ui.gold)
	elif s == 1:
		ui.line("В какое время Серов принял вызов из кабины лифта?", 17, ui.gold)
		var choices=ui.row()
		for i in 3:
			ui.button(["01∶42","02∶17","02∶31"][i],send.bind(ui,i),choices,true,"case"+str(i))
	else:
		ui.line("Перевёл 850 руб. Поднял чертежи. В 1974 году лифта на станции ещё не было.", 17, ui.gold)
		ui.line("Но вызов в 02∶17 кто-то принял. Не перезванивай.", 17, ui.gold)
	if s>0: preload("res://witness.gd").report(ui)
	if s>0: ui.link("Посмотреть копию журнала","archive")


static func send(ui, i) -> void:
	var g = ui.g
	var d = g.ops.data
	if ui.page != "mail":
		g.notify("Отправка доступна только из окна почты")
		return
	if not g.power():
		g.notify("Нет питания: канал ГЕОС молчит")
		return
	if d.attack:
		g.notify("Идёт атака: канал ГЕОС перехвачен")
		return
	if int(d.case_stage) == 0:
		g.notify("Улика не найдена: нечего отправлять")
		return
	if int(d.case_stage) == 2:
		g.notify("Дело «Чужая смена» уже сдано")
		return
	if i != 1:
		g.notify("Серов не подтверждал это время. Сверь журнал")
		return
	d.case_stage = 2
	g.ops.post(850, "Чужая смена")
	g.s.history.append("Чужая смена: вызов из «лифта» в 02∶17 (журнал Серова) — сдано в ГЕОС")
	g.play("ok")
	ui.open("mail")

var echo_pending=false
var spotted=false

func update(p,_dt):
	var g=p.g
	var fresh=g.ops.data.case_stage==0
	var active=fresh and not g.tutorial
	prints.visible=active and p.squall<.8
	second.visible=not fresh and not g.ops.data.fled and p.squall<.8
	var pulse=fmod(p.elapsed,3.4)
	var lit=active and (pulse<.19 or (pulse>.4 and pulse<.62))
	beacon.visible=lit
	light.visible=lit
	if g.ui.page!="" or g.driving() or g.tutorial: return
	if echo_pending:
		echo_pending=false
		if g.opt.echoes>0. and g.ops.data.alarm<=0.: g.echoes.start("snow")
	if prints.visible and not spotted and g.body.position.distance_to(PATH[0])<3.:
		spotted=true
		g.notify("Свежие следы уходят влево. У правого ботинка нет каблука.")

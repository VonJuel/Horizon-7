extends Control

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	rng.seed = 19981231
	draw_set_transform(Vector2.ZERO, 0.0, size / Vector2(640.0, 360.0))
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(640, 0), Vector2(640, 262), Vector2(0, 262)]), PackedColorArray([Color("0a1130"), Color("0a1130"), Color("2e8f85"), Color("2e8f85")]))
	for i in 18:
		draw_rect(Rect2(Vector2(rng.randf_range(0.0, 636.0), rng.randf_range(6.0, 198.0)), Vector2.ONE * (1.0 + float(rng.randi() % 2))), Color(0.81, 0.9, 1.0, rng.randf_range(0.3, 0.85)))
	var pts: PackedVector2Array = PackedVector2Array()
	for i in 26:
		var a: float = lerpf(-2.5, -0.7, i / 25.0)
		pts.append(Vector2(320, 452) + Vector2(cos(a), sin(a)) * (318.0 + sin(a * 6.0) * 5.0))
	draw_polyline(pts, Color(0.55, 1.0, 0.85, 0.3), 2.0)
	draw_polyline(pts, Color(0.5, 0.85, 1.0, 0.14), 5.0)
	_ridge(262.0, 196.0, Color("416f8d"), Color("d7e6f0"), 7.0)
	draw_polygon(PackedVector2Array([Vector2(0, 260), Vector2(640, 260), Vector2(640, 360), Vector2(0, 360)]), PackedColorArray([Color("dfe9f0"), Color("dfe9f0"), Color("f6fbfe"), Color("f6fbfe")]))
	_ridge(286.0, 224.0, Color("2a4f6f"), Color("e5f0f6"), 8.0)
	_ridge(308.0, 254.0, Color("1b3856"), Color("f2f8fb"), 9.0)
	for i in 16:
		draw_rect(Rect2(Vector2(rng.randf_range(4.0, 636.0), rng.randf_range(300.0, 356.0)), Vector2.ONE), Color(1, 1, 1, rng.randf_range(0.4, 0.95)))
	for i in 9:
		var b: Vector2 = Vector2(rng.randf_range(14.0, 350.0), rng.randf_range(318.0, 348.0))
		var h: float = rng.randf_range(22.0, 42.0)
		draw_rect(Rect2(b + Vector2(-1, -6), Vector2(2, 7)), Color("0b1f33"))
		for k in 3:
			draw_colored_polygon(PackedVector2Array([Vector2(b.x, b.y - 5.0 - h * (0.52 + 0.26 * k)), Vector2(b.x - h * 0.3 * (1.0 - 0.28 * k), b.y - 5.0 - h * 0.26 * k), Vector2(b.x + h * 0.3 * (1.0 - 0.28 * k), b.y - 5.0 - h * 0.26 * k)]), Color("0b1f33"))
	_tower()
	_house()
func _ridge(base: float, top: float, col: Color, snow: Color, cap: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array([Vector2(-2, base)])
	var x: float = -2.0
	while x < 640.0:
		x += rng.randf_range(26.0, 48.0)
		pts.append(Vector2(x, rng.randf_range(top, top + 22.0)))
		x += rng.randf_range(22.0, 38.0)
		pts.append(Vector2(x, base - rng.randf_range(16.0, 27.0)))
	pts.append(Vector2(x, base))
	draw_colored_polygon(pts, col)
	for j in range(1, pts.size() - 1, 2):
		draw_colored_polygon(PackedVector2Array([pts[j], pts[j].lerp(pts[j-1],0.31), pts[j]+Vector2(2,cap*.66), pts[j].lerp(pts[j+1],0.38)]), snow)
func _tower() -> void:
	var bx: float = 492.0
	var by: float = 322.0
	var ty: float = 150.0
	draw_colored_polygon(PackedVector2Array([Vector2(464, 326), Vector2(476, 318), Vector2(508, 318), Vector2(520, 326)]), Color("f4f9fc"))
	for k in 6:
		var w0: float = lerpf(15.0, 3.0, k / 6.0)
		var w1: float = lerpf(15.0, 3.0, (k + 1) / 6.0)
		var y0: float = lerpf(by, ty, k / 6.0)
		var y1: float = lerpf(by, ty, (k + 1) / 6.0)
		draw_colored_polygon(PackedVector2Array([Vector2(bx - w0, y0), Vector2(bx + w0, y0), Vector2(bx + w1, y1), Vector2(bx - w1, y1)]), Color("e0452f") if k % 2 == 0 else Color("f3f3f3"))
		draw_line(Vector2(bx - w0, y0), Vector2(bx + w1, y1), Color(0.06, 0.1, 0.16, 0.45), 1.0)
	draw_circle(Vector2(bx, ty - 2.0), 2.0, Color("ff5a4a"))
	for lvl in 2:
		var y: float = ty + 42.0 + lvl * 44.0
		for e in 2:
			var side: float = -1.0 if e == 0 else 1.0
			var wp: Vector2 = Vector2(bx + side * lerpf(15.0, 3.0, (y - ty) / 172.0), y)
			var an: Vector2 = Vector2(bx + side * (38.0 + lvl * 10.0), by + 6.0 + lvl * 3.0)
			draw_line(wp, an, Color(0.75, 0.85, 0.95, 0.4), 1.0)
			draw_rect(Rect2(wp.lerp(an, 0.5) - Vector2(0.5, 0.5), Vector2.ONE), Color("ffd9a0"))
	var dc: Vector2 = Vector2(bx - 20.0, 240.0)
	draw_line(dc + Vector2(11, 0), dc + Vector2(3, 0), Color("9fb3c8"), 1.0)
	draw_colored_polygon(PackedVector2Array([dc + Vector2(3, -9), dc + Vector2(8, -5), dc + Vector2(9, 0), dc + Vector2(8, 5), dc + Vector2(3, 9), dc + Vector2(-4, 0)]), Color("dde7ee"))
func _house() -> void:
	var o: Vector2 = Vector2(552, 292)
	draw_rect(Rect2(o, Vector2(64, 36)), Color("4a3a33"))
	draw_colored_polygon(PackedVector2Array([o + Vector2(-7, 0), o + Vector2(32, -19), o + Vector2(71, 0)]), Color("eaf2f7"))
	draw_rect(Rect2(o + Vector2(46, -22), Vector2(7, 16)), Color("5c483e"))
	draw_rect(Rect2(o + Vector2(45, -23), Vector2(9, 3)), Color("f4f9fc"))
	draw_rect(Rect2(o + Vector2(27, 22), Vector2(9, 14)), Color("241d1a"))
	draw_rect(Rect2(o + Vector2(-8, 32), Vector2(80, 9)), Color(1, 1, 1, 0.85))
	for k in 2:
		var wp: Vector2 = o + Vector2(10 + k * 32, 12)
		draw_rect(Rect2(wp - Vector2(4, 4), Vector2(19, 17)), Color(1.0, 0.7, 0.35, 0.16))
		draw_rect(Rect2(wp, Vector2(11, 9)), Color("ffc873"))
	for i in 4:
		draw_circle(o + Vector2(49.5, -26) + Vector2(rng.randf_range(-5.0, 7.0), -i * 7.0), 3.0 + i * 1.4, Color(0.85, 0.9, 0.95, 0.1))

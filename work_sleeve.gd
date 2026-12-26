extends Node3D
## Процедурный объёмный lowpoly рукав: центр запястья в (0,0,0), локоть по -Y, Z вверх.

const SEG: int = 12
const CA: float = 0.003
const CB: float = 0.068
const SB: Array = [0.070, 0.073, 0.076, 0.088, 0.091, 0.094]
const SEAM: float = 0.55

# A small repeating twill shared by both arms. Use a local seed so the
# weave never changes the station's event sequence.
static var twill: Texture2D

static func cloth_texture() -> Texture2D:
	if twill: return twill
	var image=Image.create(64,64,true,Image.FORMAT_RGB8)
	var noise=RandomNumberGenerator.new()
	noise.seed=342
	for y in 64:
		for x in 64:
			var level=noise.randf_range(.88,.98)
			if (x+y)%4==0: level-=.062
			if y%16==0: level-=.035
			image.set_pixel(x,y,Color(level,level,level))
	image.generate_mipmaps()
	twill=ImageTexture.create_from_image(image)
	return twill

var _summer: MeshInstance3D
var _winter: MeshInstance3D

func setup(length_m: float) -> void:
	if _summer: _summer.queue_free()
	if _winter: _winter.queue_free()
	_summer = _build(length_m, false); _winter = _build(length_m, true)
	add_child(_summer); add_child(_winter)
	wear(false)

func wear(winter: bool) -> void:
	if _summer: _summer.visible = not winter
	if _winter: _winter.visible = winter

func _build(arm_len: float, winter: bool) -> MeshInstance3D:
	var ds: Array = [0.0, CA, .006, .008, .010, .012, 0.016, 0.03, 0.044, 0.058, .062,.065, CB, SB[0], SB[1], SB[2], SB[3], SB[4], SB[5]] # станции колец
	var d: float = 0.109
	while d < arm_len - 0.006:
		ds.append(d); d += 0.015
	if ds.back() < arm_len: ds.append(arm_len)
	if ds.back() < arm_len + 0.03: ds.append(arm_len + 0.03)
	var pos: Array = []
	var col: Array = []
	for i in ds.size():
		var vr: Array = []
		var vc: Array = []
		for j in SEG:
			var a: float = TAU * j / SEG
			var r: float = _ring_r(ds[i], a, arm_len)
			if ds[i]>CB:
				r+=.012 if winter else .006
				r+=.005*sin(ds[i]*114.+cos(a*2.)*1.4)
			elif i in [2,4,10]: r+=.002
			if i==0: r=.023
			vr.append(Vector3(cos(a) * r, -ds[i], sin(a) * r))
			vc.append(_tint(ds[i], a, r, arm_len, winter))
		pos.append(vr); col.append(vc)
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ds.size() - 1:
		for j in SEG:
			var k: int = (j + 1) % SEG
			for q in [[i, j], [i + 1, k], [i,k], [i, j], [i + 1, j], [i + 1,k]]:
				var u=float(SEG if j==SEG-1 and q[1]==0 else q[1])/SEG
				st.set_uv(Vector2(u*3.,ds[q[0]]*10.))
				st.set_color(col[q[0]][q[1]])
				st.add_vertex(pos[q[0]][q[1]])
	st.generate_normals()
	var m: ArrayMesh = st.commit()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture=cloth_texture()
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED; mat.vertex_color_use_as_albedo = true; mat.roughness = 1.0
	m.surface_set_material(0, mat)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = m; mi.name = "Winter" if winter else "Summer"
	return mi

func _ring_r(d: float, a: float, arm_len: float) -> float:
	if d >= CA and d <= CB: return 0.0415 + 0.0015 * cos(a * 4.0) + 0.0004 * sin(d * 210.0) # рёбра манжеты 0.040..0.043
	var z: float = clampf((d - SB[5]) / 0.06, 0.0, 1.0) * clampf((arm_len + 0.02 - d) / 0.09, 0.0, 1.0)
	var f: float = (sin(a * 2.0 + 1.1) * 0.65 + sin(a * 3.0 - 0.7) * 0.35) * (0.6 + 0.4 * sin(a + 0.9)) # асимметричные складки
	var da: float = absf(wrapf(a - SEAM, -PI, PI))
	return _base_r(d, arm_len) + f * 0.008 * z + 0.0016 * maxf(0.0, 1.0 - da / 0.22) * z + 0.0007 * sin(d * 80.0 + a * 2.0)

func _base_r(d: float, arm_len: float) -> float:
	var p: Array = [[0.0, 0.035], [0.05, 0.036], [0.13, 0.05], [0.2, 0.064], [arm_len, 0.055], [arm_len + 0.03, 0.05]]
	for i in range(1, p.size()):
		if d <= p[i][0]: return lerpf(p[i - 1][1], p[i][1], (d - p[i - 1][0]) / (p[i][0] - p[i - 1][0]))
	return p[p.size() - 1][1]

func _tint(d: float, a: float, r: float, arm_len: float, winter: bool) -> Color:
	var c: Color = Color(0.66, 0.40, 0.20) if winter else Color(0.22, 0.27, 0.22)
	if d <= CB: c = Color(0.12, 0.115, 0.11)
	elif winter and (d <= SB[1] or (d >= SB[4] and d < SB[5])): c = Color(0.09, 0.09, 0.09) # тонкая кайма
	elif winter and d < SB[4]: c = Color(0.87, 0.89, 0.92) # светоотражающая полоса (зима)
	if d > SB[5]: c = c.darkened(clampf((_base_r(d, arm_len) + (.012 if winter else .006) - r) * 30.0, 0.0, 0.28)) # тень впадин складок
	var da: float = absf(wrapf(a - SEAM, -PI, PI))
	if da < 0.13: c = c.lerp(Color(0.07, 0.07, 0.07), (1.0 - da / 0.13) * (0.4 + 0.3 * sin(d * 260.0))) # продольная строчка
	var v: float = 0.94 + fposmod(sin(d * 91.7 + a * 57.3) * 43758.55, 1.0) * 0.12
	if winter and d>SB[5]: c = c.lerp(Color(0.78, 0.58, 0.40), fposmod(sin(d * 11.0 + a * 5.0) * 137.5, 1.0) * 0.2) # выцветание
	return Color(c.r * v, c.g * v, c.b * v)


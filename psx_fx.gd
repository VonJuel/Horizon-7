extends RefCounted

const FEED_SHADER := preload("res://psx_feed.gdshader")

var _state := Vector4.ZERO
var _sent := Vector4.ONE

func update(g, dt) -> void:
	var mat: ShaderMaterial = g.screen.material
	if g.was_menu or g.tutorial or g.ui.page != "" or not g.opt.fx:
		_state = Vector4.ZERO
		_push(mat, _state)
		return
	var t := Vector4(
		1.0 if g.ops.data.alarm > 0 else 0.0,
		clampf(1.0 - g.s.hp / 40.0, 0.0, 1.0) if g.s.hp < 40 else 0.0,
		1.0 if is_instance_valid(g.mind.figure) else 0.0,
		clampf((g.s.water - 0.18) / 0.5, 0.0, 1.0) if g.s.level == 3 and g.s.water > 0.18 else 0.0)
	_state = _state.lerp(t, 1.0 - exp(-dt * 4.0))
	if _state.distance_squared_to(t)<0.000001: _state=t
	_push(mat, _state)

func _push(mat: ShaderMaterial, v: Vector4) -> void:
	if _sent == v or (v != Vector4.ZERO and _sent.distance_squared_to(v) <= 0.000001):
		return
	mat.set_shader_parameter("state_fx", v)
	_sent = v

func setup_feed(feed: SubViewportContainer, enabled: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = FEED_SHADER
	mat.set_shader_parameter("effects", enabled)
	mat.set_shader_parameter("thermal", false)
	feed.material = mat
	return mat

func toggle_thermal(mat: ShaderMaterial, button: Button) -> void:
	var on: bool = not mat.get_shader_parameter("thermal")
	mat.set_shader_parameter("thermal", on)
	button.text = "Палитра   /   Тепловая" if on else "Палитра   /   Обычная"

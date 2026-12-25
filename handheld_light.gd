extends SpotLight3D
## Ручной фонарь: основной луч + мягкая засветка. Compatibility: без проектора и текстур.

const POS := Vector3(0.135, -0.115, -0.19)
const E_MAIN := 4.15
const E_SOFT := 1.3

var _soft: SpotLight3D
var _dim := 1.0

func _ready() -> void:
	position = POS
	rotation=Vector3(.016,.018,0)
	spot_angle = 22.0
	spot_angle_attenuation = 2.35
	spot_range = 31.0
	spot_attenuation = 0.62
	light_energy = E_MAIN
	light_color = Color("fff4db")
	_soft = SpotLight3D.new()
	_soft.spot_angle = 48.0
	_soft.spot_angle_attenuation = 2.7
	_soft.spot_range = 15.0
	_soft.spot_attenuation = 0.70
	_soft.light_energy = E_SOFT
	_soft.light_color = Color("ffe8bf")
	for light in [self, _soft]:
		light.shadow_enabled = true
		light.shadow_bias = 0.3
		light.shadow_normal_bias = 2.0
	add_child(_soft)

func follow(dt: float, battery: float, phase: float, stride: float, breath: float, bob: float) -> void:
	var target := 0.48 + 0.52 * smoothstep(0.0,20.0,battery)
	if not visible:
		_dim = target
		return
	_dim = lerpf(_dim, target, 1.0 - exp(-2.0 * dt))
	var step := sin(phase) * stride
	var breathe := sin(breath)
	rotation = Vector3(0.016 + (0.013 * cos(phase*2.0) * stride + 0.004 * breathe) * bob, 0.018 + (0.009 * step - 0.002 * breathe) * bob, 0.0)
	light_energy = E_MAIN * _dim
	_soft.light_energy = E_SOFT * _dim

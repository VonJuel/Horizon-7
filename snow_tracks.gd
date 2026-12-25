extends Node3D
const SHADER: Shader = preload("res://snow_print.gdshader")
const LIFETIME: float = 180.0
const BOOT_CAP: int = 512
const TIRE_CAP: int = 8192
const TREAD_STEP: float = 0.17
const TIRE_SIZE: Vector2 = Vector2(0.36, 0.173)
const FOOT_SIZE: Vector2 = Vector2(0.16, 0.34)
const FOOT_OFFSET: float = 0.12
const TOE_OUT: float = 0.13
const PRINT_Y: float = 0.009
const WHEELS: Array[Vector3] = [Vector3(-0.565, 0.0, -0.68), Vector3(0.565, 0.0, -0.68), Vector3(-0.565, 0.0, 0.68), Vector3(0.565, 0.0, 0.68)]
var bare:Array[Rect2]=[]
var lake=Vector2.INF
var last_print=0.
var mat: ShaderMaterial
var clock: float = 0.0
var boots: MultiMesh
var tires: MultiMesh
var boot_head: int = 0
var tire_head: int = 0
var wheel_acc: Array[float] = [0.0, 0.0, 0.0, 0.0]

func _ready() -> void:
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("clock", 0.0)
	mat.set_shader_parameter("lifetime", LIFETIME)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE
	plane.material = mat
	boots = _make_pool(plane, BOOT_CAP)
	tires = _make_pool(plane, TIRE_CAP)

func _make_pool(plane: PlaneMesh, count: int) -> MultiMesh:
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = plane
	mm.instance_count = count
	mm.visible_instance_count = 0
	node.multimesh = mm
	return mm

func tick(dt: float, snow: float, storm: float) -> void:
	if not (boots.visible_instance_count or tires.visible_instance_count): return
	clock += dt * (1.0 + 1.5*snow + 8.0*storm)
	if clock-last_print>LIFETIME:
		clear()
		return
	mat.set_shader_parameter("clock", clock)

func step(p: Vector3, yaw: float, side: float) -> void:
	boot_head = stamp(boots, boot_head, foot_pose(p,yaw,side), 0.0, side)

func foot_pose(p: Vector3, yaw: float, side: float) -> Transform3D:
	var right: Vector3 = Basis(Vector3.UP, yaw).x
	var foot: Basis = Basis(Vector3.UP, yaw - side * TOE_OUT) * Basis.from_scale(Vector3(FOOT_SIZE.x, 1.0, FOOT_SIZE.y))
	var pos: Vector3 = p + right * side * FOOT_OFFSET
	pos.y = PRINT_Y
	return Transform3D(foot,pos)

func roll(before: Transform3D, after: Transform3D) -> void:
	if before.origin.distance_to(after.origin) > 4.0:
		wheel_acc.fill(0.0)
		return
	for i in 4:
		var p0: Vector3 = before * WHEELS[i]
		var p1: Vector3 = after * WHEELS[i]
		p0.y = 0.0
		p1.y = 0.0
		var seg: Vector3 = p1 - p0
		var dist: float = seg.length()
		if dist <= 0.0:
			continue
		var dir: Vector3 = seg / dist
		var tread: Basis = Basis(Vector3.UP, atan2(-dir.x, -dir.z)) * Basis.from_scale(Vector3(TIRE_SIZE.x, 1.0, TIRE_SIZE.y))
		var side: float = 1.0 if WHEELS[i].x > 0.0 else -1.0
		var at: float = TREAD_STEP - wheel_acc[i]
		while at <= dist:
			var pos: Vector3 = p0 + dir * (at - TREAD_STEP*.5)
			pos.y = PRINT_Y
			tire_head = stamp(tires, tire_head, Transform3D(tread, pos), 1.0, side)
			at += TREAD_STEP
		wheel_acc[i] = dist - (at - TREAD_STEP)

func stamp(mm: MultiMesh, head: int, xform: Transform3D, kind: float, side: float) -> int:
	if not on_snow(xform.origin): return head
	last_print=clock
	mm.set_instance_transform(head, xform)
	mm.set_instance_custom_data(head, Color(kind, side, clock, 0.0))
	if mm.visible_instance_count<mm.instance_count: mm.visible_instance_count+=1
	return (head + 1) % mm.instance_count

func on_snow(p:Vector3) -> bool:
	var at=Vector2(p.x,p.z)
	if at.distance_squared_to(lake)<900.: return false
	for zone in bare:
		if zone.has_point(at): return false
	return true

func clear():
	boots.visible_instance_count=0
	tires.visible_instance_count=0
	boot_head=0
	tire_head=0
	clock=0.
	last_print=0.
	wheel_acc.fill(0.)
	mat.set_shader_parameter("clock",0.)

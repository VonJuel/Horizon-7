extends Node3D

func piece(p,dimensions,c,round_shape=false,skin="metal"):
	var m=MeshInstance3D.new()
	add_child(m)
	m.position=p
	if round_shape:
		m.mesh=CylinderMesh.new()
		m.mesh.radial_segments=10
		m.mesh.top_radius=dimensions.x*.5
		m.mesh.bottom_radius=dimensions.x*.5
		m.mesh.height=dimensions.y
	else:
		m.mesh=BoxMesh.new()
		m.mesh.size=dimensions
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(c)
	mat.albedo_texture=load("res://assets/industrial/"+skin+".png")
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.roughness=.83
	m.material_override=mat
	return m

const HALF=PI*.5
const GEAR={
	0:["canteen",.465,.157,Vector3(HALF,.95,HALF)],
	1:["ration",1.,.042,Vector3(HALF,0,0)],
	2:["w_battery",.51,.467,Vector3.ZERO],
	3:["w_medkit",.302,.172,Vector3(HALF,HALF,HALF)],
	5:["w_pipe_wrench",.29,.13,Vector3(HALF,-HALF,0)]
}

func make(i):
	if GEAR.has(i):
		var spec=GEAR[i]
		var mount=Node3D.new()
		add_child(mount)
		var obj=load("res://assets/industrial/"+spec[0]+".glb").instantiate()
		mount.add_child(obj)
		mount.scale=Vector3.ONE*spec[1]
		mount.rotation=spec[3]
		obj.position.y=-spec[2]*.5
		return
	var zero=Vector3.ZERO
	match i:
		4:
			piece(zero,Vector3(.054,.185,.054),"e5fff7",true,"steel")
			piece(zero,Vector3(.056,.052,.056),"ffbd5e",true,"barrel_yellow")
			for side in [-1,1]:
				piece(Vector3(0,side*.096,0),Vector3(.069,.055,.069),"e9ad64",true,"steel")
				piece(Vector3(0,side*.078,0),Vector3(.072,.011,.072),"7d593a",true,"cargo_rail")
				piece(Vector3(0,side*.131,0),Vector3(.047,.015,.047),"bebeb7",true,"steel")
		6:
			piece(zero,Vector3(.225,.22,.024),"4f5a74")
			piece(Vector3(0,-.046,.013),Vector3(.186,.102,.003),"f3ebc9",false,"bench")
			piece(Vector3(0,-.009,.016),Vector3(.186,.024,.003),"ffffff",false,"barrel_red")
			for n in 3: piece(Vector3(0,-.04-n*.021,.016),Vector3(.151,.002,.002),"43546b")
			piece(Vector3(0,.071,0),Vector3(.147,.075,.028),"bdbdb9",false,"steel")
			piece(Vector3(.028,.071,.015),Vector3(.026,.052,.003),"171b1e")
			piece(Vector3(-.095,.085,.014),Vector3(.012,.014,.004),"0e1417")


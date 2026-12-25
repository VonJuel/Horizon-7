extends RefCounted

# GLB panels stand on y=0, exterior +Z. The exporter centred the full
# projection (including the balcony), rather than the structural wall.
const WALL_OFFSET={"Window":.085,"Window_Tiles":.085,"Plain":0.,"Tiles":0.,"Balcony":.5225,"Entrance":.5475}
const HEIGHTS=[[9,5,4],[5,7,3],[6,9,5],[4,6,8]]
const FACADES=["d3ced0","acbec2","d7bfaa","c2c5ac"]
var world
var meshes={}
var groups={}
var rng=RandomNumberGenerator.new()
var district

func _init(polar,origin):
	world=polar.w
	rng.seed=8694
	for key in WALL_OFFSET:
		var src=load("res://assets/city/PanelWall_"+key+".glb").instantiate()
		var part=src if src is MeshInstance3D else src.find_children("*","MeshInstance3D",true,false)[0]
		var mesh=part.mesh.duplicate()
		for i in mesh.get_surface_count():
			var mat=part.get_active_material(i).duplicate()
			mat.vertex_color_use_as_albedo=true
			mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			mesh.surface_set_material(i,mat)
		meshes[key]=mesh
		src.free()
	var cube=BoxMesh.new()
	cube.material=StandardMaterial3D.new()
	cube.material.vertex_color_use_as_albedo=true
	cube.material.roughness=1.
	meshes["trim"]=cube
	var i=0
	for sx in [-1,1]:
		for sz in [-1,1]:
			district=origin+Vector3(56*sx,0,50*sz)
			var floors=HEIGHTS[i]
			block(origin+Vector3(31.5*sx,0,37*sz),PI*.5,11,floors[0],i)
			block(origin+Vector3(64*sx,0,75*sz),0.,13,floors[1],(i+1)%4)
			block(origin+Vector3(81.5*sx,0,33.5*sz),PI*.5,9,floors[2],(i+2)%4)
			flush()
			i+=1
	boiler(polar,origin+Vector3(-12,0,-74))
	preload("res://city_yard.gd").new(polar,origin)

func brickwork(mesh,p,repeat):
	var mat=StandardMaterial3D.new()
	mat.albedo_texture=preload("res://assets/city/Garage_brick.png")
	mat.albedo_color=Color("c4b4ac")
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.uv1_scale=Vector3(repeat.x,repeat.y,1.)
	mat.roughness=1.
	mesh.material=mat
	var item=MeshInstance3D.new()
	item.mesh=mesh
	world.add_child(item)
	item.position=p

func stack_segment(p,low,high,extra,color):
	var section=CylinderMesh.new()
	section.radial_segments=12
	section.rings=0
	section.bottom_radius=2.32-low*.035+extra
	section.top_radius=2.32-high*.035+extra
	section.height=high-low
	var center=p+Vector3.UP*(high+low)*.5
	if color=="":
		brickwork(section,center,Vector2(6.,section.height*1.35))
	else:
		var item=MeshInstance3D.new()
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(color)
		section.material=mat
		item.mesh=section
		world.add_child(item)
		item.position=center

func boiler(polar,p):
	district=p
	var frame=Transform3D(Basis.IDENTITY,p)
	var house=BoxMesh.new()
	house.size=Vector3(15,6,9)
	brickwork(house,p+Vector3.UP*3.,Vector2(7.,4.))
	world.solid(p+Vector3.UP*3.,house.size)
	trim(frame,Vector3(0,6,0),Vector3(15.45,.26,9.45),"474747")
	trim(frame,Vector3(0,6.22,0),Vector3(15.55,.22,9.55),"dde5ef")
	trim(frame,Vector3(-4,1.85,4.55),Vector3(4,3.7,.13),"3a4646")
	trim(frame,Vector3(-4,1.85,4.64),Vector3(.08,3.7,.08),"201d1c")
	for i in 4:
		var pane=Vector3(-.65+i*2.,3.48,4.54)
		trim(frame,pane,Vector3(1.67,3.25,.09),"1d2930")
		trim(frame,pane+Vector3.BACK*.08,Vector3(.09,3.25,.07),"694237")
		for j in [-1,1]:
			trim(frame,pane+Vector3(0,.65*j,.08),Vector3(1.67,.08,.07),"694237")
	for y in [4.4,5.1]:
		polar.bar(p+Vector3(-7.84,y,4.89),p+Vector3(7.84,y,4.89),.3,"rust")
		polar.bar(p+Vector3(7.84,y,4.89),p+Vector3(7.84,y,-2),.3,"rust")
		polar.bar(p+Vector3(7.84,y,-2),p+Vector3(3,y,-2),.3,"rust")
	for x in [-7,-2,1,4,7]:
		trim(frame,Vector3(x,4.75,4.94),Vector3(.12,1.32,.46),"493538")
	var foot=p+Vector3(3,0,-1)
	stack_segment(foot,6.,35.,0.,"")
	for y in [25.,30.]:
		stack_segment(foot,y,y+2.4,.018,"cecac0")
	for y in [7.,13.,19.,24.,28.,33.,34.8]:
		stack_segment(foot,y,y+.17,.09,"443937")
	stack_segment(foot,35.,35.12,.045,"2b2826")
	for side in [-1,1]:
		polar.bar(foot+Vector3(2.37,6.3,side*.32),foot+Vector3(1.31,35.6,side*.32),.073,"rust")
	for i in 68:
		var y=6.52+i*.425
		trim(frame,Vector3(5.60-y*.036,y,-1),Vector3(.066,.066,.71),"573a30")
	trim(frame,Vector3(3,35.53,-1),Vector3(.22,.92,.22),"363237")
	polar.bulb(foot+Vector3.UP*36.12,"ff3322",Vector3(.54,.64,.54))
	flush()

func place(key,t,color):
	if not groups.has(key): groups[key]=[]
	t.origin-=district
	groups[key].append([t,color])

func trim(t,p,size,color,angle=0.):
	var basis=Basis(Vector3.BACK,angle)*Basis.from_scale(size)
	place("trim",t*Transform3D(basis,p),Color(color))

func flush():
	for key in groups:
		var parts=groups[key]
		var batch=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_colors=true
		batch.mesh=meshes[key]
		batch.instance_count=parts.size()
		for i in parts.size():
			batch.set_instance_transform(i,parts[i][0])
			batch.set_instance_color(i,parts[i][1])
		var node=MultiMeshInstance3D.new()
		world.add_child(node)
		node.position=district
		node.multimesh=batch
		node.visibility_range_end=205.
	groups.clear()

func block(center,yaw,panels,floors,style):
	var frame=Transform3D(Basis(Vector3.UP,yaw),center)
	var width=panels*3.2
	var height=floors*2.8
	world.solid(center+Vector3.UP*height*.5,Vector3(width,height,9.85),"","",yaw)
	for side in [0.,PI]:
		var face=frame*Transform3D(Basis(Vector3.UP,side),Vector3.ZERO)
		facade(face,panels,floors,4.8,style,false)
		var end=face*Transform3D(Basis(Vector3.UP,PI*.5),Vector3.ZERO)
		facade(end,3,floors,width*.5-.125,style,true)
	trim(frame,Vector3(0,height+.14,0),Vector3(width+.27,.32,10.12),"424850")
	trim(frame,Vector3(0,height+.37,0),Vector3(width+.3,.16,10.15),"e1e9ec")
	for sign_ in [-1,1]:
		var p=Vector3(sign_*width*.27,height+.42,rng.randf_range(-2.,2.))
		var h=rng.randf_range(1.1,2.6)
		trim(frame,p+Vector3.UP*h*.5,Vector3(3.4,h,3.1),"77746f")
		trim(frame,p+Vector3.UP*h,Vector3(3.63,.18,3.35),"d0dee5")
		if rng.randf()<.75:
			var mast=p+Vector3.UP*(h+2.1)
			trim(frame,mast,Vector3(.11,4.2,.11),"443b37")
			for k in 3:
				trim(frame,mast+Vector3.UP*(1.2+.39*k),Vector3(2.8-k*.55,.085,.1),"383539")

func facade(face,cols,floors,depth,style,end):
	for col in cols:
		var x=(col-(cols-1)*.5)*3.2
		var stair=col==2 or col==cols-3
		var tiled=(style%2==1 or col%5==0)
		for level in floors:
			var base=Vector3(x,level*2.8,depth)
			var tile=face*Transform3D(Basis.IDENTITY,base)
			var key="Window_Tiles" if tiled else "Window"
			if end:
				key="Tiles" if col==1 or style==2 else "Plain"
			elif stair and level==0:
				key="Entrance"
				world.solid(tile*Vector3(0,.18,.7),Vector3(2,.36,1.05),"","",face.basis.get_euler().y)
				trim(tile,Vector3(0,1.31,.19),Vector3(1.58,.15,.09),"614739",.29)
			elif not stair and level>0 and (col+style)%3==1:
				key="Balcony"
				trim(tile,Vector3(0,2.32,.68),Vector3(3.08,.07,.95),"cfdee6")
			elif rng.randf()<(.38 if level<2 else .075):
				for j in 2:
					trim(tile,Vector3(0,1.35+j*.43,.155+j*.06),Vector3(1.98,.2,.055),"755844" if j else "564239",rng.randf_range(-.5,.5))
			var tint=Color(FACADES[style]).darkened(rng.randf_range(.0,.19))
			if level==0: tint=tint.darkened(.22)
			place(key,tile*Transform3D(Basis.IDENTITY,Vector3.BACK*WALL_OFFSET[key]),tint)

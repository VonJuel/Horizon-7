extends RefCounted

# Offsets in the imported tool's local coordinate system.
const JAW=Vector3(0.,.065,-.465)
const HANDLE=Vector3(0.,.065,.225)
const SIZE=.245

func apply(a,_g,i,wrist,forward,up,curl,contact,grasp,impulse,fixing)->Array:
	var base=[wrist,forward,up,curl]
	if contact==null: return base
	var side=i*2-1
	var busy=i==a.action_side
	if grasp>0. or a.motion in ["grab","place","throw"]:
		if i!=a.pick_side: return base
		if a.motion=="throw" and a.reach>0.:
			var t=1.-a.reach
			var weight=1.-smoothstep(.39,.97,t)
			var p=contact.lerp(Vector3(.024*side,.018,-.548),smoothstep(.0,.4,t))
			return palm(a,base,p,side,weight,0.)
		if grasp<=0.: return base
		if a.motion=="place": contact.y-=(1.-grasp)*.096
		return palm(a,base,contact,side,grasp,a.load_factor)
	if fixing and a.reach>0.:
		return repair(a,base,contact,i)
	if not busy or impulse<=0. or a.motion in ["use","drop"]: return base
	if a.motion in ["collect","pick","disk"]:
		return palm(a,base,contact,side,impulse,0.)
	# Curl the other fingers, but account for the actual extended index tip.
	a.point_weight=impulse
	# Reach along the screen ray, then lead the wrist slightly toward centre.
	var lateral=clampf(contact.x/maxf(.08,-contact.z),-.9,.9)
	var dir=Vector3(1.6*lateral-.13*side,.60,-1.)
	var orient=a.frame(dir,Vector3(-side*.4,1.,.08))
	var goal=contact-index_tip(a,i,orient)
	return blend(a,base,goal,orient,.61,impulse,side)

func index_tip(a,i,orient):
	var j=a.joints[i]
	var chain=j.fingers[0]
	var rot=orient*j.hand_frame.inverse()
	var offset=rot*(a.rest(chain[0])-a.rest(j.hand))
	var end=a.skeleton.find_bone(a.skeleton.get_bone_name(chain[2])+"_end")
	for k in 3:
		rot=Basis(orient.y,(2*i-1)*(-.16)*[.75,1.,.58][k])*rot
		var next=chain[k+1] if k<2 else end
		if next>=0: offset+=rot*(a.rest(next)-a.rest(chain[k]))
		else: offset+=rot*(a.rest(chain[2])-a.rest(chain[1]))*.65
	return offset

func palm(a,base,p,side,weight,load_factor):
	# In this rig the palm normal is side * X. Y runs from pinky to index.
	var dir=Vector3(-side*.78,.19,-1.).normalized()
	var across=dir.cross(Vector3(0,1,.33))*side
	var orient=a.frame(dir,across)
	var goal=p-orient*Vector3(.024*side,-.009,.086)
	return blend(a,base,goal,orient,.06+load_factor*.10,weight,side)

func repair(a,base,p,i):
	var t=1.-a.reach
	if i==0:
		var plant=smoothstep(.0,.21,t)*(1.-smoothstep(.78,1.,t))
		plant*=1.-smoothstep(.05,.78,a.lifted)
		var pose=a.frame(Vector3(.20,.64,-1.),Vector3(.93,-.22,.1))
		return blend(a,base,p+Vector3(-.105,-.052,.096),pose,-.09,plant,-1)
	var weight=smoothstep(.085,.27,t)*(1.-smoothstep(.735,.98,t))
	var turn=smoothstep(.27,.45,t)-smoothstep(.46,.53,t)
	turn+=.86*(smoothstep(.53,.69,t)-smoothstep(.70,.81,t))
	if a.motion=="wrench":
		# Rotate about the bolt. The grip, not the jaw, traces the arc.
		var angle=.14+.88*turn
		var twist=Basis(Vector3.BACK,angle)
		var tool=twist*Basis(Vector3.RIGHT,1.09)
		var orient=a.frame(twist*Vector3(-.29,.04,-1.),-tool.z)
		var grip=orient*Vector3(.038,-.012,.106)
		var goal=p+tool*((HANDLE-JAW)*SIZE)-grip
		var result=blend(a,base,goal,orient,.91,weight,1)
		a.wrench.basis=tool.scaled(Vector3.ONE*SIZE)
		a.wrench.position=result[0]+grip-a.wrench.basis*HANDLE
		return result
	var pose=a.frame(Vector3(-.32,.18,-1.),Vector3(.24,1.,.19))
	if a.motion=="fuse":
		var offset=pose*Vector3(.034,0.,.13)
		var result=blend(a,base,p-offset,pose,.74*(1.-smoothstep(.53,.66,t)),weight,1)
		a.fuse.position=result[0]+offset
		a.fuse.rotation.z=.12*turn
		return result
	return blend(a,base,p+Vector3(.047+.025*turn,-.032,.124),pose,.32,weight,1)

func blend(a,base,goal,orient,curl,weight,side):
	# Spherical interpolation keeps the wrist frame orthogonal through supination.
	var from=a.frame(base[1],base[2])
	var basis=from.slerp(orient,weight)
	var arc=Vector3(.028*side,-.031,.048)*4.*weight*(1.-weight)
	return [base[0].lerp(goal,weight)+arc,basis.z,basis.y,lerpf(base[3],curl,weight)]

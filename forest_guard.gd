extends Control

const LAND=preload("res://assets/las/Tileset.png")
const ITEMS=preload("res://assets/las/Items.png")
const TYPES=["Green","Blue","Red"]
var g
var sprites={}
var lane=1
var hero_y=198.
var cooldown=0.
var time=0.
var wave=1
var spawned=0
var delay=0.
var lives=3
var hits=0
var flash=0.
var state="ready"
var slimes=[]
var bolts=[]

func setup(game):
	g=game
	custom_minimum_size=Vector2(850,445)
	texture_filter=TEXTURE_FILTER_NEAREST
	for id in TYPES:
		for act in ["Death","WalkLeft"]:
			sprites[id+act]=load("res://assets/las/"+id+"Slime"+act+".png")
	for act in ["Run","Idle","Push","Hit"]:
		sprites[act]=load("res://assets/las/A_Char_"+act+"_Right.png")

func begin():
	state="play"
	lane=1
	hero_y=198.
	lives=3
	hits=0
	wave=1
	spawned=0
	delay=0.
	cooldown=0.
	flash=0.
	slimes.clear()
	bolts.clear()

func key(k):
	if state!="play":
		if k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]: begin()
		return
	if k in [KEY_UP,KEY_W]: lane=maxi(0,lane-1)
	if k in [KEY_DOWN,KEY_S]: lane=mini(2,lane+1)
	if k==KEY_SPACE: shoot()

func shoot():
	if cooldown>0. or absf(hero_y-(102+96*lane))>3.: return
	cooldown=.31
	bolts.append({"lane":lane,"x":124.})

func _process(dt):
	if not g or g.ui.page!="arcade" or not g.power() or g.ops.data.attack: return
	time+=dt
	queue_redraw()
	if state!="play": return
	dt=minf(dt,.075)
	hero_y=move_toward(hero_y,102+96*lane,dt*840.)
	cooldown=maxf(0.,cooldown-dt)
	flash=maxf(0.,flash-dt)
	if Input.is_physical_key_pressed(KEY_SPACE): shoot()
	delay-=dt
	if spawned<4+wave*2 and delay<=0.:
		var kind=randi_range(0,wave-1)
		slimes.append({"x":805.,"lane":randi_range(0,2),"kind":kind,"hp":2 if kind==2 else 1,"dead":0.})
		spawned+=1
		delay=1.38-wave*.23
	for b in bolts.duplicate():
		b.x+=dt*590.
		if b.x>850: bolts.erase(b)
	for e in slimes.duplicate():
		if e.dead>0.:
			e.dead+=dt
			if e.dead>.32: slimes.erase(e)
			continue
		e.x-=dt*([86,144,98][e.kind]+wave*13)
		for b in bolts:
			if b.lane==e.lane and absf(b.x-e.x)<28.+dt*360.:
				bolts.erase(b)
				e.hp-=1
				e.x+=12
				if e.hp==0:
					hits+=1
					e.dead=.001
				break
		if e.x<88 and e.hp>0:
			slimes.erase(e)
			flash=.32
			lives-=1
			if lives<=0:
				state="lost"
				return
	if slimes.is_empty() and spawned==4+wave*2:
		if wave==3:
			state="won"
			g.mind.restore(20.,16.)
		else:
			wave+=1
			spawned=0
			delay=1.35

func label(text,x,y,size,color="f6eccb"):
	draw_string(g.ui.overlay.mono,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(color))

func tile(x,y,u,v,n=16):
	draw_texture_rect_region(LAND,Rect2(x,y,n*2,n*2),Rect2(u,v,n,n))

func sprite(id,x,y,frame,n):
	draw_texture_rect_region(sprites[id],Rect2(round(x)-n*2,round(y)-n*2,n*4,n*4),Rect2(n*frame,0,n,n))

func _draw():
	if not g: return
	label("ЛЕСНОЙ ДОЗОР",0,26,24,"ffc871")
	label("ВОЛНА  %d / 3      ВОРОТА  %d / 3      СБИТО  %02d"%[wave,lives,hits],303,25,18)
	draw_rect(Rect2(0,38,832,320),Color("538d30"))
	for y in 10:
		for x in 26:
			tile(x*32,38+y*32,16,32)
			if y%3==0:
				if (x+y)%7==2: tile(x*32,38+y*32,208,0)
				elif (x+2*y)%5==0: tile(x*32,38+y*32,272,32)
				elif (x*3+y)%7<3: tile(x*32,38+y*32,256,32)
			else:
				tile(x*32,38+y*32,176,16 if y%3==1 else 48)
				if (x*7+y)%5!=0: tile(x*32,38+y*32,176,32)
				if x==0: tile(0,38+y*32,112,16)
	draw_rect(Rect2(0,38,832,320),Color("102c3960"))
	for i in 3:
		draw_rect(Rect2(32,70+96*i,112,64),Color("ffdc6955" if lane==i else "00000028"))
		draw_rect(Rect2(31,70+96*i,4,64),Color("ff765c" if flash>0 else "ffe6a1"))
	var frame=int(time*8)%4
	for e in slimes:
		var y=102+96*e.lane
		draw_circle(Vector2(e.x,y+17),17,Color("28153255"))
		sprite(TYPES[e.kind]+("Death" if e.dead>0 else "WalkLeft"),e.x,y,mini(3,int(e.dead*12)) if e.dead>0 else frame,16)
		if e.hp==2: draw_rect(Rect2(e.x-13,y-25,26,4),Color("bb2638"))
	for b in bolts:
		draw_texture_rect_region(ITEMS,Rect2(b.x-15,87+b.lane*96,30,30),Rect2(64,0,16,16))
	var act="Hit" if flash>0 else ("Run" if hero_y!=102+96*lane else ("Push" if cooldown>0 else "Idle"))
	sprite(act,99,hero_y,int((.31-cooldown)*12) if act=="Push" else frame,32)
	if state!="play":
		draw_rect(Rect2(0,38,832,320),Color("06191387"))
		draw_rect(Rect2(91,136,650,124),Color("0d2525f5"))
		draw_rect(Rect2(91,136,650,3),Color("ffcd72"))
		label({"ready":"Защити ворота от слизней","won":"Победа!  +20 спокойствия  +16 рассудка","lost":"Ворота пали. Сбито %d из 24"%hits}[state],119,189,24,"ffd788")
		label("ENTER   /   "+("Начать дозор" if state=="ready" else "Ещё раз"),119,231,19)
	label("W / S  или  ↑ / ↓   Сменить ряд       ПРОБЕЛ   Стрелять (удерживать)",0,397,18)
	label("Синие быстрее. Красные падают со второго удара. Пропусти трёх — проиграешь.",0,429,16,"9ed3bc")


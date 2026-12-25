extends Control

const TILES=preload("res://assets/psyche/tileset_transparent.png")
const STEP=40
const MAPS=[
	["#############","#@..#..e..K.#","#.#.#.###.#.#","#.S...#H..#.#","###.###.###.#","#..e..#..e..#","#.#.#.#.###.#","#H..#...#..D#","#############"],
	["#############","#@..#..H..#D#","#.#.#.###.#.#","#.#e...#....#","#.###.###.###","#..S#...#.e.#","###.###.###.#","#K.e..H.....#","#############"]
]
const ICONS={"@":Vector2i(0,0),"S":Vector2i(3,2),"e":Vector2i(5,2),"K":Vector2i(5,1),"H":Vector2i(6,0),"D":Vector2i(6,4)}
const PALETTE={"@":"92ffcf","S":"c7eaff","e":"ff8d72","K":"ffcf64","H":"ff84a1","D":"fdda86"}
const ARROWS={KEY_W:Vector2i.UP,KEY_UP:Vector2i.UP,KEY_S:Vector2i.DOWN,KEY_DOWN:Vector2i.DOWN,KEY_A:Vector2i.LEFT,KEY_LEFT:Vector2i.LEFT,KEY_D:Vector2i.RIGHT,KEY_RIGHT:Vector2i.RIGHT}
var g
var q
var font
var pulse=0.
var old_pos=Vector2i.ZERO
var flash=0.
var hit=Vector2i.ZERO

func setup(game):
	g=game
	font=g.ui.overlay.mono
	custom_minimum_size=Vector2(850,451)
	var shader=Shader.new()
	shader.code="shader_type canvas_item; varying vec4 tint; void vertex(){tint=COLOR;} void fragment(){COLOR=vec4(tint.rgb,tint.a*texture(TEXTURE,UV).a);}"
	material=ShaderMaterial.new()
	material.shader=shader
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	q=g.ops.data.quest
	if q.is_empty(): start()
	old_pos=q.pos

func start():
	var chapter=g.ops.data.clears
	q={"pos":Vector2i(1,1),"hp":6,"blade":false,"key":false,"kills":0,"moves":0,"end":"","items":{},"text":"Найди ключ от маяка."}
	for y in 9:
		var row=MAPS[chapter%2][y]
		for x in 13:
			var symbol=row[x]
			if symbol=="@": q.pos=Vector2i(x,y)
			elif symbol!=".": q.items[Vector2i(x,y)]=symbol
	g.ops.data.quest=q
	old_pos=q.pos
	flash=0.
	queue_redraw()

func key(k):
	if q.end!="":
		if k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: start()
	elif k in ARROWS: move(ARROWS[k])

func _gui_input(e):
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		if q.end!="":
			start()
			return
		var cell=Vector2i(((e.position-Vector2(0,51))/STEP).floor())
		var dir=cell-q.pos
		if dir.length_squared()==1: move(dir)

func move(dir):
	if g.ui.page!="rpg" or q.end!="" or not g.power() or g.ops.data.attack: return
	var p=q.pos+dir
	var item=q.items.get(p,".")
	if item=="#": return
	if item=="D" and not q.key:
		q.text="Дверь заперта. Нужен ключ."
		return
	q.moves+=1
	match item:
		"S":
			q.blade=true
			q.text="Меч снижает потери в бою."
		"H":
			q.hp=mini(6,q.hp+3)
			q.text="Жизнь восстановлена."
		"e":
			var loss=1 if q.blade else 3
			q.hp=maxi(0,q.hp-loss)
			q.kills+=1
			q.text="Бой с дозорным    −%d ОЗ"%loss
			if q.hp==0: q.end="lost"
		"K":
			q.key=true
			q.text="Ключ найден. Иди к маяку."
		"D":
			q.end="won"
			g.ops.data.clears+=1
			g.mind.restore(25.,20.)
			g.play("ok",null,-17.)
	q.items.erase(p)
	old_pos=q.pos
	q.pos=p
	hit=p
	flash=.13
	if q.end=="": g.play("click",null,-23.)

func _process(dt):
	pulse+=dt
	flash=maxf(0.,flash-dt)
	queue_redraw()

func box(x,y,w,h,color):
	draw_rect(Rect2(x,y,w,h),Color(color))

func label(x,y,t,sz=17,color="d6ece1"):
	draw_string(font,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(color))

func tile(cell,center,sz,color):
	var r=Rect2(Vector2(center)-Vector2.ONE*sz*.5,Vector2.ONE*sz)
	draw_texture_rect_region(TILES,r,Rect2(Vector2(cell)*240.,Vector2(240,240)),Color(color))

func _draw():
	if not g: return
	label(0,26,"КЛЮЧ ОТ МАЯКА",25,"ffcf64")
	label(300,25,"ГЛАВА  %02d    ХОД  %03d"%[g.ops.data.clears+1,q.moves],16,"93c9b6")
	label(550,25,"ГЕОС   /   ИГРЫ     •     01",16,"7bad9c")
	box(0,40,853,1,"36634f")
	for y in 9:
		for x in 13:
			var p=Vector2i(x,y)
			var c=Vector2(x*STEP+20,71+y*STEP)
			var item=q.items.get(p,".")
			box(c.x-20,c.y-20,39,39,"112923" if (x+y)%2 else "142d26")
			if item=="#":
				box(c.x-20,c.y-20,40,40,"081d19")
				tile(Vector2i(1,3+(x*7+y*5)%3),c,34,"37775c" if x%3 else "4a8a6b")
			elif item in ICONS:
				if item=="D":
					if q.key: tile(Vector2i(3,0),c,31,"ffdf75")
					else:
						draw_arc(c-Vector2(0,4),7,PI,TAU,12,Color("ffcf64"),3.)
						box(c.x-11,c.y-4,22,16,"ffcf64")
						box(c.x-2,c.y,4,8,"172a1f")
				else:
					tile(ICONS[item],c,31,PALETTE[item])
					if item=="e": draw_circle(c,5.,Color("321713"))
			elif p!=q.pos:
				box(c.x-1,c.y-1,2,2,"34614e")
			if p==hit and flash>0.: box(c.x-19,c.y-19,38,38,"abe9ca32")
	var loc=Vector2(q.pos).lerp(Vector2(old_pos),flash/.13)
	tile(ICONS["@"],Vector2(loc.x*STEP+20,loc.y*STEP+70+sin(pulse*4.)*1.6),31,"92ffcf")
	box(539,51,314,360,"0f2821")
	label(558,79,"СМОТРИТЕЛЬ    /    ОЗ",16,"91bfae")
	for i in 6: tile(ICONS["H"],Vector2(574+i*40,104),27,"ff8494" if i<q.hp else "37544c")
	for i in 3:
		var id=["S","K","e"][i]
		var col=PALETTE[id] if [q.blade,q.key,true][i] else "65877d"
		tile(ICONS[id],Vector2(574,152+i*36),29,col)
		label(600,158+i*36,["Меч     "+("есть" if q.blade else "нет"),"Ключ    "+("есть" if q.key else "нет"),"Побеждено    %d"%q.kills][i],17,col)
	box(556,248,275,1,"39634e")
	label(557,277,"Шаг на глаз — бой.",16)
	label(557,301,"Урон 3 ОЗ, с мечом 1 ОЗ.",16)
	label(557,325,"Сердце вернёт 3 ОЗ.",16)
	label(557,359,"ЗА ПОБЕДУ",15,"87bfa7")
	label(557,385,"+25 спокойствие  +20 разум",16,"ffcf64")
	label(0,440,q.text,17,"ffcf64")
	label(545,440,"WASD  /  стрелки   •   Esc",16,"92bba9")
	if q.end!="":
		box(16,155,486,146,"071912f8")
		draw_rect(Rect2(16,155,486,146),Color("cba65b"),false,2)
		label(51,200,"МАЯК ЗАЖЖЁН" if q.end=="won" else "ОГОНЬ ПОГАС",24,"ffcf64")
		label(51,235,"Спокойствие +25    Рассудок +20" if q.end=="won" else "Найди меч до первого боя.",18)
		label(51,273,"Enter   /   "+("Следующая глава" if q.end=="won" else "Попробовать снова"),17,"85e8ba")

extends Control

const ART="res://assets/ui/"
const AMBER="ffcd60"
const FG="edeedf"
const DARK="0a1013ef"
var mono=SystemFont.new()
var data
var highlight
var cross
var toast
var card
var prompt
var prompt_text
var moving
var move_label
var bulletin
var bulletin_text

var chill
var danger
var warning_text
var edges=[]
var meters
var charge
var flash
var life
var stamina
var damage
var nav
var objective
var cached={}
var lesson
var lesson_step
var lesson_title
var lesson_tip
var bearing
var shortcut
var progress=[]
var marker
var angle=0.

func picture(id):
	if not cached.has(id): cached[id]=load(ART+id+".png")
	return cached[id]

func sprite(parent,id,pos,sz,crop=Rect2()):
	var node=TextureRect.new()
	parent.add_child(node)
	node.position=pos
	node.size=sz
	node.mouse_filter=MOUSE_FILTER_IGNORE
	node.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	node.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	if crop.size.x>0:
		var atlas=AtlasTexture.new()
		atlas.atlas=picture(id)
		atlas.region=crop
		node.texture=atlas
	else: node.texture=picture(id)
	return node

func bar(parent,pos,sz,color):
	var r=ColorRect.new()
	parent.add_child(r)
	r.color=Color(color)
	r.position=pos
	r.size=sz
	r.mouse_filter=MOUSE_FILTER_IGNORE
	return r

func text_at(parent,t,pos,sz,fs,color=FG):
	var l=Label.new()
	parent.add_child(l)
	l.position=pos
	l.size=sz
	l.text=t
	l.mouse_filter=MOUSE_FILTER_IGNORE
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font",mono)
	l.add_theme_font_size_override("font_size",fs)
	l.add_theme_color_override("font_color",Color(color))
	return l

func meter(parent,id,pos,value):
	var background=sprite(parent,id+"_Frame",pos,Vector2(256,32))
	var fill=sprite(background,id+"_Fill",Vector2(48,8),Vector2(2*value,16))
	return fill

func setup(game):
	data=game
	mouse_filter=MOUSE_FILTER_IGNORE
	mono.font_names=PackedStringArray(["Consolas","Lucida Console","DejaVu Sans Mono","Courier New"])
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	chill=bar(self,Vector2.ZERO,size,"89bfff")
	damage=sprite(self,"Overlay_Damage",Vector2.ZERO,size)
	cross=sprite(self,"Crosshair_01",Vector2.ZERO,Vector2(64,64))
	highlight=sprite(self,"Cursor_Hand",Vector2.ZERO,Vector2(36,36))
	prompt=bar(self,Vector2.ZERO,Vector2(0,48),DARK)
	sprite(prompt,"Prompt_E_Interact",Vector2(8,6),Vector2(34,36),Rect2(0,0,34,36))
	prompt_text=text_at(prompt,"",Vector2(54,0),Vector2(0,48),21)
	nav=bar(self,Vector2.ZERO,Vector2(0,42),DARK)
	sprite(nav,"Icon_Document",Vector2(0,1),Vector2(40,40))
	objective=text_at(nav,"",Vector2(49,0),Vector2(0,42),18)
	moving=bar(self,Vector2.ZERO,Vector2(0,42),DARK)
	bar(moving,Vector2.ZERO,Vector2(4,42),"83e9c6")
	move_label=text_at(moving,"",Vector2(18,0),Vector2(0,42),17,"c6ecdb")
	bulletin=bar(self,Vector2(24,24),Vector2(0,68),DARK)
	bar(bulletin,Vector2.ZERO,Vector2(4,68),AMBER)
	bulletin_text=text_at(bulletin,"",Vector2(19,0),Vector2(0,68),17)
	danger=bar(self,Vector2.ZERO,Vector2(0,54),"431412f5")
	warning_text=text_at(danger,"",Vector2(20,0),Vector2(0,54),19,"ffdfba")
	for i in 2: edges.append(bar(self,Vector2.ZERO,Vector2(9,720),"ff4028"))
	meters=Control.new()
	add_child(meters)
	meters.mouse_filter=MOUSE_FILTER_IGNORE
	life=meter(meters,"Health",Vector2(0,-38),100)
	stamina=meter(meters,"Stamina",Vector2.ZERO,100)
	charge=bar(self,Vector2.ZERO,Vector2(114,46),DARK)
	sprite(charge,"Icon_Flashlight",Vector2(1,1),Vector2(44,44))
	flash=sprite(charge,"Battery_4",Vector2(55,11),Vector2(48,24))
	card=bar(self,Vector2.ZERO,Vector2(0,42),DARK)
	bar(card,Vector2.ZERO,Vector2(4,42),AMBER)
	toast=text_at(card,"",Vector2(20,0),Vector2(0,42),19)
	lesson=bar(self,Vector2(25,23),Vector2(448,164),"091215ed")
	bar(lesson,Vector2.ZERO,Vector2(3,164),AMBER)
	lesson_step=text_at(lesson,"",Vector2(19,10),Vector2(260,22),16,AMBER)
	for i in data.tutor.STEPS:
		progress.append(bar(lesson,Vector2(280+i*16,18),Vector2(12,6),"445251"))
	lesson_title=text_at(lesson,"",Vector2(18,33),Vector2(414,31),23)
	lesson_tip=text_at(lesson,"",Vector2(19,66),Vector2(410,56),18,"cad9d6")
	bar(lesson,Vector2(19,127),Vector2(411,1),"3a4949")
	bearing=text_at(lesson,"",Vector2(19,131),Vector2(261,27),16,"83e9c6")
	shortcut=text_at(lesson,"",Vector2(236,131),Vector2(194,27),16,"9fb4af")
	shortcut.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT

func update_lesson(g,play):
	lesson.visible=play and g.tutorial
	if marker!=null:
		marker=null
		queue_redraw()
	if not lesson.visible: return
	var d=g.tutor.goal(g)
	var next=g.tutor.route(g,d)
	lesson_step.text="ОБУЧЕНИЕ   %02d / %02d    %s"%[d.step,g.tutor.STEPS,d.code]
	for i in progress.size():
		progress[i].color=Color(AMBER if i<d.step else "445251")
	lesson_title.text=d.title
	lesson_tip.text=next.tip
	shortcut.text=("Tab Рюкзак" if d.step==3 else ("J Журнал" if d.step in [5,6,7] else "M Карта"))+"  F1 Выкл."
	if next.point==null:
		shortcut.text="F1 Выкл."
		bearing.text="Время на паузе"
		return
	var focus=g.target.get_meta("action","") if is_instance_valid(g.target) else ""
	if focus!="" and focus==next.action:
		bearing.text="E  Действие"
		return
	var local=g.body.to_local(next.point)
	var turn=atan2(local.x,-local.z)
	var direction="Вперёд"
	if absf(turn)>2.56: direction="Развернитесь"
	elif absf(turn)>.29: direction="Вправо" if turn>0 else "Влево"
	var dist=Vector2(local.x,local.z).length()
	if next.action!="" and dist<2.8 and absf(turn)<.29:
		direction="Чуть ниже" if g.cam.to_local(next.point).y<0 else "Чуть выше"
	bearing.text=direction+"  /  %.1f м"%dist
	if g.s.sent and not g.torch.visible and g.s.battery>0: bearing.text+="   F  Свет"
	var center=size*.5
	var delta=Vector2(sin(turn),0)
	var behind=g.cam.is_position_behind(next.point)
	if not behind: delta=g.cam.unproject_position(next.point)/Vector2(g.vp.size)*size-center
	var lim=center-Vector2(44,50)
	var ratio=maxf(absf(delta.x)/lim.x,absf(delta.y)/lim.y)
	angle=0.
	if behind or ratio>1.:
		if behind: delta=Vector2(lim.x if turn>0 else -lim.x,0)
		else: delta/=ratio
		angle=delta.angle()+TAU
	elif delta.length()<15.: delta=Vector2.ZERO
	marker=center+delta
	if lesson.get_rect().grow(18).has_point(marker): marker.y=lesson.get_rect().end.y+21
	queue_redraw()

func _draw():
	if marker==null: return
	var points=PackedVector2Array()
	if angle==0.:
		for v in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
			points.append(marker+v*11.)
	else:
		for v in [Vector2(-6,-11),Vector2(6,0),Vector2(-6,11)]:
			points.append(marker+v.rotated(angle))
	draw_polyline(points,Color("081216d9"),7,true)
	draw_polyline(points,Color("77ffd4"),3,true)

func update(ui):
	var g=data
	var s=g.s
	size=get_viewport_rect().size
	var play=ui.page==""
	chill.visible=play and s.heat<36.
	chill.size=size
	chill.modulate.a=clampf((36.-s.heat)*.086,0.,.31)
	update_lesson(g,play)
	var d=g.ops.data
	var emergency=play and not g.tutorial and d.alarm>0.
	danger.visible=emergency
	for i in 2:
		edges[i].visible=emergency
		if emergency:
			edges[i].size.y=size.y
			edges[i].position.x=(size.x-9)*i
			edges[i].modulate.a=.56+.37*sin(g.incidents.pulse*4.2)
	if emergency:
		warning_text.text="!   ТРЕВОГА     /     "+d.alert
		danger.size.x=warning_text.get_combined_minimum_size().x+40
		danger.position=Vector2((size.x-danger.size.x)*.5,23)
	var held=g.station.props.held
	var hand_action=g.arms.lifted>.02 or g.arms.reach>0. or g.smoking>0.
	var focus=play and not hand_action and is_instance_valid(g.target) and g.intro<=0 and not held
	var active=play and g.intro<=0
	damage.visible=play and s.hp<40
	damage.size=size
	damage.modulate.a=clampf((40.-s.hp)/42.,0.,.72)
	cross.visible=active and not hand_action and not focus and not g.driving()
	cross.position=(size*.5).floor()-Vector2(32,32)
	highlight.visible=focus and g.target.get_meta("action","")!="wind"
	highlight.position=cross.position+Vector2(14,14)
	prompt.visible=play and (g.intro>0 or focus)
	if prompt.visible:
		prompt_text.text="Пропустить спуск   /   −%d м"%mini(3200,int(2800+(10.-g.intro)*62.)) if not focus else g.target.get_meta("title")
		if focus and g.target.get_meta("action").begins_with("door/"):
			var code=g.target.get_meta("action").get_slice("/",1)
			if code=="airlock": prompt_text.text+="   /   %.0f °C"%g.climate.temperature
			prompt_text.text=("Закрыть  /  " if s.doors.get(code,false) else "Открыть  /  ")+prompt_text.text
		if focus and g.target.get_meta("action") in ["bin","litter"]:
			prompt_text.text=g.cleanup.describe(g.target)
		elif focus and g.target is RigidBody3D:
			if g.target.get_meta("action")=="seat": prompt_text.text="Встать" if g.seat else "Сесть    •    G  Двигать"
			elif g.target.get_meta("action")=="move": prompt_text.text="Взять   /   "+prompt_text.text
			else: prompt_text.text+="    •    G  Двигать"
		prompt.size.x=prompt_text.get_combined_minimum_size().x+74
		prompt.position=Vector2(floor((size.x-prompt.size.x)*.5),floor(size.y*(.74 if focus and g.target.get_meta("action")=="wind" else .61)))
	card.visible=not emergency and g.notice_time>0 and ui.page!="title"
	if card.visible:
		toast.text=g.log_text
		card.size.x=toast.get_combined_minimum_size().x+38
		card.position=Vector2(floor((size.x-card.size.x)/2),(size.y-178 if g.tutorial else 22) if play else 3)
		card.modulate.a=min(1.,g.notice_time*3.5)
	moving.visible=active and is_instance_valid(held)
	if moving.visible:
		var verb="Толкнуть" if held.mass>32. else "Бросить"
		move_label.text=held.get_meta("title")+"   %.1f кг    G  Отпустить    ЛКМ  "%held.mass+verb+"    R + мышь  Поворот    Колесо  Дистанция"
		moving.size.x=move_label.get_combined_minimum_size().x+36
		moving.position=Vector2(floor((size.x-moving.size.x)*.5),size.y-112)
	if active and not g.driving() and g.outdoors() and not held and g.ops.data.navigation!=0:
		var home=g.body.to_local(Vector3(0,1,-38))
		var turn=atan2(home.x,-home.z)
		var compass=["С","СЗ","З","ЮЗ","Ю","ЮВ","В","СВ"][posmod(roundi(g.body.rotation.y*4./PI),8)]
		var dir="прямо" if absf(turn)<.18 else ("сзади" if absf(turn)>2.78 else ("справа" if turn>0 else "слева"))
		moving.visible=true
		move_label.text=("Курс "+compass+"    •    Тайга %d / %d    •    N  Домой"%[g.ops.data.found.size(),g.station.polar.forest.SITES.size()]) if g.ops.data.navigation==1 else "Ворота   %d м   %s   •   N  Приборы"%[home.length(),dir]
		moving.size.x=move_label.get_combined_minimum_size().x+36
		moving.position=Vector2(floor((size.x-moving.size.x)*.5),size.y-94)
	if active and g.driving():
		moving.visible=true
		move_label.text=g.station.polar.quad.guidance()
		moving.size.x=move_label.get_combined_minimum_size().x+36
		moving.position=Vector2(floor((size.x-moving.size.x)*.5),size.y-94)
	bulletin.visible=active and not emergency and not g.tutorial and not card.visible and g.ops.status_time>0.
	if bulletin.visible:
		bulletin_text.text=g.clock_text()+"    /    J   "+g.ops.job()[0]+"\n"+g.ops.data.memo
		bulletin.size.x=bulletin_text.get_combined_minimum_size().x+39
	nav.visible=active and not (g.outdoors() and g.ops.data.navigation!=0) and not emergency and not g.tutorial and g.opt.guide and not card.visible and not bulletin.visible
	if nav.visible:
		objective.text=g.task()
		nav.size.x=objective.get_combined_minimum_size().x+68
		nav.position=Vector2(24,22)
	meters.visible=active
	meters.position=size*Vector2(0,1)+Vector2(25,-56)
	life.get_parent().visible=s.hp<78
	stamina.get_parent().visible=s.run<99.9
	life.size.x=2*clamp(s.hp,0,100)
	stamina.size.x=2*clamp(s.run,0,100)
	charge.visible=active and (g.torch.visible or s.battery<10)
	charge.position=size-Vector2(138,70)
	flash.texture=picture("Battery_"+str(clampi(ceili(s.battery*.04),0,4)))

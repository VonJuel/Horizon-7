extends Control
var g
var samples=[]
func _process(_dt): queue_redraw()
func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("ffffff"))
	for x in range(0,int(size.x),25): draw_line(Vector2(x,0),Vector2(x,size.y),Color("d7dce6"))
	for y in range(0,int(size.y),20): draw_line(Vector2(0,y),Vector2(size.x,y),Color("d7dce6"))
	draw_rect(Rect2(Vector2.ZERO,size),Color("808080"),false,2)
	var pts=PackedVector2Array()
	var data=samples if not samples.is_empty() else g.s.trace
	var count=600 if data.is_empty() else data.size()
	for i in count:
		var y=0.
		if not data.is_empty(): y=data[i]
		elif g.s.online: y=g.signal_at(g.wave_time-5+i/120.)
		pts.append(Vector2(size.x*i/count,size.y*.5-clamp(y,-1.,1.)*size.y*.48))
	draw_polyline(pts,Color("000080") if samples.is_empty() and g.s.trace.is_empty() else Color("9e1818"),1.8)


extends Control

# Seven-row stencilled capitals based on the markings over the blast doors.
const GLYPHS={
	"Г":[31,31,24,24,24,24,24],
	"О":[14,31,27,27,27,31,14],
	"Р":[30,31,27,31,30,24,24],
	"И":[17,19,23,31,29,25,17],
	"З":[30,31,3,14,3,31,30],
	"Н":[27,27,27,31,27,27,27],
	"Т":[31,31,4,4,4,4,4],
	"-":[0,0,0,31,0,0,0],
	"7":[31,31,3,6,12,12,12]
}
func _draw():
	var x=0
	for c in "ГОРИЗОНТ-7":
		var ink=Color("fbc554") if c in "-7" else Color("ecebda")
		for y in 7:
			for u in 5:
				if GLYPHS[c][y] & (1<<(4-u)):
					draw_rect(Rect2(x+u*8,y*10,8,10),ink)
		x+=49


extends Control
# Пиксельные иконки рабочего стола: сетка 24x24, масштаб 2, стиль Windows 98.

var app = "":
	set(v):
		app = v
		queue_redraw()

const K = Color(0.13, 0.13, 0.16)
const W = Color(0.94, 0.94, 0.9)
const G = Color(0.72, 0.72, 0.7)
const D = Color(0.45, 0.47, 0.52)
const B = Color(0.2, 0.36, 0.8)
const Y = Color(0.92, 0.76, 0.2)
const E = Color(0.94, 0.91, 0.82)
const R = Color(0.8, 0.22, 0.2)
const V = Color(0.22, 0.68, 0.3)

func _init() -> void:
	custom_minimum_size = Vector2(48, 48)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
	match app:
		"brief": _brief()
		"orders": _orders()
		"mail": _mail()
		"sent": _sent()
		"scope": _scope()
		"files": _files()
		"report": _report()
		"archive": _archive()
		"monitor": _monitor()
		"cctv": _cctv()
		"rpg": _rpg()
		"arcade": _arcade()
		"stats": _stats()
		"chat": _chat()
		"shell": _shell()
		"account": _account()
		"acoustic":
			_box(2, 3, 9, 9, Y)
			_px(5, 12, 3, 8, D)
			for i in 3: _ln(4, 15+i*3, 9, 12+i*3, K, 1.4)
			for i in 6:
				var h=[2,5,8,3,6,2][i]
				_px(12+i*2,12-h,1,h*2,V)
		"upgrades":
			_box(2, 9, 18, 12, D)
			_box(6, 5, 10, 6, G)
			_px(3, 11, 16, 3, Y)
			_px(9, 12, 4, 5, K)
			_px(17, 4, 3, 10, V)
			for i in 5: _px(18-i,2+i,1+2*i,1,V)

func _px(x: int, y: int, w: int, h: int, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)

func _box(x: int, y: int, w: int, h: int, c: Color) -> void:
	_px(x, y, w, h, K)
	_px(x + 1, y + 1, w - 2, h - 2, c)

func _ln(x1: float, y1: float, x2: float, y2: float, c: Color, t: float = 1.0) -> void:
	draw_line(Vector2(x1, y1), Vector2(x2, y2), c, t)

func _brief() -> void:
	_box(4, 3, 16, 18, D); _px(6, 5, 12, 12, B); _px(6, 5, 12, 2, Color(0.35, 0.55, 0.95))
	_ln(8, 11, 11, 14, W, 2.0); _ln(11, 14, 16, 8, W, 2.0); _px(11, 19, 2, 1, W)

func _orders() -> void:
	_box(3, 6, 18, 14, Color(0.78, 0.6, 0.4)); _px(4, 7, 16, 2, Color(0.9, 0.74, 0.52))
	_px(11, 7, 2, 12, E); _px(4, 13, 16, 2, Color(0.62, 0.46, 0.3))

func _mail() -> void:
	_box(2, 6, 20, 13, E); _px(3, 7, 18, 2, W)
	_ln(3, 7, 12, 14, D, 1.4); _ln(20, 7, 12, 14, D, 1.4)

func _sent() -> void:
	_box(2, 8, 14, 10, E); _ln(3, 9, 9, 13, D, 1.4); _ln(14, 9, 9, 13, D, 1.4)
	_px(16, 12, 4, 2, V); _ln(18, 9, 23, 13, V, 2.0); _ln(18, 17, 23, 13, V, 2.0)

func _scope() -> void:
	_box(2, 3, 20, 14, D); _px(4, 5, 16, 10, Color(0.05, 0.16, 0.12)); _px(8, 17, 8, 2, D); _px(5, 19, 14, 2, D)
	_ln(5, 10, 8, 10, V, 1.5); _ln(8, 10, 10, 6, V, 1.5)
	_ln(10, 6, 12, 14, V, 1.5); _ln(12, 14, 19, 10, V, 1.5)

func _files() -> void:
	_box(3, 2, 18, 20, B); _px(7, 3, 10, 5, D); _px(9, 4, 2, 3, W)
	_px(6, 13, 12, 7, W); _px(6, 15, 8, 1, D); _px(6, 17, 6, 1, D)

func _report() -> void:
	_box(5, 2, 14, 20, E); _px(8, 6, 8, 1, D); _px(8, 9, 8, 1, D); _px(8, 12, 5, 1, D)
	_px(11, 15, 7, 4, R); _px(12, 16, 5, 2, W)

func _archive() -> void:
	_px(3, 4, 9, 3, Y); _box(2, 6, 20, 13, Y); _px(3, 7, 18, 2, Color(1.0, 0.9, 0.45)); _px(5, 9, 14, 7, E)

func _monitor() -> void:
	_box(2, 3, 20, 13, G); _px(4, 5, 16, 9, B); _px(4, 5, 16, 1, Color(0.42, 0.56, 0.95))
	_px(9, 16, 6, 2, G); _box(6, 18, 12, 3, G)

func _cctv() -> void:
	_px(10, 2, 2, 3, D); _px(4, 4, 14, 2, D); _px(19, 8, 2, 4, D)
	_box(3, 6, 16, 9, D); _px(5, 8, 5, 5, K); _px(6, 9, 3, 3, Color(0.3, 0.6, 0.9))

func _rpg() -> void:
	_ln(8, 16, 16, 6, K, 5.0); _ln(8, 16, 16, 6, Color(0.85, 0.87, 0.9), 3.0)
	_ln(5, 13, 11, 19, Y, 2.0); _ln(8, 16, 5, 19, Color(0.5, 0.32, 0.16), 3.0); _px(2, 19, 2, 2, Y)

func _arcade() -> void:
	_box(3, 8, 18, 10, D); _px(5, 12, 6, 2, W); _px(7, 10, 2, 6, W)
	_px(15, 10, 2, 2, R); _px(18, 13, 2, 2, Y)

func _stats() -> void:
	_ln(4, 3, 4, 20, K, 1.5); _ln(4, 20, 20, 20, K, 1.5)
	_px(6, 13, 3, 7, B); _px(10, 9, 3, 11, V); _px(14, 5, 3, 15, R); _px(18, 11, 2, 9, Y)

func _chat() -> void:
	_box(2, 4, 14, 9, W); _px(4, 12, 3, 2, W); _px(5, 7, 2, 2, D); _px(8, 7, 2, 2, D); _px(11, 7, 2, 2, D)
	_box(9, 15, 13, 6, Color(0.55, 0.8, 1.0)); _px(18, 20, 3, 2, Color(0.55, 0.8, 1.0))

func _shell() -> void:
	_box(2, 4, 20, 16, Color(0.07, 0.07, 0.1)); _px(3, 5, 18, 2, G)
	_px(4, 9, 2, 2, V); _px(7, 10, 9, 1, W); _px(4, 13, 11, 1, W)

func _account() -> void:
	_box(5, 4, 17, 8, Color(0.32, 0.78, 0.4)); _box(2, 9, 17, 10, V); _px(8, 12, 5, 5, Color(0.16, 0.5, 0.24))
	_px(4, 11, 2, 6, Color(0.6, 0.92, 0.6)); _px(15, 11, 2, 6, Color(0.6, 0.92, 0.6))

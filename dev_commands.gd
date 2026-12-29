extends RefCounted

const NAMES := ["help", "status", "money", "sanity", "calm", "hp", "storm", "goto", "vision"]

func run(g, text: String) -> String:
	var w := text.to_lower().split(" ", false)
	if w.is_empty():
		return "Пустая команда. help — список команд."
	var cmd: String = w[0]
	if cmd in ["help","status"] and w.size()!=1: return "Используйте "+cmd+" без аргументов"
	if cmd == "help":
		return "help, status — справка и состояние\nmoney — добавить 10 000 руб.   money N — добавить N руб.\nsanity N, calm N (0..100), hp N (1..100)\nstorm N (0..600 сек)\ngoto A01..D06 | goto A|B|C|D|surface|city\nvision rear|door|front|off"
	elif cmd == "status":
		return "Рассудок %.1f   Спокойствие %.1f   Здоровье %.1f   Баланс %d руб.\nЭтаж %s    %s    %s" % [g.ops.data.sanity,100.-g.s.stress,g.s.hp,g.ops.data.cash,"ABCDП"[g.s.level],g.clock_text(),g.climate.condition]
	elif cmd == "money":
		var n: int = _num(w, 1, 1000000) if w.size() > 1 else 10000
		if n < 0:
			return "money N — укажите целую сумму от 1 до 1 000 000 руб."
		g.ops.post(n, "Консоль разработчика")
		return "Начислено %d руб.   Баланс %d руб." % [n, g.ops.data.cash]
	elif cmd == "sanity":
		var n := _num(w, 0, 100)
		if n < 0:
			return "sanity: нужно целое число 0..100."
		g.ops.data.sanity = n
		g.mind.clear()
		g.ops.data.vision_wait = 6.0
		return "Рассудок = %d." % n
	elif cmd == "calm":
		var n := _num(w, 0, 100)
		if n < 0:
			return "calm: нужно целое число 0..100."
		g.s.stress = 100.0 - n
		return "Спокойствие = %d." % n
	elif cmd == "hp":
		var n := _num(w, 1, 100)
		if n < 0:
			return "hp: нужно целое число 1..100."
		g.s.hp = n
		return "Здоровье = %d." % n
	elif cmd == "storm":
		var n := _num(w, 0, 600)
		if n < 0:
			return "storm: нужно целое число 0..600."
		g.ops.data.storm = float(n)
		g.ops.data.storm_length = n + 8.0
		g.ops.data.weather_wait = 150.0
		g.climate.sample(g.s, g.ops.data)
		return "Метель отключена" if n==0 else "Метель на %d сек." % n
	elif cmd == "goto":
		if w.size() != 2:
			return "goto A01..D06 или goto A|B|C|D|surface|city."
		if _cell(w[1]) or w[1] in ["a", "b", "c", "d", "surface", "city"]:
			return g.debug_action("goto", w[1])
		return "Нет такой точки: %s." % w[1]
	elif cmd == "vision":
		if w.size() == 2 and w[1] in ["rear", "door", "front", "off"]:
			return g.debug_action("vision", w[1])
		return "vision rear|door|front|off."
	return "Неизвестная команда: %s. help — список." % cmd

func _num(w: PackedStringArray, lo: int, hi: int) -> int:
	if w.size() != 2 or not w[1].is_valid_int():
		return -1
	var n := int(w[1])
	if n < lo or n > hi:
		return -1
	return n

func _cell(s: String) -> bool:
	if s.length() != 3 or not "abcd".contains(s[0]):
		return false
	var d := s.substr(1)
	return d[0]=="0" and d.is_valid_int() and int(d) >= 1 and int(d) <= 6

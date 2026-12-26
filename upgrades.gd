extends RefCounted

const EQUIPMENT = {
	"gen": ["C05   Дизель-генератор", "Герметизация бака", 650],
	"pump": ["C03   Насосная", "Усиленная муфта", 450],
	"vent": ["C04   Вытяжка", "Ременной привод", 400],
	"grid": ["C01   Электрощит", "Защита реле и линии D", 500]
}
const MAX_LEVEL = 3

static func level(g, key: String) -> int:
	return int(g.ops.data.upgrades.get(key, 0))

static func protected_from_fault(g, key: String) -> bool:
	var current := level(g, key)
	return current > 0 and g.rng.randf() < current * 0.25

static func render(ui) -> void:
	var g = ui.g
	ui.line("Модернизация станции   /   %d руб." % g.ops.data.cash, 23, ui.gold)
	ui.line("Каждая ступень снижает риск отказа на 25% от исходного. Установка сразу после оплаты.", 16)
	for key in EQUIPMENT:
		var part: Array = EQUIPMENT[key]
		var current := level(g, key)
		var price: int = part[2] * (current + 1)
		var effect := "Риск отказа −%d%%" % (25 * current)
		if key == "gen":
			effect = "Риск утечки −%d%%   /   Расход −%d%%" % [25 * current, 10 * current]
		ui.line("%s    •    %d / %d    •    %s" % [part[0], current, MAX_LEVEL, effect], 17, ui.gold)
		var action := "Установлено" if current == MAX_LEVEL else "Улучшить за %d руб." % price
		var b = ui.button("%s   /   %s" % [part[1], action], buy.bind(ui, key, current), null,
			current < MAX_LEVEL and g.ops.data.cash >= price and g.power(), "upgrade_" + key)
		b.custom_minimum_size.y = 36
	ui.line("Защита действует на случайные поломки. Толчки, затопление и отключение питания по-прежнему опасны.", 16)
	var r = ui.row()
	ui.link("Снабжение", "orders", r)
	ui.link("Кошелёк", "account", r)

static func buy(ui, key: String, current: int) -> void:
	var g = ui.g
	if ui.page != "upgrades" or not g.power() or not EQUIPMENT.has(key): return
	if current != level(g, key) or current >= MAX_LEVEL: return
	var part: Array = EQUIPMENT[key]
	var price: int = part[2] * (current + 1)
	if g.ops.data.cash < price:
		g.notify("Недостаточно средств")
		return
	g.ops.data.upgrades[key] = current + 1
	g.ops.post(-price, "%s • ур. %d" % [part[0], current + 1])
	g.play("ok")
	g.notify("%s   /   Уровень %d" % [part[0], current + 1])
	ui.open("upgrades")

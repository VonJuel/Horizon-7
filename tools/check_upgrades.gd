extends SceneTree
const Upgrades = preload("res://upgrades.gd")
class UI:
	var g
	var page = "upgrades"
	func open(_p): pass
class Game extends "res://simulation.gd":
	func play(_sound): pass
func _initialize():
	var g=Game.new()
	g.reset()
	var ui=UI.new()
	ui.g=g
	g.s.gen=false
	Upgrades.buy(ui,"gen",0)
	assert(g.ops.data.cash==1200)
	g.s.gen=true
	Upgrades.buy(ui,"gen",0)
	Upgrades.buy(ui,"gen",0)
	Upgrades.buy(ui,"gen",1)
	assert(g.ops.data.cash==550 and g.ops.data.ledger.size()==1)
	var saved=g.ops.data.duplicate(true)
	g.ops.reset()
	assert(Upgrades.level(g,"gen")==0)
	g.ops.reset(saved)
	assert(Upgrades.level(g,"gen")==1)
	g.ops.data.cash=99999
	for key in Upgrades.EQUIPMENT:
		for i in 5:
			Upgrades.buy(ui,key,i)
		assert(Upgrades.level(g,key)==3)
		var prevented=0
		for i in 10000:
			if Upgrades.protected_from_fault(g,key): prevented+=1
		print(key," prevented ",prevented," / 10000")
		assert(prevented>7000 and prevented<8000)
	var f=preload("res://fixtures.gd").new({"level":3})
	var device=Node3D.new()
	f.sound_drill(device)
	assert(device.get_child_count()==1)
	device.free()
	g.free()
	print("Upgrades OK")
	quit()

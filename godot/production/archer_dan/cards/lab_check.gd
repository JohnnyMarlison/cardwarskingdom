extends SceneTree
const Lab = preload("res://production/archer_dan/cards/lab_state.gd")
var failures := 0


func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		printerr("CARD_LAB_FAIL ", message)


func _initialize() -> void:
	var lab := Lab.new()
	lab.reset()
	var g = lab.game
	check(lab.choose(0) and lab.play(0), "Maize Arrow play")
	check(g.unit_at(0, 0).aim == 1 and g.sides[0].energy == 9, "aim and cost")
	check(not lab.choose(0), "one use")
	check(lab.choose(1) and lab.play(0), "Legion play")
	var u = g.unit_at(0, 0)
	check(u.temp == u.atk, "two allies -> 100% attack")
	check(lab.choose(2) and lab.play(0), "Ring play")
	check(u.aim == 2 and u.armor == 2 and u.hp == u.cap - ceili(u.cap * 0.1), "ring effects")
	check(lab.choose(3) and not lab.play(3), "empty target rejected")
	check(g.sides[0].energy == 5 and "Cornlands" in g.sides[0].hand, "invalid is atomic")
	check(lab.play(0) and u.land == 0, "Cornlands")
	check(lab.choose(4) and lab.play(0), "Gang Up before deployment")
	check(u.temp == u.atk, "no Gang Up bonus without deploy")
	lab.reset()
	g = lab.game
	g.sides[0].energy = 0
	lab.choose(0)
	check(not lab.play(0) and "Maize Arrow" in g.sides[0].hand, "insufficient energy")
	lab.reset()
	g = lab.game
	check(lab.deploy(), "real summon")
	var before: int = g.unit_at(0, 0).temp
	check(lab.choose(4) and lab.play(0), "Gang Up after deployment")
	check(g.unit_at(0, 0).temp == before + g.unit_at(0, 0).atk, "Gang Up ally bonus")
	if failures:
		quit(1)
	else:
		print("CARD_LAB_OK")
		quit(0)

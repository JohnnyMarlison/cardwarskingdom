# gdlint: disable=max-returns
extends RefCounted


func _visible_node(screen: Control, target: String) -> Node:
	for child in screen.get_children():
		if child.name == target and child.visible:
			return child
	return null


func run(scene, snapshot: Callable) -> bool:
	var hub = scene.hub
	var trip = hub.trip
	var saved: Dictionary = trip.state.duplicate(true)
	var pending: int = trip.pending
	var s: Dictionary = trip.state
	var home: int = int(s.home)
	var remote: int = (home + 1) % s.towns.size()
	var active: int = int(s.hero)
	var inactive: int = (active + 1) % 3
	s.pos = s.towns[home]
	s.taken = [s.towns[home], s.towns[remote]]
	s.party = {active: {}, inactive: {"pos": s.towns[remote], "army": ["N01"]}}
	s.army = ["C01"]
	s.garrison = {home: ["C02"], remote: ["C03"]}
	s.gold = 5000
	s.hire_from = {}
	trip.pending = -1
	hub._town(home)
	await scene.get_tree().process_frame
	var visit: Label = _visible_node(hub.screen, "VisitingHeroLabel")
	if visit == null or visit.text != String(hub.db.heroes[active]):
		return false
	var unchanged: Dictionary = s.duplicate(true)
	var switch: BaseButton = _visible_node(hub.screen, "TownSwitch%d" % remote)
	if switch == null:
		return false
	switch.pressed.emit()
	await scene.get_tree().process_frame
	if hub.castle != remote or s != unchanged or int(s.hero) != active:
		return false
	visit = _visible_node(hub.screen, "VisitingHeroLabel")
	if visit == null or not visit.text.begins_with(String(hub.db.heroes[inactive])):
		return false
	var income: Label = _visible_node(hub.screen, "TownIncome")
	if income == null or income.text != "+%d золота / день" % trip.income(remote):
		return false
	var local_rank = _visible_node(hub.screen, "TownRank1_0")
	var remote_rank = _visible_node(hub.screen, "TownRank0_0")
	if local_rank == null or remote_rank == null:
		return false
	if not local_rank.disabled or local_rank.key != "N01" or remote_rank.key != "C03":
		return false
	hub._transfer(0, "C03")
	if s != unchanged:
		return false
	# A city without any physically present hero must not show the active army.
	s.party[inactive].pos = -1
	hub._town(remote)
	await scene.get_tree().process_frame
	visit = _visible_node(hub.screen, "VisitingHeroLabel")
	local_rank = _visible_node(hub.screen, "TownRank1_0")
	if visit == null or visit.text != "Нет героя" or not local_rank.key.is_empty():
		return false
	await snapshot.call(scene, "town_remote_ef")
	# Remote recruitment uses the existing command, spends once, and goes to this garrison.
	var recruit: String = trip.ARMY[trip.faction(remote)][0]
	s.army = []
	s.garrison[remote] = []
	s.reserve[recruit] = 1
	var gold: int = s.gold
	s.gold = 149
	var no_money: Dictionary = s.duplicate(true)
	trip.hire(0, remote)
	if s != no_money:
		return false
	s.gold = gold
	s.garrison[remote] = ["C01", "C02", "C03", "C04", "C05", "N01", "N02"]
	# Ensure the chosen recruit is not already in the destination.
	s.garrison[remote].erase(recruit)
	while s.garrison[remote].size() < 7:
		s.garrison[remote].append("N03")
	var full_garrison: Dictionary = s.duplicate(true)
	trip.hire(0, remote)
	if s != full_garrison:
		return false
	s.garrison[remote] = []
	trip.hire(0, remote)
	if s.gold != gold - 150 or s.reserve[recruit] != 0:
		return false
	if s.garrison[remote] != [recruit] or not s.army.is_empty():
		return false
	var after_hire: Dictionary = s.duplicate(true)
	trip.hire(0, remote)
	if s != after_hire:
		return false
	# A duplicate in the target or a full target must not destroy a source unit.
	s.pos = s.towns[home]
	s.army = ["C01"]
	s.garrison[home] = ["C01", "C01"]
	var before: Dictionary = s.duplicate(true)
	trip.station("C01", 0)
	if s != before:
		return false
	s.army = ["C02", "C03", "C04", "C05", "S01", "S02", "S03"]
	before = s.duplicate(true)
	trip.station("C01", 0)
	if s != before:
		return false
	s.army = []
	trip.station("C01", 0)
	if s.army != ["C01"] or s.garrison[home] != ["C01"]:
		return false
	hub._town(home)
	await scene.get_tree().process_frame
	await snapshot.call(scene, "town_local_ef")
	trip.state = saved
	trip.pending = pending
	return true

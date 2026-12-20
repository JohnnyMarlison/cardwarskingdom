# gdlint: disable=max-returns
extends RefCounted


func run(scene, snapshot: Callable) -> bool:
	var hub = scene.hub
	var trip = hub.trip
	var saved: Dictionary = trip.state.duplicate(true)
	var saved_pending: int = trip.pending
	var s: Dictionary = trip.state
	var q: int = int(s.home)
	var other: int = (q + 1) % s.towns.size()
	s.taken = [s.towns[q], s.towns[other]]
	s.pos = s.towns[q]
	s.gold = 1000
	s.levels[q] = 3
	s.levels[other] = 3
	s.army = []
	s.garrison = {q: [], other: []}
	s.hire_from = {}
	trip.pending = -1
	for faction in 4:
		s.factions[q] = faction
		hub.castle = q
		hub._fort()
		await scene.get_tree().process_frame
		var count: int = mini(hub.Town.HOMES[faction].size(), trip.ARMY[faction].size())
		for i in count:
			if hub.screen.get_node_or_null("FortDwelling%d" % i) == null:
				print("RECRUIT_FAIL_30")
				return false
		if hub.screen.get_node_or_null("FortDwelling%d" % count) != null:
			print("RECRUIT_FAIL_32")
			return false
	s.factions[q] = 0
	var key: String = trip.ARMY[0][0]
	s.reserve[key] = 2
	hub.castle = q
	hub._fort()
	await scene.get_tree().process_frame
	await snapshot.call(scene, "fort_overview")
	var before: Dictionary = s.duplicate(true)
	hub._recruit(0, true)
	await scene.get_tree().process_frame
	if s != before:
		print("RECRUIT_FAIL_44")
		return false
	var dest: Label = hub.screen.get_node_or_null("RecruitDestination")
	var button: Button = hub.screen.get_node_or_null("RecruitConfirm")
	if dest == null or dest.text != "Найм в отряд" or button == null or button.disabled:
		print("RECRUIT_FAIL_48")
		return false
	await snapshot.call(scene, "recruit_local")
	button.pressed.emit()
	button.pressed.emit()
	await scene.get_tree().process_frame
	if s.gold != 850 or s.reserve[key] != 1 or s.army.count(key) != 1:
		print("RECRUIT_FAIL_54")
		return false
	# Remote hire must go to the selected city's garrison, never the active army.
	hub.castle = other
	s.factions[other] = 1
	var remote_key: String = trip.ARMY[1][0]
	s.reserve[remote_key] = 1
	hub._recruit(0)
	await scene.get_tree().process_frame
	dest = hub.screen.get_node_or_null("RecruitDestination")
	button = hub.screen.get_node_or_null("RecruitConfirm")
	if dest == null or dest.text != "Найм в гарнизон" or button == null or button.disabled:
		print("RECRUIT_FAIL_65")
		return false
	await snapshot.call(scene, "recruit_remote")
	var army: Array = s.army.duplicate()
	button.pressed.emit()
	await scene.get_tree().process_frame
	if s.army != army or s.garrison[other] != [remote_key] or s.gold != 700:
		print("RECRUIT_FAIL_71")
		return false
	if s.reserve[remote_key] != 0:
		print("RECRUIT_FAIL_73")
		return false
	# A visiting hero with a full army recruits to the local garrison.
	s.pos = s.towns[q]
	hub.castle = q
	s.army = ["S01", "S02", "S03", "S04", "S05", "N01", "N02"]
	var fallback_key: String = trip.ARMY[0][2]
	s.reserve[fallback_key] = 1
	var full_army: Array = s.army.duplicate()
	hub._recruit(2)
	await scene.get_tree().process_frame
	dest = hub.screen.get_node_or_null("RecruitDestination")
	button = hub.screen.get_node_or_null("RecruitConfirm")
	if dest == null or dest.text != "Найм в гарнизон" or button == null or button.disabled:
		return false
	button.pressed.emit()
	await scene.get_tree().process_frame
	if s.army != full_army or s.garrison[q] != [fallback_key] or s.gold != 550:
		return false
	# The recipient shown at opening must not silently change before confirmation.
	s.army = []
	s.reserve[key] = 1
	hub._recruit(0)
	await scene.get_tree().process_frame
	button = hub.screen.get_node_or_null("RecruitConfirm")
	s.pos = s.towns[other]
	before = s.duplicate(true)
	button.pressed.emit()
	await scene.get_tree().process_frame
	if s != before:
		print("RECRUIT_FAIL_RECIPIENT")
		return false
	# Stale availability and capacity checks must not spend or transfer anything.
	hub.castle = other
	var key2: String = trip.ARMY[1][1]
	s.reserve[key2] = 1
	hub._recruit(1)
	await scene.get_tree().process_frame
	button = hub.screen.get_node_or_null("RecruitConfirm")
	s.gold = 0
	before = s.duplicate(true)
	button.pressed.emit()
	await scene.get_tree().process_frame
	if s != before:
		print("RECRUIT_FAIL_85")
		return false
	s.gold = 1000
	s.garrison[other] = ["S01", "S02", "S03", "S04", "S05", "N01", "N02"]
	before = s.duplicate(true)
	trip.hire(1, other)
	if s != before:
		print("RECRUIT_FAIL_91")
		return false
	trip.state = saved
	trip.pending = saved_pending
	return true

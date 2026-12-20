# gdlint: disable=max-returns
extends RefCounted


func run(scene, snapshot: Callable) -> bool:
	var hub = scene.hub
	var trip = hub.trip
	var original: Dictionary = trip.state.duplicate(true)
	var pending: int = trip.pending
	var q: int = int(original.home)
	var seed_state := original.duplicate(true)
	seed_state.taken = [seed_state.towns[q]]
	seed_state.day = 5
	seed_state.gold = 10000
	seed_state.wood = 100
	seed_state.ore = 100
	seed_state.rare = [1, 1, 1, 1]
	seed_state.built = {}
	trip.pending = -1
	# Exhaust all faction and military/economy tier combinations; no world RNG used.
	for faction in 4:
		for military in 4:
			for economy in 4:
				for econ in [false, true]:
					trip.state = seed_state.duplicate(true)
					var s: Dictionary = trip.state
					s.factions[q] = faction
					s.levels[q] = military
					s.districts = {q: economy}
					var tier: int = economy if econ else military
					var count := 3 if econ else 5
					var limit: int = tier if econ else tier + 2
					for index in count:
						var preview: Dictionary = trip.build_preview(q, econ, index)
						if preview.built != (index < limit):
							return false
						if preview.next != (index == limit and tier < 3):
							return false
					if tier == 3:
						continue
					var before: Dictionary = s.duplicate(true)
					var next_index: int = tier if econ else tier + 2
					var next: Dictionary = trip.build_preview(q, econ, next_index)
					var cost: Array = trip.price(q, econ)
					if next.cost != cost:
						return false
					var allowed: bool = not econ or economy <= military
					if next.reasons.is_empty() != allowed:
						return false
					trip.build(q, econ)
					if not allowed:
						if s != before:
							return false
						continue
					if s.gold != before.gold - cost[0] or s.wood != before.wood - cost[1]:
						return false
					if s.ore != before.ore - cost[2] or s.built.get(q) != s.day:
						return false
					var new_tier: int = trip.district(q) if econ else int(s.levels[q])
					if new_tier != tier + 1:
						return false
					if not econ and cost[0] == 100 and s.rare[faction] != before.rare[faction] - 1:
						return false
					var after: Dictionary = s.duplicate(true)
					trip.build(q, not econ)
					if s != after:
						return false
	# A different owned city may build on the same day.
	trip.state = seed_state.duplicate(true)
	var other: int = (q + 1) % trip.state.towns.size()
	trip.state.taken.append(trip.state.towns[other])
	trip.state.levels[q] = 0
	trip.state.levels[other] = 0
	trip.build(q, false)
	trip.build(other, false)
	if trip.state.levels[q] != 1 or trip.state.levels[other] != 1:
		return false
	if trip.state.gold != 9600:
		return false
	# Inspect, cancel, stale confirmation and double confirmation on real UI callbacks.
	trip.state = seed_state.duplicate(true)
	trip.state.levels[q] = 0
	trip.state.districts = {q: 0}
	hub.castle = q
	hub._council()
	await scene.get_tree().process_frame
	await snapshot.call(scene, "construction_hall")
	var before_dialog: Dictionary = trip.state.duplicate(true)
	hub._building_dialog(q, false, 2)
	await scene.get_tree().process_frame
	var dialog: ConfirmationDialog = hub.get_node_or_null("BuildingConfirmationDialog")
	if dialog == null or dialog.get_ok_button().disabled or trip.state != before_dialog:
		return false
	if (
		DisplayServer.get_name() != "headless"
		and (dialog.size.y > scene.get_window().size.y or dialog.position.y < 0)
	):
		print(
			"CONSTRUCTION_DIALOG_SIZE ",
			dialog.size,
			" position ",
			dialog.position,
			" window ",
			scene.get_window().size
		)
		return false
	await snapshot.call(scene, "construction_confirm")
	dialog.canceled.emit()
	await scene.get_tree().process_frame
	if trip.state != before_dialog:
		return false
	trip.state.gold = 0
	trip.state.wood = 0
	trip.state.ore = 0
	trip.state.built[q] = trip.state.day
	hub._building_dialog(q, false, 2)
	await scene.get_tree().process_frame
	dialog = hub.get_node_or_null("BuildingConfirmationDialog")
	if dialog == null or not dialog.get_ok_button().disabled:
		return false
	var reasons: Label = dialog.find_child("BuildingRequirements", true, false)
	if (
		reasons == null
		or not reasons.text.contains("не хватает")
		or not reasons.text.contains("Лимит")
	):
		return false
	await snapshot.call(scene, "construction_blocked")
	dialog.canceled.emit()
	await scene.get_tree().process_frame
	trip.state = before_dialog.duplicate(true)
	hub._building_dialog(q, false, 2)
	await scene.get_tree().process_frame
	dialog = hub.get_node_or_null("BuildingConfirmationDialog")
	trip.state.gold = 0
	var before_stale: Dictionary = trip.state.duplicate(true)
	dialog.confirmed.emit()
	await scene.get_tree().process_frame
	if trip.state != before_stale:
		return false
	trip.state.gold = 10000
	# The discounted last dwelling changes price if the rare resource disappears;
	# an old confirmation must not silently charge the new price.
	trip.state.levels[q] = 2
	trip.state.rare[trip.faction(q)] = 1
	hub._building_dialog(q, false, 4)
	await scene.get_tree().process_frame
	dialog = hub.get_node_or_null("BuildingConfirmationDialog")
	trip.state.rare[trip.faction(q)] = 0
	var changed_quote: Dictionary = trip.state.duplicate(true)
	dialog.confirmed.emit()
	await scene.get_tree().process_frame
	if trip.state != changed_quote:
		return false
	trip.state.levels[q] = 0
	# A confirmation belongs to the original selected city.
	trip.state.taken.append(trip.state.towns[other])
	hub.castle = q
	hub._building_dialog(q, false, 2)
	await scene.get_tree().process_frame
	dialog = hub.get_node_or_null("BuildingConfirmationDialog")
	hub.castle = other
	var changed_city: Dictionary = trip.state.duplicate(true)
	dialog.confirmed.emit()
	await scene.get_tree().process_frame
	if trip.state != changed_city:
		return false
	hub.castle = q
	hub._building_dialog(q, false, 2)
	await scene.get_tree().process_frame
	dialog = hub.get_node_or_null("BuildingConfirmationDialog")
	dialog.get_ok_button().pressed.emit()
	dialog.confirmed.emit()
	await scene.get_tree().process_frame
	if trip.state.levels[q] != 1 or trip.state.gold != 9800:
		return false
	trip.state = original
	trip.pending = pending
	return true

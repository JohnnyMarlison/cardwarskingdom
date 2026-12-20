# gdlint: disable=max-returns
extends RefCounted


func run(scene, snapshot: Callable) -> bool:
	var hub = scene.hub
	var trip = hub.trip
	var saved: Dictionary = trip.state.duplicate(true)
	var pending: int = trip.pending
	var s: Dictionary = trip.state
	var q: int = int(s.home)
	var other: int = (q + 1) % s.towns.size()
	s.pos = s.towns[q]
	s.taken = [s.towns[q], s.towns[other]]
	s.gold = 6000
	s.wood = 5
	s.ore = 5
	s.market = 0
	s.party = {int(s.hero): {}}
	trip.pending = -1
	for f in 4:
		s.factions[q] = f
		hub._town(q)
		await scene.get_tree().process_frame
		await snapshot.call(scene, "town_faction_%d" % f)
	s.factions[q] = 0
	hub._town(q)
	await scene.get_tree().process_frame
	var before: Dictionary = s.duplicate(true)
	hub._market()
	await scene.get_tree().process_frame
	if s != before:
		print("SERVICE_MARKET_VIEW")
		return false
	await snapshot.call(scene, "service_market_unbuilt")
	var build: Button = hub.screen.get_node_or_null("MarketBuild")
	if build == null or build.disabled:
		return false
	build.pressed.emit()
	build.pressed.emit()
	await scene.get_tree().process_frame
	if not trip.market_built() or s.gold != 5500 or s.wood != 2 or s.ore != 2:
		print("SERVICE_BUILD")
		return false
	await snapshot.call(scene, "service_market")
	var buy: Button = hub.screen.get_node_or_null("MarketBuy0")
	if buy == null or buy.disabled:
		return false
	buy.pressed.emit()
	buy.pressed.emit()
	await scene.get_tree().process_frame
	if s.gold != 5400 or s.wood != 3:
		print("SERVICE_BUY")
		return false
	buy = hub.screen.get_node_or_null("MarketBuy1")
	s.pos = s.towns[other]
	before = s.duplicate(true)
	buy.pressed.emit()
	await scene.get_tree().process_frame
	if s != before:
		print("SERVICE_STALE_LOCATION")
		return false
	hub._town(q)
	hub._tavern()
	await scene.get_tree().process_frame
	var selected: int = (int(s.hero) + 1) % 3
	var card: Button = hub.screen.get_node_or_null("TavernHero%d" % selected)
	if card == null:
		return false
	before = s.duplicate(true)
	card.pressed.emit()
	await scene.get_tree().process_frame
	if s != before:
		print("SERVICE_TAVERN_VIEW")
		return false
	var hire: Button = hub.screen.get_node_or_null("TavernConfirm")
	if hire == null or not hire.disabled:
		print("SERVICE_REMOTE_TAVERN")
		return false
	s.pos = s.towns[q]
	s.party = {int(s.hero): {}}
	hub._tavern(selected)
	await scene.get_tree().process_frame
	await snapshot.call(scene, "service_tavern")
	hire = hub.screen.get_node_or_null("TavernConfirm")
	if hire == null or hire.disabled:
		return false
	var gold: int = s.gold
	s.gold = 0
	before = s.duplicate(true)
	hire.pressed.emit()
	await scene.get_tree().process_frame
	if s != before:
		print("SERVICE_STALE_GOLD")
		return false
	s.gold = gold
	hub._tavern(selected)
	await scene.get_tree().process_frame
	hire = hub.screen.get_node_or_null("TavernConfirm")
	hire.pressed.emit()
	hire.pressed.emit()
	await scene.get_tree().process_frame
	if s.gold != gold - 2500 or int(s.hero) != selected or selected not in s.party:
		print("SERVICE_HIRE")
		return false
	trip.state = saved
	trip.pending = pending
	return true

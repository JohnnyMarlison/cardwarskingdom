# gdlint: disable=max-returns
extends SceneTree
const Catalog = preload("res://production/corn_lab/catalog.gd")
const Book = preload("res://grimoire.gd")


func _initialize() -> void:
	if Catalog.SLOTS.size() != 5 or Catalog.CARDS.size() != 22:
		fail("catalog size")
		return
	var unique := {}
	var slots := 0
	for row in Catalog.SLOTS:
		if row.size() != 5:
			fail("slot count")
			return
		for id in row:
			slots += 1
			if not Catalog.CARDS.has(id):
				fail("unknown id " + id)
				return
			unique[id] = true
			var spec: Dictionary = Catalog.CARDS[id]
			if Book.SPELLS.has(spec.en) and int(Book.SPELLS[spec.en][0]) != spec.cost:
				fail("cost mismatch " + id)
				return
			var path := Catalog.art_path(id)
			if path != "" and not ResourceLoader.exists(path):
				fail("missing artwork " + id)
				return
	if slots != 25 or unique.size() != 22:
		fail("unique slots")
		return
	if Catalog.SLOTS[1][1] != Catalog.SLOTS[1][2]:
		fail("intentional duplicate")
		return
	print("CORN_CATALOG_OK")
	quit(0)


func fail(reason: String) -> void:
	printerr("CORN_CATALOG_FAIL ", reason)
	quit(1)

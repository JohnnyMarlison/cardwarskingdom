extends RefCounted


# Keep lane IDs stable for effects, even when the visible row closes a gap.
static func position_for(row: Array, lane: int) -> float:
	var occupied := 4 - row.count(null)
	if occupied == 0 or occupied == 4:
		return (lane - 1.5) * 2.8
	var rank := 0
	for j in lane:
		if bool(row[j]) == bool(row[lane]):
			rank += 1
	if row[lane]:
		return (rank - (occupied - 1) * 0.5) * 2.8
	return [[-2.8, 2.8, 5.6], [-4.2, 4.2], [5.6]][occupied - 1][rank]

from .catalog import cards


def take_action(battle):
    p = battle.turn
    a, b = battle.s[p], battle.s[1 - p]
    for n in sorted(range(len(a.hand)), key=lambda n: -cards[a.hand[n]]["cost"]):
        k = a.hand[n]
        if k == "SP08":
            continue

        def priority(j):
            target = b.row[j]
            if not p or battle.level < 2:
                return int(not target)
            d = cards[k]
            if d["hp"]:
                if not target:
                    return 0
                if (
                    (battle.rush or k in ("S03", "I04"))
                    and target.hp <= d["atk"]
                    and not target.shield
                ):
                    return -2
                return 1 if battle.power(1 - p, j) >= d["hp"] else -1
            if k in ("SP02", "SP06", "SP03", "SP11"):
                ally = a.row[j]
                return -(ally.cap - ally.hp if k == "SP02" else ally.atk) if ally else 1
            return -target.atk if target else 0

        for j in sorted(range(4), key=priority):
            if p and battle.level >= 2:
                ally, target = a.row[j], b.row[j]
                if k == "SP02" and ally and ally.hp == ally.cap:
                    continue
                if k == "SP06" and ally and ally.shield:
                    continue
                if k == "SP04" and target and (target.ice or target.k == "I03"):
                    continue
                if k in ("SP09", "F02") and not any(
                    u.k.startswith("C") for u in a.units()
                ):
                    continue
                if k == "SP10" and not b.units():
                    continue
            if battle.act("play", n, j):
                return
    if p and battle.level >= 6:
        for j, u in enumerate(a.row):
            if u and u.k == "C06" and battle.act("flip", j, j):
                return
    if not (p and battle.level == 0 and battle.round == 1):
        for j in range(4):
            if battle.act("attack" if p and battle.level < 2 else "drag", j, j):
                return
    battle.act("end")

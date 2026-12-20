"""Автоигрок: призыв → флюпы → атаки → карты → конец хода.

Правки по аудиту (docs/review.md): вместо «первой допустимой стартовой карты»
— оценка всех доступных сыгрываний по немедленной ценности; флюпы используются
не только у C06. Планирование на несколько ходов (lookahead) — отдельный шаг.
"""
from .catalog import cards, cheap


def _play_candidates(battle):
    """Все допустимые сыгрывания с оценкой (больше — лучше), спадающая.

    Оценка — это прежний priority(), развёрнутый в максимизацию: кандидаты
    собираются целиком, а не берётся первый по стоимости (review.md).
    """
    p = battle.turn
    a, b = battle.s[p], battle.s[1 - p]
    out = []
    for n, k in enumerate(a.hand):
        if k == "SP08":
            continue
        d = cards[k]
        if not battle.round and not cheap(k):
            continue
        # На нулевом раунде дешёвые карты играются бесплатно (act обнуляет
        # цену), энергия ещё 0 — без этого ИИ не делает первый ход и матч
        # зависает, если opening не сыгран снаружи (аудит ИИ-против-ИИ).
        if battle.round and d["cost"] > a.energy:
            continue
        best = None  # (score, j)
        for j in range(4):
            target = b.row[j]
            if d["hp"]:
                if a.row[j]:
                    continue  # своё место занято (EN03)
                if not p or battle.level < 2:
                    score = -int(not target)
                elif battle.rush or k in ("S03", "I04"):
                    if target and target.hp <= d["atk"] and not target.shield:
                        score = 100  # рывок: добивающий призыв
                    elif not target:
                        score = 0
                    else:
                        score = -(1 if battle.power(1 - p, j) >= d["hp"] else -1)
                elif not target:
                    score = 0
                else:
                    score = -(1 if battle.power(1 - p, j) >= d["hp"] else -1)
            elif k in ("SP02", "SP06", "SP03", "SP11"):
                ally = a.row[j]
                if p and battle.level >= 2:
                    if k == "SP02" and ally and ally.hp == ally.cap:
                        continue
                    if k == "SP06" and ally and ally.shield:
                        continue
                if not ally:
                    score = -1
                elif k == "SP02":
                    score = ally.cap - ally.hp
                else:
                    score = ally.atk
            else:
                if p and battle.level >= 2:
                    if k == "SP04" and target and (target.ice or target.k == "I03"):
                        continue
                    if k in ("SP09", "F02") and not any(
                        u.k.startswith("C") for u in a.units()
                    ):
                        continue
                    if k == "SP10" and not b.units():
                        continue
                score = target.atk if target else 0
            if best is None or score > best[0]:
                best = (score, j)
        if best is not None:
            out.append((best[0], d["cost"], n, best[1]))
    out.sort(reverse=True)
    return out


def _try_play(battle) -> bool:
    for _score, _cost, n, j in _play_candidates(battle):
        try:
            if battle.act("play", n, j):
                return True
        except Exception:
            continue
    return False


def _try_flip(battle) -> bool:
    """Флюпы (review.md: «использует не все флюпы»).

    Только ценные эффекты (AoE/команда/энергия/осада ×3) и только когда
    актор не теряет удар: I03 (не атакует) либо напротив него нет юнита.
    Ранний гейт round>=3 — темп не должен падать (tests/test_game).
    Остальные ключи флюпов (C01/S01/S04/B02/N02/B05/I01/C02) — в плане
    отдельной оценки, см. GDD.
    """
    if battle.win is not None or battle.round < 3:
        return False
    p = battle.turn
    a, b = battle.s[p], battle.s[1 - p]
    enemies = b.units()
    allies = a.units()
    forts = getattr(b, "forts", [False] * 4)

    def actor_at(j) -> bool:
        u = a.row[j]
        return bool(u) and not u.tired

    def free_actor(lane_ok=None) -> int:
        """Свежий актор, который не бьёт: I03 или без юнита напротив."""
        for j, u in enumerate(a.row):
            if not actor_at(j):
                continue
            if u.k == "I03" and (lane_ok is None or lane_ok(j)):
                return j
        for j, u in enumerate(a.row):
            if not actor_at(j):
                continue
            if not b.row[j] and (lane_ok is None or lane_ok(j)):
                return j
        return -1

    plans = []
    if len(enemies) >= 2:
        plans += [("N03", None), ("I05", None)]
    for j in range(4):
        if forts[j] and not b.row[j] and actor_at(j) and a.row[j].k != "I03":
            plans.append(("C03", j))
    if len(allies) >= 3:
        plans.append(("S05", None))
    if sum(1 for u in allies if u.k.startswith("C")) >= 2:
        plans.append(("C06", None))
    if a.energy <= 6:
        plans.append(("N01", None))
    for key, lane in plans:
        i = free_actor(lambda j, _lane=lane: _lane is None or j == _lane)
        if i < 0:
            continue
        if lane is None:
            lane = i
        try:
            if battle.act("flip", i, lane):
                return True
        except Exception:
            continue
    return False


def take_action(battle):
    if battle.win is not None:
        return
    if _try_play(battle):
        return
    if _try_flip(battle):
        return
    if not (battle.turn and battle.level == 0 and battle.round == 1):
        for j in range(4):
            kind = "attack" if battle.turn and battle.level < 2 else "drag"
            if battle.act(kind, j, j):
                return
    battle.act("end")

"""Прогон карт (чат 19.12): «после правки каждой карты — 50–100 автобоев».

Три секции:
  1) статический контроль: каждый ключ с «Флюп:» в тексте имеет кейс в движке;
  2) проба эффекта каждой ПРАВЛЕННОЙ карты (assert состояния);
  3) N автобоев на каждую правленую карту + общий баланс-свод (матрица знаков).

Запуск: .venv/bin/python tools/balance_probe.py [--battles N]
Отчёт пишется в tools/balance_report.txt (свод копируется в README-БИЛД).
"""
from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from jck import data as D                      # noqa: E402
from jck.ai import take_turn                   # noqa: E402
from jck.engine import Battle, BattleError     # noqa: E402

# Карты, правленные чатом 19.12 (флюп-включение, тексты, броня, рывок) +
# доработка по архетипам (чат 19.12, §6.6): статы/лечение/прокрут.
CHANGED = [
    "C01", "C02", "C03", "C06", "S01", "S02", "S04", "S05", "B01", "B02",
    "B03", "B05", "I01", "I03", "I05", "N01", "N02", "N03", "SP05",
]
# Ключи с «Флюп:» в тексте — обязаны иметь кейс в _flup (статический контроль).
# C02 (чат 19.12): текст «Рывок» (§14#2) — флюп-кейс в _flup корректный noop
# (рывок = не устает в ход призыва, покрыт probe выше), в статконтроль не входит.
FLUP_CASES_PY = {
    "C01", "C03", "C06", "S01", "S04", "S05",
    "B02", "B05", "I01", "I05", "N01", "N02", "N03",
}

SUIT_ROT = {"C": "S", "S": "B", "B": "I", "I": "N", "N": "C"}


def fail(msg: str) -> None:
    raise AssertionError(msg)


# ------------------------------------------------------------------ 1. статика

def static_text_coverage(cards: dict) -> list[str]:
    out = []
    for key, c in cards.items():
        if str(c.get("text", "")).startswith("Флюп:"):
            if key not in FLUP_CASES_PY:
                fail(f"{key}: текст «Флюп:» без кейса в движке")
            out.append(f"{key}: флюп-кейс есть")
        if not c.get("text"):
            fail(f"{key}: пустой текст карты")
    for key in FLUP_CASES_PY:
        if not str(cards[key].get("text", "")).startswith("Флюп:"):
            fail(f"{key}: есть кейс, но текст не «Флюп:» (рассинхрон)")
    return out


# ------------------------------------------------------------------ 2. пробы

def _battle(hand0: list[str], hand1: list[str], seed: int = 1) -> Battle:
    return Battle(seed=seed, hands=(list(hand0), list(hand1)))


def _first(b: Battle, side: int, key: str):
    for u in b.sides[side].units():
        if u.key == key:
            return u
    return None


class _ZeroRng:
    """Всегда попадает (как в test_f04): random→0, choice→первый."""

    def random(self) -> float:
        return 0.0

    def choice(self, seq):
        return seq[0]


def probe(key: str, cards: dict) -> str:
    """Проверить эффект правленой карты в изолированном сценарии."""
    if key == "C02":  # рывок: не устает в ход призыва (без линий, §14#2)
        b = _battle(["C02"], [])
        u = b.summon("C02")
        if u.tired:
            fail("C02: должен действовать в ход призыва (Рывок)")
        return "C02: рывок (не устал)"
    if key == "I03":  # броня 1
        b = _battle(["B01"], ["I03"])
        b.sides[0].energy = 10
        b.summon("B01")
        b.end_turn()
        b.sides[1].energy = 10
        i03 = b.summon("I03")
        b.end_turn()
        b.sides[0].energy = 10
        tgt = _first(b, 1, "I03")
        hp = tgt.hp
        b.attack(_first(b, 0, "B01").uid, tgt.uid)
        if tgt.hp != hp - 3:  # 4 × 99% → 3
            fail(f"I03: броня1 не работает (получил {hp - tgt.hp} вместо 3)")
        if i03 is None or not tgt.key == "I03":
            fail("I03: спавн не удался")
        return "I03: броня1 (4→3)"
    if key == "S02":  # спавн-щит поглощает первое попадание
        b = _battle([key], ["C04"])
        b.sides[0].energy = 30
        b.summon(key)
        b.end_turn()
        b.sides[1].energy = 10
        b.summon("C04")
        b.end_turn()
        b.end_turn()                     # следующий ход s1: C04 свежий и активен
        b.rng = _ZeroRng()
        tgt = _first(b, 0, "S02")
        hp = tgt.hp
        b.attack(_first(b, 1, "C04").uid, tgt.uid)
        if tgt.hp != hp or tgt.shield:
            fail(f"S02: щит не поглотил (hp {hp}→{tgt.hp}, shield={tgt.shield})")
        return "S02: спавн-щит поглощает удар"
    if key == "B01":  # яд при атаке (пассив, не флюп)
        b = _battle([key], ["S01"])
        b.sides[0].energy = 30
        b.summon(key)
        b.end_turn()
        b.sides[1].energy = 10
        b.summon("S01")
        b.end_turn()
        b.sides[0].energy = 30
        b.rng = _ZeroRng()
        tgt = _first(b, 1, "S01")
        b.attack(_first(b, 0, "B01").uid, tgt.uid)
        if tgt.poison != 3:
            fail(f"B01: яд не наложен ({tgt.poison})")
        return "B01: яд при атаке"
    if key == "B03":  # вампиризм: лечение2 при нанесённом уроне
        b = _battle([key], ["C04"])
        b.sides[0].energy = 30
        att = b.summon(key)
        att.hp = max(1, att.cap - 3)
        b.end_turn()
        b.sides[1].energy = 10
        b.summon("C04")
        b.end_turn()
        b.sides[0].energy = 30
        b.rng = _ZeroRng()
        before = att.hp
        b.attack(att.uid, _first(b, 1, "C04").uid)
        if att.hp <= before:
            fail(f"B03: вампиризм не вылечил ({before}→{att.hp})")
        return "B03: вампиризм +2"
    if key == "SP05":  #2 урона + яд1 врагу
        b = _battle(["SP05", "C01"], ["S01"])
        b.sides[0].energy = 10
        b.end_turn()
        b.sides[1].energy = 10
        b.summon("S01")
        b.end_turn()
        b.sides[0].energy = 10
        tgt = _first(b, 1, "S01")
        hp = tgt.hp
        b.play_card(b.sides[0].hand.index("SP05"), target_uid=tgt.uid)
        if tgt.hp != hp - 2 or tgt.poison != 3:
            fail(f"SP05: урон {hp - tgt.hp} (нужно2), яд {tgt.poison} (нужно3)")
        return "SP05:2 урона + яд3тика"
    # флюп-карты: первая атака за ход применяет эффект
    b = _battle([key], ["C05"])
    b.sides[0].energy = 30
    att = b.summon(key)
    att.hp = max(1, att.cap - 3)  # ранен — чтобы лечение было видно в событиях
    b.end_turn()
    b.sides[1].energy = 10
    b.summon("C05")  # провокация — цель обязательна (и щит: спавн-щиты)
    b.end_turn()
    b.sides[0].energy = 30
    tgt = _first(b, 1, "C05")
    hp, en, hand = tgt.hp, b.sides[0].energy, len(b.sides[0].hand)
    atk_sum0 = sum(u.atk for u in b.sides[0].units())
    events_before = len(b.events)
    b.attack(att.uid, tgt.uid)
    ev = b.events[events_before:]
    if key == "C01":
        if sum(u.atk for u in b.sides[0].units()) <= atk_sum0:
            fail("C01: +1 ATK не применился")
        return "C01: +1 ATK союзнику"
    if key == "C03":
        # флюп: снимает щит и бьёт вживую на2 (потом удар в щит уже не нужен)
        if tgt.hp > hp - 2:
            fail(f"C03:2 урона не прошли (получено {hp - tgt.hp})")
        return "C03: щит-сбит +2 урона"
    if key == "C06":
        corn = [u for u in b.sides[0].units() if u.suit == "C"]
        if not corn or sum(u.atk for u in corn) <= atk_sum0:
            fail("C06: +2 ATK кукурузным не применился")
        return "C06: +2 ATK всем кукурузным"
    if key == "S01":
        if not any(e["e"] == "heal" for e in ev):
            fail("S01: +2 HP не применился")
        return "S01: +2 HP"
    if key == "S04":
        # раненый союзник: подлечить3
        b2 = _battle([key, "C01"], ["C05"])
        b2.sides[0].energy = 30
        s04 = b2.summon(key)
        ally = b2.summon("C01")
        ally.hp = max(1, ally.cap - 5)
        b2.end_turn()
        b2.sides[1].energy = 10
        b2.summon("C05")
        b2.end_turn()
        b2.sides[0].energy = 30
        before = ally.hp
        b2.attack(s04.uid, _first(b2, 1, "C05").uid)
        if ally.hp <= before:
            fail(f"S04: союзник не подлечен ({before}→{ally.hp})")
        return "S04: лечит союзника на4"
    if key == "S05":
        if not any(e["e"] == "buff" for e in ev) or not any(
            e["e"] == "heal" for e in ev
        ):
            fail("S05: +1 ATK/+1 HP союзникам не применился")
        return "S05: +1 ATK и +1 HP всем"
    if key in ("B02", "N02"):
        if len(b.sides[0].hand) <= hand:
            fail(f"{key}: карту не добрал")
        return f"{key}: добор карты"
    if key == "N01":
        # −2 цена атаки, +1 «Флюп» → en−1, но не выше потолка10
        expected = min(10, en - 1)
        if b.sides[0].energy != expected:
            fail(f"N01: энергия {b.sides[0].energy}, ожидалось {expected}")
        return "N01: +1 энергия"
    if key == "B05":
        if tgt.poison != 3:
            fail(f"B05: яд не наложен ({tgt.poison})")
        return "B05: яд на цели"
    if key in ("I01", "I05"):
        if not tgt.ice:
            fail(f"{key}: заморозка не наложена")
        return f"{key}: заморозка"
    if key == "N03":
        if tgt.hp > hp - 2:  # флюп минимум −2 (потом ещё удар)
            fail(f"N03:2 урона всем врагам не прошли ({hp - tgt.hp})")
        return "N03:2 урона всем врагам"
    fail(f"{key}: нет пробы (добавь в probe())")
    return ""


# ------------------------------------------------------------------ 3. бои

def run_battles(key: str, cards: dict, n: int) -> tuple[int, int, int]:
    """n автобоев с картой в стартовой руке стороны0. → (боёв, побед0, ошибок)."""
    suit = key[0] if key[0] in SUIT_ROT else "C"
    if key[0] in ("S", "P", "L", "F") and key not in cards:
        suit = "C"
    if not cards[key].get("hp"):  # заклинание/земля — сторону по фракции пула
        suit = next(
            (s for s in SUIT_ROT if key in D.POOLS.get(s + "01", [])), "B"
        )
    squad0 = D.suit_squad(cards, suit)
    squad1 = D.suit_squad(cards, SUIT_ROT[suit])
    wins = errs = done = 0
    for seed in range(n):
        try:
            b = Battle(seed=seed + 1000, squads=(squad0, squad1))
            if not cards[key].get("hp"):
                b.sides[0].hand.append(key)   # гарантированно в руке
            for _ in range(400):
                if b.winner is not None:
                    break
                take_turn(b)
            if b.winner is None:
                errs += 1
                continue
            done += 1
            wins += int(b.winner == 0)
        except (BattleError, AssertionError, ValueError):
            errs += 1
    return done, wins, errs


def sweep_clean(cards: dict, n: int) -> list[str]:
    """Матрица знаков (a = строка): доля побед фракции A при ротации сторон."""
    suits = list(SUIT_ROT)
    lines = ["СВОД БАЛАНСА: доля побед фракции-строки (стороны ротируются), %:"]
    lines.append("     " + " ".join(f"{s:>6}" for s in suits))
    for a in suits:
        cells = []
        for b in suits:
            win_a = total = 0
            for i in range(n):
                flip = i % 2 == 1
                s0, s1 = (b, a) if flip else (a, b)
                bt = Battle(
                    seed=7000 + i * 7 + ord(a) * 3 + ord(b),
                    squads=(D.suit_squad(cards, s0), D.suit_squad(cards, s1)),
                )
                for _ in range(400):
                    if bt.winner is not None:
                        break
                    take_turn(bt)
                if bt.winner is None:
                    continue
                total += 1
                winner_suit = s0 if bt.winner == 0 else s1
                win_a += int(winner_suit == a)
            cells.append(f"{round(100 * win_a / total) if total else -1:>6}")
        lines.append(f"{a:>4} " + " ".join(cells))
    return lines


def main() -> int:
    n = 100
    if "--battles" in sys.argv:
        n = int(sys.argv[sys.argv.index("--battles") + 1])
    cards = D.load_cards()
    lines: list[str] = []
    lines.append(f"== Статический контроль текстов ({len(cards)} карт)")
    lines += static_text_coverage(cards)
    lines.append(f"\n== Пробы правленых карт ({len(CHANGED)})")
    for key in CHANGED:
        msg = probe(key, cards)
        lines.append(f"  OK {msg}")
        print(f"probe OK {msg}", flush=True)
    lines.append(f"\n== Автобои после правки: {n} на карту")
    total_err = 0
    for key in CHANGED:
        done, wins, errs = run_battles(key, cards, n)
        total_err += errs
        wr = round(100 * wins / done) if done else -1
        lines.append(
            f"  {key}: боёв {done + errs}/{n}, победа стороны0 {wr}%, "
            f"ошибок {errs}"
        )
        print(f"battles {key}: {done + errs}/{n} errs={errs} wr={wr}%", flush=True)
    lines.append(f"\n== Общий свод (по {n} на пару)")
    lines += sweep_clean(cards, max(20, n // 5))
    out = ROOT / "tools" / "balance_report.txt"
    out.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"\nОтчёт: {out}")
    if total_err:
        print(f"ОШИБК В БОЯХ: {total_err}")
        return 1
    print("BALANCE_PROBE_OK")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

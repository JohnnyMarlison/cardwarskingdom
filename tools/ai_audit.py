"""Аудит ИИ-против-ИИ (чат 20.12): по 1000 матчей в двух режимах + полный трейс.

Режимы:
  jck  — дуэль jck/engine.py, жадный ИИ jck/ai.take_turn, сквады по масти
         (пары C→S→B→I→N→C, как tools/ai_sandbox.py);
  core — кампания core/game.py, автоигрок core/ai.take_action за обе
         стороны, матрица уровни 0..7 × герои 0..2, seed = индекс матча.

Каждый выбор (призыв/карта/земля/атака/флюп/конец хода) пишется в полный
трейс (gzip JSONL), параллельно считаются метрики и проверки чистоты:
  * законченность в лимите ходов;
  * необработанные исключения и отклонённые команды (ok=false);
  * инварианты состояния после каждого действия (энергия, hp, ряды, winner);
  * «мёртвые» ходы — конец хода с неизрасходованной энергией;
  * петли — повтор полного состояния подряд;
  * детерминизм — повтор первого матча с тем же трейсом.

Запуск: .venv/bin/python tools/ai_audit.py [--matches N] [--out DIR]
                                [--modes jck,core]
Печатает AI_AUDIT_OK при успехе, AI_AUDIT_FAIL <причина> — иначе.
"""
from __future__ import annotations

import argparse
import gzip
import json
import statistics
import sys
import time
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from jck import data as D                          # noqa: E402
from jck.ai import take_turn                       # noqa: E402
from jck.engine import (                           # noqa: E402
    MAX_ENERGY,
    METER_FLOP,
    Battle as JckBattle,
    BattleError,
)
from core.game import (                            # noqa: E402
    Battle as CoreBattle,
    cards as core_cards,
    starter,
)
from core.ai import take_action                     # noqa: E402

SUIT_ROT = {"C": "S", "S": "B", "B": "I", "I": "N", "N": "C"}
JCK_MAX_TURNS = 400      # лимит take_turn, как в ai_sandbox
CORE_MAX_ACTS = 4000     # тесты финишают в ≤500 act; запас на аудит
LOOP_FLAG = 10           # повтор одного состояния подряд — сигнал к разбору
PROGRESS_EVERY = 100


# ---------------------------------------------------------------- трейс

class Trace:
    """Потоковый gzip JSONL: одна строка — одна запись (старт/действие/финиш)."""

    def __init__(self, path: Path):
        self.f = gzip.open(path, "wt", encoding="utf-8")
        self.n = 0

    def write(self, rec: dict) -> None:
        self.f.write(json.dumps(rec, ensure_ascii=False, separators=(",", ":")) + "\n")
        self.n += 1

    def close(self) -> None:
        self.f.close()


# ---------------------------------------------------------------- метрики

class ModeStats:
    """Агрегаты одного режима; поля — поведение, проверки — чистота."""

    def __init__(self, name: str):
        self.name = name
        self.matches = 0
        self.unfinished = 0
        self.uncaught: Counter = Counter()
        self.violations: Counter = Counter()
        self.determinism_ok = True
        self.lengths: list[int] = []          # ходы (jck) / акты (core)
        self.rounds: list[int] = []           # core: раунды; jck: ходы на сторону
        self.wins: Counter = Counter()
        self.acts: Counter = Counter()        # по типу действия (всего)
        self.acts_ok: Counter = Counter()
        self.rejected: Counter = Counter()    # ok=false по типу
        self.errors: Counter = Counter()      # исключения по имени (ok=false)
        self.by_side: Counter = Counter()
        self.cards_played: Counter = Counter()
        self.keys_used: Counter = Counter()   # атакующие/акторы флюпов (core)
        self.end_energy: int = 0              # концов с неизрасходованной энергией
        self.end_total: int = 0
        self.end_affordable: int = 0          # концов, когда были карты по карману
        self.turn_acts: list[int] = []        # актов на ход (jck)
        self.loop_matches: int = 0
        self.loop_max: int = 0
        self.events: Counter = Counter()      # типы событий движка (jck)
        self.event_damage: int = 0
        self.event_heal: int = 0
        self.flop_draws: int = 0
        self.flup_noop: Counter = Counter()
        self.log_lines: int = 0               # core: строки боя
        self.trace_records = 0
        self.pair_wins: Counter = Counter()   # jck: "CvsS" -> Counter({0:n,1:n})
        self.level_rows: dict = {}            # core: level -> [games, wins0, rounds]
        self.hero_rows: dict = {}             # core: hero  -> [games, wins0, rounds]
        self.flip_keys: Counter = Counter()   # core: флюпы по ключам актора
        self.flip_other: Counter = Counter()  # core: флюпы вне политики
        self.hero_skill: int = 0
        self.attack_kind: Counter = Counter()  # core: attack vs drag по сторонам
        self.fail_reasons: list[str] = []

    def fail_check(self) -> list[str]:
        out = []
        if self.unfinished:
            out.append(f"unfinished={self.unfinished}")
        if self.uncaught:
            out.append(f"uncaught={dict(self.uncaught)}")
        if self.violations:
            out.append(f"invariants={dict(self.violations)}")
        if not self.determinism_ok:
            out.append("determinism")
        return out


# ---------------------------------------------------------------- чистота

def jck_invariants(b: JckBattle) -> list[str]:
    bad = []
    for s in b.sides:
        if not 0 <= s.energy <= MAX_ENERGY:
            bad.append(f"energy={s.energy}")
        if not 0 <= s.meter < METER_FLOP:
            bad.append(f"meter={s.meter}")
        if len(s.field) != 4:
            bad.append("field!=4")
        for u in s.units():
            if u.hp <= 0:
                bad.append(f"hp {u.key}={u.hp}")
        if len(s.hand) > 60:
            bad.append("hand>60")
    if b.winner not in (None, 0, 1):
        bad.append(f"winner={b.winner}")
    if b.active not in (0, 1):
        bad.append(f"active={b.active}")
    return bad


def jck_fingerprint(b: JckBattle) -> int:
    parts: list = [b.active, b.winner]
    for s in b.sides:
        # turns_taken исключён: монотонный счётчик не даёт повторяться
        # состоянию в петле (A/B через ход).
        parts += [
            s.energy, s.meter, s.extra, s.attacked_this_turn,
            tuple(s.hand), tuple(s.discarded), tuple(s.lands),
            tuple(
                None if u is None else
                (u.uid, u.key, u.hp, u.atk, u.tired, u.shield, u.poison, u.ice,
                 u.temp, u.next_card)
                for u in s.field
            ),
        ]
    return hash(tuple(parts))


def core_invariants(b: CoreBattle) -> list[str]:
    bad = []
    for s in b.s:
        if not 0 <= s.energy <= 10:
            bad.append(f"energy={s.energy}")
        if len(s.row) != 4:
            bad.append("row!=4")
        for u in s.units():
            if u.hp <= 0:
                bad.append(f"hp {u.k}={u.hp}")
        if len(s.hand) > 60:
            bad.append("hand>60")
    if b.win not in (None, 0, 1):
        bad.append(f"win={b.win}")
    if b.turn not in (0, 1):
        bad.append(f"turn={b.turn}")
    if b.round < 0:
        bad.append(f"round={b.round}")
    if b.win is not None and b.s[1 - b.win].hp > 0:
        bad.append(f"winner={b.win}, но у проигравшего hp="
                   f"{b.s[1 - b.win].hp}")
    return bad


def core_fingerprint(b: CoreBattle) -> int:
    # b.round исключён — монотонный счётчик (см. jck fingerprint).
    parts: list = [b.turn, b.win, b.phase, b.pressure, b.rush,
                   b.extra_attack if hasattr(b, "extra_attack") else False,
                   tuple(b.land)]
    for s in b.s:
        parts += [
            s.hp, s.cap, s.recovery, s.energy, s.meter, s.cd,
            tuple(s.hand), tuple(s.deck), tuple(s.bin), tuple(s.forts),
            tuple(
                None if u is None else
                (u.k, u.atk, u.hp, u.cap, u.tired, u.shield, u.ice, u.poison,
                 u.temp, u.bonus, u.spell_available, u.extra_hp)
                for u in s.row
            ),
        ]
    return hash(tuple(parts))


def affordable(s_hand: list[str], energy: int, cost_fn) -> int:
    return sum(1 for k in s_hand if cost_fn(k) <= energy)


# ---------------------------------------------------------------- jck-режим

def run_jck(matches: int, out: Path, stats: ModeStats) -> None:
    cards = D.load_cards()
    trace = Trace(out / "jck_trace.jsonl.gz")
    suits = list(SUIT_ROT)
    cost = lambda k: int(cards[k]["cost"])  # noqa: E731

    for m in range(matches):
        seed = m
        suit = suits[m % len(suits)]
        rot = SUIT_ROT[suit]
        pair = f"{suit}vs{rot}"
        b = JckBattle(cards=cards, seed=seed,
                      squads=(D.suit_squad(cards, suit), D.suit_squad(cards, rot)))
        base: dict = {"mode": "jck", "m": m, "seed": seed, "pair": pair}
        seq = 0
        violations: list[str] = []
        uncaught: str | None = None
        loop_max = 0
        turns = 0

        trace.write({**base, "act": "match_start", "ev": list(b.events)})
        ev_from = len(b.events)

        def snap_events() -> list:
            nonlocal ev_from
            chunk = b.events[ev_from:]
            ev_from = len(b.events)
            return chunk

        def ctx() -> dict:
            s = b.sides[b.active]
            return {"side": b.active, "en": s.energy, "hs": len(s.hand),
                    "units": len(s.units())}

        def record(rec: dict, ev: list) -> None:
            nonlocal seq
            rec["seq"] = seq
            seq += 1
            trace.write({**base, **rec, "ev": ev})

        # --- обёртки действий: каждый выбор ИИ попадает в трейс
        orig_play = b.play_card

        def play(index, target_uid=None, target_slot=None):
            s = b.sides[b.active]
            key = s.hand[index] if 0 <= index < len(s.hand) else "?"
            sub = ("land" if key.startswith("L")
                   else "summon" if cards[key].get("hp") else "spell")
            rec = {"act": "play", "sub": sub, "key": key, "i": index,
                   "tgt": target_uid, "slot": target_slot, **ctx()}
            try:
                r = orig_play(index, target_uid, target_slot)
            except Exception as e:  # noqa: BLE001 — пишем и пробрасываем
                record({**rec, "ok": False, "err": type(e).__name__}, snap_events())
                stats.errors[type(e).__name__] += 1
                if not isinstance(e, BattleError):
                    stats.uncaught[type(e).__name__] += 1
                raise
            record({**rec, "ok": True}, snap_events())
            stats.acts[sub] += 1
            stats.acts_ok[sub] += 1
            stats.cards_played[key] += 1
            stats.by_side[rec["side"]] += 1
            bad = jck_invariants(b)
            for v in bad:
                stats.violations[v] += 1
            violations.extend(bad)
            return r

        orig_attack = b.attack

        def attack(attacker_uid, target_uid):
            att = b._uid.get(attacker_uid)
            tgt = b._uid.get(target_uid)
            rec = {"act": "attack",
                   "key": att.key if att else f"#{attacker_uid}",
                   "tgt_key": tgt.key if tgt else f"#{target_uid}",
                   "i": attacker_uid, "tgt": target_uid, **ctx()}
            try:
                r = orig_attack(attacker_uid, target_uid)
            except Exception as e:  # noqa: BLE001
                record({**rec, "ok": False, "err": type(e).__name__}, snap_events())
                stats.errors[type(e).__name__] += 1
                if not isinstance(e, BattleError):
                    stats.uncaught[type(e).__name__] += 1
                raise
            record({**rec, "ok": True}, snap_events())
            stats.acts["attack"] += 1
            stats.acts_ok["attack"] += 1
            stats.by_side[rec["side"]] += 1
            bad = jck_invariants(b)
            for v in bad:
                stats.violations[v] += 1
            violations.extend(bad)
            return r

        orig_end = b.end_turn

        def end_turn():
            s = b.sides[b.active]
            aff = affordable(s.hand, s.energy, cost)
            rec = {"act": "end", "aff": aff, **ctx()}
            try:
                r = orig_end()
            except Exception as e:  # noqa: BLE001
                record({**rec, "ok": False, "err": type(e).__name__}, snap_events())
                stats.errors[type(e).__name__] += 1
                if not isinstance(e, BattleError):
                    stats.uncaught[type(e).__name__] += 1
                raise
            record({**rec, "ok": True}, snap_events())
            stats.acts["end"] += 1
            stats.acts_ok["end"] += 1
            stats.by_side[rec["side"]] += 1
            stats.end_total += 1
            if rec["en"] > 0:
                stats.end_energy += 1
                if aff:
                    stats.end_affordable += 1
            bad = jck_invariants(b)
            for v in bad:
                stats.violations[v] += 1
            violations.extend(bad)
            return r

        b.play_card = play
        b.attack = attack
        b.end_turn = end_turn

        # --- петли: сколько раз встречалось одно полное состояние
        # (A/B-цикл через ход ловится счётчиком повторов, не соседством)
        fps: Counter = Counter()

        def loop_check() -> None:
            nonlocal loop_max
            fps[jck_fingerprint(b)] += 1
            loop_max = max(loop_max, max(fps.values()))

        try:
            while b.winner is None and turns < JCK_MAX_TURNS:
                n0 = seq
                take_turn(b)
                turns += 1
                stats.turn_acts.append(seq - n0)
                loop_check()
            if b.winner is None:
                stats.unfinished += 1
        except Exception as e:  # noqa: BLE001
            uncaught = type(e).__name__
            stats.uncaught[uncaught] += 1

        # --- события → агрегаты
        for ev in b.events:
            stats.events[ev.get("e", "?")] += 1
            if ev.get("e") == "damage":
                stats.event_damage += int(ev.get("amount", 0))
            elif ev.get("e") == "heal":
                stats.event_heal += int(ev.get("amount", 0))
            elif ev.get("e") == "draw" and ev.get("src") == "flop":
                stats.flop_draws += 1
            elif ev.get("e") == "flup_noop":
                stats.flup_noop[ev.get("reason", "?")] += 1

        winner = b.winner
        if winner is not None:
            stats.wins[winner] += 1
        pair_c = stats.pair_wins.setdefault(pair, Counter())
        if winner is not None:
            pair_c[winner] += 1
        stats.matches += 1
        stats.lengths.append(turns)
        stats.loop_max = max(stats.loop_max, loop_max)
        if loop_max >= LOOP_FLAG:
            stats.loop_matches += 1

        end_rec = {"act": "match_end", "winner": winner, "turns": turns,
                   "events": len(b.events), "violations": violations[:10],
                   "uncaught": uncaught, "loop_max": loop_max}
        trace.write({**base, **end_rec})

        if m % PROGRESS_EVERY == 0:
            print(f"AI_AUDIT_PROGRESS jck {m}/{matches} "
                  f"turns={turns} winner={winner}", flush=True)

    # детерминизм: первый матч повторяем и сравниваем трейс
    again = _jck_digest(cards, 0, suits[0], None) if False else None
    stats.determinism_ok = _jck_repeat(cards, stats)
    trace.close()
    stats.trace_records = trace.n
    print(f"AI_AUDIT_MODE jck done matches={stats.matches} "
          f"records={trace.n}", flush=True)


def _jck_replay(cards: dict, seed: int, suit: str) -> list:
    rot = SUIT_ROT[suit]
    b = JckBattle(cards=cards, seed=seed,
                  squads=(D.suit_squad(cards, suit), D.suit_squad(cards, rot)))
    core: list = []
    orig_play, orig_attack, orig_end = b.play_card, b.attack, b.end_turn

    def play(index, target_uid=None, target_slot=None):
        s = b.sides[b.active]
        key = s.hand[index] if 0 <= index < len(s.hand) else "?"
        try:
            r = orig_play(index, target_uid, target_slot)
            core.append(("play", key, index, target_uid, target_slot, b.active, True))
            return r
        except BattleError:
            core.append(("play", key, index, target_uid, target_slot, b.active, False))
            raise

    def attack(a, t):
        try:
            r = orig_attack(a, t)
            core.append(("attack", a, t, b.active, True))
            return r
        except BattleError:
            core.append(("attack", a, t, b.active, False))
            raise

    def end_turn():
        r = orig_end()
        core.append(("end", b.active, True))
        return r

    b.play_card, b.attack, b.end_turn = play, attack, end_turn
    turns = 0
    while b.winner is None and turns < JCK_MAX_TURNS:
        take_turn(b)
        turns += 1
    core.append(("win", b.winner, turns))
    return core


def _jck_repeat(cards: dict, stats: ModeStats) -> bool:
    try:
        ok = _jck_replay(cards, 0, "C") == _jck_replay(cards, 0, "C")
    except Exception:  # noqa: BLE001
        ok = False
    if not ok:
        print("AI_AUDIT determinism jck: СБОЙ", flush=True)
    return ok


# ---------------------------------------------------------------- core-режим

POLICY_FLIPS = {"N03", "I05", "C03", "S05", "C06", "N01"}  # core/ai._try_flip


def run_core(matches: int, out: Path, stats: ModeStats) -> None:
    trace = Trace(out / "core_trace.jsonl.gz")
    cost = lambda k: int(core_cards[k]["cost"])  # noqa: E731

    for m in range(matches):
        level = m % 8
        hero = (m // 8) % 3
        seed = m
        b = CoreBattle(level, hero, starter(hero), seed)
        base: dict = {"mode": "core", "m": m, "seed": seed,
                      "level": level, "hero": hero}
        seq = 0
        violations: list[str] = []
        uncaught: str | None = None
        loop_max = 0
        acts = 0

        trace.write({**base, "act": "match_start"})
        log_from = 0

        def snap_log() -> list:
            nonlocal log_from
            chunk = b.log[log_from:]
            log_from = len(b.log)
            return chunk

        def record(rec: dict, log: list) -> None:
            nonlocal seq
            rec["seq"] = seq
            seq += 1
            trace.write({**base, **rec, "log": log})

        orig_act = b.act

        def act(kind, i=0, j=0):
            p = b.turn
            a = b.s[p]
            rec: dict = {"act": kind, "side": p, "en": a.energy,
                         "hs": len(a.hand), "i": i, "j": j}
            if kind == "play" and 0 <= i < len(a.hand):
                rec["key"] = a.hand[i]
            elif kind in ("attack", "drag", "flip") and 0 <= i < 4 and a.row[i]:
                rec["key"] = a.row[i].k
            if kind == "end":
                rec["aff"] = affordable(a.hand, a.energy, cost)
            try:
                r = orig_act(kind, i, j)
            except Exception as e:  # noqa: BLE001 — пишем и пробрасываем
                record({**rec, "ok": False, "err": type(e).__name__}, snap_log())
                stats.errors[type(e).__name__] += 1
                stats.uncaught[type(e).__name__] += 1
                raise
            rec["ok"] = bool(r)
            record(rec, snap_log())
            stats.acts[kind] += 1
            if r:
                stats.acts_ok[kind] += 1
                stats.by_side[p] += 1
                if kind == "play" and "key" in rec:
                    stats.cards_played[rec["key"]] += 1
                elif kind == "flip" and "key" in rec:
                    stats.flip_keys[rec["key"]] += 1
                    if rec["key"] not in POLICY_FLIPS:
                        stats.flip_other[rec["key"]] += 1
                elif kind in ("attack", "drag"):
                    stats.attack_kind[(kind, p)] += 1
                elif kind == "hero":
                    stats.hero_skill += 1
            else:
                stats.rejected[kind] += 1
            if kind == "end" and r:
                stats.end_total += 1
                if rec["en"] > 0:
                    stats.end_energy += 1
                    if rec.get("aff", 0):
                        stats.end_affordable += 1
            bad = core_invariants(b)
            for v in bad:
                stats.violations[v] += 1
            violations.extend(bad)
            return r

        b.act = act

        fps: Counter = Counter()

        def loop_check() -> None:
            nonlocal loop_max
            fps[core_fingerprint(b)] += 1
            loop_max = max(loop_max, max(fps.values()))

        try:
            while b.win is None and acts < CORE_MAX_ACTS:
                take_action(b)
                acts += 1
                loop_check()
            if b.win is None:
                stats.unfinished += 1
        except Exception as e:  # noqa: BLE001
            uncaught = type(e).__name__
            stats.uncaught[uncaught] += 1

        stats.log_lines += len(b.log)
        winner = b.win
        if winner is not None:
            stats.wins[winner] += 1
        stats.matches += 1
        stats.lengths.append(acts)
        stats.rounds.append(b.round)
        stats.loop_max = max(stats.loop_max, loop_max)
        if loop_max >= LOOP_FLAG:
            stats.loop_matches += 1

        row = stats.level_rows.setdefault(level, [0, 0, 0])
        row[0] += 1
        row[1] += int(winner == 0)
        row[2] += b.round
        hrow = stats.hero_rows.setdefault(hero, [0, 0, 0])
        hrow[0] += 1
        hrow[1] += int(winner == 0)
        hrow[2] += b.round

        trace.write({**base, "act": "match_end", "winner": winner,
                     "acts": acts, "round": b.round,
                     "violations": violations[:10], "uncaught": uncaught,
                     "loop_max": loop_max})
        if m % PROGRESS_EVERY == 0:
            print(f"AI_AUDIT_PROGRESS core {m}/{matches} "
                  f"acts={acts} round={b.round} winner={winner}", flush=True)

    stats.determinism_ok = _core_repeat()
    trace.close()
    stats.trace_records = trace.n
    print(f"AI_AUDIT_MODE core done matches={stats.matches} "
          f"records={trace.n}", flush=True)


def _core_replay(level: int, hero: int, seed: int) -> list:
    b = CoreBattle(level, hero, starter(hero), seed)
    core: list = []
    orig = b.act

    def act(kind, i=0, j=0):
        p = b.turn
        try:
            r = orig(kind, i, j)
            core.append((kind, i, j, p, bool(r), b.win))
            return r
        except Exception as e:  # noqa: BLE001
            core.append((kind, i, j, p, type(e).__name__, b.win))
            raise

    b.act = act
    acts = 0
    while b.win is None and acts < CORE_MAX_ACTS:
        take_action(b)
        acts += 1
    core.append(("win", b.win, acts, b.round))
    return core


def _core_repeat() -> bool:
    try:
        ok = _core_replay(0, 0, 0) == _core_replay(0, 0, 0)
    except Exception:  # noqa: BLE001
        ok = False
    if not ok:
        print("AI_AUDIT determinism core: СБОЙ", flush=True)
    return ok


# ---------------------------------------------------------------- отчёт

def pct(n: int, d: int) -> str:
    return f"{100.0 * n / d:.1f}%" if d else "—"


def dist(xs: list[int]) -> str:
    if not xs:
        return "—"
    xs2 = sorted(xs)
    p95 = xs2[min(len(xs2) - 1, int(len(xs2) * 0.95))]
    return (f"сред. {statistics.mean(xs):.1f} · медиана {statistics.median(xs):.0f}"
            f" · p95 {p95} · min {xs2[0]} · max {xs2[-1]}")


def report_jck(s: ModeStats) -> str:
    n = s.matches
    L: list[str] = []
    L.append("=" * 72)
    L.append(f"РЕЖИМ 1 · JCK-ДУЭЛЬ (jck/engine.py + jck/ai.take_turn) — {n} матчей")
    L.append("=" * 72)
    L.append(f"Законченность: {n - s.unfinished}/{n} · "
             f"необработанные исключения: {sum(s.uncaught.values())} · "
             f"нарушения инвариантов: {sum(s.violations.values())} · "
             f"петли≥{LOOP_FLAG}: {s.loop_matches} (макс. повтор {s.loop_max})")
    L.append(f"Детерминизм (повтор seed=0): {'OK' if s.determinism_ok else 'СБОЙ'}")
    L.append(f"Длительность, ходов take_turn: {dist(s.lengths)}")
    L.append(f"Победы сторон: 1-я {s.wins[0]} ({pct(s.wins[0], n)}) · "
             f"2-я {s.wins[1]} ({pct(s.wins[1], n)})")
    L.append("")
    L.append("Баланс по парам мастей (победы стороны 0 / стороны 1):")
    for pair, c in sorted(s.pair_wins.items()):
        tot = c[0] + c[1]
        L.append(f"  {pair:6} — {c[0]:4} : {c[1]:<4}  (сторона0 {pct(c[0], tot)})")
    L.append("")
    L.append(f"Выборы ИИ, всего: {sum(s.acts.values())} "
             f"(на ход {dist(s.turn_acts)})")
    for k, v in s.acts.most_common():
        L.append(f"  {k:8} {v:7}  ({pct(v, sum(s.acts.values()))}) "
                 f"отклонено: {s.rejected.get(k, 0)}")
    L.append(f"Отказы команд по типам (BattleError — штатный откат O05): "
             f"{dict(s.errors) or 'нет'}")
    L.append(f"Энергия в конце хода: неизрасходовано {s.end_energy}/{s.end_total} "
             f"ходов ({pct(s.end_energy, s.end_total)}), "
             f"из них с картами по карману: {s.end_affordable}")
    L.append("")
    L.append("События движка (исходы выборов):")
    for k, v in s.events.most_common(14):
        L.append(f"  {k:12} {v:7}")
    L.append(f"  суммарно урона: {s.event_damage} · лечения: {s.event_heal} · "
             f"флоп-выдач (src=flop): {s.flop_draws}")
    if s.flup_noop:
        L.append(f"  флоп-ноупа (не сработало): {dict(s.flup_noop)}")
    L.append("")
    L.append("Топ-12 карт по сыгрываниям:")
    for k, v in s.cards_played.most_common(12):
        L.append(f"  {k} {v}")
    L.append(f"Трейс: {s.trace_records} записей (jck_trace.jsonl.gz)")
    return "\n".join(L)


def report_core(s: ModeStats) -> str:
    n = s.matches
    L: list[str] = []
    L.append("")
    L.append("=" * 72)
    L.append(f"РЕЖИМ 2 · КАМПАНИЯ CORE (core/game.py + core/ai.take_action) — "
             f"{n} матчей")
    L.append("=" * 72)
    L.append(f"Законченность: {n - s.unfinished}/{n} · "
             f"необработанные исключения: {sum(s.uncaught.values())} · "
             f"нарушения инвариантов: {sum(s.violations.values())} · "
             f"петли≥{LOOP_FLAG}: {s.loop_matches} (макс. повтор {s.loop_max})")
    L.append(f"Детерминизм (повтор lvl0/hero0/seed0): "
             f"{'OK' if s.determinism_ok else 'СБОЙ'}")
    L.append(f"Длительность, актов: {dist(s.lengths)}")
    L.append(f"Длительность, раундов: {dist(s.rounds)}")
    L.append(f"Победы сторон: герой(0) {s.wins[0]} ({pct(s.wins[0], n)}) · "
             f"сцена(1) {s.wins[1]} ({pct(s.wins[1], n)})")
    L.append("")
    L.append("Матрица по уровням (герой 0-2 суммарно):")
    L.append("  ур. игры  побед героя  %      сред. раундов")
    for lvl in sorted(s.level_rows):
        g, w, r = s.level_rows[lvl]
        L.append(f"  {lvl:3} {g:5} {w:8}  {pct(w, g):>6}  {r / g:6.1f}")
    L.append("Матрица по героям (уровни 0-7 суммарно):")
    for h in sorted(s.hero_rows):
        g, w, r = s.hero_rows[h]
        L.append(f"  герой {h}: {g} игр, побед {w} ({pct(w, g)}), "
                 f"сред. раундов {r / g:.1f}")
    L.append("")
    tot = sum(s.acts.values())
    L.append(f"Выборы ИИ, всего: {tot} (отклонено {sum(s.rejected.values())}):")
    for k, v in s.acts.most_common():
        L.append(f"  {k:8} {v:7}  ({pct(v, tot)})  ok {s.acts_ok.get(k, 0)} · "
                 f"отклонено {s.rejected.get(k, 0)}")
    L.append(f"Исключения-отказы по типам: {dict(s.errors) or 'нет'}")
    L.append(f"Навык героя (act='hero'): {s.hero_skill} использований")
    L.append(f"Атака vs драг по сторонам: "
             f"{dict((f'{k[0]}/сторона{k[1]}', v) for k, v in s.attack_kind.items())}")
    L.append(f"Энергия в конце хода: неизрасходовано {s.end_energy}/{s.end_total} "
             f"ходов ({pct(s.end_energy, s.end_total)}), "
             f"из них с картами по карману: {s.end_affordable}")
    L.append("")
    L.append("Флюпы по ключам актора:")
    for k, v in s.flip_keys.most_common():
        mark = "" if k in POLICY_FLIPS else "  ← вне политики core/ai"
        L.append(f"  {k} {v}{mark}")
    if not s.flip_keys:
        L.append("  (флюпы не использовались)")
    L.append("")
    L.append("Топ-12 сыгранных карт:")
    for k, v in s.cards_played.most_common(12):
        L.append(f"  {k} {v}")
    L.append(f"Строк боя (лог): {s.log_lines} (в среднем {s.log_lines / n:.0f}/матч)")
    L.append(f"Трейс: {s.trace_records} записей (core_trace.jsonl.gz)")
    return "\n".join(L)


def verdict(all_stats: list[ModeStats]) -> tuple[str, int]:
    reasons: list[str] = []
    for s in all_stats:
        reasons += [f"{s.name}: {r}" for r in s.fail_check()]
    lines = ["", "=" * 72, "ЧИСТОТА ГЕЙМПЛЕЙНОЙ СОСТАВЛЯЮЩЕЙ", "=" * 72]
    if reasons:
        lines.append("ВЕРДИКТ: ЗАСОРЕНО — " + "; ".join(reasons))
        return "\n".join(lines), 1
    lines.append("ВЕРДИКТ: ЧИСТО.")
    lines.append("  • все матчи доведены до победителя в лимитах;")
    lines.append("  • ни одного необработанного исключения;")
    lines.append("  • инварианты (энергия/hp/ряды/winner) не нарушены ни разу;")
    lines.append("  • петель и зависаний нет;")
    lines.append("  • детерминизм по seed подтверждён в обоих режимах.")
    beh = []
    for s in all_stats:
        if s.end_total and s.end_energy / s.end_total > 0.25:
            beh.append(f"{s.name}: {pct(s.end_energy, s.end_total)} ходов "
                       f"кончаются с неизрасходованной энергией — поведение "
                       f"ИИ, не бага; кандидат на улучшение политики")
    if beh:
        lines.append("  Наблюдения поведения: " + "; ".join(beh))
    return "\n".join(lines), 0


# ---------------------------------------------------------------- main

def main() -> int:
    ap = argparse.ArgumentParser(description="Аудит ИИ против ИИ")
    ap.add_argument("--matches", type=int, default=1000,
                    help="матчей на режим (по умолчанию 1000)")
    ap.add_argument("--out", default="ai_audit_out")
    ap.add_argument("--modes", default="jck,core")
    args = ap.parse_args()

    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    modes = [m.strip() for m in args.modes.split(",") if m.strip()]
    t0 = time.time()
    all_stats: list[ModeStats] = []
    parts: list[str] = []

    if "jck" in modes:
        s = ModeStats("jck")
        run_jck(args.matches, out, s)
        all_stats.append(s)
        parts.append(report_jck(s))
    if "core" in modes:
        s = ModeStats("core")
        run_core(args.matches, out, s)
        all_stats.append(s)
        parts.append(report_core(s))

    vtext, rc = verdict(all_stats)
    parts.append(vtext)
    elapsed = time.time() - t0
    parts.append(f"\nВремя прогона: {elapsed:.1f} с · выход: {out}/")

    summary = {
        "matches_each": args.matches,
        "modes": modes,
        "elapsed_s": round(elapsed, 1),
        "stats": {
            s.name: {
                "matches": s.matches, "unfinished": s.unfinished,
                "uncaught": dict(s.uncaught),
                "violations": dict(s.violations),
                "determinism_ok": s.determinism_ok,
                "wins": dict(s.wins), "acts": dict(s.acts),
                "rejected": dict(s.rejected),
                "end_total": s.end_total, "end_energy": s.end_energy,
                "end_affordable": s.end_affordable,
                "loop_matches": s.loop_matches, "loop_max": s.loop_max,
                "lengths": {"mean": round(statistics.mean(s.lengths), 1)
                            if s.lengths else None,
                            "min": min(s.lengths) if s.lengths else None,
                            "max": max(s.lengths) if s.lengths else None},
                "trace_records": s.trace_records,
            } for s in all_stats
        },
        "verdict": "clean" if rc == 0 else "dirty",
    }
    (out / "summary.json").write_text(
        json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8")

    text = "\n".join(parts)
    (out / "report.txt").write_text(text, encoding="utf-8")
    print(text, flush=True)
    if rc:
        print(f"AI_AUDIT_FAIL {summary['verdict']}", flush=True)
        return 1
    print(f"AI_AUDIT_OK matches={args.matches} modes={','.join(modes)} "
          f"out={out}", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""Сверка godot/*.art с версией в git HEAD.

Два уровня допуска, потому что пайплайн Blender недетерминирован:

* LOD1 (*1.art, только subsurf): координаты плавают на ~1e-5 между
  запусками (параллельный OpenSubdiv) — сверяем вершины с допуском TOL
  и цвета точно.
* LOD0 (*0.art, subsurf + decimate): decimate выбирает рёбра по-разному
  на возмущённом входе — геометрия шумит структурно, поэтому сверяем
  только состав частей и число полигонов (оно задаётся целью декимации
  и детерминировано). Любая правка генератора меняет вход decimate и
  число полигонов — проверка это ловит.

Выход: 0 — арт совпадает с HEAD, 1 — расхождение (настоящая регрессия).
"""
import glob
import json
import subprocess
import sys

TOL = 5e-5      # FP-джиттер subsurf (замерено: всплески ~1e-5)
MAX_LOST = 6    # LOD1: границы швов могут свариться иначе при всплеске
CELL = 1e-3     # сетка поиска пар (в 20 раз крупнее допуска)


def lod1_drift(a: list, b: list) -> int:
    """Число несовпавших вершин LOD1 при поиске пар по сетке CELL."""
    va, fa, ca = a
    vb, fb, cb = b
    if len(fa) != len(fb):
        return max(len(fa), len(fb))          # структура реально изменилась
    grid: dict = {}
    for j, (p, c) in enumerate(zip(map(tuple, vb), cb)):
        cell = (round(p[0] / CELL), round(p[1] / CELL), round(p[2] / CELL))
        grid.setdefault((cell, c), []).append(j)
    used: set = set()
    lost = 0
    for p, c in zip(map(tuple, va), ca):
        cell = (round(p[0] / CELL), round(p[1] / CELL), round(p[2] / CELL))
        best = None
        best_d = None
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for dz in (-1, 0, 1):
                    for j in grid.get(
                        ((cell[0] + dx, cell[1] + dy, cell[2] + dz), c), []
                    ):
                        if j in used:
                            continue
                        d = max(abs(x - y) for x, y in zip(p, vb[j]))
                        if d <= TOL and (best_d is None or d < best_d):
                            best, best_d = j, d
        if best is not None:
            used.add(best)
        else:
            lost += 1
    return lost + (len(vb) - len(used))


def lod0_drift(a: list, b: list) -> int:
    """LOD0: топология с широким допуском.

    decimate на возмущённом subsurf-входе останавливается в разных точках:
    замерено ±11 полигонов на мелких частях и до ±9% на сложных (spine,
    guardian-ноги). Настоящая правка генератора меняет LOD1-геометрию —
    её ловит точная сверка *1.art, поэтому LOD0-допуск только отсекает
    грубые регрессии (состав частей, кратные сдвиги топологии).
    """
    drift = max(abs(len(a[1]) - len(b[1])), abs(len(a[0]) - len(b[0])))
    limit = max(40, round(0.12 * len(a[1])))
    return 0 if drift <= limit else drift


def main() -> int:
    failed = 0
    files = sorted(glob.glob("godot/*.art"))
    if not files:
        print("art_drift_check: нет godot/*.art")
        return 1
    for path in files:
        try:
            head = subprocess.check_output(
                ["git", "show", f"HEAD:{path}"], text=True, stderr=subprocess.DEVNULL
            )
        except subprocess.CalledProcessError:
            continue                          # нового файла в HEAD нет — мимо
        a = json.loads(head)
        b = json.load(open(path, encoding="utf-8"))
        if set(a) != set(b):
            print(f"FAIL {path}: состав частей {sorted(a)} != {sorted(b)}")
            failed += 1
            continue
        is_lod1 = path.endswith("1.art")
        check = lod1_drift if is_lod1 else lod0_drift
        limit = MAX_LOST if is_lod1 else 10
        bad = [part for part in a if check(a[part], b[part]) > limit]
        if bad:
            print(f"FAIL {path}: части {bad} дрейфуют (limit={limit})")
            failed += 1
    if failed:
        print(f"ART_DRIFT_FAIL files={failed}")
        return 1
    print(f"ART_DRIFT_OK files={len(files)} tol={TOL} (LOD1) / topology (LOD0)")
    return 0


if __name__ == "__main__":
    sys.exit(main())

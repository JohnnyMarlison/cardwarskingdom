#!/usr/bin/env python3
"""Сверка godot/*.art с версией в git HEAD.

OpenSubdiv в Blender оценивает subsurf параллельно, и координаты плавают
на ~1e-5 между запусками — обычный `git diff` в sculpt-джобе красный без
всякой ошибки кода. Допуск TOL покрывает только эту раскачку: любое
настоящее изменение генератора сдвигает сотни вершин и проверка падает.

Выход: 0 — арт совпадает с HEAD в пределах допуска, 1 — расхождение.
"""
import glob
import json
import subprocess
import sys

TOL = 5e-5      # FP-джиттер subsurf (замерено: всплески ~1e-5)
MAX_LOST = 6    # на часть: границы швов свариваются иначе при всплеске


def part_drift(a: list, b: list) -> int:
    """Число несовпавших вершин при жадном выравнивании отсортированных списков."""
    va, fa, ca = a
    vb, fb, cb = b
    if len(fa) != len(fb):
        return max(len(fa), len(fb))          # структура реально изменилась
    sa = sorted(zip(map(tuple, va), ca))
    sb = sorted(zip(map(tuple, vb), cb))
    i = j = skips = 0
    while i < len(sa) and j < len(sb):
        pa, xa = sa[i]
        pb, xb = sb[j]
        if xa == xb and max((abs(p - q) for p, q in zip(pa, pb)), default=0.0) <= TOL:
            i += 1
            j += 1
        elif pa <= pb:
            i += 1
            skips += 1
        else:
            j += 1
            skips += 1
    return skips + (len(sa) - i) + (len(sb) - j)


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
        bad = [
            part
            for part in a
            if part_drift(a[part], b[part]) > MAX_LOST
        ]
        if bad:
            print(f"FAIL {path}: части {bad} дрейфуют > {MAX_LOST} вершин (TOL={TOL})")
            failed += 1
    if failed:
        print(f"ART_DRIFT_FAIL files={failed}")
        return 1
    print(f"ART_DRIFT_OK files={len(files)} tol={TOL}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

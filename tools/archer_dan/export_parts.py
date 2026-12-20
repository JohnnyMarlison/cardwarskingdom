#!/usr/bin/env python3
"""Rasterize the editable individual SVGs without regenerating/overwriting them.

Install: python -m pip install resvg-py
"""
from pathlib import Path
import resvg_py

root = Path(__file__).resolve().parents[2] / 'godot/production/archer_dan'
for src in sorted((root / 'source').glob('*.svg')):
    if src.name.startswith('archer_dan_'):
        continue
    (root / 'parts' / (src.stem + '.png')).write_bytes(
        resvg_py.svg_to_bytes(svg_path=str(src))
    )
    print(src.name)

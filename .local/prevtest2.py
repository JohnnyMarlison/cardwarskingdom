import sys, json
sys.path.insert(0, "tools"); sys.path.insert(0, ".")
import blender_creatures as bc
import bpy

data = json.load(open("godot/fighterC011.art"))
bc._reset()
for kind, (verts, faces, colors) in data.items():
    ys = [v[1] for v in verts]
    xs = [v[0] for v in verts]
    print(f"MESH {kind:6} x[{min(xs):+.2f},{max(xs):+.2f}] y[{min(ys):+.2f},{max(ys):+.2f}] nverts={len(verts)} faces={len(faces)}")

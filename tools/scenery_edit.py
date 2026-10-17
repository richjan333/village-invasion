#!/usr/bin/env python3
"""Small helpers for scripted edits of scenes/scenery.tscn (text format, one block per node).

Used by tools/fix_part1.py. Node blocks are kept as raw text, so everything not touched stays byte-identical.
"""
import random
import re

SCENE = "scenes/scenery.tscn"


class Scene:
    def __init__(self, path=SCENE):
        self.path = path
        s = open(path, encoding="utf-8").read()
        parts = re.split(r"(?=^\[node )", s, flags=re.M)
        self.head = parts[0]
        self.nodes = [Node(b) for b in parts[1:]]
        self.ids = {int(m) for m in re.findall(r"unique_id=(\d+)", s)}
        self.ext = dict(re.findall(r'\[ext_resource type="Script" path="res://scripts/(\w+)\.gd" id="([^"]+)"', self.head))

    def save(self):
        open(self.path, "w", encoding="utf-8").write(self.head + "".join(n.raw for n in self.nodes))

    def find(self, pred):
        return [n for n in self.nodes if pred(n)]

    def delete(self, pred):
        gone = [n for n in self.nodes if pred(n)]
        self.nodes = [n for n in self.nodes if not pred(n)]
        return gone

    def _uid(self):
        while True:
            u = random.randint(10_000_000, 2_000_000_000)
            if u not in self.ids:
                self.ids.add(u)
                return u

    def add_prop(self, model, x, y, z, rot_y=0.0, scale=(1.0, 1.0, 1.0), shadow=False, outline=None, name=None, at=None):
        """Append a Prop node (prop.gd). rot_y in radians, scale as a (sx, sy, sz) tuple."""
        import math
        c, s = math.cos(rot_y), math.sin(rot_y)
        sx, sy, sz = scale
        basis = (c * sx, 0, s * sz, 0, sy, 0, -s * sx, 0, c * sz)
        t = ", ".join(f"{v:.6g}" for v in basis + (x, y, z))
        name = name or f"{model}_fx{self._uid() % 100000}"
        raw = f'[node name="{name}" type="Node3D" parent="." unique_id={self._uid()}]\ntransform = Transform3D({t})\nscript = ExtResource("{self.ext["prop"]}")\nmodel = "{model}"\n'
        if outline is not None:
            raw += f"outline = {'true' if outline else 'false'}\n"
        raw += f"shadow = {'true' if shadow else 'false'}\n\n"
        n = Node(raw)
        if at is None:
            self.nodes.append(n)
        else:
            self.nodes.insert(at, n)
        return n


    def add_block(self, pos, size, color, name=None, rot_y=0.0):
        """Append a Block node (block.gd, a toon box). color as an (r, g, b) tuple."""
        import math
        c, s = math.cos(rot_y), math.sin(rot_y)
        t = ", ".join(f"{v:.6g}" for v in (c, 0, s, 0, 1, 0, -s, 0, c) + tuple(pos))
        name = name or f"Block_fx{self._uid() % 100000}"
        sz = ", ".join(f"{v:.6g}" for v in size)
        col = ", ".join(f"{v:.6g}" for v in color)
        raw = (f'[node name="{name}" type="MeshInstance3D" parent="." unique_id={self._uid()}]\ntransform = Transform3D({t})\n'
               f'script = ExtResource("{self.ext["block"]}")\nsize = Vector3({sz})\ncolor = Color({col}, 1)\n\n')
        n = Node(raw)
        self.nodes.append(n)
        return n


class Node:
    def __init__(self, raw):
        self.raw = raw if raw.endswith("\n\n") else raw.rstrip("\n") + "\n\n"
        m = re.match(r'\[node name="([^"]+)" type="([^"]+)"', raw)
        self.name, self.type = m.group(1), m.group(2)

    @property
    def is_block(self):
        return self.type == "MeshInstance3D" and "block.gd" in self.raw or "size = Vector3" in self.raw and self.type == "MeshInstance3D"

    @property
    def model(self):
        m = re.search(r'^model = "([^"]*)"', self.raw, re.M)
        return m.group(1) if m else None

    @property
    def pos(self):
        m = re.search(r"transform = Transform3D\(([^)]*)\)", self.raw)
        if not m:
            return None
        v = [float(x) for x in m.group(1).split(",")]
        return (v[9], v[10], v[11])

    @property
    def size(self):
        m = re.search(r"^size = Vector3\(([^)]*)\)", self.raw, re.M)
        return tuple(float(x) for x in m.group(1).split(",")) if m else None

    def move(self, dx=0.0, dy=0.0, dz=0.0):
        def f(m):
            v = [x.strip() for x in m.group(1).split(",")]
            x, y, z = (float(v[9]) + dx, float(v[10]) + dy, float(v[11]) + dz)
            v[9], v[10], v[11] = (f"{x:.6g}", f"{y:.6g}", f"{z:.6g}")
            return "transform = Transform3D(" + ", ".join(v) + ")"
        self.raw = re.sub(r"transform = Transform3D\(([^)]*)\)", f, self.raw, count=1)

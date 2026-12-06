#!/usr/bin/env python3
"""
Validate map_data.py, then generate:
  - src/ReplicatedStorage/Configuration/MapLayout.lua
  - docs/map/top-down-map.svg
  - docs/map/route-report.md   (critical path distances and walk times)

Usage:  python3 tools/generate_map.py          (exit code 1 on any validation error)
"""
import math
import os
import sys
from html import escape

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import map_data as M  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LUA_OUT = os.path.join(ROOT, "src", "ReplicatedStorage", "Configuration", "MapLayout.lua")
SVG_OUT = os.path.join(ROOT, "docs", "map", "top-down-map.svg")
ROUTE_OUT = os.path.join(ROOT, "docs", "map", "route-report.md")

T, GAP = M.WALL_T, M.GAP
errors, warnings = [], []
SPACE = {s["id"]: s for s in M.SPACES}
ZONE = {z["id"]: z for z in M.ZONES}


# ======================================================================= geometry helpers
def overlap(a0, a1, b0, b1):
    return a0 < b1 and b0 < a1


def rect_overlap(a, b):
    return overlap(a["x0"], a["x1"], b["x0"], b["x1"]) and overlap(a["z0"], a["z1"], b["z0"], b["z1"])


def expand(r, d):
    return {"x0": r["x0"] - d, "z0": r["z0"] - d, "x1": r["x1"] + d, "z1": r["z1"] + d}


def inside_rect(r, x, z, eps=0.0):
    return r["x0"] - eps <= x <= r["x1"] + eps and r["z0"] - eps <= z <= r["z1"] + eps


def contains(outer, inner):
    return (outer["x0"] <= inner["x0"] and inner["x1"] <= outer["x1"]
            and outer["z0"] <= inner["z0"] and inner["z1"] <= outer["z1"])


def side_range(r, side):
    """Interior extent along the wall of `side` (x for N/S, z for E/W)."""
    return (r["x0"], r["x1"]) if side in ("N", "S") else (r["z0"], r["z1"])


def shared_side(a, b):
    ra, rb = a["rect"], b["rect"]
    found = []
    if ra["x1"] + GAP == rb["x0"]:
        found.append(("E", "W"))
    if ra["x0"] - GAP == rb["x1"]:
        found.append(("W", "E"))
    if ra["z1"] + GAP == rb["z0"]:
        found.append(("S", "N"))
    if ra["z0"] - GAP == rb["z1"]:
        found.append(("N", "S"))
    return found


def wall_segments(rect, side, y0, y1, openings, t=T, inner=True):
    """Same algorithm as MapBuilder.lua: returns boxes (x0,y0,z0,x1,y1,z1) for one wall.
    inner=True  -> wall built OUTSIDE the rect (rooms).  inner=False -> inside the rect (rings)."""
    r = rect
    if side in ("N", "S"):
        a0, a1 = (r["x0"] - t, r["x1"] + t) if inner else (r["x0"], r["x1"])
        if inner:
            c0, c1 = (r["z0"] - t, r["z0"]) if side == "N" else (r["z1"], r["z1"] + t)
        else:
            c0, c1 = (r["z0"], r["z0"] + t) if side == "N" else (r["z1"] - t, r["z1"])
    else:
        a0, a1 = (r["z0"], r["z1"]) if inner else (r["z0"] + t, r["z1"] - t)
        if inner:
            c0, c1 = (r["x0"] - t, r["x0"]) if side == "W" else (r["x1"], r["x1"] + t)
        else:
            c0, c1 = (r["x0"], r["x0"] + t) if side == "W" else (r["x1"] - t, r["x1"])
    ops = sorted(openings, key=lambda o: o["at"])
    boxes, cursor = [], a0
    for o in ops:
        o0, o1 = o["at"] - o["width"] / 2, o["at"] + o["width"] / 2
        if o0 > cursor:
            boxes.append((cursor, y0, o0, y1))
        sill = o.get("sill", 0)
        top = y0 + sill + o["height"]
        if top < y1:
            boxes.append((o0, top, o1, y1))
        if sill > 0:
            boxes.append((o0, y0, o1, y0 + sill))
        cursor = max(cursor, o1)
    if cursor < a1:
        boxes.append((cursor, y0, a1, y1))
    out = []
    for (b0, by0, b1, by1) in boxes:
        if side in ("N", "S"):
            out.append((b0, by0, c0, b1, by1, c1))
        else:
            out.append((c0, by0, b0, c1, by1, b1))
    return out


# ======================================================================= validation
def validate():
    ids = set()

    def uid(i):
        if i in ids:
            errors.append(f"duplicate id {i}")
        ids.add(i)

    for coll in (M.SPACES, M.CONNECTIONS, M.OPENINGS, M.FREE_DOORS, M.RINGS, M.SLABS, M.BLOCKS, M.RAMPS,
                 M.TUNNELS, M.TRUSSES, M.BOUNDARIES, M.CHECKPOINTS, M.MONSTER_POINTS,
                 M.PUZZLES, M.CINEMATICS, M.SURFACES):
        for item in coll:
            uid(item["id"])
    for r in M.RINGS:
        for o in r["openings"]:
            uid(o["id"])

    # spaces must not intersect (walls included) when their heights overlap
    sp = M.SPACES
    for i in range(len(sp)):
        for j in range(i + 1, len(sp)):
            a, b = sp[i], sp[j]
            def yr(s):
                return (s["level"] - (2 if s["floor"] else 0), s["level"] + s["height"] + (1 if s["ceiling"] else 0))
            if not overlap(*yr(a), *yr(b)):
                continue
            if rect_overlap(expand(a["rect"], T), expand(b["rect"], T)):
                errors.append(f"spaces overlap: {a['id']} / {b['id']}")

    # connections
    per_wall = {}
    for c in M.CONNECTIONS:
        a, b = SPACE.get(c["a"]), SPACE.get(c["b"])
        if not a or not b:
            errors.append(f"{c['id']}: unknown space")
            continue
        sides = shared_side(a, b)
        if len(sides) != 1:
            errors.append(f"{c['id']}: {a['id']} and {b['id']} are not exactly {GAP} studs apart on one side ({sides})")
            continue
        sa, sb = sides[0]
        if a["level"] != b["level"]:
            errors.append(f"{c['id']}: different floor levels")
        lo = max(side_range(a["rect"], sa)[0], side_range(b["rect"], sb)[0])
        hi = min(side_range(a["rect"], sa)[1], side_range(b["rect"], sb)[1])
        o0, o1 = c["at"] - c["width"] / 2, c["at"] + c["width"] / 2
        if not (lo <= o0 and o1 <= hi):
            errors.append(f"{c['id']}: opening {o0}..{o1} outside shared wall {lo}..{hi}")
        if c["height"] > min(a["height"], b["height"]):
            errors.append(f"{c['id']}: opening taller than the room")
        c["_sideA"], c["_sideB"] = sa, sb
        per_wall.setdefault((a["id"], sa), []).append((o0, o1, c["id"]))
        per_wall.setdefault((b["id"], sb), []).append((o0, o1, c["id"]))

    for o in M.OPENINGS:
        s = SPACE.get(o["space"])
        if not s:
            errors.append(f"{o['id']}: unknown space")
            continue
        lo, hi = side_range(s["rect"], o["side"])
        o0, o1 = o["at"] - o["width"] / 2, o["at"] + o["width"] / 2
        if not (lo <= o0 and o1 <= hi):
            errors.append(f"{o['id']}: opening {o0}..{o1} outside wall {lo}..{hi}")
        if o.get("sill", 0) + o["height"] > s["height"]:
            errors.append(f"{o['id']}: opening taller than the room")
        per_wall.setdefault((s["id"], o["side"]), []).append((o0, o1, o["id"]))

    for key, lst in per_wall.items():
        lst.sort()
        for k in range(1, len(lst)):
            if lst[k][0] < lst[k - 1][1]:
                errors.append(f"openings overlap on {key}: {lst[k-1][2]} / {lst[k][2]}")

    for r in M.RINGS:
        for o in r["openings"]:
            lo, hi = side_range(r["rect"], o["side"])
            if not (lo + T <= o["at"] - o["width"] / 2 and o["at"] + o["width"] / 2 <= hi - T):
                errors.append(f"{o['id']}: ring opening outside wall")

    # holes inside their parents
    for h in M.GROUND["holes"]:
        if not contains(M.GROUND["rect"], h):
            errors.append("ground hole outside ground")
    for s in M.SLABS:
        for h in s["holes"]:
            if not contains(s["rect"], h):
                errors.append(f"{s['id']}: hole outside slab")
    for s in M.SPACES:
        for h in s.get("floorHoles", []):
            if not contains(s["rect"], h):
                errors.append(f"{s['id']}: floor hole outside space")

    # blocks must not overlap each other (coplanar faces flicker); surfaces likewise
    bl = M.BLOCKS
    for i in range(len(bl)):
        for j in range(i + 1, len(bl)):
            a, b = bl[i], bl[j]
            if overlap(a["y0"], a["y1"], b["y0"], b["y1"]) and rect_overlap(a["rect"], b["rect"]):
                errors.append(f"blocks overlap: {a['id']} / {b['id']}")
    su = M.SURFACES
    for i in range(len(su)):
        for j in range(i + 1, len(su)):
            if rect_overlap(su[i]["rect"], su[j]["rect"]):
                errors.append(f"surfaces overlap: {su[i]['id']} / {su[j]['id']}")

    # blocks must not cut through room walls (rails/headers may sit inside a room interior)
    for b in bl:
        for s in M.SPACES:
            if not overlap(b["y0"], b["y1"], s["level"], s["level"] + s["height"]):
                continue
            outer, inner = expand(s["rect"], T), s["rect"]
            if rect_overlap(b["rect"], outer) and not contains(inner, b["rect"]):
                errors.append(f"block {b['id']} intersects the walls of {s['id']}")

    # ladders must stand in a hole or a space
    for t in M.TRUSSES:
        if t["height"] % 2 != 0:
            errors.append(f"{t['id']}: TrussPart height must be a multiple of 2")
        ok = any(inside_rect(s["rect"], t["x"], t["z"]) for s in M.SPACES)
        if not ok:
            errors.append(f"{t['id']}: ladder is not inside any space")

    # zone lookup must agree with the declared zone of checkpoints and puzzles
    for coll, name in ((M.CHECKPOINTS, "checkpoint"), (M.PUZZLES, "puzzle")):
        for m in coll:
            z = zone_at(*m["pos"])
            if z != m["zone"]:
                errors.append(f"{name} {m['id']} is declared in zone {m['zone']} but triggers say {z}")
    for m in M.MONSTER_POINTS + M.CINEMATICS:
        x, y, z = m["pos"]
        if not inside_rect(M.GROUND["rect"], x, z):
            errors.append(f"{m['id']} outside the map")


def zone_at(x, y, z):
    best, bp = None, -1
    for t in M.TRIGGERS:
        x0, y0, z0, x1, y1, z1 = t["box"]
        if x0 <= x <= x1 and y0 <= y <= y1 and z0 <= z <= z1 and t["priority"] > bp:
            best, bp = t["zone"], t["priority"]
    return best


# ======================================================================= Lua emission
def lua_value(v, indent=0):
    pad = "\t" * indent
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        if isinstance(v, float) and v.is_integer():
            return str(int(v))
        return repr(v)
    if isinstance(v, str):
        return '"' + v.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'
    if isinstance(v, (list, tuple)):
        if all(isinstance(e, (int, float)) for e in v):
            return "{ " + ", ".join(lua_value(e) for e in v) + " }"
        inner = ",\n".join(pad + "\t" + lua_value(e, indent + 1) for e in v)
        return "{\n" + inner + ",\n" + pad + "}" if v else "{}"
    if isinstance(v, dict):
        items = [(k, x) for k, x in v.items() if not k.startswith("_") and x is not None]
        simple = all(not isinstance(x, (dict, list, tuple)) or
                     (isinstance(x, (list, tuple)) and all(isinstance(e, (int, float)) for e in x)) or
                     (isinstance(x, dict) and set(x) == {"x0", "z0", "x1", "z1"})
                     for _, x in items)
        parts = [f"{k} = {lua_value(x, indent + 1)}" for k, x in items]
        line = "{ " + ", ".join(parts) + " }"
        if simple and len(line) < 220:
            return line
        return "{\n" + ",\n".join(pad + "\t" + p for p in parts) + ",\n" + pad + "}"
    raise TypeError(type(v))


def emit_lua():
    cp = [dict(name=n, pos=p) for n, p in M.CRITICAL_PATH]
    tables = [
        ("WallThickness", T), ("Gap", GAP), ("DesignWalkSpeed", M.DESIGN_WALKSPEED),
        ("Zones", M.ZONES), ("Ground", M.GROUND), ("Surfaces", M.SURFACES),
        ("Spaces", M.SPACES), ("Connections", M.CONNECTIONS), ("Openings", M.OPENINGS), ("FreeDoors", M.FREE_DOORS),
        ("Rings", M.RINGS), ("Slabs", M.SLABS), ("Blocks", M.BLOCKS), ("Ramps", M.RAMPS),
        ("Tunnels", M.TUNNELS), ("Trusses", M.TRUSSES), ("Boundaries", M.BOUNDARIES),
        ("Checkpoints", M.CHECKPOINTS), ("MonsterPoints", M.MONSTER_POINTS),
        ("Puzzles", M.PUZZLES), ("Cinematics", M.CINEMATICS), ("Triggers", M.TRIGGERS),
        ("CriticalPath", cp),
    ]
    out = [
        "--!nocheck",
        "-- MapLayout: THE LAST CALL / آخر نداء, Phase 1 map layout (pure data; type checking disabled on purpose).",
        "-- AUTO-GENERATED by tools/generate_map.py from tools/map_data.py. Do not edit by hand;",
        "-- change map_data.py and run:  python3 tools/generate_map.py",
        "-- Units: studs. +X east, -Z north, +Y up. Ground top = 0. Origin = village square centre.",
        "-- Rect = { x0, z0, x1, z1 }. Space rects are interiors; walls are built outside them.",
        "",
        "local MapLayout = {}",
        "",
    ]
    for name, val in tables:
        out.append(f"MapLayout.{name} = {lua_value(val)}")
        out.append("")
    out.append("return MapLayout")
    os.makedirs(os.path.dirname(LUA_OUT), exist_ok=True)
    with open(LUA_OUT, "w", encoding="utf-8") as f:
        f.write("\n".join(out) + "\n")


# ======================================================================= SVG
X0, Z0, X1, Z1 = -300, -300, 220, 470
S = 1.5
PANEL_W, PANEL_H = (X1 - X0) * S, (Z1 - Z0) * S
PAD, TITLE_H = 24, 70
LEG_W = 400
W = PAD + PANEL_W + PAD + PANEL_W + PAD + LEG_W + PAD
H = TITLE_H + PANEL_H + PAD + 40

DOOR_COLORS = {"doorway": "#d9d2c3", "wood": "#c08a4f", "metal": "#9aa4ad", "steel": "#c94b4b",
               "electronic": "#4fb3d9", "sealed": "#b07fd6", "locked": "#c94b4b", "hatch": "#e0b84a",
               "gate": "#e0b84a", "window": "#7fb2d9", "blastdoor": "#9aa4ad"}


class Panel:
    def __init__(self, ox, oy, x0=None, z0=None, s=None):
        self.ox, self.oy, self.el = ox, oy, []
        self.x0 = X0 if x0 is None else x0
        self.z0 = Z0 if z0 is None else z0
        self.s = S if s is None else s

    def px(self, x):
        return self.ox + (x - self.x0) * self.s

    def pz(self, z):
        return self.oy + (z - self.z0) * self.s

    def rect(self, r, fill, stroke="none", sw=0, op=1.0, dash=None, extra=""):
        x, y = self.px(r["x0"]), self.pz(r["z0"])
        w, h = (r["x1"] - r["x0"]) * self.s, (r["z1"] - r["z0"]) * self.s
        d = f' stroke-dasharray="{dash}"' if dash else ""
        self.el.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" fill="{fill}" '
                       f'fill-opacity="{op}" stroke="{stroke}" stroke-width="{sw}"{d} {extra}/>')

    def box(self, b, fill, op=1.0):
        x0, _, z0, x1, _, z1 = b
        self.rect({"x0": x0, "z0": z0, "x1": x1, "z1": z1}, fill, op=op)

    def text(self, x, z, s, size=9, fill="#f2ede4", anchor="middle", weight="normal", rtl=False, halo=True):
        d = ' direction="rtl" unicode-bidi="embed"' if rtl else ""
        style = 'paint-order="stroke" stroke="#111" stroke-width="2.6"' if halo else ""
        self.el.append(f'<text x="{self.px(x):.1f}" y="{self.pz(z):.1f}" font-size="{size}" fill="{fill}" '
                       f'text-anchor="{anchor}" font-weight="{weight}" {style}{d}>{escape(s)}</text>')

    def line(self, pts, stroke, sw=2, dash=None, op=1.0):
        d = f' stroke-dasharray="{dash}"' if dash else ""
        p = " ".join(f"{self.px(x):.1f},{self.pz(z):.1f}" for x, z in pts)
        self.el.append(f'<polyline points="{p}" fill="none" stroke="{stroke}" stroke-width="{sw}" '
                       f'stroke-opacity="{op}" stroke-linejoin="round"{d}/>')

    def circle(self, x, z, r, fill, stroke="#111", sw=1):
        self.el.append(f'<circle cx="{self.px(x):.1f}" cy="{self.pz(z):.1f}" r="{r}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}"/>')

    def diamond(self, x, z, r, fill):
        cx, cy = self.px(x), self.pz(z)
        self.el.append(f'<polygon points="{cx},{cy-r} {cx+r},{cy} {cx},{cy+r} {cx-r},{cy}" fill="{fill}" stroke="#111" stroke-width="1"/>')

    def triangle(self, x, z, r, fill):
        cx, cy = self.px(x), self.pz(z)
        self.el.append(f'<polygon points="{cx},{cy-r} {cx+r},{cy+r*0.8} {cx-r},{cy+r*0.8}" fill="{fill}" stroke="#111" stroke-width="1"/>')

    def badge(self, x, z, n, color):
        self.circle(x, z, 10, color, "#f2ede4", 1.5)
        self.el.append(f'<text x="{self.px(x):.1f}" y="{self.pz(z)+3.6:.1f}" font-size="11" font-weight="bold" '
                       f'fill="#fff" text-anchor="middle">{n}</text>')


def space_walls(s):
    """All wall boxes of a space with its openings carved out."""
    ops = {"N": [], "S": [], "E": [], "W": []}
    for c in M.CONNECTIONS:
        if c["a"] == s["id"]:
            ops[c["_sideA"]].append(c)
        elif c["b"] == s["id"]:
            ops[c["_sideB"]].append(c)
    for o in M.OPENINGS:
        if o["space"] == s["id"]:
            ops[o["side"]].append(o)
    boxes = []
    for side in "NSEW":
        boxes += [(b, side) for b in wall_segments(s["rect"], side, s["level"], s["level"] + s["height"], ops[side])]
    return boxes, ops


def opening_rect(rect, side, o, inner=True, t=T):
    a0, a1 = o["at"] - o["width"] / 2, o["at"] + o["width"] / 2
    if side in ("N", "S"):
        if inner:
            c0, c1 = (rect["z0"] - t, rect["z0"]) if side == "N" else (rect["z1"], rect["z1"] + t)
        else:
            c0, c1 = (rect["z0"], rect["z0"] + t) if side == "N" else (rect["z1"] - t, rect["z1"])
        return {"x0": a0, "x1": a1, "z0": c0 - 0.6, "z1": c1 + 0.6}
    if inner:
        c0, c1 = (rect["x0"] - t, rect["x0"]) if side == "W" else (rect["x1"], rect["x1"] + t)
    else:
        c0, c1 = (rect["x0"], rect["x0"] + t) if side == "W" else (rect["x1"] - t, rect["x1"])
    return {"z0": a0, "z1": a1, "x0": c0 - 0.6, "x1": c1 + 0.6}


def draw_space(p, s, dim=False, dashed=False):
    zc = ZONE[s["zone"]]["color"]
    op = 0.18 if dim else 0.55
    p.rect(s["rect"], zc, op=op, stroke=zc if dashed else "none", sw=1.2 if dashed else 0, dash="4 3" if dashed else None)
    if dashed:
        return
    boxes, ops = space_walls(s)
    for b, _ in boxes:
        p.box(b, "#1b1b1b" if not dim else "#444", op=0.95)
    for side, lst in ops.items():
        for o in lst:
            col = DOOR_COLORS.get(o.get("kind", "doorway"), "#ccc")
            if o.get("lock"):
                col = DOOR_COLORS["locked"] if o.get("kind") not in ("electronic", "sealed") else col
            p.rect(opening_rect(s["rect"], side, o), col, op=0.95)


def label_space(p, s, size=7.5):
    r = s["rect"]
    cx, cz = (r["x0"] + r["x1"]) / 2, (r["z0"] + r["z1"]) / 2
    p.text(cx, cz + 2.5, s["ar"], size=size, rtl=True)


def draw_tunnel(p, t, dim=False):
    zc = ZONE[t["zone"]]["color"]
    if t["axis"] == "z":
        r = {"x0": t["c0"], "x1": t["c1"], "z0": min(t["a0"], t["a1"]), "z1": max(t["a0"], t["a1"])}
        w1 = {"x0": t["c0"] - T, "x1": t["c0"], "z0": r["z0"], "z1": r["z1"]}
        w2 = {"x0": t["c1"], "x1": t["c1"] + T, "z0": r["z0"], "z1": r["z1"]}
    else:
        r = {"z0": t["c0"], "z1": t["c1"], "x0": min(t["a0"], t["a1"]), "x1": max(t["a0"], t["a1"])}
        w1 = {"z0": t["c0"] - T, "z1": t["c0"], "x0": r["x0"], "x1": r["x1"]}
        w2 = {"z0": t["c1"], "z1": t["c1"] + T, "x0": r["x0"], "x1": r["x1"]}
    p.rect(r, zc, op=0.18 if dim else 0.55)
    if not dim:
        p.rect(w1, "#1b1b1b")
        p.rect(w2, "#1b1b1b")
        # slope arrows (pointing downhill)
        down_first = t["y0"] > t["y1"]
        n = 4
        for k in range(n):
            f = (k + 0.5) / n
            a = t["a0"] + (t["a1"] - t["a0"]) * f
            c = (t["c0"] + t["c1"]) / 2
            sgn = (1 if t["a1"] > t["a0"] else -1) * (1 if down_first else -1)
            if t["axis"] == "z":
                p.line([(c - 2.5, a - 2.5 * sgn), (c, a), (c + 2.5, a - 2.5 * sgn)], "#f2ede4", 1.2)
            else:
                p.line([(a - 2.5 * sgn, c - 2.5), (a, c), (a - 2.5 * sgn, c + 2.5)], "#f2ede4", 1.2)


def draw_svg():
    surf = Panel(PAD, TITLE_H)
    under = Panel(PAD + PANEL_W + PAD, TITLE_H)
    for p, title in ((surf, "السطح: القرية فوق الأرض"), (under, "تحت الأرض: الملجأ والطرق السرية")):
        p.rect({"x0": X0, "z0": Z0, "x1": X1, "z1": Z1}, "#16130f")
        # grid (every 50 studs)
        for gx in range(-300, 221, 50):
            p.line([(gx, Z0), (gx, Z1)], "#2a251e", 0.6)
        for gz in range(-300, 471, 50):
            p.line([(X0, gz), (X1, gz)], "#2a251e", 0.6)
        p.el.append(f'<text x="{p.ox + PANEL_W - 8}" y="{p.oy - 10}" font-size="17" font-weight="bold" fill="#e8dcc6" '
                    f'text-anchor="start" direction="rtl" unicode-bidi="embed">{escape(title)}</text>')

    # ---------------- surface panel
    sp = surf
    g = M.GROUND
    sp.rect(g["rect"], "#3b3326", op=1)
    for h in g["holes"]:
        sp.rect(h, "#000", stroke="#e0b84a", sw=1)
    for b in M.BOUNDARIES:
        sp.rect(b["rect"], "#e05555", op=0.5)
    for s in M.SURFACES:
        sp.rect(s["rect"], s["color"], op=0.95)
    # underground footprint ghosted
    for s in M.SPACES:
        if s["level"] < 0:
            sp.rect(s["rect"], "none", stroke="#4fb3d9", sw=0.7, dash="3 3")
    for t in M.TUNNELS:
        if t["axis"] == "z":
            sp.rect({"x0": t["c0"], "x1": t["c1"], "z0": min(t["a0"], t["a1"]), "z1": max(t["a0"], t["a1"])},
                    "none", stroke="#4fb3d9", sw=0.7, dash="3 3")
    for b in M.BLOCKS:
        if b["y0"] >= 0 or b["id"].startswith("Hill"):
            col = "#5a4a36" if b["id"].startswith(("Bld_", "Village")) else b["color"]
            sp.rect(b["rect"], col, op=0.95, stroke="#221c14", sw=0.6)
    for r in M.RINGS:
        if r["y"] > 0:
            continue
        for side in "NSEW":
            ops = [o for o in r["openings"] if o["side"] == side]
            for bx in wall_segments(r["rect"], side, 0, r["height"], ops, inner=False):
                sp.box(bx, "#1b1b1b")
            for o in ops:
                col = DOOR_COLORS["locked"] if o.get("lock") else DOOR_COLORS.get(o["kind"], "#ccc")
                sp.rect(opening_rect(r["rect"], side, o, inner=False), col)
    for s in M.SPACES:
        if s["level"] == 0:
            draw_space(sp, s)
    noura = SPACE["H_NouraRoom"]
    sp.rect(noura["rect"], "none", stroke=ZONE[10]["color"], sw=2, dash="5 3")
    for rp in M.RAMPS:
        if rp["axis"] == "x":
            sp.rect({"x0": min(rp["a0"], rp["a1"]), "x1": max(rp["a0"], rp["a1"]), "z0": rp["c0"], "z1": rp["c1"]}, rp["color"], op=0.95,
                    stroke="#e0b84a", sw=0.8)
        else:
            sp.rect({"z0": min(rp["a0"], rp["a1"]), "z1": max(rp["a0"], rp["a1"]), "x0": rp["c0"], "x1": rp["c1"]}, rp["color"], op=0.95,
                    stroke="#e0b84a", sw=0.8)
    draw_tunnel(sp, M.TUNNELS[0])  # staircase pit visible inside the blockhouse

    # labels (surface)
    for s in M.SPACES:
        if s["level"] == 0 and s["zone"] != 7:
            label_space(sp, s, 6.5)
    sp.text(-52, 120, "↑ غرفة نورة (الطابق العلوي)", size=7.5, fill="#e7c4d8", rtl=True)
    sp.text(32, -96, "مبنى المدخل", size=7, rtl=True)
    for b in M.BLOCKS:
        if b.get("ar") and b["y0"] >= 0:
            r = b["rect"]
            sp.text((r["x0"] + r["x1"]) / 2, (r["z0"] + r["z1"]) / 2 + 3, b["ar"], size=7, fill="#e8dcc6", rtl=True)
    zone_badges = {1: (-40, 380), 2: (-30, 175), 3: (-66, 112), 4: (96, 96), 5: (-45, -45), 6: (-12, -40),
                   7: (32, -52), 11: (-215, 160)}
    for zid, (x, z) in zone_badges.items():
        sp.badge(x, z, zid, ZONE[zid]["color"])
    sp.badge(-66, 96, 10, ZONE[10]["color"])

    # ---------------- underground panel
    up = under
    for b in M.BLOCKS:
        if b["id"].startswith(("Bld_", "Village")):
            up.rect(b["rect"], "#241f18", op=1)
    for r in M.RINGS:
        if r["y"] == 0:
            up.rect(r["rect"], "none", stroke="#5a4a36", sw=1)
    up.rect({"x0": -60, "z0": -60, "x1": 60, "z1": 60}, "none", stroke="#5a4a36", sw=1, dash="4 3")
    for s in M.SPACES:
        if s["level"] < 0:
            draw_space(up, s)
    for t in M.TUNNELS:
        draw_tunnel(up, t)
    for s in M.SPACES:
        if s["level"] < 0 and s["id"] not in ("W_Shaft", "M_Shaft"):
            label_space(up, s, 6.5)
    up.text(32, -112, "الدرج الطويل", size=7, rtl=True)
    up.text(-118, -60, "ممر الذكريات (ب): يصعد تدريجياً", size=7, rtl=True, fill="#d9c6ea")
    up.text(-25, -16, "البئر", size=7, rtl=True)
    up.text(-80, 122, "سلم إلى المخزن", size=7, rtl=True)
    up.text(0, 30, "(فوقها: ساحة القرية)", size=7, rtl=True, fill="#9b8b70")
    up.text(-66, 112, "(فوقه: بيت العائلة)", size=7, rtl=True, fill="#9b8b70")
    for zid, (x, z) in {6: (-12, -100), 7: (70, -140), 8: (-81, -292), 9: (-150, -100)}.items():
        up.badge(x, z, zid, ZONE[zid]["color"])

    # ---------------- markers (both panels by height)
    def pan(y):
        return surf if y > -2 else under

    xs = [(x, z, y) for _, (x, y, z) in M.CRITICAL_PATH]
    # split the critical path into surface / underground runs
    runs = []
    for x, z, y in xs:
        p = pan(y)
        if not runs or runs[-1][0] is not p:
            runs.append([p])
        runs[-1].append((x, z))
    for r in runs:
        if len(r) > 2:
            r[0].line(r[1:], "#ff9a3c", 1.6, dash="5 3", op=0.9)
    # secret routes
    under.line([(-25, -28), (-25, -165)], "#5fe0e0", 2.2, dash="2 3")
    surf.line([(-25, -28), (-25, -165)], "#5fe0e0", 1.6, dash="2 3", op=0.7)

    for m in M.CHECKPOINTS:
        x, y, z = m["pos"]
        pan(y).diamond(x, z, 6, "#4caf50")
    for m in M.MONSTER_POINTS:
        x, y, z = m["pos"]
        p = pan(y)
        if m["type"] == "spawn":
            p.circle(x, z, 5.5, "#d93b3b", "#fff", 1.2)
        elif m["type"] == "observe":
            p.circle(x, z, 5, "none", "#ff4a4a", 2)
        else:
            p.circle(x, z, 2.4, "#d93b3b", "#111", 0.5)
    for m in M.PUZZLES:
        x, y, z = m["pos"]
        pan(y).circle(x, z, 3.6, "#f2c94c", "#111", 0.8)
    for m in M.CINEMATICS:
        x, y, z = m["pos"]
        pan(y).triangle(x, z, 5, "#a77bd6")
    for m in M.TRUSSES:
        under.rect({"x0": m["x"] - 1, "x1": m["x"] + 1, "z0": m["z"] - 1, "z1": m["z"] + 1}, "#e0b84a")

    # north arrow + scale bar on each panel
    for p in (surf, under):
        p.line([(X1 - 25, Z0 + 45), (X1 - 25, Z0 + 15)], "#e8dcc6", 2)
        p.line([(X1 - 31, Z0 + 23), (X1 - 25, Z0 + 15), (X1 - 19, Z0 + 23)], "#e8dcc6", 2)
        p.text(X1 - 25, Z0 + 58, "N / شمال", size=9, rtl=False)
        p.line([(X0 + 15, Z1 - 15), (X0 + 115, Z1 - 15)], "#e8dcc6", 2)
        p.text(X0 + 65, Z1 - 21, "100 stud ≈ 28 م", size=9)

    # ---------------- legend
    lx = PAD + PANEL_W + PAD + PANEL_W + PAD
    L = []

    def ltxt(y, s, size=12, fill="#e8dcc6", weight="normal"):
        L.append(f'<text x="{lx + LEG_W - 10}" y="{y}" font-size="{size}" fill="{fill}" font-weight="{weight}" '
                 f'text-anchor="start" direction="rtl" unicode-bidi="embed">{escape(s)}</text>')

    L.append(f'<rect x="{lx}" y="{TITLE_H}" width="{LEG_W}" height="{PANEL_H}" fill="#1d1914" stroke="#3a3127"/>')
    y = TITLE_H + 28
    ltxt(y, "المناطق (الدقائق المخطط لها)", 15, weight="bold")
    y += 10
    total = 0
    for z in M.ZONES:
        y += 24
        total += z["minutes"]
        L.append(f'<circle cx="{lx + LEG_W - 20}" cy="{y - 4}" r="9" fill="{z["color"]}" stroke="#f2ede4" stroke-width="1.2"/>')
        L.append(f'<text x="{lx + LEG_W - 20}" y="{y}" font-size="10" font-weight="bold" fill="#fff" text-anchor="middle">{z["id"]}</text>')
        L.append(f'<text x="{lx + LEG_W - 36}" y="{y}" font-size="12" fill="#e8dcc6" text-anchor="start" direction="rtl" '
                 f'unicode-bidi="embed">{escape(z["ar"])}: {z["minutes"]:g} د</text>')
        L.append(f'<text x="{lx + 14}" y="{y}" font-size="10" fill="#8f8473">{escape(z["en"])}</text>')
    y += 28
    ltxt(y, f"المجموع ≈ {total:g} دقيقة", 13, fill="#ffcf8a", weight="bold")
    y += 34
    ltxt(y, "الرموز", 15, weight="bold")
    items = [
        ("diamond", "#4caf50", "نقطة حفظ تقدم (Checkpoint)"),
        ("circle", "#f2c94c", "لغز / عنصر تفاعل"),
        ("tri", "#a77bd6", "كاميرا مشهد سينمائي"),
        ("spawn", "#d93b3b", "ظهور الكيان (مطاردة)"),
        ("observe", "#ff4a4a", "ظهور الكيان للمراقبة فقط"),
        ("patrol", "#d93b3b", "نقطة دورية للكيان"),
        ("lineO", "#ff9a3c", "المسار الرئيسي للقصة"),
        ("lineC", "#5fe0e0", "طريق سري (البئر)"),
        ("hole", "#e0b84a", "فتحة في الأرض / سلم"),
        ("door", DOOR_COLORS["locked"], "باب مقفل (يحتاج مفتاحاً أو حدثاً)"),
        ("door", DOOR_COLORS["electronic"], "باب إلكتروني (الكهرباء/لوحة التحكم)"),
        ("door", DOOR_COLORS["sealed"], "باب مختوم (بعد تسجيل الأب)"),
        ("door", DOOR_COLORS["wood"], "باب خشبي عادي"),
        ("door", DOOR_COLORS["window"], "نافذة"),
        ("bnd", "#e05555", "حدود اللعب غير المرئية"),
    ]
    for kind, col, label in items:
        y += 23
        cx, cy = lx + LEG_W - 20, y - 4
        if kind == "diamond":
            L.append(f'<polygon points="{cx},{cy-6} {cx+6},{cy} {cx},{cy+6} {cx-6},{cy}" fill="{col}" stroke="#111"/>')
        elif kind == "circle":
            L.append(f'<circle cx="{cx}" cy="{cy}" r="4" fill="{col}" stroke="#111"/>')
        elif kind == "tri":
            L.append(f'<polygon points="{cx},{cy-5} {cx+5},{cy+4} {cx-5},{cy+4}" fill="{col}" stroke="#111"/>')
        elif kind == "spawn":
            L.append(f'<circle cx="{cx}" cy="{cy}" r="5.5" fill="{col}" stroke="#fff" stroke-width="1.2"/>')
        elif kind == "observe":
            L.append(f'<circle cx="{cx}" cy="{cy}" r="5" fill="none" stroke="{col}" stroke-width="2"/>')
        elif kind == "patrol":
            L.append(f'<circle cx="{cx}" cy="{cy}" r="2.4" fill="{col}"/>')
        elif kind in ("lineO", "lineC"):
            L.append(f'<line x1="{cx-10}" y1="{cy}" x2="{cx+8}" y2="{cy}" stroke="{col}" stroke-width="2" stroke-dasharray="4 3"/>')
        elif kind == "hole":
            L.append(f'<rect x="{cx-6}" y="{cy-5}" width="12" height="10" fill="#000" stroke="{col}"/>')
        elif kind == "door":
            L.append(f'<rect x="{cx-7}" y="{cy-2.5}" width="14" height="5" fill="{col}"/>')
        elif kind == "bnd":
            L.append(f'<rect x="{cx-7}" y="{cy-2}" width="14" height="4" fill="{col}" fill-opacity="0.6"/>')
        L.append(f'<text x="{lx + LEG_W - 36}" y="{y}" font-size="12" fill="#e8dcc6" text-anchor="start" '
                 f'direction="rtl" unicode-bidi="embed">{escape(label)}</text>')
    y += 34
    ltxt(y, "شبكة الخلفية: مربع كل 50 stud", 11, fill="#8f8473")
    y += 18
    ltxt(y, "مخطط البيت بطابقيه: house-plan.svg", 11, fill="#8f8473")

    head = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W:.0f}" height="{H:.0f}" viewBox="0 0 {W:.0f} {H:.0f}" '
            f'font-family="DejaVu Sans, Noto Sans Arabic, Tahoma, sans-serif">')
    title = (f'<rect width="100%" height="100%" fill="#0f0d0a"/>'
             f'<text x="{W - PAD}" y="40" font-size="26" font-weight="bold" fill="#d64545" text-anchor="start" '
             f'direction="rtl" unicode-bidi="embed">آخر نداء | THE LAST CALL: خريطة وادي السكون العلوية (المرحلة 1)</text>'
             f'<text x="{PAD}" y="40" font-size="13" fill="#8f8473">Top-down blockout plan · 1.5 px = 1 stud · North up</text>')
    body = "".join(surf.el) + "".join(under.el) + "".join(L)
    os.makedirs(os.path.dirname(SVG_OUT), exist_ok=True)
    with open(SVG_OUT, "w", encoding="utf-8") as f:
        f.write(head + title + body + f'<text x="{PAD}" y="{H - 14}" font-size="11" fill="#6f6556">'
                'Generated by tools/generate_map.py from tools/map_data.py</text></svg>')


# ======================================================================= house detail plan
HOUSE_SVG = os.path.join(ROOT, "docs", "map", "house-plan.svg")


def draw_house():
    hx0, hz0, hx1, hz1 = -116, 114, -16, 206
    sc = 5.0
    pw, ph = (hx1 - hx0) * sc, (hz1 - hz0) * sc
    pad, top = 30, 80
    w, h = pad * 3 + pw * 2, top + ph + 60
    panels = []
    for k, (lvl, title) in enumerate(((0, "الطابق الأرضي: الارتفاع 0"), (14, "الطابق العلوي: الارتفاع 14، مع فتحة السطح"))):
        p = Panel(pad + k * (pw + pad), top, hx0, hz0, sc)
        p.rect({"x0": hx0, "z0": hz0, "x1": hx1, "z1": hz1}, "#3b3326")
        p.el.append(f'<text x="{p.ox + pw - 6}" y="{top - 14}" font-size="20" font-weight="bold" fill="#e8dcc6" '
                    f'text-anchor="start" direction="rtl" unicode-bidi="embed">{escape(title)}</text>')
        ring = M.RINGS[0]
        for side in "NSEW":
            ops = [o for o in ring["openings"] if o["side"] == side]
            for bx in wall_segments(ring["rect"], side, 0, ring["height"], ops, inner=False):
                p.box(bx, "#1b1b1b")
            for o in ops:
                col = DOOR_COLORS["locked"] if o.get("lock") else DOOR_COLORS.get(o["kind"], "#ccc")
                p.rect(opening_rect(ring["rect"], side, o, inner=False), col)
        for sp_ in M.SPACES:
            if sp_["id"].startswith("H_") and sp_["level"] == lvl:
                draw_space(p, sp_)
                r = sp_["rect"]
                p.text((r["x0"] + r["x1"]) / 2, (r["z0"] + r["z1"]) / 2 - 1, sp_["ar"], size=15, rtl=True)
                p.text((r["x0"] + r["x1"]) / 2, (r["z0"] + r["z1"]) / 2 + 3.2,
                       f'{r["x1"]-r["x0"]:g}×{r["z1"]-r["z0"]:g}', size=11, fill="#c9bda8")
        if lvl == 0:
            rp = M.RAMPS[0]
            p.rect({"x0": rp["c0"], "x1": rp["c1"], "z0": rp["a1"], "z1": rp["a0"]}, "#6B4F36", stroke="#e0b84a", sw=1.5)
            p.text(-53, 177, "↑ صعود", size=11)
            p.rect(M.GROUND["holes"][2], "#000", stroke="#e0b84a", sw=1.5)
            p.text(-93, 137.5, "باب أرضي", size=11, rtl=True, fill="#ffd27a")
            p.text(-66, 196, "الفناء", size=16, rtl=True, fill="#c9bda8")
            p.text(-30, 152, "بوابة الفناء", size=12, rtl=True, fill="#ffd27a")
            p.text(-104, 196, "بوابة خلفية", size=12, rtl=True, fill="#ffd27a")
        else:
            for hole in M.SLABS[0]["holes"]:
                p.rect(hole, "#000", stroke="#e0b84a", sw=1.5)
            for hole in M.SLABS[1]["holes"]:
                p.rect(hole, "#000", stroke="#e0b84a", sw=1.5)
            p.text(-94, 137.5, "سلم السطح", size=11, rtl=True, fill="#ffd27a")
            n = SPACE["H_NouraRoom"]["rect"]
            p.rect(n, "none", stroke=ZONE[10]["color"], sw=3, dash="8 4")
            p.text(-31, 138, "← النافذة تطل على بوابة الفناء", size=11, rtl=True, fill="#e7c4d8")
        for m in M.PUZZLES:
            x, y, z = m["pos"]
            if m["zone"] in (3, 10) and (lvl == 0) == (y < 13):
                p.circle(x, z, 6, "#f2c94c", "#111", 1)
                p.text(x, z - 2.2, m["id"][:3], size=10, fill="#ffe7a0")
        for m in M.CHECKPOINTS:
            x, y, z = m["pos"]
            if m["zone"] == 3 and (lvl == 0) == (y < 13):
                p.diamond(x, z, 8, "#4caf50")
        panels.append(p)
    head = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w:.0f}" height="{h:.0f}" viewBox="0 0 {w:.0f} {h:.0f}" '
            f'font-family="DejaVu Sans, Noto Sans Arabic, Tahoma, sans-serif"><rect width="100%" height="100%" fill="#0f0d0a"/>'
            f'<text x="{w - pad}" y="36" font-size="24" font-weight="bold" fill="#d64545" text-anchor="start" direction="rtl" '
            f'unicode-bidi="embed">بيت عائلة راكان: المخطط التفصيلي</text>')
    foot = (f'<text x="{pad}" y="{h - 20}" font-size="12" fill="#8f8473">5 px = 1 stud · P03 photo · P04 key · P05 recorder · P06 notebook · '
            f'P07 doll · P08 box · P09 school key · P10 trapdoor · P28 roof box (on the roof, above the guest room)</text>')
    with open(HOUSE_SVG, "w", encoding="utf-8") as f:
        f.write(head + "".join("".join(p.el) for p in panels) + foot + "</svg>")


# ======================================================================= route report
def route_report():
    rows, total = [], 0.0
    pts = M.CRITICAL_PATH
    for i in range(1, len(pts)):
        (n0, a), (n1, b) = pts[i - 1], pts[i]
        d = math.dist(a, b)
        total += d
        rows.append((n0, n1, d))
    ws = M.DESIGN_WALKSPEED
    lines = ["# تقرير المسار الرئيسي (مُولَّد تلقائياً)", "",
             f"سرعة المشي التصميمية: {ws} stud/ث (الافتراضي في Roblox هو 16).", "",
             "| # | من | إلى | المسافة (stud) | زمن المشي (ث) |", "|---|---|---|---|---|"]
    for k, (a, b, d) in enumerate(rows, 1):
        lines.append(f"| {k} | {a} | {b} | {d:.0f} | {d / ws:.1f} |")
    lines += ["", f"**إجمالي المسافة:** {total:.0f} stud ≈ {total * 0.28:.0f} م",
              f"**زمن المشي الصافي:** {total / ws / 60:.1f} دقيقة (دون ألغاز أو مشاهد أو استكشاف).", "",
              "باقي مدة اللعب (30 إلى 35 دقيقة) تأتي من الألغاز والتسجيلات والمشاهد والاستكشاف والمطاردات، "
              "وهي موزعة في جدول المناطق في مستند المرحلة الأولى."]
    with open(ROUTE_OUT, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    return total


def stats():
    n_walls = sum(len(space_walls(s)[0]) for s in M.SPACES)
    return dict(spaces=len(M.SPACES), connections=len(M.CONNECTIONS), openings=len(M.OPENINGS),
                wall_boxes=n_walls, blocks=len(M.BLOCKS), puzzles=len(M.PUZZLES),
                checkpoints=len(M.CHECKPOINTS), monster_points=len(M.MONSTER_POINTS), cinematics=len(M.CINEMATICS))


if __name__ == "__main__":
    validate()
    for w in warnings:
        print("WARN ", w)
    if errors:
        for e in errors:
            print("ERROR", e)
        print(f"\n{len(errors)} validation error(s). Nothing written.")
        sys.exit(1)
    emit_lua()
    draw_svg()
    draw_house()
    dist = route_report()
    print("OK: layout valid.", stats())
    print(f"critical path: {dist:.0f} studs, {dist / M.DESIGN_WALKSPEED / 60:.1f} min walking")
    print("wrote", os.path.relpath(LUA_OUT, ROOT), os.path.relpath(SVG_OUT, ROOT), os.path.relpath(ROUTE_OUT, ROOT))

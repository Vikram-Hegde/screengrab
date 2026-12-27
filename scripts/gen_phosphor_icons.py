#!/usr/bin/env python3
"""Convert Phosphor Icons (regular, 256x256) SVG paths into Blood arrays.

Reads assets/phosphor/*.svg and writes src/icon_data.blood.  Each icon becomes
a flat [f64; N] opcode stream for Canvas fill paths:
    0 x y                         move_to
    1 x y                         line_to
    2 x1 y1 x2 y2 x y             curve_to (cubic)
    3                             close_path

Usage: python3 scripts/gen_phosphor_icons.py
"""
from __future__ import annotations

import math
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets" / "phosphor"
OUT = ROOT / "src" / "icon_data.blood"

# (blood const suffix, svg file stem)
ICONS = [
    ("CURSOR", "cursor"),
    ("ARROW_UP_RIGHT", "arrow-up-right"),
    ("LINE_SEGMENT", "line-segment"),
    ("RECTANGLE", "rectangle"),
    ("CIRCLE", "circle"),
    ("PENCIL_SIMPLE", "pencil-simple"),
    ("HIGHLIGHTER", "highlighter"),
    ("TEXT_T", "text-t"),
    ("NUMBER_CIRCLE_ONE", "number-circle-one"),
    ("CHECKERBOARD", "checkerboard"),
    ("ARROW_U_UP_LEFT", "arrow-u-up-left"),
    ("ARROW_U_UP_RIGHT", "arrow-u-up-right"),
    ("COPY", "copy"),
    ("DOWNLOAD_SIMPLE", "download-simple"),
    ("PUSH_PIN", "push-pin"),
    ("CHECK", "check"),
    ("X", "x"),
]

TOKEN_RE = re.compile(r"[MmZzLlHhVvCcSsQqTtAa]|[-+]?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?")


def tokenize(d: str) -> list[str]:
    return TOKEN_RE.findall(d)


def arc_to_cubics(x1, y1, rx, ry, xrot, large, sweep, x2, y2):
    """SVG endpoint arc -> list of cubic segments ((c1, c2, end), ...)."""
    if rx == 0 or ry == 0:
        return [("L", (x2, y2))]
    rx, ry = abs(rx), abs(ry)
    phi = math.radians(xrot % 360.0)
    cosp, sinp = math.cos(phi), math.sin(phi)
    dx2, dy2 = (x1 - x2) / 2.0, (y1 - y2) / 2.0
    x1p = cosp * dx2 + sinp * dy2
    y1p = -sinp * dx2 + cosp * dy2
    lam = (x1p * x1p) / (rx * rx) + (y1p * y1p) / (ry * ry)
    if lam > 1.0:
        s = math.sqrt(lam)
        rx *= s
        ry *= s
    num = rx * rx * ry * ry - rx * rx * y1p * y1p - ry * ry * x1p * x1p
    den = rx * rx * y1p * y1p + ry * ry * x1p * x1p
    coef = 0.0 if den == 0 else math.sqrt(max(0.0, num / den))
    if large == sweep:
        coef = -coef
    cxp = coef * rx * y1p / ry
    cyp = -coef * ry * x1p / rx
    cx = cosp * cxp - sinp * cyp + (x1 + x2) / 2.0
    cy = sinp * cxp + cosp * cyp + (y1 + y2) / 2.0
    ux, uy = (x1p - cxp) / rx, (y1p - cyp) / ry
    vx, vy = (-x1p - cxp) / rx, (-y1p - cyp) / ry
    a1 = math.atan2(uy, ux)
    da = math.atan2(ux * vy - uy * vx, ux * vx + uy * vy)
    if not sweep and da > 0:
        da -= 2.0 * math.pi
    elif sweep and da < 0:
        da += 2.0 * math.pi
    n = max(1, int(math.ceil(abs(da) / (math.pi / 2.0) - 1e-9)))
    delta = da / n

    def pt(t):
        ex, ey = rx * math.cos(t), ry * math.sin(t)
        return (cx + cosp * ex - sinp * ey, cy + sinp * ex + cosp * ey)

    def deriv(t):
        ex, ey = -rx * math.sin(t), ry * math.cos(t)
        return (cosp * ex - sinp * ey, sinp * ex + cosp * ey)

    segs = []
    for k in range(n):
        t1 = a1 + k * delta
        t2 = t1 + delta
        kk = 4.0 / 3.0 * math.tan(delta / 4.0)
        p1, p2 = pt(t1), pt(t2)
        d1, d2 = deriv(t1), deriv(t2)
        c1 = (p1[0] + kk * d1[0], p1[1] + kk * d1[1])
        c2 = (p2[0] - kk * d2[0], p2[1] - kk * d2[1])
        segs.append(("C", (c1, c2, p2)))
    return segs


def parse_path(d: str) -> list[tuple]:
    """Parse an SVG path into absolute M/L/C/Z tuples."""
    toks = tokenize(d)
    i = 0
    cmd = ""
    cx = cy = sx = sy = 0.0
    last_cubic = None
    last_quad = None
    out: list[tuple] = []
    args_len = {
        "M": 2, "L": 2, "H": 1, "V": 1, "C": 6, "S": 4,
        "Q": 4, "T": 2, "A": 7, "Z": 0,
    }

    while i < len(toks):
        t = toks[i]
        if t.isalpha():
            cmd = t
            i += 1
            if cmd in "Zz":
                out.append(("Z",))
                cx, cy = sx, sy
                last_cubic = last_quad = None
                continue
        rel = cmd.islower()
        up = cmd.upper()
        if up not in args_len:
            raise ValueError(f"unknown command {cmd}")
        need = args_len[up]
        a = [float(x) for x in toks[i:i + need]]
        if len(a) != need:
            raise ValueError(f"truncated {cmd} in {d}")
        i += need

        if up == "M":
            x, y = a
            if rel:
                x += cx
                y += cy
            cx, cy = x, y
            sx, sy = x, y
            out.append(("M", (cx, cy)))
            last_cubic = last_quad = None
            cmd = "l" if rel else "L"
        elif up == "L":
            x, y = a
            if rel:
                x += cx
                y += cy
            cx, cy = x, y
            out.append(("L", (cx, cy)))
            last_cubic = last_quad = None
        elif up == "H":
            x = a[0] + (cx if rel else 0.0)
            cx = x
            out.append(("L", (cx, cy)))
            last_cubic = last_quad = None
        elif up == "V":
            y = a[0] + (cy if rel else 0.0)
            cy = y
            out.append(("L", (cx, cy)))
            last_cubic = last_quad = None
        elif up == "C":
            x1, y1, x2, y2, x, y = a
            if rel:
                x1 += cx; y1 += cy; x2 += cx; y2 += cy; x += cx; y += cy
            out.append(("C", ((x1, y1), (x2, y2), (x, y))))
            last_cubic = (x2, y2)
            last_quad = None
            cx, cy = x, y
        elif up == "S":
            x2, y2, x, y = a
            if rel:
                x2 += cx; y2 += cy; x += cx; y += cy
            if last_cubic is not None:
                x1, y1 = 2 * cx - last_cubic[0], 2 * cy - last_cubic[1]
            else:
                x1, y1 = cx, cy
            out.append(("C", ((x1, y1), (x2, y2), (x, y))))
            last_cubic = (x2, y2)
            last_quad = None
            cx, cy = x, y
        elif up in ("Q", "T"):
            if up == "Q":
                qx, qy, x, y = a
                if rel:
                    qx += cx; qy += cy; x += cx; y += cy
            else:
                x, y = a
                if rel:
                    x += cx; y += cy
                if last_quad is not None:
                    qx, qy = 2 * cx - last_quad[0], 2 * cy - last_quad[1]
                else:
                    qx, qy = cx, cy
            c1 = (cx + 2.0 / 3.0 * (qx - cx), cy + 2.0 / 3.0 * (qy - cy))
            c2 = (x + 2.0 / 3.0 * (qx - x), y + 2.0 / 3.0 * (qy - y))
            out.append(("C", (c1, c2, (x, y))))
            last_quad = (qx, qy)
            last_cubic = None
            cx, cy = x, y
        elif up == "A":
            rx, ry, rot, large, sweep, x, y = a
            if rel:
                x += cx; y += cy
            for seg in arc_to_cubics(cx, cy, rx, ry, rot, int(large), int(sweep), x, y):
                out.append(seg)
            cx, cy = x, y
            last_cubic = last_quad = None
    return out


def svg_path(stem: str) -> str:
    text = (ASSETS / f"{stem}.svg").read_text()
    m = re.search(r'<path[^>]*\sd="([^"]+)"', text)
    if not m:
        raise ValueError(f"no path in {stem}.svg")
    return m.group(1)


def to_ops(cmds: list[tuple]) -> list[float]:
    ops: list[float] = []
    for c in cmds:
        kind = c[0]
        if kind == "M":
            x, y = c[1]
            ops += [0.0, round(x, 2), round(y, 2)]
        elif kind == "L":
            x, y = c[1]
            ops += [1.0, round(x, 2), round(y, 2)]
        elif kind == "C":
            c1, c2, p = c[1]
            ops += [2.0, round(c1[0], 2), round(c1[1], 2),
                    round(c2[0], 2), round(c2[1], 2),
                    round(p[0], 2), round(p[1], 2)]
        elif kind == "Z":
            ops += [3.0]
    return ops


def fmt_num(v: float) -> str:
    text = f"{v:.2f}".rstrip("0").rstrip(".")
    if "." not in text:
        text += ".0"
    return text


def emit_array(name: str, ops: list[float]) -> str:
    lines = [f"pub const ICON_{name}: [f64; {len(ops)}] = ["]
    per_line = 12
    for k in range(0, len(ops), per_line):
        chunk = ", ".join(fmt_num(v) for v in ops[k:k + per_line])
        lines.append(f"    {chunk},")
    lines.append("]")
    return "\n".join(lines)


def main() -> None:
    header = [
        "/// Phosphor Icons (regular weight, 256x256 viewBox) as flattened Cairo path opcodes.",
        "/// Generated by scripts/gen_phosphor_icons.py from assets/phosphor/*.svg.",
        "/// Source: https://phosphoricons.com, MIT License (see assets/phosphor/LICENSE).",
        "/// Opcodes: 0 x y = move_to, 1 x y = line_to, 2 x1 y1 x2 y2 x y = curve_to, 3 = close_path.",
        "namespace screengrab",
        "",
    ]
    parts = header
    total = 0
    for const_name, stem in ICONS:
        cmds = parse_path(svg_path(stem))
        ops = to_ops(cmds)
        total += len(ops)
        parts.append(emit_array(const_name, ops))
        parts.append("")
    OUT.write_text("\n".join(parts))
    print(f"wrote {OUT.relative_to(ROOT)}: {len(ICONS)} icons, {total} opcode values")


if __name__ == "__main__":
    main()

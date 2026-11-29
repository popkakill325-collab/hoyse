#!/usr/bin/env python3
"""Reference implementation of the Neon City -> Godot generator (road graph, cells, building planner).

Every function here has a 1:1 GDScript twin in NeonCityGodot/scripts/{road_graph,cell_rng,lot_planner}.gd.
Integer hashing / RNG use explicit 32-bit masking so that both languages produce identical streams.
"""
import json, math, sys, os

MASK = 0xFFFFFFFF
WORLD_SEED = 481516
STEP = 120.0           # road step, m (unchanged vs existing project)
CHUNK_CELLS = 4        # cells per chunk side (480 / 120)
CHUNK_SIZE = 480.0
JITTER = 14.0          # +-7 m, original: +-25 units * 0.28 m/unit
HW_HIGHWAY = 8.5       # half widths, unchanged vs existing project (17.0 / 12.5 m roads)
HW_STREET = 6.25
SIDEWALK = 2.0
SETBACK = 2.0
GAP = 1.5              # min gap between neighbouring buildings along a street
ALLEY = 4.0            # gap between building rings inside a block
MIN_SCALE_FRAC = 0.8   # a model may be shrunk to 80 % of its authored height, never more
SALT_X, SALT_Z, SALT_CELL = 11, 23, 37


def mix(h):
    h &= MASK
    h = ((h ^ (h >> 13)) * 1274126177) & MASK
    return (h ^ (h >> 16)) & MASK


def hash_i(a, b, salt):
    h = (((a & MASK) * 374761393) & MASK) ^ (((b & MASK) * 668265263) & MASK) ^ (((salt + WORLD_SEED) & MASK) * 2246822519 & MASK)
    return mix(h)


def hash_f(a, b, salt):
    return hash_i(a, b, salt) / 4294967296.0


class Rng:
    """mulberry32, same as the rng() of the original HTML."""

    def __init__(self, seed):
        self.a = seed & MASK

    def randf(self):
        self.a = (self.a + 0x6D2B79F5) & MASK
        t = self.a
        t = ((t ^ (t >> 15)) * (1 | t)) & MASK
        t = ((t + (((t ^ (t >> 7)) * (61 | t)) & MASK)) & MASK) ^ t
        return ((t ^ (t >> 14)) & MASK) / 4294967296.0


# ---------------------------------------------------------------- road graph
def jt(k, salt):
    return (hash_f(k, 77, salt) - 0.5) * JITTER if (k & 1) else 0.0


def line_x(k): return k * STEP + jt(k, SALT_X)
def line_z(k): return k * STEP + jt(k, SALT_Z)
def is_highway(k): return (k + 2) % 4 == 0
def half_width(k): return HW_HIGHWAY if is_highway(k) else HW_STREET


def cell_chunk(k): return (k + 2) // 4  # python floor division == floori


def chunk_cells(c):
    return range(4 * c - 2, 4 * c + 2)


def cell_rect(kx, kz):
    """Buildable inner rectangle (x0, z0, x1, z1): between road edges minus sidewalk and setback."""
    m = SIDEWALK + SETBACK
    return (line_x(kx) + half_width(kx) + m, line_z(kz) + half_width(kz) + m,
            line_x(kx + 1) - half_width(kx + 1) - m, line_z(kz + 1) - half_width(kz + 1) - m)


def chunk_graph(cx, cz):
    """Explicit graph owned by chunk: nodes (kx,kz)->(x,z,hx,hz) and edges. Each node/edge is owned by exactly one chunk."""
    nodes, edges = {}, []
    for kx in chunk_cells(cx):
        for kz in chunk_cells(cz):
            nodes[(kx, kz)] = (line_x(kx), line_z(kz), half_width(kx), half_width(kz))
            edges.append({'a': (kx, kz), 'b': (kx + 1, kz), 'axis': 'x', 'half_width': half_width(kz)})  # runs along x on line kz
            edges.append({'a': (kx, kz), 'b': (kx, kz + 1), 'axis': 'z', 'half_width': half_width(kx)})
    return nodes, edges


# ---------------------------------------------------------------- planner
def load_catalog(path):
    return json.load(open(path))


def dims(m):
    sx, sy, sz = m['size']
    return (sz, sx) if m['facade_quarters'] & 1 else (sx, sz)


def height_term(m, bias):
    return math.pow(m['target_h'] / 20.0, bias)


def pack_strip(length, max_depth, pool, cat, dist, rng, used):
    models, dp = cat['models'], cat['districts'][dist]
    items, remaining, depth = [], length, 0.0
    while True:
        cands = []
        avail = remaining - (GAP if items else 0.0)
        for f in pool:
            m = models[f]
            fw0, dp0 = dims(m)
            s0 = m['target_h'] / m['size'][1]
            smax = min(s0, max_depth / dp0, avail / fw0)
            if smax < s0 * MIN_SCALE_FRAC:
                continue
            fit = smax / s0
            w = dp['cat_w'].get(m['category'], 1.0) * height_term(m, dp['height_bias']) * fit * fit * math.pow(0.5, used.get(f, 0))
            cands.append((f, smax, fw0 * smax, dp0 * smax, w))
        if not cands:
            break
        total = sum(c[4] for c in cands)
        r = rng.randf() * total
        pick = cands[-1]
        for c in cands:
            r -= c[4]
            if r <= 0.0:
                pick = c
                break
        items.append(pick)
        used[pick[0]] = used.get(pick[0], 0) + 1
        remaining -= pick[2] + (GAP if len(items) > 1 else 0.0)
        depth = max(depth, pick[3])
    return items, remaining, depth


def place_strip(items, slack, length, side, x0, z0, x1, z1, models, level, out):
    n = len(items)
    if n == 0:
        return
    e = slack / (n + 1)
    pos = e
    for (f, s, fw, dpt, _w) in items:
        m = models[f]
        if side == 'N':
            cx, cz, yaw = x0 + pos + fw / 2, z0 + dpt / 2, 0.0
            rect = (cx - fw / 2, cz - dpt / 2, fw, dpt)
        elif side == 'S':
            cx, cz, yaw = x0 + pos + fw / 2, z1 - dpt / 2, math.pi
            rect = (cx - fw / 2, cz - dpt / 2, fw, dpt)
        elif side == 'W':
            cx, cz, yaw = x0 + dpt / 2, z0 + pos + fw / 2, math.pi / 2
            rect = (cx - dpt / 2, cz - fw / 2, dpt, fw)
        else:
            cx, cz, yaw = x1 - dpt / 2, z0 + pos + fw / 2, -math.pi / 2
            rect = (cx - dpt / 2, cz - fw / 2, dpt, fw)
        out.append({'file': f, 'cx': cx, 'cz': cz, 'yaw': yaw + m['facade_quarters'] * math.pi / 2, 'scale': s,
                    'rect': rect, 'level': level, 'side': side, 'height': m['size'][1] * s})
        pos += fw + GAP + e


def fill(x0, z0, x1, z1, level, pool, cat, dist, rng, used, out):
    if level >= cat['districts'][dist]['levels']:
        return
    w, h = x1 - x0, z1 - z0
    if min(w, h) < 6.0:
        return
    models = cat['models']
    # North and south strips: frontage runs along X.
    iN, remN, dN = pack_strip(w, h * 0.5, pool, cat, dist, rng, used)
    iS, remS, dS = pack_strip(w, max(0.0, h - dN - (GAP if dN > 0 else 0.0)), pool, cat, dist, rng, used)
    place_strip(iN, remN, w, 'N', x0, z0, x1, z1, models, level, out)
    place_strip(iS, remS, w, 'S', x0, z0, x1, z1, models, level, out)
    # West and east strips: frontage runs along Z between the north/south strips.
    zs = z0 + dN + (GAP if dN > 0 else 0.0)
    ze = z1 - dS - (GAP if dS > 0 else 0.0)
    lz = ze - zs
    dW = dE = 0.0
    if lz >= 6.0:
        iW, remW, dW = pack_strip(lz, (w - GAP) * 0.5, pool, cat, dist, rng, used)
        iE, remE, dE = pack_strip(lz, max(0.0, w - dW - (GAP if dW > 0 else 0.0)), pool, cat, dist, rng, used)
        place_strip(iW, remW, lz, 'W', x0, zs, x1, ze, models, level, out)
        place_strip(iE, remE, lz, 'E', x0, zs, x1, ze, models, level, out)
    fill(x0 + (dW + ALLEY if dW > 0 else 0.0), z0 + (dN + ALLEY if dN > 0 else 0.0),
         x1 - (dE + ALLEY if dE > 0 else 0.0), z1 - (dS + ALLEY if dS > 0 else 0.0),
         level + 1, pool, cat, dist, rng, used, out)


def plan_cell(kx, kz, dist, cat):
    rng = Rng(hash_i(kx, kz, SALT_CELL))
    x0, z0, x1, z1 = cell_rect(kx, kz)
    out = []
    fill(x0, z0, x1, z1, 0, cat['pools'][dist], cat, dist, rng, {}, out)
    return out


# ---------------------------------------------------------------- checks
def rect_overlap(a, b, eps=1e-6):
    return a[0] < b[0] + b[2] - eps and b[0] < a[0] + a[2] - eps and a[1] < b[1] + b[3] - eps and b[1] < a[1] + a[3] - eps


def largest_empty_square(cell, plans, margin=0.0):
    x0, z0, x1, z1 = cell
    n_x, n_z = int(x1 - x0), int(z1 - z0)
    if n_x < 1 or n_z < 1:
        return 0
    occ = [[False] * n_x for _ in range(n_z)]
    for p in plans:
        rx, rz, rw, rd = p['rect']
        for j in range(max(0, int(rz - margin - z0)), min(n_z, int(math.ceil(rz + rd + margin - z0)))):
            for i in range(max(0, int(rx - margin - x0)), min(n_x, int(math.ceil(rx + rw + margin - x0)))):
                occ[j][i] = True
    best, prev = 0, [0] * n_x
    for j in range(n_z):
        cur = [0] * n_x
        for i in range(n_x):
            if not occ[j][i]:
                cur[i] = 1 + (min(prev[i], cur[i - 1], prev[i - 1]) if i > 0 and j > 0 else 0)
                best = max(best, cur[i])
        prev = cur
    return best


def stand_in_district(kx, kz):
    names = ['Old Town', 'Residential', 'Apartments', 'Commercial', 'Downtown', 'Shrine', 'Onsen', 'Mixed']
    return names[hash_i(kx // 2, kz // 2, 99) % 8]


if __name__ == '__main__':
    cat = load_catalog(sys.argv[1])
    print('ok', len(cat['models']))

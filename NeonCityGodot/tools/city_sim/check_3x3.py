import math, collections
from city_sim import *
cat = load_catalog('../../data/city_catalog.json')

def plans_for_chunks(cxs, czs):
    out = []
    for cx in cxs:
        for cz in czs:
            for kx in chunk_cells(cx):
                for kz in chunk_cells(cz):
                    d = stand_in_district(kx, kz)
                    for p in plan_cell(kx, kz, d, cat):
                        p['cell'] = (kx, kz); p['dist'] = d; p['chunk'] = (cx, cz)
                        out.append(p)
    return out

P = plans_for_chunks([-1, 0, 1], [-1, 0, 1])           # 3x3 chunks around the origin
print('3x3 chunks: %d cells, %d buildings' % (144, len(P)))

# overlaps (grid-hashed)
grid = collections.defaultdict(list)
for i, p in enumerate(P):
    x, z, w, d = p['rect']
    for gx in range(int(x // 20), int((x + w) // 20) + 1):
        for gz in range(int(z // 20), int((z + d) // 20) + 1):
            grid[(gx, gz)].append(i)
ov = set()
for lst in grid.values():
    for a in range(len(lst)):
        for b in range(a + 1, len(lst)):
            if rect_overlap(P[lst[a]]['rect'], P[lst[b]]['rect']): ov.add((lst[a], lst[b]))
print('AABB overlaps between buildings:', len(ov))

# containment in cell, clearance to every road strip
viol_cell = viol_road = 0; min_clear = 1e9
for p in P:
    kx, kz = p['cell']; x0, z0, x1, z1 = cell_rect(kx, kz)
    x, z, w, d = p['rect']
    if x < x0 - 1e-6 or z < z0 - 1e-6 or x + w > x1 + 1e-6 or z + d > z1 + 1e-6: viol_cell += 1
    for k in range(kx - 1, kx + 3):
        lx, hw = line_x(k), half_width(k)
        gap = max(x - (lx + hw), (lx - hw) - (x + w)); min_clear = min(min_clear, gap)
        if gap < SIDEWALK + SETBACK - 1e-6: viol_road += 1
    for k in range(kz - 1, kz + 3):
        lz, hw = line_z(k), half_width(k)
        gap = max(z - (lz + hw), (lz - hw) - (z + d)); min_clear = min(min_clear, gap)
        if gap < SIDEWALK + SETBACK - 1e-6: viol_road += 1
print('outside cell:', viol_cell, '| road clearance violations:', viol_road, '| min clearance to any road edge: %.2f m' % min_clear)

# facade: level-0 buildings must face the nearest block edge (= the street)
bad = 0; n0 = 0
for p in P:
    if p['level'] != 0: continue
    n0 += 1
    kx, kz = p['cell']; x0, z0, x1, z1 = cell_rect(kx, kz)
    x, z, w, d = p['rect']
    fx, fz = -math.sin(p['yaw']), -math.cos(p['yaw'])      # Basis(UP,yaw) * (0,0,-1)
    gaps = {(0, -1): z - z0, (0, 1): z1 - (z + d), (-1, 0): x - x0, (1, 0): x1 - (x + w)}
    # nearest edge by gap; ties resolved by frontage: any edge with gap<=1e-6 is acceptable
    face = (round(fx), round(fz))
    if gaps[face] > 1e-3 and gaps[face] > min(gaps.values()) + 1e-3: bad += 1
print('level-0 buildings: %d, facade not toward nearest street edge: %d' % (n0, bad))

# determinism + order independence
A = plan_cell(5, -3, 'Mixed', cat); B = plan_cell(5, -3, 'Mixed', cat)
print('deterministic re-generation:', A == B)
# chunk-boundary: neighbouring chunks agree on the shared border line (same function), and no building crosses it
cross = 0
for p in P:
    x, z, w, d = p['rect']
    for c in range(-2, 3):
        b = c * CHUNK_SIZE - CHUNK_SIZE / 2          # chunk node is centred on cx*480 -> borders at cx*480 +- 240
        if x < b < x + w or z < b < z + d: cross += 1
print('buildings crossing a chunk border:', cross)

# draw-call estimate per chunk: ground 1 + roads/sidewalks/markings 3 + one MultiMesh per distinct model
per_chunk = collections.defaultdict(set)
for p in P: per_chunk[p['chunk']].add(p['file'])
est = [4 + len(v) for v in per_chunk.values()]
print('distinct models per chunk: min %d avg %.1f max %d -> est. draw calls/chunk (no shadows) %d..%d, 3x3 total ~%d' %
      (min(len(v) for v in per_chunk.values()), sum(len(v) for v in per_chunk.values()) / 9, max(len(v) for v in per_chunk.values()), min(est), max(est), sum(est)))
cnt = collections.Counter(p['file'] for p in P)
print('top models:', cnt.most_common(4), '| models used:', len(cnt), '/ 51')

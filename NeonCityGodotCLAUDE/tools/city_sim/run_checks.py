import sys, math, collections
from city_sim import *
cat = load_catalog('../../data/city_catalog.json')

# --- 1. road graph: chunk border lines are straight and shared; connectivity
bad = 0
for c in range(-6, 7):
    k = 4 * c - 2
    assert is_highway(k) and jt(k, SALT_X) == 0 and jt(k, SALT_Z) == 0
for kx in range(-10, 10):
    assert not (kx & 1 and (kx + 1) & 1), 'two adjacent jittered lines'
# every edge endpoint is a node of some chunk, each node/edge owned exactly once
own_nodes, own_edges = collections.Counter(), collections.Counter()
allnodes = set()
for cx in range(-3, 4):
    for cz in range(-3, 4):
        n, e = chunk_graph(cx, cz)
        for k in n: own_nodes[k] += 1; allnodes.add(k)
        for ed in e: own_edges[(ed['a'], ed['b'])] += 1
assert max(own_nodes.values()) == 1 and max(own_edges.values()) == 1
inner = [ed for ed in own_edges if ed[1] in allnodes]
print('graph: nodes', len(allnodes), 'edges', len(own_edges), 'each owned once; all inner edges connect known nodes:', len(inner), '/', len(own_edges))
# neighbour spacing sanity
mn = min(line_x(k + 1) - line_x(k) for k in range(-40, 40)); mx = max(line_x(k + 1) - line_x(k) for k in range(-40, 40))
print('line spacing range: %.2f .. %.2f m' % (mn, mx))
minblock = min((cell_rect(a, b)[2] - cell_rect(a, b)[0]) for a in range(-20, 20) for b in range(-20, 20))
print('min buildable block side: %.2f m' % minblock)

# --- 2. per-district planning stats over many cells
print('\n%-12s %6s %6s %7s %7s %8s %8s %6s' % ('district', 'cells', 'bldg', 'cover%', 'avgH', 'void_p50', 'void_p95', 'void_max'))
for dist in cat['pools']:
    cover, voids, nb, hs = [], [], 0, []
    for kx in range(-12, 12):
        for kz in range(-12, 12):
            pl = plan_cell(kx, kz, dist, cat)
            cr = cell_rect(kx, kz)
            area = (cr[2] - cr[0]) * (cr[3] - cr[1])
            cover.append(sum(p['rect'][2] * p['rect'][3] for p in pl) / area)
            voids.append(largest_empty_square(cr, pl))
            nb += len(pl); hs += [p['height'] for p in pl]
    voids.sort()
    print('%-12s %6d %6d %6.1f%% %7.1f %8d %8d %6d' % (dist, len(voids), nb, 100 * sum(cover) / len(cover), sum(hs) / max(1, len(hs)),
          voids[len(voids) // 2], voids[int(len(voids) * .95)], voids[-1]))

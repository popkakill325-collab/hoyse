"""Generate NeonCityGodot/data/city_catalog.json from the GLB index + existing district pools in city_streamer.gd."""
import json, re, sys
import os
HERE = os.path.dirname(os.path.abspath(__file__))
GD = os.path.join(HERE, '../../scripts/city_streamer.gd')
OUT = os.path.join(HERE, '../../data/city_catalog.json')
idx = {x['file']: x for x in json.load(open(os.path.join(HERE, 'glb_index.json'))) if x['group'] == 'buildings'}
gd = open(GD).read()

B = dict(re.findall(r'"(\w+)": "res://assets/buildings/([\w]+\.glb)"', gd.split('const BUILDING_PROFILES')[0]))
prof = {m.group(1): float(m.group(2)) for m in re.finditer(r'"([\w]+\.glb)": \{"target_height": ([\d.]+)\}', gd)}

body = gd.split('match district:')[2] if gd.count('match district:') > 2 else None
# the pool match is inside _pick_building: take text between its 'match district:' and 'var candidates'
pools = {}
if os.path.exists(OUT):
    pools = json.load(open(OUT))['pools']
    pick = ''
else:
    pick = gd.split('func _pick_building')[1].split('var candidates')[0]
for m in re.finditer(r'\t\t(?:"([\w ]+)"|_):\n\t\t\tpool = \[(.*?)\n\t\t\t\]', pick, re.S):
    name = m.group(1) or 'Mixed'
    keys = re.findall(r'BUILDINGS\["(\w+)"\]', m.group(2))
    files = []
    for k in keys:
        if B[k] not in files: files.append(B[k])
    pools[name] = files
# the default branch "_" is the Mixed pool; explicit "Mixed" does not exist in pick -> handled above

def category(f):
    if f.startswith('tb_house'): return 'house'
    if f.startswith('tb_wooden_apartment'): return 'lowrise_apt'
    if f.startswith(('tb_danchi', 'tb_mansion')): return 'apartment'
    if f.startswith(('tb_office', 'tb_tenant', 'tb_pencil')): return 'office'
    if f.startswith('tb_tower'): return 'tower'
    if f.startswith(('tb_kanban', 'tb_shop_house', 'ramen', 'izakaya')): return 'shop'
    if f.startswith(('machiya', 'japanese_house', 'guest_cottage', 'tea_house', 'storehouse')): return 'traditional'
    if f.startswith(('shrine', 'pagoda', 'castle', 'watchtower')): return 'landmark'
    if f.startswith(('bathhouse', 'ryokan')): return 'onsen'
    if f.startswith('tb_parking'): return 'parking'
    if f.startswith('tb_warehouse'): return 'industrial'
    return 'other'

# Facade: quarter-turns (90 deg, counter-clockwise about +Y) to add to the nominal "front faces -Z" assumption.
# Default 0 for every model; edit here after checking the assets in the editor.
FACADE_QUARTERS = {}

models = {}
for f, x in idx.items():
    sx, sy, sz = x['size_xyz']
    models[f] = {
        'size': [sx, sy, sz], 'center': x['center_xz'], 'base_y': x['base_y'],
        'target_h': prof[f], 'category': category(f), 'facade_quarters': FACADE_QUARTERS.get(f, 0),
    }

districts = {
  'Old Town':   {'levels': 4, 'height_bias': -0.2, 'cat_w': {'traditional': 3, 'shop': 1.5, 'house': 1}},
  'Residential':{'levels': 4, 'height_bias': -0.2, 'cat_w': {'house': 3, 'lowrise_apt': 2, 'traditional': 1.5}},
  'Apartments': {'levels': 5, 'height_bias': 0.3,  'cat_w': {'apartment': 3, 'lowrise_apt': 1.5}},
  'Commercial': {'levels': 4, 'height_bias': 0.4,  'cat_w': {'shop': 3, 'office': 2, 'industrial': 0.7, 'parking': 0.5}},
  'Downtown':   {'levels': 3, 'height_bias': 1.0,  'cat_w': {'office': 2, 'apartment': 1.5, 'tower': 0.6, 'parking': 0.3}},
  'Shrine':     {'levels': 3, 'height_bias': 0.0,  'cat_w': {'landmark': 1.5, 'traditional': 2}},
  'Onsen':      {'levels': 3, 'height_bias': 0.0,  'cat_w': {'onsen': 2.5, 'traditional': 1.5}},
  'Mixed':      {'levels': 4, 'height_bias': 0.0,  'cat_w': {}},
}
assert set(pools) == set(districts), (set(pools), set(districts))
for d, fl in pools.items():
    for f in fl: assert f in models, f
cat = {'version': 1, 'models': models, 'pools': pools, 'districts': districts}
import os
os.makedirs(os.path.dirname(OUT), exist_ok=True)
json.dump(cat, open(OUT, 'w'), indent=1)
print({d: len(v) for d, v in pools.items()}, len(models), 'models')

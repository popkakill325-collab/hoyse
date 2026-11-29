#!/usr/bin/env python3
"""Index GLB models: AABB in root space (glTF Y-up, same as Godot), size, base footprint,
pivot offset and a heuristic for the facade direction.

Facade heuristic (weak signal, NOT ground truth): for each of the 4 horizontal sides
count vertices inside the outer 8% slab. A facade with entrances/awnings/signs usually
carries more protruding detail. Reported as vertex share per side; the project assumes -Z.
"""
import json, struct, sys, os, glob
import numpy as np

COMP = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NCOMP = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def load_glb(path):
    with open(path, "rb") as f:
        data = f.read()
    magic, ver, length = struct.unpack_from("<III", data, 0)
    assert magic == 0x46546C67, "not a GLB"
    off = 12
    js, bin_ = None, b""
    while off < length:
        clen, ctype = struct.unpack_from("<II", data, off)
        chunk = data[off + 8: off + 8 + clen]
        if ctype == 0x4E4F534A:
            js = json.loads(chunk)
        elif ctype == 0x004E4942:
            bin_ = chunk
        off += 8 + clen
    return js, bin_


def accessor_array(js, bin_, idx):
    acc = js["accessors"][idx]
    bv = js["bufferViews"][acc["bufferView"]]
    n = NCOMP[acc["type"]]
    dt = np.dtype(COMP[acc["componentType"]])
    stride = bv.get("byteStride", n * dt.itemsize)
    base = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    count = acc["count"]
    out = np.empty((count, n), dtype=dt)
    if stride == n * dt.itemsize:
        out[:] = np.frombuffer(bin_, dtype=dt, count=count * n, offset=base).reshape(count, n)
    else:
        for i in range(count):
            out[i] = np.frombuffer(bin_, dtype=dt, count=n, offset=base + i * stride)
    if acc.get("normalized"):
        out = out.astype(np.float32) / np.iinfo(dt).max
    return out.astype(np.float64)


def node_matrix(node):
    if "matrix" in node:
        return np.array(node["matrix"], dtype=np.float64).reshape(4, 4).T  # column-major
    t = np.array(node.get("translation", [0, 0, 0]), dtype=np.float64)
    q = node.get("rotation", [0, 0, 0, 1])
    s = np.array(node.get("scale", [1, 1, 1]), dtype=np.float64)
    x, y, z, w = q
    R = np.array([
        [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
        [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
        [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)],
    ])
    M = np.eye(4)
    M[:3, :3] = R * s
    M[:3, 3] = t
    return M


def collect_vertices(js, bin_):
    scene = js["scenes"][js.get("scene", 0)]
    verts = []
    tris = 0

    def walk(ni, parent):
        nonlocal tris
        node = js["nodes"][ni]
        M = parent @ node_matrix(node)
        if "mesh" in node:
            for prim in js["meshes"][node["mesh"]]["primitives"]:
                if "POSITION" not in prim["attributes"]:
                    continue
                p = accessor_array(js, bin_, prim["attributes"]["POSITION"])
                h = np.hstack([p, np.ones((len(p), 1))])
                verts.append((h @ M.T)[:, :3])
                if "indices" in prim:
                    tris += js["accessors"][prim["indices"]]["count"] // 3
                else:
                    tris += len(p) // 3
        for c in node.get("children", []):
            walk(c, M)

    for r in scene["nodes"]:
        walk(r, np.eye(4))
    return (np.vstack(verts) if verts else np.zeros((0, 3))), tris


def index_model(path):
    js, bin_ = load_glb(path)
    v, tris = collect_vertices(js, bin_)
    if len(v) == 0:
        return None
    mn, mx = v.min(0), v.max(0)
    size = mx - mn
    # outer-slab vertex share per side (heuristic facade signal)
    slab = 0.08
    sides = {}
    sides["+X"] = float((v[:, 0] > mx[0] - slab * size[0]).mean())
    sides["-X"] = float((v[:, 0] < mn[0] + slab * size[0]).mean())
    sides["+Z"] = float((v[:, 2] > mx[2] - slab * size[2]).mean())
    sides["-Z"] = float((v[:, 2] < mn[2] + slab * size[2]).mean())
    best = max(sides, key=sides.get)
    return {
        "file": os.path.basename(path),
        "aabb_min": [round(float(x), 3) for x in mn],
        "aabb_max": [round(float(x), 3) for x in mx],
        "size_xyz": [round(float(x), 3) for x in size],
        "footprint_xz": [round(float(size[0]), 3), round(float(size[2]), 3)],
        "footprint_area": round(float(size[0] * size[2]), 2),
        "center_xz": [round(float((mn[0] + mx[0]) / 2), 3), round(float((mn[2] + mx[2]) / 2), 3)],
        "base_y": round(float(mn[1]), 3),
        "verts": int(len(v)),
        "tris": int(tris),
        "facade_side_vertex_share": {k: round(s, 4) for k, s in sides.items()},
        "facade_heuristic_best": best,
    }


if __name__ == "__main__":
    root = sys.argv[1]
    out = []
    for sub in ("buildings", "props"):
        for p in sorted(glob.glob(os.path.join(root, sub, "*.glb"))):
            try:
                r = index_model(p)
            except Exception as e:  # keep going, report the failure
                r = {"file": os.path.basename(p), "error": repr(e)}
            if r:
                r["group"] = sub
                out.append(r)
    with open(sys.argv[2], "w") as f:
        json.dump(out, f, indent=1)
    print(len(out), "models indexed")

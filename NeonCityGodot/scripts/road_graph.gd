extends RefCounted
## Coordinate-deterministic road network (port of lnX/lnY/rwI/isHw of the original Neon City).
##
## Road lines are indexed by integers k. Line k sits at k * STEP, odd lines are shifted by a
## hash-derived jitter, even lines are straight. A chunk covers lines 4c-2 .. 4c+2, so its
## border lines (4c-2 and 4c+2) are always even = straight and shared with the neighbour
## chunk: matching borders by construction, no per-chunk randomness.
##
## Explicit graph: node (kx, kz) is the intersection of x-line kx and z-line kz; edge
## (kx, kz)->(kx+1, kz) runs along X on z-line kz, edge (kx, kz)->(kx, kz+1) runs along Z.
## Every node and edge is owned by exactly one chunk (the one whose range contains kx, kz).

const MASK := 0xFFFFFFFF
const WORLD_SEED := 481516
const STEP := 120.0
const CHUNK_CELLS := 4
const CHUNK_SIZE := 480.0
const JITTER := 14.0
const HW_HIGHWAY := 8.5
const HW_STREET := 6.25
const SIDEWALK := 2.0
const SETBACK := 2.0
const SALT_X := 11
const SALT_Z := 23
const SALT_CELL := 37


static func _mix(h_in: int) -> int:
	var h := h_in & MASK
	h = ((h ^ (h >> 13)) * 1274126177) & MASK
	return (h ^ (h >> 16)) & MASK


static func hash_i(a: int, b: int, salt: int) -> int:
	var h := ((((a & MASK) * 374761393) & MASK)
		^ (((b & MASK) * 668265263) & MASK)
		^ ((((salt + WORLD_SEED) & MASK) * 2246822519) & MASK))
	return _mix(h)


static func hash_f(a: int, b: int, salt: int) -> float:
	return float(hash_i(a, b, salt)) / 4294967296.0


static func _jt(k: int, salt: int) -> float:
	if (k & 1) == 1:
		return (hash_f(k, 77, salt) - 0.5) * JITTER
	return 0.0


static func line_x(k: int) -> float:
	return float(k) * STEP + _jt(k, SALT_X)


static func line_z(k: int) -> float:
	return float(k) * STEP + _jt(k, SALT_Z)


static func is_highway(k: int) -> bool:
	return posmod(k + 2, 4) == 0


static func half_width(k: int) -> float:
	return HW_HIGHWAY if is_highway(k) else HW_STREET


## Chunk index that owns cell/line index k (chunk nodes are centred on c * CHUNK_SIZE).
static func cell_chunk(k: int) -> int:
	return floori(float(k + 2) / 4.0)


static func first_line(chunk: int) -> int:
	return 4 * chunk - 2


## Buildable rectangle of cell (kx, kz) as Rect2 (x = world X, y = world Z):
## between the road edges minus sidewalk and setback.
static func cell_rect(kx: int, kz: int) -> Rect2:
	var m := SIDEWALK + SETBACK
	var x0 := line_x(kx) + half_width(kx) + m
	var z0 := line_z(kz) + half_width(kz) + m
	var x1 := line_x(kx + 1) - half_width(kx + 1) - m
	var z1 := line_z(kz + 1) - half_width(kz + 1) - m
	return Rect2(x0, z0, x1 - x0, z1 - z0)

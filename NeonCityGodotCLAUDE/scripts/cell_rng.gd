extends RefCounted
## Deterministic RNG (mulberry32, the generator used by the original Neon City HTML).
## Integer arithmetic is masked to 32 bits so the stream is identical on every platform
## and identical to sim/city_sim.py.

const MASK := 0xFFFFFFFF

var _a: int = 0


func _init(seed_value: int = 0) -> void:
	_a = seed_value & MASK


func randf() -> float:
	_a = (_a + 0x6D2B79F5) & MASK
	var t := _a
	t = ((t ^ (t >> 15)) * (1 | t)) & MASK
	t = ((t + (((t ^ (t >> 7)) * (61 | t)) & MASK)) & MASK) ^ t
	return float((t ^ (t >> 14)) & MASK) / 4294967296.0

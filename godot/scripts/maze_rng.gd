class_name MazeRng
extends RefCounted
## The maze's own random numbers (plans/14 §2.2): Park–Miller "minimal standard", the C++ standard's std::minstd_rand
## (state × 48271 mod 2^31 − 1). Godot calls RandomNumberGenerator's algorithm an implementation detail, and a season's
## floors must be the same maze on every platform, after every engine update, all season. Pure integer math: the state
## stays in 1 .. 2^31 − 2, so the largest product (2147483646 × 48271) is under 2^47, exact in GDScript ints and in
## JavaScript doubles alike.

const MODULUS := 2147483647
const MULTIPLIER := 48271

## 1 .. MODULUS - 1; 0 would stick at 0 for ever.
var state := 1


## Any seed lands in range first: 0, a negative number, or a raw 32-bit FNV value up to 4294967295.
func _init(seed_value: int = 0) -> void:
	state = posmod(seed_value, MODULUS - 1) + 1


func next() -> int:
	state = state * MULTIPLIER % MODULUS
	return state


## `from` .. `to`, both included. The modulo's bias is under one in 2^20 for a maze's handful of choices.
func randi_range(from: int, to: int) -> int:
	return from + next() % (to - from + 1)


## 0 .. 1, 1 excluded.
func randf() -> float:
	return float(next() - 1) / float(MODULUS - 1)

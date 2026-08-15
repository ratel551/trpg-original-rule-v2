class_name V3RandomSource
extends RefCounted

var _rng := RandomNumberGenerator.new()
var _scripted: Array[int] = []

func _init(seed_value: int = 1, scripted_rolls: Array[int] = []) -> void:
	_rng.seed = seed_value
	_scripted = scripted_rolls.duplicate()

func d100() -> int:
	if not _scripted.is_empty():
		return clampi(_scripted.pop_front(), 1, 100)
	return _rng.randi_range(1, 100)

func range_int(minimum: int, maximum: int) -> int:
	if not _scripted.is_empty():
		return clampi(_scripted.pop_front(), minimum, maximum)
	return _rng.randi_range(minimum, maximum)

func snapshot_state() -> int:
	return _rng.state

func restore_state(value: int) -> void:
	_rng.state = value

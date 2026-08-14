class_name OriginalRandomSource
extends RefCounted

var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = 0) -> void:
	if seed_value == 0:
		_rng.randomize()
	else:
		_rng.seed = seed_value


func sample_1_to_100() -> int:
	return _rng.randi_range(1, 100)

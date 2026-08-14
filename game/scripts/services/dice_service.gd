class_name DiceService
extends RefCounted

const CRITICAL := "critical"
const SPECIAL := "special"
const SUCCESS := "success"
const FAILURE := "failure"
const FUMBLE := "fumble"

var _rng := RandomNumberGenerator.new()
var _forced_rolls: Array[int] = []
var _roll_counter: int = 0

func _init(seed_value: int = 0) -> void:
	if seed_value == 0:
		_rng.randomize()
	else:
		_rng.seed = seed_value

func force_next_roll(value: int) -> void:
	_forced_rolls.append(clampi(value, 1, 100))

func roll_die(sides: int) -> int:
	if sides == 100 and not _forced_rolls.is_empty():
		return _forced_rolls.pop_front()
	return _rng.randi_range(1, sides)

func roll_sum(count: int, sides: int) -> int:
	var total := 0
	for index in count:
		total += roll_die(sides)
	return total

func roll_expression(expression: Variant) -> int:
	if expression is int or expression is float:
		return maxi(0, int(expression))
	var text := str(expression).strip_edges().to_lower()
	if text.is_valid_int():
		return maxi(0, int(text))
	var regex := RegEx.new()
	regex.compile("^(\\d+)d(\\d+)([+-]\\d+)?$")
	var matched := regex.search(text)
	if matched == null:
		return 0
	var count := int(matched.get_string(1))
	var sides := int(matched.get_string(2))
	var modifier := (
		int(matched.get_string(3))
		if not matched.get_string(3).is_empty()
		else 0
	)
	return maxi(0, roll_sum(count, sides) + modifier)

func roll_d100(skill_name: String, skill_value: int) -> Dictionary:
	var rolled := roll_die(100)
	_roll_counter += 1
	return {
		"roll_id": "roll_%d_%d" % [Time.get_unix_time_from_system() * 1000.0, _roll_counter],
		"skill": skill_name,
		"target": skill_value,
		"roll": rolled,
		"rank": evaluate_rank(rolled, skill_value),
		"created_at": ModelFactory.now_iso()
	}

static func special_threshold(skill_value: int) -> int:
	return maxi(0, floori(float(skill_value) / 5.0))

static func evaluate_rank(rolled: int, skill_value: int) -> String:
	if rolled == 1:
		return CRITICAL
	if rolled == 100:
		return FUMBLE
	if rolled <= special_threshold(skill_value):
		return SPECIAL
	if rolled <= skill_value:
		return SUCCESS
	return FAILURE

static func is_success(rank: String) -> bool:
	return rank in [CRITICAL, SPECIAL, SUCCESS]

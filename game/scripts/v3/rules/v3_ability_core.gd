class_name V3AbilityCore
extends RefCounted

const ABILITY_IDS := ["strength", "constitution", "willpower", "agility", "appearance", "size", "intelligence", "knowledge"]
const BASE := 3
const POINTS := 12
const MINIMUM := 3
const MAXIMUM := 8
const TOTAL := 36

static func create_default() -> Dictionary:
	var result := {}
	for ability_id in ABILITY_IDS:
		result[ability_id] = BASE
	return result

static func spent_points(abilities: Dictionary) -> int:
	var spent := 0
	for ability_id in ABILITY_IDS:
		spent += int(abilities.get(ability_id, BASE)) - BASE
	return spent

static func remaining_points(abilities: Dictionary) -> int:
	return POINTS - spent_points(abilities)

static func set_value(abilities: Dictionary, ability_id: String, value: int) -> Dictionary:
	var next := abilities.duplicate(true)
	if not ability_id in ABILITY_IDS:
		return next
	var old_value := int(next.get(ability_id, BASE))
	var clamped := clampi(value, MINIMUM, MAXIMUM)
	if spent_points(next) - (old_value - BASE) + (clamped - BASE) <= POINTS:
		next[ability_id] = clamped
	return next

static func validate(abilities: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	var sum := 0
	for ability_id in ABILITY_IDS:
		if not abilities.has(ability_id):
			errors.append("missing ability: %s" % ability_id)
			continue
		var value := int(abilities[ability_id])
		if value < MINIMUM or value > MAXIMUM:
			errors.append("ability out of range: %s" % ability_id)
		sum += value
	if sum != TOTAL:
		errors.append("ability total must be %d, got %d" % [TOTAL, sum])
	return errors

static func diagnosis(abilities: Dictionary) -> Dictionary:
	var highest := ABILITY_IDS[0]
	for ability_id in ABILITY_IDS:
		if int(abilities.get(ability_id, BASE)) > int(abilities.get(highest, BASE)):
			highest = ability_id
	var comments := {
		"strength": "戦士向きかな。壊すべきものを間違えなければね。",
		"constitution": "丈夫だね。死ぬまでが少し長い。",
		"willpower": "術師向きかな。見てはいけないものにも耐えそうだ。",
		"agility": "狩人みたいだね。逃げ足も才能のうちさ。",
		"appearance": "顔にずいぶん振ったね。戦うゲームだって説明したよね？",
		"size": "壁役向きだ。壁に意思が必要かは知らないけど。",
		"intelligence": "術師向きかな。賢さが救いになるとは限らない。",
		"knowledge": "学者向きかな。知るほど帰れなくなる場所もある。"
	}
	return {"primary_ability": highest, "comment": str(comments.get(highest, "平凡だね。……主人公っぽい。"))}

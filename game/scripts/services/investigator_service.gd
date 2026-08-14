class_name InvestigatorService
extends RefCounted

var dice: DiceService
var skill_catalog: SkillCatalog
var creation_service: InvestigatorCreationService
var occupations: Array[Dictionary] = []

func _init(dice_service: DiceService) -> void:
	dice = dice_service
	skill_catalog = SkillCatalog.new()
	creation_service = InvestigatorCreationService.new(skill_catalog)
	occupations = creation_service.occupations

func roll_attribute_set() -> Dictionary:
	return {
		"STR": dice.roll_sum(3, 6),
		"CON": dice.roll_sum(3, 6),
		"POW": dice.roll_sum(3, 6),
		"DEX": dice.roll_sum(3, 6),
		"APP": dice.roll_sum(3, 6),
		"SIZ": dice.roll_sum(2, 6) + 6,
		"INT": dice.roll_sum(2, 6) + 6,
		"EDU": dice.roll_sum(3, 6) + 3
	}

# Deprecated compatibility helper for tests and old internal callers. The player-facing
# flow always supplies a manually edited creation draft.
func build_skills(occupation_id: String, attributes: Dictionary = {}) -> Dictionary:
	var draft := creation_service.new_draft("", 28, attributes)
	creation_service.set_occupation(draft, occupation_id)
	creation_service.auto_select_occupation_skills(draft)
	creation_service.auto_distribute(
		draft, InvestigatorCreationService.OCCUPATION_KIND
	)
	creation_service.auto_distribute(
		draft, InvestigatorCreationService.INTEREST_KIND
	)
	return creation_service.build_skill_totals(draft)

func create_investigator(
		investigator_name: String,
		age: int,
		occupation_id: String,
		attributes: Dictionary,
		creation_data: Dictionary = {}
	) -> Dictionary:
	var totals: Dictionary
	var breakdown: Dictionary
	var occupation_skills: Array[String] = []
	if creation_data.has("allocations"):
		totals = creation_service.build_skill_totals(creation_data)
		breakdown = creation_service.build_skill_breakdown(creation_data)
		occupation_skills = creation_service.occupation_skill_ids(creation_data)
	elif creation_data.has("skill_breakdown"):
		totals = creation_data.get("skill_totals", {})
		breakdown = creation_data.get("skill_breakdown", {})
		for value in creation_data.get("occupation_skill_ids", []):
			occupation_skills.append(str(value))
	else:
		var compatibility_draft := creation_service.new_draft(
			investigator_name, age, attributes
		)
		creation_service.set_occupation(compatibility_draft, occupation_id)
		creation_service.auto_select_occupation_skills(compatibility_draft)
		creation_service.auto_distribute(
			compatibility_draft, InvestigatorCreationService.OCCUPATION_KIND
		)
		creation_service.auto_distribute(
			compatibility_draft, InvestigatorCreationService.INTEREST_KIND
		)
		totals = creation_service.build_skill_totals(compatibility_draft)
		breakdown = creation_service.build_skill_breakdown(compatibility_draft)
		occupation_skills = creation_service.occupation_skill_ids(
			compatibility_draft
		)
	return ModelFactory.new_investigator(
		investigator_name,
		age,
		occupation_id,
		attributes,
		totals,
		breakdown,
		occupation_skills
	)

func occupation_name(occupation_id: String) -> String:
	var occupation := creation_service.get_occupation(occupation_id)
	return str(occupation.get("display_name", occupation_id))

func migrate_legacy_investigator(investigator: Dictionary) -> bool:
	if investigator.is_empty() or investigator.has("skill_breakdown"):
		return false
	var breakdown := {}
	var attributes: Dictionary = investigator.get("attributes", {})
	var index := 0
	for skill_name_value in investigator.get("skills", {}).keys():
		var skill_name := str(skill_name_value)
		var current := int(investigator.skills.get(skill_name, 0))
		var definition := skill_catalog.get_skill_by_name(skill_name)
		var skill_id := str(definition.get("skill_id", ""))
		var base := (
			skill_catalog.base_value(definition, attributes)
			if not definition.is_empty()
			else current
		)
		var key := skill_id
		if key.is_empty():
			key = "legacy_skill_%d" % index
		index += 1
		breakdown[key] = {
			"skill_id": skill_id,
			"display_name": skill_name,
			"base_value": base,
			"occupation_points": 0,
			"interest_points": 0,
			"legacy_allocated_points": current - base,
			"growth_points": 0,
			"special_points": 0,
			"temporary_modifier": 0,
			"current_value": current
		}
	investigator["skill_breakdown"] = breakdown
	investigator["occupation_skill_ids"] = []
	investigator["skill_data_version"] = 1
	_recalculate_max_san(investigator)
	return true

func add_special_skill_points(
		investigator: Dictionary,
		skill_id: String,
		amount: int
	) -> int:
	var definition := skill_catalog.get_skill(skill_id)
	if definition.is_empty():
		return 0
	var display_name := str(definition.get("display_name", skill_id))
	var before := int(investigator.get("skills", {}).get(display_name, 0))
	var after := clampi(
		before + amount, 0, int(definition.get("absolute_cap", 99))
	)
	investigator.get("skills", {})[display_name] = after
	var breakdown: Dictionary = investigator.get("skill_breakdown", {})
	if breakdown.has(skill_id):
		var entry: Dictionary = breakdown[skill_id]
		entry["special_points"] = (
			int(entry.get("special_points", 0)) + after - before
		)
		entry["temporary_modifier"] = int(entry.get("temporary_modifier", 0))
		entry["current_value"] = after
		breakdown[skill_id] = entry
	if skill_id == "cthulhu_mythos":
		_recalculate_max_san(investigator)
	return after

func _recalculate_max_san(investigator: Dictionary) -> void:
	var mythos := int(investigator.get("skills", {}).get("クトゥルフ神話", 0))
	investigator.get("derived_stats", {})["max_san"] = clampi(99 - mythos, 0, 99)
	investigator["current_san"] = mini(
		int(investigator.get("current_san", 0)),
		int(investigator.get("derived_stats", {}).get("max_san", 99))
	)

static func can_attempt(investigator: Dictionary, scenario_id: String) -> bool:
	return (
		str(investigator.get("status", "")) == "ACTIVE"
		and scenario_id not in investigator.get("attempted_scenarios", [])
	)

static func mark_lost(investigator: Dictionary) -> void:
	for status_id_value in investigator.get("condition_metadata", {}).keys():
		var status_id := str(status_id_value)
		var metadata: Dictionary = investigator.condition_metadata.get(status_id, {})
		if bool(metadata.get("lost_on_investigator_lost", false)):
			investigator.get("conditions", []).erase(status_id)
			investigator.condition_metadata.erase(status_id)
	investigator["status"] = "LOST"

static func set_status(investigator: Dictionary, status: String) -> void:
	if str(investigator.get("status", "")) == "LOST":
		return
	investigator["status"] = status

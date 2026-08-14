class_name GrowthService
extends RefCounted

static func mark_growth(session: Dictionary, skill_name: String) -> bool:
	if not SkillCatalog.new().is_growth_allowed(skill_name):
		return false
	var marks: Array = session.get("growth_marks", [])
	if skill_name in marks:
		return false
	marks.append(skill_name)
	session["growth_marks"] = marks
	return true

static func mark_from_roll(
		session: Dictionary,
		roll_result: Dictionary,
		eligible: bool = true
	) -> bool:
	if not eligible:
		return false
	if int(roll_result.get("roll", 0)) not in [1, 100]:
		return false
	return mark_growth(session, str(roll_result.get("skill", "")))

static func apply_growth(
		investigator: Dictionary,
		session: Dictionary,
		dice: DiceService
	) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	if str(investigator.get("status", "")) == "LOST":
		return results
	var catalog := SkillCatalog.new()
	for skill_value in session.get("growth_marks", []):
		var skill_name := str(skill_value)
		var definition := catalog.get_skill_by_name(skill_name)
		if definition.is_empty() or not bool(definition.get("growth_allowed", false)):
			continue
		if not investigator.get("skills", {}).has(skill_name):
			continue
		var amount := dice.roll_die(10)
		var before := int(investigator.get("skills", {}).get(skill_name, 0))
		var cap := int(definition.get("absolute_cap", 99))
		var after := mini(cap, before + amount)
		var applied := after - before
		investigator.skills[skill_name] = after
		_update_breakdown(investigator, str(definition.get("skill_id", "")), applied, after)
		results.append({
			"skill": skill_name,
			"before": before,
			"amount": applied,
			"after": after
		})
	return results

static func _update_breakdown(
		investigator: Dictionary,
		skill_id: String,
		amount: int,
		current: int
	) -> void:
	var breakdown: Dictionary = investigator.get("skill_breakdown", {})
	if not breakdown.has(skill_id):
		return
	var entry: Dictionary = breakdown[skill_id]
	entry["growth_points"] = int(entry.get("growth_points", 0)) + amount
	entry["current_value"] = current
	breakdown[skill_id] = entry

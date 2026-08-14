class_name InvestigatorCreationService
extends RefCounted

const OCCUPATION_KIND := "occupation"
const INTEREST_KIND := "interest"

var catalog: SkillCatalog
var occupations: Array[Dictionary] = []
var _occupation_by_id: Dictionary = {}

func _init(
		skill_catalog: SkillCatalog = null,
		occupation_path: String = "res://data/occupations/occupations.json"
	) -> void:
	catalog = skill_catalog if skill_catalog != null else SkillCatalog.new()
	var loaded: Variant = SkillCatalog._load_json(occupation_path)
	if loaded is Array:
		for occupation_value in loaded:
			if occupation_value is Dictionary:
				var occupation: Dictionary = occupation_value
				occupations.append(occupation)
				_occupation_by_id[str(occupation.get("occupation_id", ""))] = occupation

func new_draft(
		investigator_name: String = "",
		age: int = 28,
		attributes: Dictionary = {}
	) -> Dictionary:
	return {
		"draft_version": 1,
		"stage": "basic_info",
		"name": investigator_name,
		"age": age,
		"attributes": attributes.duplicate(true),
		"attribute_sets": [],
		"selected_attribute_index": -1,
		"occupation_id": "",
		"occupation_group_selections": {},
		"occupation_free_selections": [],
		"allocations": {},
		"updated_at": ModelFactory.now_iso()
	}

static func occupation_point_total(attributes: Dictionary) -> int:
	return maxi(0, int(attributes.get("EDU", 0))) * 20

static func interest_point_total(attributes: Dictionary) -> int:
	return maxi(0, int(attributes.get("INT", 0))) * 10

func get_occupation(occupation_id: String) -> Dictionary:
	return _occupation_by_id.get(occupation_id, {})

func set_occupation(draft: Dictionary, occupation_id: String) -> bool:
	if get_occupation(occupation_id).is_empty():
		return false
	var changed := str(draft.get("occupation_id", "")) != occupation_id
	draft["occupation_id"] = occupation_id
	if changed:
		draft["occupation_group_selections"] = {}
		draft["occupation_free_selections"] = []
		draft["allocations"] = {}
	_touch(draft)
	return true

func auto_select_occupation_skills(draft: Dictionary) -> void:
	var occupation := get_occupation(str(draft.get("occupation_id", "")))
	var group_selections := {}
	var group_index := 0
	for group_value in occupation.get("selectable_skill_groups", []):
		var group: Dictionary = group_value
		var selected: Array = []
		var count := maxi(0, int(group.get("count", 0)))
		for skill_id_value in group.get("skill_ids", []):
			if selected.size() >= count:
				break
			selected.append(str(skill_id_value))
		group_selections[str(group_index)] = selected
		group_index += 1
	draft["occupation_group_selections"] = group_selections
	var free_selected: Array = []
	var free_count := maxi(0, int(occupation.get("free_choice_count", 0)))
	var recommendations: Array = occupation.get("recommended_skills", [])
	if free_count > 0:
		for skill_id_value in recommendations:
			var skill_id := str(skill_id_value)
			if _can_be_occupation_skill(skill_id) and skill_id not in free_selected:
				free_selected.append(skill_id)
			if free_selected.size() >= free_count:
				break
		for skill in catalog.normal_allocatable_skills():
			var skill_id := str(skill.get("skill_id", ""))
			if free_selected.size() >= free_count:
				break
			if _can_be_occupation_skill(skill_id) and skill_id not in free_selected:
				free_selected.append(skill_id)
	draft["occupation_free_selections"] = free_selected
	_touch(draft)

func set_group_selection(draft: Dictionary, group_index: int, skill_ids: Array) -> bool:
	var occupation := get_occupation(str(draft.get("occupation_id", "")))
	var groups: Array = occupation.get("selectable_skill_groups", [])
	if group_index < 0 or group_index >= groups.size():
		return false
	var group: Dictionary = groups[group_index]
	var allowed: Array = group.get("skill_ids", [])
	var needed := maxi(0, int(group.get("count", 0)))
	var clean: Array = []
	for skill_id_value in skill_ids:
		var skill_id := str(skill_id_value)
		if skill_id in allowed and skill_id not in clean and _can_be_occupation_skill(skill_id):
			clean.append(skill_id)
		if clean.size() >= needed:
			break
	var selections: Dictionary = draft.get("occupation_group_selections", {})
	selections[str(group_index)] = clean
	draft["occupation_group_selections"] = selections
	_remove_invalid_occupation_allocations(draft)
	_touch(draft)
	return true

func set_free_selections(draft: Dictionary, skill_ids: Array) -> bool:
	var occupation := get_occupation(str(draft.get("occupation_id", "")))
	var needed := maxi(0, int(occupation.get("free_choice_count", 0)))
	var clean: Array = []
	for skill_id_value in skill_ids:
		var skill_id := str(skill_id_value)
		if _can_be_occupation_skill(skill_id) and skill_id not in clean:
			clean.append(skill_id)
		if clean.size() >= needed:
			break
	draft["occupation_free_selections"] = clean
	_remove_invalid_occupation_allocations(draft)
	_touch(draft)
	return true

func occupation_selection_errors(draft: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var occupation := get_occupation(str(draft.get("occupation_id", "")))
	if occupation.is_empty():
		errors.append("職業を選択してください。")
		return errors
	var group_index := 0
	for group_value in occupation.get("selectable_skill_groups", []):
		var group: Dictionary = group_value
		var needed := int(group.get("count", 0))
		var selected: Array = draft.get("occupation_group_selections", {}).get(
			str(group_index), []
		)
		if selected.size() != needed:
			errors.append("職業技能の選択枠%dは%d個選択してください。" % [group_index + 1, needed])
		group_index += 1
	var free_needed := int(occupation.get("free_choice_count", 0))
	var free_selected: Array = draft.get("occupation_free_selections", [])
	if free_selected.size() != free_needed:
		errors.append("自由選択の職業技能を%d個選択してください。" % free_needed)
	return errors

func occupation_skill_ids(draft: Dictionary) -> Array[String]:
	var result: Array[String] = []
	var occupation := get_occupation(str(draft.get("occupation_id", "")))
	for skill_id_value in occupation.get("occupation_skill_ids", []):
		_append_unique(result, str(skill_id_value))
	var selections: Dictionary = draft.get("occupation_group_selections", {})
	for index in range(occupation.get("selectable_skill_groups", []).size()):
		for skill_id_value in selections.get(str(index), []):
			_append_unique(result, str(skill_id_value))
	for skill_id_value in draft.get("occupation_free_selections", []):
		_append_unique(result, str(skill_id_value))
	return result

func set_points(
		draft: Dictionary,
		skill_id: String,
		kind: String,
		requested_value: int
	) -> int:
	var skill := catalog.get_skill(skill_id)
	if skill.is_empty() or kind not in [OCCUPATION_KIND, INTEREST_KIND]:
		return 0
	if not bool(skill.get("allocation_allowed", false)):
		return 0
	if kind == OCCUPATION_KIND:
		if skill_id not in occupation_skill_ids(draft):
			return 0
		if not bool(skill.get("occupation_allowed", false)):
			return 0
	elif not bool(skill.get("interest_allowed", false)):
		return 0
	var allocations: Dictionary = draft.get("allocations", {})
	var entry: Dictionary = allocations.get(skill_id, {
		"occupation_points": 0,
		"interest_points": 0
	})
	var field := "%s_points" % kind
	var current := maxi(0, int(entry.get(field, 0)))
	var other_field := (
		"interest_points" if kind == OCCUPATION_KIND else "occupation_points"
	)
	var other := maxi(0, int(entry.get(other_field, 0)))
	var total_points := (
		occupation_point_total(draft.get("attributes", {}))
		if kind == OCCUPATION_KIND
		else interest_point_total(draft.get("attributes", {}))
	)
	var used_without_current := points_used(draft, kind) - current
	var remaining_capacity := maxi(0, total_points - used_without_current)
	var base := catalog.base_value(skill, draft.get("attributes", {}))
	var cap := maxi(base, int(skill.get("creation_cap", 80)))
	var skill_capacity := maxi(0, cap - base - other)
	var corrected := clampi(requested_value, 0, mini(remaining_capacity, skill_capacity))
	entry[field] = corrected
	allocations[skill_id] = entry
	draft["allocations"] = allocations
	_touch(draft)
	return corrected

func add_points(draft: Dictionary, skill_id: String, kind: String, delta: int) -> int:
	var current := allocated_points(draft, skill_id, kind)
	return set_points(draft, skill_id, kind, current + delta)

func allocated_points(draft: Dictionary, skill_id: String, kind: String) -> int:
	return maxi(0, int(draft.get("allocations", {}).get(
		skill_id, {}
	).get("%s_points" % kind, 0)))

func points_used(draft: Dictionary, kind: String) -> int:
	var field := "%s_points" % kind
	var total := 0
	for entry_value in draft.get("allocations", {}).values():
		if entry_value is Dictionary:
			total += maxi(0, int(entry_value.get(field, 0)))
	return total

func points_remaining(draft: Dictionary, kind: String) -> int:
	var total := (
		occupation_point_total(draft.get("attributes", {}))
		if kind == OCCUPATION_KIND
		else interest_point_total(draft.get("attributes", {}))
	)
	return maxi(0, total - points_used(draft, kind))

func reset_points(draft: Dictionary, kind: String) -> void:
	var allocations: Dictionary = draft.get("allocations", {})
	var field := "%s_points" % kind
	for skill_id in allocations.keys():
		var entry: Dictionary = allocations[skill_id]
		entry[field] = 0
		allocations[skill_id] = entry
	draft["allocations"] = allocations
	_touch(draft)

func reset_all(draft: Dictionary) -> void:
	draft["allocations"] = {}
	_touch(draft)

func auto_distribute(draft: Dictionary, kind: String) -> int:
	if kind == OCCUPATION_KIND and not occupation_selection_errors(draft).is_empty():
		return 0
	reset_points(draft, kind)
	var eligible: Array[String] = []
	if kind == OCCUPATION_KIND:
		eligible = occupation_skill_ids(draft)
	else:
		for skill in catalog.normal_allocatable_skills():
			if bool(skill.get("interest_allowed", false)):
				eligible.append(str(skill.get("skill_id", "")))
	var ordered: Array[String] = []
	var occupation := get_occupation(str(draft.get("occupation_id", "")))
	for skill_id_value in occupation.get("recommended_skills", []):
		var skill_id := str(skill_id_value)
		if skill_id in eligible:
			_append_unique(ordered, skill_id)
	for skill_id in eligible:
		_append_unique(ordered, skill_id)
	if ordered.is_empty():
		return 0
	# Establish a useful core before spreading the remainder. This keeps the
	# recommendation understandable without making it immutable.
	for skill_id_value in occupation.get("recommended_skills", []):
		var skill_id := str(skill_id_value)
		if skill_id not in eligible or points_remaining(draft, kind) <= 0:
			continue
		var target_addition := maxi(0, 60 - final_value(draft, skill_id))
		if target_addition > 0:
			add_points(
				draft,
				skill_id,
				kind,
				mini(target_addition, points_remaining(draft, kind))
			)
	var changed := true
	while points_remaining(draft, kind) > 0 and changed:
		changed = false
		for skill_id in ordered:
			if points_remaining(draft, kind) <= 0:
				break
			var before := allocated_points(draft, skill_id, kind)
			var step := mini(5, points_remaining(draft, kind))
			var after := add_points(draft, skill_id, kind, step)
			if after > before:
				changed = true
	return points_used(draft, kind)

func final_value(draft: Dictionary, skill_id: String) -> int:
	var base := catalog.base_value_by_id(skill_id, draft.get("attributes", {}))
	return (
		base
		+ allocated_points(draft, skill_id, OCCUPATION_KIND)
		+ allocated_points(draft, skill_id, INTEREST_KIND)
	)

func build_skill_breakdown(draft: Dictionary) -> Dictionary:
	var result := {}
	for skill in catalog.skills:
		var skill_id := str(skill.get("skill_id", ""))
		var base := catalog.base_value(skill, draft.get("attributes", {}))
		var occupation_points := allocated_points(draft, skill_id, OCCUPATION_KIND)
		var interest_points := allocated_points(draft, skill_id, INTEREST_KIND)
		result[skill_id] = {
			"skill_id": skill_id,
			"display_name": str(skill.get("display_name", skill_id)),
			"base_value": base,
			"occupation_points": occupation_points,
			"interest_points": interest_points,
			"legacy_allocated_points": 0,
			"growth_points": 0,
			"special_points": 0,
			"temporary_modifier": 0,
			"current_value": base + occupation_points + interest_points
		}
	return result

func build_skill_totals(draft: Dictionary) -> Dictionary:
	var totals := {}
	for entry_value in build_skill_breakdown(draft).values():
		var entry: Dictionary = entry_value
		totals[str(entry.get("display_name", ""))] = int(entry.get("current_value", 0))
	return totals

func validation_errors(draft: Dictionary, allow_unused: bool = false) -> Array[String]:
	var errors: Array[String] = []
	if str(draft.get("name", "")).strip_edges().is_empty():
		errors.append("探索者名を入力してください。")
	if draft.get("attributes", {}).is_empty():
		errors.append("能力値を選択してください。")
	errors.append_array(occupation_selection_errors(draft))
	if not allow_unused:
		var occupation_remaining := points_remaining(draft, OCCUPATION_KIND)
		var interest_remaining := points_remaining(draft, INTEREST_KIND)
		if occupation_remaining > 0:
			errors.append("職業技能ポイントが%dポイント残っています。" % occupation_remaining)
		if interest_remaining > 0:
			errors.append("興味ポイントが%dポイント残っています。" % interest_remaining)
	for skill in catalog.skills:
		var skill_id := str(skill.get("skill_id", ""))
		if final_value(draft, skill_id) > int(skill.get("creation_cap", 80)):
			errors.append("%sが作成時上限を超えています。" % skill.get("display_name", skill_id))
	return errors

func _can_be_occupation_skill(skill_id: String) -> bool:
	var skill := catalog.get_skill(skill_id)
	return (
		not skill.is_empty()
		and bool(skill.get("allocation_allowed", false))
		and bool(skill.get("occupation_allowed", false))
	)

func _remove_invalid_occupation_allocations(draft: Dictionary) -> void:
	var valid := occupation_skill_ids(draft)
	var allocations: Dictionary = draft.get("allocations", {})
	for skill_id in allocations.keys():
		if str(skill_id) not in valid:
			var entry: Dictionary = allocations[skill_id]
			entry["occupation_points"] = 0
			allocations[skill_id] = entry
	draft["allocations"] = allocations

static func _append_unique(values: Array[String], value: String) -> void:
	if not value.is_empty() and value not in values:
		values.append(value)

static func _touch(draft: Dictionary) -> void:
	draft["updated_at"] = ModelFactory.now_iso()

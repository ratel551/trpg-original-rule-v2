class_name OriginalGrowthPanel
extends VBoxContainer

signal growth_requested(skill_id: String)

const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")
const OriginalSkillCatalog = preload("res://scripts/rules/v2/original_skill_catalog.gd")

var config := OriginalRuleConfig.new()
var catalog := OriginalSkillCatalog.new()


func setup(investigator: Dictionary, compact: bool = false) -> void:
	for child in get_children(): child.queue_free()
	add_theme_constant_override("separation", UIPalette.SPACE_SM)
	var progression: Dictionary = investigator.get("progression", {})
	var points := int(progression.get("unspent_growth_points", 0))
	var eligible: Array = progression.get("growth_eligible_skill_ids", [])
	if eligible.is_empty():
		var history: Array = investigator.get("scenario_history", [])
		if not history.is_empty() and history.back() is Dictionary:
			eligible = history.back().get("used_skill_ids", [])
	add_child(UIFactory.label("SKILL GROWTH / 帰還後の成長", &"ArchiveSectionHeading", false))
	add_child(UIFactory.label("未使用成長点　%d" % points, &"ArchiveResourceValue", false))
	add_child(UIFactory.label(
		"今回使用した技能　%s" % ("なし" if eligible.is_empty() else "、".join(eligible.map(_skill_name))),
		&"ArchiveMeta"
	))
	if eligible.is_empty():
		add_child(UIFactory.label("シナリオで実際に使用した技能だけが、帰還後に成長できます。", &"ArchiveBody"))
		return
	for skill_id_value in eligible:
		var skill_id := str(skill_id_value)
		var definition := catalog.get_skill(skill_id)
		if definition.is_empty(): continue
		var level := int(investigator.get("skills", {}).get(skill_id, {}).get("level", 0))
		var cost := config.growth_cost(level)
		var row := BoxContainer.new()
		row.vertical = compact
		row.add_theme_constant_override("separation", UIPalette.SPACE_SM)
		var text := "%s　Lv%d" % [definition.get("display_name", skill_id), level]
		if level >= config.integer("skill_max"):
			text += "　／　上限"
		else:
			text += " → Lv%d　必要 %d　／　成功率補正 +%d%%" % [
				level + 1, cost, config.integer("skill_modifier_per_level")
			]
		var label := UIFactory.label(text, &"ArchiveBody")
		FormalTypography.configure_label(label, &"skill_row", compact)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var button := TextChoice.new()
		button.setup(1, "成長", func(): growth_requested.emit(skill_id), level >= config.integer("skill_max") or points < cost, compact)
		button.custom_minimum_size.x = 160 if not compact else 0
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if compact else Control.SIZE_SHRINK_END
		row.add_child(button)
		add_child(row)


func _skill_name(skill_id_value: Variant) -> String:
	var skill_id := str(skill_id_value)
	return str(catalog.get_skill(skill_id).get("display_name", skill_id))

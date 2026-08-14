class_name OriginalBoundaryKnowledge
extends RefCounted

const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")


static func initialize(config: OriginalRuleConfig, investigator: Dictionary) -> void:
	if investigator.get("derived") is Dictionary:
		investigator.derived["boundary_knowledge"] = clampi(
			int(investigator.derived.get(
				"boundary_knowledge",
				config.integer("boundary_knowledge_min")
			)),
			config.integer("boundary_knowledge_min"),
			config.integer("boundary_knowledge_max")
		)
		return
	var resources: Dictionary = investigator.get("resources", {})
	resources["boundary_knowledge"] = clampi(
		int(resources.get(
			"boundary_knowledge",
			config.integer("boundary_knowledge_min")
		)),
		config.integer("boundary_knowledge_min"),
		config.integer("boundary_knowledge_max")
	)
	investigator["resources"] = resources


static func add_from_special_source(
		config: OriginalRuleConfig,
		investigator: Dictionary,
		amount: int,
		reason: String
	) -> Dictionary:
	if reason.strip_edges().is_empty():
		return {"applied": false, "error": "境界知識の増加理由が必要です。"}
	initialize(config, investigator)
	var use_derived := investigator.get("derived") is Dictionary
	var resources: Dictionary = investigator.get("derived", {}) if use_derived else investigator.get("resources", {})
	var before := int(resources.get("boundary_knowledge", 0))
	var after := clampi(
		before + amount,
		config.integer("boundary_knowledge_min"),
		config.integer("boundary_knowledge_max")
	)
	resources["boundary_knowledge"] = after
	if use_derived:
		investigator["derived"] = resources
	else:
		investigator["resources"] = resources
	return {
		"applied": after != before,
		"before": before,
		"after": after,
		"reason": reason
	}

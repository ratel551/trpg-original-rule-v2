class_name OriginalResultResolver
extends RefCounted

const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")

const RESONANCE := "resonance"
const CONNECTION := "connection"
const SEVERANCE := "severance"
const EROSION := "erosion"


static func resolve(
		config: OriginalRuleConfig,
		calculation: Dictionary,
		random_source: Variant
	) -> Dictionary:
	if random_source == null or not random_source.has_method("sample_1_to_100"):
		return {"error": "RNG source must implement sample_1_to_100()."}
	var random_value := clampi(int(random_source.sample_1_to_100()), 1, 100)
	var final_rate := int(calculation.get("final_success_rate", 0))
	var result := SEVERANCE
	if random_value <= config.integer("resonance_rate"):
		result = RESONANCE
	elif random_value > 100 - config.integer("erosion_rate"):
		result = EROSION
	elif random_value <= final_rate:
		result = CONNECTION
	var critical_margin := (
		absi(random_value - final_rate) <= config.integer("critical_margin")
	)
	return {
		"random_value": random_value,
		"result": result,
		"is_critical_margin": critical_margin
	}

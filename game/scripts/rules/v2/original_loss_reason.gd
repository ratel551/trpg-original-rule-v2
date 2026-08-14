class_name OriginalLossReason
extends RefCounted

const DEATH := "death"
const MENTAL_COLLAPSE := "mental_collapse"
const EROSION_TRANSFORMATION := "erosion_transformation"
const DISAPPEARANCE := "disappearance"
const OTHERWORLD_REMAINING := "otherworld_remaining"
const SCENARIO_SPECIFIC := "scenario_specific"
const ALL := [
	DEATH,
	MENTAL_COLLAPSE,
	EROSION_TRANSFORMATION,
	DISAPPEARANCE,
	OTHERWORLD_REMAINING,
	SCENARIO_SPECIFIC
]


static func is_valid(reason: String) -> bool:
	return reason in ALL


static func mark_lost(
		investigator: Dictionary,
		reason: String,
		lost_at: String = "",
		lost_scenario_id: String = ""
	) -> bool:
	if not is_valid(reason):
		return false
	if int(investigator.get("schema_major", 1)) == 2 and investigator.get("loss") is Dictionary:
		investigator.loss["is_lost"] = true
		investigator.loss["loss_reason"] = reason
		investigator.loss["lost_at"] = lost_at
		investigator.loss["lost_scenario_id"] = lost_scenario_id
		if investigator.get("progression") is Dictionary:
			investigator.progression["unspent_growth_points"] = 0
		return true
	investigator["status"] = "LOST"
	investigator["loss_reason"] = reason
	investigator["growth_points"] = 0
	return true

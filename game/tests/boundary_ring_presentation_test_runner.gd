extends SceneTree

const BoundaryPanel = preload("res://scripts/ui/components/boundary_ring_check_panel.gd")

var assertions := 0
var failures: Array[String] = []


func _init() -> void:
	var connection := payload(68, 42, "connection", false)
	var original := connection.duplicate(true)
	var panel := BoundaryPanel.new()
	panel.setup(connection, BoundaryPanel.MODE_NORMAL)
	expect(panel.get_theme_stylebox("panel") is StyleBoxEmpty, "boundary panel has no rectangular backing")
	expect(panel.ring.has_node("FormalBoundaryRingAsset"), "formal transparent ring asset is mounted")
	expect((panel.ring.get_node("FormalBoundaryRingAsset") as TextureRect).texture != null, "formal ring texture resolves")
	expect(connection == original, "setup never mutates resolved result")
	expect(panel.presented_result == original, "presentation keeps exact resolved payload")
	expect(panel.presented_result is Dictionary, "presentation payload structured")
	expect(absf(panel.animation_duration - 0.58) < 0.001, "normal check target duration")
	expect(panel.ring.result.random_value == 42, "visual uses fixed random value")
	panel.settle_immediately()
	expect(panel.result_label.text == "接続", "connection result label")
	expect("観測値 42" in panel.detail_label.text, "fixed value displayed")
	expect("境界 68" in panel.detail_label.text, "threshold displayed")
	expect(absf(panel.ring.displayed_angle() - panel.ring.final_angle()) < 0.0001, "settles at fixed value angle")
	expect(connection == original, "settle never mutates result")

	expect(BoundaryPanel.outcome_text("resonance") == "共鳴", "resonance translation")
	expect(BoundaryPanel.outcome_text("connection") == "接続", "connection translation")
	expect(BoundaryPanel.outcome_text("severance") == "断絶", "severance translation")
	expect(BoundaryPanel.outcome_text("erosion") == "侵食", "erosion translation")
	expect(BoundaryPanel.outcome_text("unknown") == "判定完了", "unknown safe fallback")
	expect(BoundaryPanel.duration_for(connection, BoundaryPanel.MODE_SKIP) == 0.0, "skip is immediate")
	expect(BoundaryPanel.duration_for(connection, BoundaryPanel.MODE_FAST) < BoundaryPanel.duration_for(connection, BoundaryPanel.MODE_NORMAL), "fast is shorter")
	expect(BoundaryPanel.duration_for(connection, BoundaryPanel.MODE_NORMAL) >= 0.4, "normal minimum duration")
	expect(BoundaryPanel.duration_for(connection, BoundaryPanel.MODE_NORMAL) <= 0.7, "normal maximum duration")

	var critical_success := payload(68, 67, "connection", true)
	var critical_failure := payload(68, 69, "severance", true)
	expect(BoundaryPanel.duration_for(critical_success, BoundaryPanel.MODE_NORMAL) == 0.68, "critical margin adds short pause")
	panel.setup(critical_failure, BoundaryPanel.MODE_NORMAL)
	panel.ring.set_progress(0.7)
	var boundary_angle := panel.ring.value_angle(68)
	expect(absf(panel.ring.displayed_angle() - boundary_angle) < 0.0001, "critical point pauses at boundary")
	panel.settle_immediately()
	expect(panel.result_label.text == "断絶", "near failure remains failure")
	expect("境界近傍" in panel.detail_label.text, "critical margin disclosed")
	expect(int(panel.presented_result.random_value) == 69, "presentation does not turn failure into success")

	var resonance := payload(60, 2, "resonance", false)
	var erosion := payload(60, 99, "erosion", false)
	expect(BoundaryPanel.duration_for(resonance, BoundaryPanel.MODE_NORMAL) >= 0.9, "resonance receives special beat")
	expect(BoundaryPanel.duration_for(resonance, BoundaryPanel.MODE_NORMAL) <= 1.05, "resonance remains short")
	expect(BoundaryPanel.duration_for(erosion, BoundaryPanel.MODE_NORMAL) >= 0.85 and BoundaryPanel.duration_for(erosion, BoundaryPanel.MODE_NORMAL) <= 1.0, "erosion receives unsettling beat")
	panel.setup(erosion, BoundaryPanel.MODE_SKIP)
	panel.settle_immediately()
	expect(panel.result_label.text == "侵食", "erosion result label")
	expect(panel.ring.result.result == "erosion", "erosion visual state")

	var automatic := payload(100, 0, "connection", false)
	automatic.automatic = true
	expect(BoundaryPanel.duration_for(automatic, BoundaryPanel.MODE_NORMAL) == 0.0, "automatic checks do not animate")
	var source := FileAccess.get_file_as_string("res://scripts/ui/components/boundary_ring_check_panel.gd")
	expect("randi" not in source and "RandomNumberGenerator" not in source, "presentation contains no RNG")
	expect("D100" not in source and "DiceRollPanel" not in source, "new presentation has no dice UI")
	panel.free()
	print("Checkpoint H: %d assertions, %d failures" % [assertions, failures.size()])
	for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)


func payload(rate: int, value: int, outcome: String, critical: bool) -> Dictionary:
	return {"schema_major":2, "check_id":"chk_h", "final_success_rate":rate, "random_value":value, "result":outcome, "is_critical_margin":critical, "automatic":false}


func expect(value: bool, message: String) -> void:
	assertions += 1
	if not value: failures.append(message)

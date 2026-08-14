class_name ScenarioDrawPanel
extends VBoxContainer

signal draw_requested(draw_id: String)

var draw_button: Button
var result_label: Label
var pages := 0


func setup(page_count: int, eligible_count: int) -> void:
	for child in get_children(): child.queue_free()
	pages = page_count
	add_theme_constant_override("separation", UIPalette.SPACE_MD)
	add_child(UIFactory.section_label("NOX GRIMOIRE / 新しい記録"))
	add_child(UIFactory.label("頁を開き、まだ見ぬ事件への道を探します。", &"NoxBodyLabel"))
	add_child(UIFactory.label("所持頁　%d　／　発見可能な記録　%d" % [page_count, eligible_count], &"NoxValueLabel", false))
	draw_button = UIFactory.button("1頁で記録を開く", _request_draw, &"PrimaryButton", page_count < 1 or eligible_count < 1)
	add_child(draw_button)
	result_label = UIFactory.label("", &"NoxCaptionLabel")
	add_child(result_label)


func show_result(result: Dictionary) -> void:
	if not bool(result.get("success", false)):
		result_label.text = "記録を開けません：%s" % str(result.get("error", "不明な理由"))
		return
	result_label.text = "%s　[%s]%s" % [
		str(result.get("title", "シナリオ")), str(result.get("rarity", "N")),
		"　既知の記録：頁片%dへ戻った" % int(result.get("fragment_compensation", 0)) if bool(result.get("was_duplicate", false)) else "　記録を獲得"
	]


func _request_draw() -> void:
	if draw_button.disabled: return
	draw_button.disabled = true
	draw_requested.emit("draw_%d" % Time.get_ticks_usec())

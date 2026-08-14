class_name OriginalPagePanel
extends VBoxContainer

signal draw_requested(draw_id: String)

var draw_button: Button
var result_label: Label


func setup(page_fragments: int, pages: int, eligible_count: int) -> void:
	for child in get_children(): child.queue_free()
	add_theme_constant_override("separation", UIPalette.SPACE_SM)
	add_child(UIFactory.section_label("RESTORED PAGES / 頁の復元"))
	add_child(UIFactory.label("頁片 %d / 10　%s" % [page_fragments, _bar(page_fragments)], &"NoxValueLabel", false))
	add_child(UIFactory.label(
		"10片集まると1頁になる。あと%d片で頁が復元される。" % (10 - page_fragments) if page_fragments > 0 else "10片集まると1頁になる。",
		&"NoxCaptionLabel"
	))
	add_child(UIFactory.label("頁 %d" % pages, &"NoxValueLabel", false))
	add_child(UIFactory.label("1頁で新しい記録を開ける。", &"NoxCaptionLabel"))
	draw_button = UIFactory.button(
		"新しい記録を開く", _request_draw, &"PrimaryButton",
		pages < 1 or eligible_count < 1
	)
	draw_button.tooltip_text = (
		"頁が1枚必要です。頁片を10片集めてください。"
		if pages < 1 else
		"現在、開ける新しい記録がありません。"
		if eligible_count < 1 else ""
	)
	add_child(draw_button)
	result_label = UIFactory.label(
		"頁が1枚必要です。" if pages < 1 else "",
		&"NoxCaptionLabel"
	)
	add_child(result_label)


func show_result(result: Dictionary) -> void:
	if not bool(result.get("success", false)):
		result_label.text = "記録を開けません：%s" % str(result.get("error", "不明な理由"))
		return
	result_label.text = "記録を獲得――%s" % str(result.get("title", "新しい事件"))


func _request_draw() -> void:
	if draw_button.disabled: return
	draw_button.disabled = true
	draw_requested.emit("draw_%d" % Time.get_ticks_usec())


static func _bar(value: int) -> String:
	var filled := clampi(value, 0, 10)
	return "■".repeat(filled) + "□".repeat(10 - filled)

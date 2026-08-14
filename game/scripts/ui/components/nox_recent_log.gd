class_name NoxRecentLog
extends PanelContainer

signal more_requested


func setup(events: Array) -> void:
	for child in get_children():
		child.queue_free()
	theme_type_variation = &"NoxOverlayPanel"

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", UIPalette.SPACE_XS)
	add_child(content)
	content.add_child(UIFactory.label("最近の記録", &"NoxSectionLabel"))

	var visible_events: Array[Dictionary] = []
	for index in range(events.size() - 1, -1, -1):
		if events[index] is Dictionary:
			var text := HistoryLogPanel._event_text(events[index])
			if not text.is_empty():
				visible_events.append(events[index])
		if visible_events.size() >= 4:
			break
	if visible_events.is_empty():
		content.add_child(UIFactory.label(
			"まだ記録はありません。",
			&"NoxCaptionLabel"
		))
	else:
		for event in visible_events:
			content.add_child(UIFactory.label(
				HistoryLogPanel._event_text(event).replace("\n", " "),
				&"NoxCaptionLabel"
			))

	var more := NoxMenuButton.new()
	more.setup("もっと見る　›", func() -> void: more_requested.emit())
	content.add_child(more)

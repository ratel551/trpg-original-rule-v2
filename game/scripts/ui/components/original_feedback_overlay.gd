class_name OriginalFeedbackOverlay
extends PanelContainer

func setup(title: String, body: String, kind: String = "neutral") -> void:
	theme_type_variation = &"NoxDialoguePanel"
	custom_minimum_size = Vector2(420, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", UIPalette.SPACE_XS)
	add_child(content)
	var heading := UIFactory.label(title, &"NoxSectionLabel", false)
	heading.add_theme_color_override("font_color", (
		UIPalette.NOX_DANGER if kind == "erosion" else Color("#8E86DA") if kind == "resonance" else UIPalette.NOX_BRASS_BRIGHT
	))
	content.add_child(heading)
	content.add_child(UIFactory.label(body, &"NoxBodyLabel"))


func fade_and_close(duration: float = 1.0) -> void:
	await get_tree().create_timer(maxf(0.7, duration)).timeout
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.18)
	await tween.finished
	queue_free()

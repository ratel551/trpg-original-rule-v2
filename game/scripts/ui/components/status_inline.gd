class_name StatusInline
extends Label

func setup(investigator: Dictionary) -> void:
	theme_type_variation = &"ArchiveStatusInline"
	FormalTypography.configure_label(self, &"status_label", DisplayServer.window_get_size().x < UIPalette.BREAKPOINT_MOBILE)
	var derived: Dictionary = investigator.get("derived", {})
	text = "生命 %d/%d　集中 %d/%d　侵食 %d" % [
		int(derived.get("vitality_current", 0)), int(derived.get("vitality_max", 0)),
		int(derived.get("focus_current", 0)), int(derived.get("focus_max", 0)),
		int(derived.get("erosion", 0))
	]

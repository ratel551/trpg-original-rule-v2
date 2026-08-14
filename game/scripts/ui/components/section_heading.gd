class_name SectionHeading
extends VBoxContainer

func setup(caption: String, title: String = "") -> void:
	add_theme_constant_override("separation", 4)
	var row := HBoxContainer.new()
	var line := BrassSelectionLine.new(); row.add_child(line)
	row.add_child(UIFactory.label(caption, &"ArchiveSectionHeading", false))
	add_child(row)
	if not title.is_empty():
		var title_label := UIFactory.label(title, &"ArchiveTitle")
		FormalTypography.configure_label(title_label, &"scenario_title", DisplayServer.window_get_size().x < UIPalette.BREAKPOINT_MOBILE)
		add_child(title_label)

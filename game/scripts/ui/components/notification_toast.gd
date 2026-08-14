class_name NotificationToast
extends PanelContainer

func setup(title: String, body: String) -> void:
	theme_type_variation = &"ArchiveToast"
	var content := VBoxContainer.new(); content.add_theme_constant_override("separation", 4); add_child(content)
	content.add_child(UIFactory.label(title, &"ArchiveSectionHeading"))
	content.add_child(UIFactory.label(body, &"ArchiveBody"))


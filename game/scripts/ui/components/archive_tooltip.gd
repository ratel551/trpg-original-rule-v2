class_name ArchiveTooltip
extends PanelContainer

func setup(text_value: String) -> void:
	theme_type_variation = &"ArchiveTooltip"
	add_child(UIFactory.label(text_value, &"ArchiveMeta"))


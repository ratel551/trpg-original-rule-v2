class_name VisualFramePanel
extends PanelContainer

func _init() -> void:
	custom_minimum_size.y = 112
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

func setup(
	location_name: String,
	npc_name: String,
	assets: Dictionary
	) -> void:
	for child in get_children():
		child.queue_free()
	var stack := CenterContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(stack)
	var resolved_texture := _first_texture(assets)
	if resolved_texture != null:
		var image := TextureRect.new()
		image.texture = resolved_texture
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		image.size_flags_vertical = Control.SIZE_EXPAND_FILL
		stack.add_child(image)
	else:
		var placeholder := VBoxContainer.new()
		placeholder.alignment = BoxContainer.ALIGNMENT_CENTER
		placeholder.custom_minimum_size.x = 280
		placeholder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		placeholder.add_theme_constant_override(
			"separation", UIPalette.SPACE_XS
		)
		stack.add_child(placeholder)
		var location := UIFactory.label(
			location_name,
			&"MetricLabel",
			false
		)
		location.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		placeholder.add_child(location)
		var note := UIFactory.label(
			"調査記録映像  /  IMAGE PENDING",
			&"SectionLabel"
		)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		placeholder.add_child(note)
		if not npc_name.is_empty():
			var npc := UIFactory.label(
				"人物  %s" % npc_name,
				&"NoxLabel"
			)
			npc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			placeholder.add_child(npc)

static func _first_texture(assets: Dictionary) -> Texture2D:
	for key in [
		"illustration_image", "background_image",
		"portrait_image", "overlay_image"
	]:
		var path := str(assets.get(key, ""))
		if not path.is_empty() and ResourceLoader.exists(path):
			var loaded: Resource = load(path)
			if loaded is Texture2D:
				return loaded
	return null

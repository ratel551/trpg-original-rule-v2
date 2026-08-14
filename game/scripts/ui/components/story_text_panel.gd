class_name StoryTextPanel
extends PanelContainer

const TEXT_RULE := &"story_body"

signal reading_completed

var _story: RichTextLabel
var _scroll: ScrollContainer
var _reveal_tween: Tween
var _pages: Array[String] = []
var _page_index := 0
var _page_status: Label
var _next_page_button: Button
var _text_speed := 1.0
var _reading_completed := true

func _init() -> void:
	theme_type_variation = &"MajorPanel"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

func setup(
	location_name: String,
	body: String,
	npc_name: String = "",
	compact: bool = false,
	short_screen: bool = false,
	adaptive_height: bool = false,
	text_speed: float = 1.0,
	reveal_immediately: bool = true
	) -> void:
	for child in get_children():
		child.queue_free()
	# The investigation background remains dominant; the theme supplies only a
	# faint ink wash and a short brass accent rather than a four-sided frame.
	theme_type_variation = &"ArchiveStoryPanel"
	_pages.clear()
	for page_value in body.split("\n\n", false):
		var page := str(page_value).strip_edges()
		if not page.is_empty():
			_pages.append(page)
	if _pages.is_empty():
		_pages.append(body)
	_page_index = 0
	_text_speed = text_speed
	_reading_completed = _pages.size() <= 1
	var content := VBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	add_child(content)
	var location := UIFactory.label(location_name, &"NoxLocationLabel")
	content.add_child(location)
	if not npc_name.is_empty():
		content.add_child(UIFactory.label(
			"対話  %s" % npc_name,
			&"CaptionLabel"
		))
	content.add_child(UIFactory.separator())
	_story = RichTextLabel.new()
	_story.theme_type_variation = &"NoxStoryText"
	FormalTypography.configure_rich_text(_story, TEXT_RULE, compact)
	_story.bbcode_enabled = false
	_story.selection_enabled = true
	_story.context_menu_enabled = true
	_story.scroll_active = false
	_story.fit_content = true
	_story.text = _pages[0]
	_story.gui_input.connect(_on_story_input)
	_story.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var longest_page := 0
	for page in _pages:
		longest_page = maxi(longest_page, page.length())
	var estimated_lines := maxi(2, ceili(
		float(longest_page) / (20.0 if compact else 52.0)
	))
	var adaptive_minimum := clampf(
		estimated_lines * 34.0,
		96.0,
		245.0 if compact else 225.0
	)
	_story.custom_minimum_size.y = (
		adaptive_minimum
		if adaptive_height
		else (
			90.0
			if short_screen
			else (185.0 if compact else 165.0)
		)
	)
	_scroll = UIFactory.scroll_for(
		_story,
		adaptive_minimum
		if adaptive_height
		else (
			105.0
			if short_screen
			else (215.0 if compact else 190.0)
		)
	)
	content.add_child(_scroll)
	if _pages.size() > 1:
		var navigation := HBoxContainer.new()
		navigation.add_theme_constant_override("separation", UIPalette.SPACE_SM)
		_page_status = UIFactory.label(
			"本文  1 / %d" % _pages.size(),
			&"NoxCaptionLabel",
			false
		)
		navigation.add_child(_page_status)
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		navigation.add_child(spacer)
		_next_page_button = UIFactory.button(
			"続きを読む　›",
			advance_page,
			&"BackButton"
		)
		navigation.add_child(_next_page_button)
		content.add_child(navigation)
	if reveal_immediately or _pages[0].is_empty():
		_story.visible_ratio = 1.0
	else:
		_start_reveal()
	call_deferred("scroll_to_top")

func scroll_to_top() -> void:
	if is_instance_valid(_scroll):
		_scroll.scroll_vertical = 0


func is_revealing() -> bool:
	return is_instance_valid(_story) and _story.visible_ratio < 1.0


func reveal_all() -> void:
	if is_instance_valid(_reveal_tween):
		_reveal_tween.kill()
	if is_instance_valid(_story):
		_story.visible_ratio = 1.0


func has_unread_pages() -> bool:
	return not _reading_completed


func advance_page() -> void:
	if is_revealing():
		reveal_all()
		return
	if _page_index + 1 < _pages.size():
		_page_index += 1
		_story.text = _pages[_page_index]
		if is_instance_valid(_page_status):
			_page_status.text = "本文  %d / %d" % [_page_index + 1, _pages.size()]
		if is_instance_valid(_next_page_button):
			_next_page_button.text = (
				"選択肢へ　›"
				if _page_index == _pages.size() - 1
				else "続きを読む　›"
			)
		_start_reveal()
		call_deferred("scroll_to_top")
		return
	_reading_completed = true
	if is_instance_valid(_next_page_button):
		_next_page_button.visible = false
	if is_instance_valid(_page_status):
		_page_status.text = "本文  読了"
	reading_completed.emit()


func _start_reveal() -> void:
	if is_instance_valid(_reveal_tween):
		_reveal_tween.kill()
	_story.visible_ratio = 0.0
	var duration := clampf(
		float(_story.text.length()) / (34.0 * clampf(_text_speed, 0.5, 3.0)),
		0.15,
		8.0
	)
	_reveal_tween = create_tween()
	_reveal_tween.tween_property(_story, "visible_ratio", 1.0, duration)


func _on_story_input(event: InputEvent) -> void:
	if (
		event is InputEventMouseButton
		and event.pressed
		and event.button_index == MOUSE_BUTTON_LEFT
	):
		if is_revealing():
			reveal_all()
		elif has_unread_pages():
			advance_page()
		_story.accept_event()

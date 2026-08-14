class_name FormalTypography
extends RefCounted

# Text safe areas and overflow behaviour are defined here rather than being
# scattered through screen scripts. Vector4 order: left, top, right, bottom.
const TEXT_RULES := {
	&"navigation": {"safe": Vector4(28, 13, 24, 13), "pc": 21, "mobile": 20, "min": 18, "lines": 1, "overflow": "shrink"},
	&"choice": {"safe": Vector4(34, 12, 28, 12), "pc": 22, "mobile": 20, "min": 19, "lines": 2, "overflow": "wrap"},
	&"archive_row": {"safe": Vector4(28, 12, 24, 12), "pc": 20, "mobile": 19, "min": 18, "lines": 2, "overflow": "wrap"},
	&"story_body": {"safe": Vector4(30, 20, 30, 20), "pc": 23, "mobile": 20, "min": 19, "lines": 0, "overflow": "wrap"},
	&"stat_row": {"safe": Vector4(4, 3, 4, 3), "pc": 18, "mobile": 16, "min": 15, "lines": 1, "overflow": "ellipsis"},
	&"skill_row": {"safe": Vector4(4, 4, 4, 4), "pc": 20, "mobile": 19, "min": 18, "lines": 2, "overflow": "wrap"},
	&"grimoire_action": {"safe": Vector4(34, 12, 28, 12), "pc": 22, "mobile": 20, "min": 19, "lines": 2, "overflow": "wrap"},
	&"scenario_title": {"safe": Vector4(4, 4, 4, 4), "pc": 30, "mobile": 28, "min": 24, "lines": 2, "overflow": "wrap"},
	&"item_name": {"safe": Vector4(4, 4, 4, 4), "pc": 22, "mobile": 20, "min": 18, "lines": 2, "overflow": "wrap"},
	&"status_label": {"safe": Vector4(4, 3, 4, 3), "pc": 18, "mobile": 16, "min": 15, "lines": 1, "overflow": "ellipsis"},
	&"resource_label": {"safe": Vector4(4, 3, 4, 3), "pc": 19, "mobile": 17, "min": 15, "lines": 1, "overflow": "ellipsis"}
}

const MOBILE_SIZES := {
	&"NoxHubTitle": 28, &"NoxMobileTitle": 28, &"NoxLatinTitle": 30,
	&"HeadingLabel": 28, &"EndingTitle": 28, &"ArchiveTitle": 28,
	&"NoxScenarioTitle": 28, &"NoxLocationLabel": 28,
	&"ArchiveSectionHeading": 20, &"NoxSectionLabel": 20, &"SectionLabel": 20,
	&"ArchiveBody": 20, &"NoxBodyLabel": 20, &"NoxDialogueLabel": 20,
	&"ArchiveTextChoice": 20, &"NoxChoiceButton": 20, &"NoxSkillChoiceButton": 20,
	&"NoxDangerChoiceButton": 20, &"ChoiceButton": 20,
	&"NoxMenuButton": 20, &"ArchiveListRow": 19,
	&"ArchiveStatusInline": 16, &"NoxValueLabel": 16, &"MetricLabel": 16,
	&"ArchiveMeta": 14, &"NoxCaptionLabel": 14, &"CaptionLabel": 14,
	&"NoxLatinCaption": 14, &"ArchiveResourceValue": 17
}

const TWO_LINE_VARIATIONS := [
	&"ArchiveTitle", &"NoxScenarioTitle", &"NoxLocationLabel",
	&"ArchiveTextChoice", &"NoxChoiceButton", &"NoxSkillChoiceButton",
	&"NoxDangerChoiceButton", &"ArchiveListRow"
]

const CAPTION_VARIATIONS := [
	&"ArchiveMeta", &"NoxCaptionLabel", &"CaptionLabel", &"NoxLatinCaption"
]


static func apply(root: Node, mobile: bool) -> void:
	_apply_node(root, mobile)
	for child in root.get_children():
		apply(child, mobile)


static func rule(rule_id: StringName, mobile: bool = false) -> Dictionary:
	var definition: Dictionary = TEXT_RULES.get(rule_id, {}).duplicate(true)
	if definition.is_empty():
		return definition
	definition["font_size"] = int(definition.get("mobile" if mobile else "pc", 20))
	return definition


static func safe_area(rule_id: StringName) -> Vector4:
	return TEXT_RULES.get(rule_id, {}).get("safe", Vector4.ZERO)


static func configure_label(label: Label, rule_id: StringName, mobile: bool) -> void:
	var definition := rule(rule_id, mobile)
	if definition.is_empty():
		return
	label.set_meta("formal_text_rule", rule_id)
	label.add_theme_font_size_override("font_size", int(definition.get("font_size", 20)))
	label.max_lines_visible = int(definition.get("lines", 0))
	var overflow := str(definition.get("overflow", "wrap"))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if overflow == "wrap" else TextServer.AUTOWRAP_OFF
	label.text_overrun_behavior = (
		TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
		if overflow == "wrap"
		else TextServer.OVERRUN_TRIM_ELLIPSIS
	)


static func configure_button(button: Button, rule_id: StringName, mobile: bool) -> void:
	var definition := rule(rule_id, mobile)
	if definition.is_empty():
		return
	button.set_meta("formal_text_rule", rule_id)
	button.add_theme_font_size_override("font_size", int(definition.get("font_size", 20)))
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if str(definition.get("overflow", "wrap")) == "wrap" else TextServer.AUTOWRAP_OFF
	button.text_overrun_behavior = (
		TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
		if str(definition.get("overflow", "wrap")) == "wrap"
		else TextServer.OVERRUN_TRIM_ELLIPSIS
	)
	button.clip_text = true
	if rule_id == &"navigation" and button.has_method("_fit_single_line"):
		button.call_deferred("_fit_single_line")


static func configure_rich_text(text: RichTextLabel, rule_id: StringName, mobile: bool) -> void:
	var definition := rule(rule_id, mobile)
	if definition.is_empty():
		return
	text.set_meta("formal_text_rule", rule_id)
	text.add_theme_font_size_override("normal_font_size", int(definition.get("font_size", 20)))
	text.add_theme_constant_override("line_separation", 10 if mobile else 12)


static func _apply_node(node: Node, mobile: bool) -> void:
	if node.has_meta("formal_text_rule"):
		var rule_id := StringName(str(node.get_meta("formal_text_rule")))
		if node is Label:
			configure_label(node as Label, rule_id, mobile)
		elif node is Button:
			configure_button(node as Button, rule_id, mobile)
		elif node is RichTextLabel:
			configure_rich_text(node as RichTextLabel, rule_id, mobile)
		return
	if node is Label:
		_apply_label(node as Label, mobile)
	elif node is Button:
		_apply_button(node as Button, mobile)
	elif node is RichTextLabel:
		_apply_rich_text(node as RichTextLabel, mobile)


static func _apply_label(label: Label, mobile: bool) -> void:
	var variation := label.theme_type_variation
	if mobile and MOBILE_SIZES.has(variation):
		label.add_theme_font_size_override("font_size", int(MOBILE_SIZES[variation]))
	else:
		label.remove_theme_font_size_override("font_size")
	if variation in TWO_LINE_VARIATIONS:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.max_lines_visible = 2
	elif variation in CAPTION_VARIATIONS:
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


static func _apply_button(button: Button, mobile: bool) -> void:
	var variation := button.theme_type_variation
	if mobile and MOBILE_SIZES.has(variation):
		button.add_theme_font_size_override("font_size", int(MOBILE_SIZES[variation]))
	else:
		button.remove_theme_font_size_override("font_size")
	if variation in TWO_LINE_VARIATIONS:
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS


static func _apply_rich_text(text: RichTextLabel, mobile: bool) -> void:
	if text.theme_type_variation == &"NoxStoryText":
		text.add_theme_font_size_override("normal_font_size", 20 if mobile else 23)
		text.add_theme_constant_override("line_separation", 10 if mobile else 12)

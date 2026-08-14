class_name HistoryLogPanel
extends PanelContainer

var _events: Array = []
var _log: RichTextLabel
var _filter := "all"

func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

func setup(
	events: Array,
	compact: bool = false,
	amount: String = "standard"
	) -> void:
	_events = _limited_events(events, amount)
	for child in get_children():
		child.queue_free()
	var content := VBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	add_child(content)
	content.add_child(UIFactory.section_label("INVESTIGATION LOG"))
	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", UIPalette.SPACE_XS)
	content.add_child(filters)
	for filter_value in [
		["all", "すべて"],
		["story", "物語"],
		["roll", "判定"],
		["gain", "取得"],
		["state", "状態"]
	]:
		var filter_id: String = filter_value[0]
		var button := UIFactory.button(
			filter_value[1],
			func() -> void:
				_filter = filter_id
				_refresh(),
			&"BackButton"
		)
		button.custom_minimum_size.y = 38
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		filters.add_child(button)
	_log = RichTextLabel.new()
	_log.bbcode_enabled = false
	_log.selection_enabled = true
	_log.context_menu_enabled = true
	_log.fit_content = true
	_log.custom_minimum_size.y = 180.0 if compact else 260.0
	content.add_child(UIFactory.scroll_for(
		_log,
		200.0 if compact else 280.0
	))
	_refresh()

func _refresh() -> void:
	if not is_instance_valid(_log):
		return
	var lines: PackedStringArray = []
	for event_value in _events:
		if not event_value is Dictionary:
			continue
		var event: Dictionary = event_value
		var category := _category(str(event.get("type", "")))
		if _filter != "all" and category != _filter:
			continue
		var text := _event_text(event)
		if not text.is_empty():
			lines.append(text)
	_log.text = (
		"記録はまだありません。"
		if lines.is_empty()
		else "\n\n".join(lines)
	)

static func _category(event_type: String) -> String:
	if event_type in ["scene", "choice"]:
		return "story"
	if event_type == "roll":
		return "roll"
	if event_type in ["add_clue", "add_item", "remove_item"]:
		return "gain"
	return "state"

static func _event_text(event: Dictionary) -> String:
	var event_type := str(event.get("type", ""))
	match event_type:
		"scene":
			return "◇  場面が移動した"
		"choice":
			var line := "›  %s" % str(event.get("label", "行動を選択"))
			var result_text := str(event.get("result_text", ""))
			if not result_text.is_empty():
				line += "\n   %s" % result_text
			return line
		"roll":
			var roll: Dictionary = event.get("roll", {})
			if roll.is_empty():
				return ""
			var source_label: String = str({
				"pre_check": "行動直前判定",
				"scene_enter": "場面開始判定",
				"migrated": "保存済み判定"
			}.get(str(event.get("source", "")), "判定"))
			var line := "◆  %s　%s %d → %d  %s" % [
				source_label,
				roll.get("skill", "判定"),
				roll.get("target", 0),
				roll.get("roll", 0),
				_rank_label(str(roll.get("rank", "")))
			]
			if roll.has("resource_loss"):
				line += "\n   SAN減少 %d" % int(roll.get("resource_loss", 0))
			return line
		"add_clue":
			return "＋  新しい手掛かりを記録した"
		"add_item":
			return "＋  所持品を取得した"
		"remove_item":
			return "－  所持品を使用した"
		"damage_hp":
			return "！  HPが減少した"
		"heal_hp":
			return "＋  HPが回復した"
		"damage_san":
			return "！  SANが減少した"
		"restore_san":
			return "＋  SANが回復した"
		"spend_mp":
			return "－  MPを消費した"
		"restore_mp":
			return "＋  MPが回復した"
		"add_status":
			return "！  新しい状態が付与された"
		"remove_status":
			return "◇  状態が解除された"
		"add_nox_affinity":
			return "◈  ノクスはしばらくあなたを見つめていた。"
		_:
			return ""


static func _limited_events(events: Array, amount: String) -> Array:
	var limit := 0
	match amount:
		"compact":
			limit = 30
		"standard":
			limit = 100
		"detailed":
			limit = 0
		_:
			limit = 100
	if limit <= 0 or events.size() <= limit:
		return events.duplicate()
	return events.slice(events.size() - limit)

static func _rank_label(rank: String) -> String:
	match rank:
		DiceService.CRITICAL:
			return "クリティカル"
		DiceService.SPECIAL:
			return "スペシャル"
		DiceService.SUCCESS:
			return "成功"
		DiceService.FAILURE:
			return "失敗"
		DiceService.FUMBLE:
			return "ファンブル"
		_:
			return "判定"

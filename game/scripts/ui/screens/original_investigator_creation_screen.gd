class_name OriginalInvestigatorCreationScreen
extends VBoxContainer

signal creation_confirmed(investigator: Dictionary)
signal cancel_requested

const OriginalInvestigatorDraft = preload("res://scripts/rules/v2/original_investigator_draft.gd")
const UIFactory = preload("res://scripts/ui/ui_factory.gd")
const UIPalette = preload("res://scripts/ui/theme/palette.gd")

const STAGES := [
	"basic", "occupation", "abilities", "occupation_skills",
	"free_skills", "review", "create"
]
const STAGE_TITLES := [
	"基本情報", "職業", "能力", "職業技能", "自由技能", "確認", "作成"
]
const ABILITY_NAMES := {
	"body": "体躯", "agility": "機敏", "sense": "感覚",
	"intellect": "知性", "will": "意志", "social": "対人"
}

var draft_service: OriginalInvestigatorDraft
var draft: Dictionary = {}
var protagonist_name := ""
var stage_index := 0
var compact_layout := false
var created_investigator: Dictionary = {}

var _stage_label: Label
var _remaining_label: Label
var _message_label: Label
var _content_host: VBoxContainer
var _back_button: Button
var _next_button: Button


func setup(
		service: OriginalInvestigatorDraft = null,
		draft_value: Dictionary = {},
		protagonist_name_value: String = "",
		compact: bool = false
	) -> void:
	draft_service = service if service != null else OriginalInvestigatorDraft.new()
	draft = draft_value.duplicate(true) if not draft_value.is_empty() else draft_service.create()
	protagonist_name = protagonist_name_value.strip_edges()
	compact_layout = compact
	_build_shell()
	show_stage(0)


func stage_count() -> int:
	return STAGES.size()


func current_stage() -> String:
	return STAGES[stage_index]


func current_draft() -> Dictionary:
	return draft.duplicate(true)


func uses_compact_layout() -> bool:
	return compact_layout


func set_basic_info(investigator_name: String, age: int) -> bool:
	var name_ok := draft_service.set_name(draft, investigator_name.strip_edges())
	var age_ok := draft_service.set_age(draft, age)
	_refresh_current_stage()
	return name_ok and age_ok


func select_occupation(occupation_id: String) -> bool:
	var applied := draft_service.set_occupation(draft, occupation_id)
	_refresh_current_stage()
	return applied


func apply_recommended_build() -> bool:
	var result := draft_service.apply_recommended_build(draft)
	if bool(result.get("applied", false)):
		show_stage(STAGES.find("review"))
		return true
	_message_label.text = "おすすめ配分を適用できませんでした。"
	return false


func change_ability(ability_id: String, delta: int) -> bool:
	var applied := false
	for unused in range(absi(delta)):
		var changed := (
			draft_service.increase_ability(draft, ability_id)
			if delta > 0
			else draft_service.decrease_ability(draft, ability_id)
		)
		if not changed:
			break
		applied = true
	_update_remaining_and_navigation()
	return applied


func change_skill(skill_id: String, pool_id: String, delta: int) -> bool:
	var result: Dictionary = {}
	for unused in range(absi(delta)):
		if pool_id == "occupation":
			result = (
				draft_service.allocate_occupation_skill(draft, skill_id)
				if delta > 0
				else draft_service.deallocate_occupation_skill(draft, skill_id)
			)
		else:
			result = (
				draft_service.allocate_free_skill(draft, skill_id)
				if delta > 0
				else draft_service.deallocate_free_skill(draft, skill_id)
			)
		if not bool(result.get("applied", false)):
			break
	_update_remaining_and_navigation()
	return bool(result.get("applied", false))


func show_stage(value: int) -> void:
	stage_index = clampi(value, 0, STAGES.size() - 1)
	_rebuild_content()


func next_stage() -> bool:
	if not can_advance():
		_message_label.text = validation_message()
		return false
	if stage_index < STAGES.size() - 1:
		show_stage(stage_index + 1)
		return true
	return false


func previous_stage() -> bool:
	if stage_index <= 0:
		return false
	show_stage(stage_index - 1)
	return true


func can_advance() -> bool:
	match current_stage():
		"basic":
			return not str(draft.get("name", "")).strip_edges().is_empty()
		"occupation":
			return not str(draft.get("occupation_id", "")).is_empty()
		"abilities":
			return draft_service.ability_points_remaining(draft) == 0
		"occupation_skills":
			return draft_service.occupation_points_remaining(draft) == 0
		"free_skills":
			return draft_service.free_points_remaining(draft) == 0
		"review":
			return draft_service.can_finalize(draft)
		_:
			return false


func validation_message() -> String:
	match current_stage():
		"basic": return "探索者名を入力してください。主人公名とは別の名前です。"
		"occupation": return "探索者の職業を選んでください。"
		"abilities": return "能力ポイントをすべて割り振ってください。残り %d" % draft_service.ability_points_remaining(draft)
		"occupation_skills": return "職業技能ポイントをすべて割り振ってください。残り %d" % draft_service.occupation_points_remaining(draft)
		"free_skills": return "自由技能ポイントをすべて割り振ってください。残り %d" % draft_service.free_points_remaining(draft)
		"review": return "未完了の項目があります。前の段階へ戻って確認してください。"
		_: return ""


func finalize_creation(investigator_id: String = "", timestamp: String = "") -> Dictionary:
	if not draft_service.can_finalize(draft):
		return {}
	var creation_result := draft_service.finalize(draft, investigator_id, timestamp)
	if not bool(creation_result.get("success", false)):
		created_investigator = {}
		return {}
	created_investigator = creation_result.get("investigator", {}).duplicate(true)
	stage_index = STAGES.size() - 1
	_rebuild_content()
	creation_confirmed.emit(created_investigator.duplicate(true))
	return created_investigator.duplicate(true)


func visible_skill_ids(pool_id: String) -> Array[String]:
	if pool_id == "occupation":
		var occupation := draft_service.occupation_catalog.get_occupation(str(draft.get("occupation_id", "")))
		var allowed: Array[String] = []
		for value in occupation.get("allowed_occupation_skills", []):
			allowed.append(str(value))
		return allowed
	return draft_service.skill_catalog.creation_skill_ids()


func ability_display_name(ability_id: String) -> String:
	return str(ABILITY_NAMES.get(ability_id, ability_id))


func skill_display_line(skill_id: String) -> String:
	var skill := draft_service.skill_catalog.get_skill(skill_id)
	return "%s　／　%s" % [
		str(skill.get("display_name", skill_id)),
		ability_display_name(str(skill.get("ability_id", "")))
	]


func _build_shell() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", UIPalette.SPACE_MD)

	var eyebrow := UIFactory.section_label("ORIGINAL RULE / INVESTIGATOR")
	add_child(eyebrow)
	var title := UIFactory.label("境界へ立つ者", &"ScreenTitle", false)
	add_child(title)
	var intro := UIFactory.label(
		"主人公であるあなたが、境界の事件へ送り出す探索者を定めます。二つの名前は同一ではありません。",
		&"BodyMuted"
	)
	add_child(intro)

	_stage_label = UIFactory.label("", &"LocationTitle", false)
	add_child(_stage_label)
	_remaining_label = UIFactory.label("", &"MetaLabel", false)
	add_child(_remaining_label)
	add_child(UIFactory.separator())

	_content_host = VBoxContainer.new()
	_content_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_host.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	add_child(UIFactory.scroll_for(_content_host, 260.0 if compact_layout else 360.0))

	_message_label = UIFactory.label("", &"BodyMuted")
	add_child(_message_label)
	var navigation := HBoxContainer.new()
	navigation.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	_back_button = UIFactory.button("戻る", previous_stage, &"QuietButton")
	_back_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	navigation.add_child(_back_button)
	_next_button = UIFactory.button("次へ", next_stage, &"PrimaryButton")
	_next_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	navigation.add_child(_next_button)
	add_child(navigation)


func _refresh_current_stage() -> void:
	if is_instance_valid(_content_host):
		_rebuild_content()


func _rebuild_content() -> void:
	for child in _content_host.get_children():
		_content_host.remove_child(child)
		child.queue_free()
	_stage_label.text = "%02d / %02d　%s" % [stage_index + 1, STAGES.size(), STAGE_TITLES[stage_index]]
	_message_label.text = ""
	_back_button.disabled = stage_index == 0 or current_stage() == "create"
	_next_button.visible = current_stage() not in ["review", "create"]
	_remaining_label.text = _remaining_text()
	match current_stage():
		"basic": _build_basic()
		"occupation": _build_occupations()
		"abilities": _build_abilities()
		"occupation_skills": _build_skills("occupation")
		"free_skills": _build_skills("free")
		"review": _build_review()
		"create": _build_complete()
	if is_instance_valid(_next_button):
		_next_button.disabled = not can_advance()


func _remaining_text() -> String:
	return "能力 %d　｜　職業技能 %d　｜　自由技能 %d" % [
		draft_service.ability_points_remaining(draft),
		draft_service.occupation_points_remaining(draft),
		draft_service.free_points_remaining(draft)
	]


func _build_basic() -> void:
	_content_host.add_child(UIFactory.label("主人公　%s" % (protagonist_name if not protagonist_name.is_empty() else "未設定"), &"BodyMuted"))
	_content_host.add_child(UIFactory.label("探索者は主人公の代理ではなく、事件へ踏み込む固有の人物です。", &"Body"))
	var name_edit := LineEdit.new()
	name_edit.placeholder_text = "探索者名"
	name_edit.text = str(draft.get("name", ""))
	name_edit.custom_minimum_size.y = 52
	name_edit.text_changed.connect(func(value: String): draft_service.set_name(draft, value); _update_navigation_state())
	_content_host.add_child(name_edit)
	var age_box := SpinBox.new()
	age_box.min_value = draft_service.config.integer("investigator_age_min")
	age_box.max_value = draft_service.config.integer("investigator_age_max")
	age_box.value = int(draft.get("age", 28))
	age_box.custom_minimum_size.y = 52
	age_box.value_changed.connect(func(value: float): draft_service.set_age(draft, int(value)))
	_content_host.add_child(age_box)


func _build_occupations() -> void:
	for occupation in draft_service.occupation_catalog.occupations:
		var occupation_id := str(occupation.get("id", ""))
		var selected := occupation_id == str(draft.get("occupation_id", ""))
		var button := UIFactory.button(
			("◇ " if selected else "　") + str(occupation.get("display_name", occupation_id)),
			func(): select_occupation(occupation_id),
			&"NoxMenuButton"
		)
		button.tooltip_text = str(occupation.get("description", ""))
		_content_host.add_child(button)
	var selected_id := str(draft.get("occupation_id", ""))
	if not selected_id.is_empty():
		_content_host.add_child(UIFactory.separator())
		var selected := draft_service.occupation_catalog.get_occupation(selected_id)
		_content_host.add_child(UIFactory.label(str(selected.get("description", "")), &"BodyMuted"))
		_content_host.add_child(UIFactory.button(
			"おすすめ配分を適用", apply_recommended_build, &"PrimaryButton"
		))
		_content_host.add_child(UIFactory.button(
			"自分で詳細調整", next_stage, &"NoxChoiceButton"
		))
		_content_host.add_child(UIFactory.label("おすすめ適用後も、確認画面から詳細調整へ戻れます。", &"BodyMuted"))


func _build_abilities() -> void:
	_content_host.add_child(UIFactory.label("全能力は3から開始。12ポイントを加え、作成時上限8まで割り振ります。", &"BodyMuted"))
	for ability_id in ABILITY_NAMES.keys():
		var row := HBoxContainer.new()
		var name_label := UIFactory.label(ability_display_name(ability_id), &"Body", false)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		row.add_child(UIFactory.button("−", func(): change_ability(ability_id, -1), &"QuietButton"))
		row.add_child(UIFactory.label(str(draft.get("abilities", {}).get(ability_id, 3)), &"NumericLabel", false))
		row.add_child(UIFactory.button("＋", func(): change_ability(ability_id, 1), &"QuietButton"))
		_content_host.add_child(row)


func _build_skills(pool_id: String) -> void:
	if pool_id == "occupation" and str(draft.get("occupation_id", "")).is_empty():
		_content_host.add_child(UIFactory.label("先に職業を選んでください。", &"BodyMuted"))
		return
	var previous_category := ""
	for skill_id in visible_skill_ids(pool_id):
		var skill := draft_service.skill_catalog.get_skill(skill_id)
		var category := str(skill.get("category", ""))
		if category != previous_category:
			_content_host.add_child(UIFactory.section_label(ability_display_name(category)))
			previous_category = category
		var allocations: Dictionary = draft.get("skill_allocations", {})
		var field := "occupation_allocations" if pool_id == "occupation" else "free_allocations"
		var value := int(allocations.get(field, {}).get(skill_id, 0))
		var row := HBoxContainer.new()
		var label := UIFactory.label(skill_display_line(skill_id), &"Body", false)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.tooltip_text = str(skill.get("description", ""))
		row.add_child(label)
		row.add_child(UIFactory.button("−", func(): change_skill(skill_id, pool_id, -1), &"QuietButton"))
		row.add_child(UIFactory.label(str(value), &"NumericLabel", false))
		row.add_child(UIFactory.button("＋", func(): change_skill(skill_id, pool_id, 1), &"QuietButton"))
		_content_host.add_child(row)


func _build_review() -> void:
	var occupation := draft_service.occupation_catalog.get_occupation(str(draft.get("occupation_id", "")))
	_content_host.add_child(UIFactory.label("主人公　%s" % protagonist_name, &"BodyMuted"))
	_content_host.add_child(UIFactory.label("探索者　%s　／　%d歳　／　%s" % [draft.get("name", ""), draft.get("age", 0), occupation.get("display_name", "")], &"LocationTitle"))
	_content_host.add_child(UIFactory.separator())
	var ability_lines: PackedStringArray = []
	for ability_id in ABILITY_NAMES.keys(): ability_lines.append("%s %d" % [ability_display_name(ability_id), draft.get("abilities", {}).get(ability_id, 0)])
	_content_host.add_child(UIFactory.label("　／　".join(ability_lines), &"NoxBodyLabel"))
	_content_host.add_child(UIFactory.section_label("主技能"))
	var ranked_skills: Array[Dictionary] = []
	var allocations: Dictionary = draft.get("skill_allocations", {})
	var allocated_skill_ids: Array = allocations.get("occupation_allocations", {}).keys()
	for skill_id in allocations.get("free_allocations", {}).keys():
		if skill_id not in allocated_skill_ids: allocated_skill_ids.append(skill_id)
	for skill_id in allocated_skill_ids:
		var level := int(allocations.get("occupation_allocations", {}).get(skill_id, 0)) + int(allocations.get("free_allocations", {}).get(skill_id, 0))
		if level > 0: ranked_skills.append({"skill_id": str(skill_id), "level": level})
	ranked_skills.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.level) > int(b.level))
	for index in mini(6, ranked_skills.size()):
		var entry: Dictionary = ranked_skills[index]
		var skill := draft_service.skill_catalog.get_skill(str(entry.skill_id))
		_content_host.add_child(UIFactory.label("%s　Lv%d" % [skill.get("display_name", entry.skill_id), entry.level], &"NoxBodyLabel", false))
	var create_button := UIFactory.button("この探索者で境界へ進む", func(): finalize_creation(), &"PrimaryButton", not draft_service.can_finalize(draft))
	_content_host.add_child(create_button)
	_content_host.add_child(UIFactory.button("詳細を調整", func(): show_stage(STAGES.find("abilities")), &"NoxChoiceButton"))


func _build_complete() -> void:
	_content_host.add_child(UIFactory.label("探索者が作成されました。", &"LocationTitle"))
	_content_host.add_child(UIFactory.label("%sはノクスの案内を受け、最初の事件へ向かう準備を整えました。" % created_investigator.get("name", "探索者"), &"Body"))


func _update_navigation_state() -> void:
	if is_instance_valid(_next_button):
		_next_button.disabled = not can_advance()
	if is_instance_valid(_message_label):
		_message_label.text = ""


func _update_remaining_and_navigation() -> void:
	if is_instance_valid(_remaining_label):
		_remaining_label.text = _remaining_text()
	_update_navigation_state()

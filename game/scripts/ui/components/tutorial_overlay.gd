class_name TutorialOverlay
extends Control

signal closed

const PAGES: Array[Dictionary] = [
	{
		"index": "01  /  THE OFFICE",
		"title": "ノクスの拠点",
		"body": "ここは調査の合間に戻る拠点です。\n左のメニューからシナリオ、探索者、手掛かり、所持品、記録を確認できます。",
		"hint": "進行中の調査は自動保存されます。任意のタイミングで『セーブ』を選ぶこともできます。"
	},
	{
		"index": "02  /  INVESTIGATION",
		"title": "探索と選択",
		"body": "本文を読み、画面下部の選択肢から行動を決めます。\n選択肢は数字キーでも選べます。Enter / Space は、表示中なら全文表示、表示後なら次の段落へ進みます。",
		"hint": "同じ場所でも、手掛かり・所持品・過去の選択によって行動が変化します。"
	},
	{
		"index": "03  /  D100 CHECK",
		"title": "技能判定",
		"body": "判定では1D100を振り、技能値以下なら成功です。\n複数技能から選ぶ判定では、実際に使用した技能だけが成長候補になります。",
		"hint": "SAN判定は正気度の変化を扱うため、技能成長の対象にはなりません。"
	},
	{
		"index": "04  /  CONSEQUENCES",
		"title": "危険と記録",
		"body": "HPやSAN、所持品、手掛かり、永続状態は次の調査にも影響します。\n危険な選択には警告が表示されます。ロスト確定後は元に戻せません。",
		"hint": "迷ったら拠点の『操作の手引き』から、いつでもこの説明を読み直せます。"
	}
]

var _page := 0
var _index_label: Label
var _title_label: Label
var _body_label: Label
var _hint_label: Label
var _previous_button: Button
var _next_button: Button
var _panel: PanelContainer


func _ready() -> void:
	z_index = 1000
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	get_viewport().size_changed.connect(_apply_responsive_size)
	_apply_responsive_size()
	_refresh()


func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.014, 0.013, 0.88)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = UIPalette.SPACE_MD
	center.offset_right = -UIPalette.SPACE_MD
	center.offset_top = UIPalette.SPACE_MD
	center.offset_bottom = -UIPalette.SPACE_MD
	add_child(center)

	_panel = PanelContainer.new()
	_panel.theme_type_variation = &"MajorPanel"
	center.add_child(_panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", UIPalette.SPACE_MD)
	_panel.add_child(content)

	var mark := UIFactory.label("NOX  /  FIELD MANUAL", &"NoxLatinCaption")
	content.add_child(mark)
	_index_label = UIFactory.label("", &"NoxSectionLabel")
	content.add_child(_index_label)
	content.add_child(UIFactory.separator())
	_title_label = UIFactory.label("", &"NoxHubTitle")
	content.add_child(_title_label)
	_body_label = UIFactory.label("")
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_body_label)
	_hint_label = UIFactory.label("", &"NoxCaptionLabel")
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_hint_label)
	content.add_child(UIFactory.separator())

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	content.add_child(actions)
	var skip := UIFactory.button("閉じる", _finish, &"BackButton")
	actions.add_child(skip)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(spacer)
	_previous_button = UIFactory.button("前へ", _previous)
	actions.add_child(_previous_button)
	_next_button = UIFactory.button("次へ", _next)
	actions.add_child(_next_button)


func _apply_responsive_size() -> void:
	if not is_instance_valid(_panel):
		return
	var viewport_size := get_viewport_rect().size
	_panel.custom_minimum_size.x = minf(720.0, viewport_size.x - 32.0)
	_panel.custom_minimum_size.y = minf(460.0, viewport_size.y - 32.0)


func _refresh() -> void:
	var definition: Dictionary = PAGES[_page]
	_index_label.text = str(definition.index)
	_title_label.text = str(definition.title)
	_body_label.text = str(definition.body)
	_hint_label.text = "◇  " + str(definition.hint)
	_previous_button.disabled = _page == 0
	_next_button.text = "調査を始める" if _page == PAGES.size() - 1 else "次へ"
	_next_button.grab_focus()


func _previous() -> void:
	_page = maxi(0, _page - 1)
	_refresh()


func _next() -> void:
	if _page >= PAGES.size() - 1:
		_finish()
		return
	_page += 1
	_refresh()


func _finish() -> void:
	closed.emit()
	queue_free()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		_finish()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_LEFT:
		_previous()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_RIGHT:
		_next()
		get_viewport().set_input_as_handled()

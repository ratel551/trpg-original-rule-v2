extends Control

const ScenarioDrawGrimoire = preload("res://scripts/ui/components/scenario_draw_grimoire.gd")
const SkillSelectionOverlayScript = preload("res://scripts/ui/components/original_skill_selection_overlay.gd")
const ScenarioCatalogScript = preload("res://scripts/ui/components/original_scenario_catalog.gd")
const ReturnRewardPanelScript = preload("res://scripts/ui/components/original_return_reward_panel.gd")
const PageRestorationOverlayScript = preload("res://scripts/ui/components/page_restoration_overlay.gd")
const OriginalHubScreenScript = preload("res://scripts/ui/screens/original_hub_screen.gd")
const OriginalInvestigatorRecordScreenScript = preload("res://scripts/ui/screens/original_investigator_record_screen.gd")
const OriginalGrimoireScreenScript = preload("res://scripts/ui/screens/original_grimoire_screen.gd")
const V3GameScreenScript = preload("res://scripts/v3/ui/v3_game_screen.gd")

const VERSION_LABEL := (
	"v0.2.0"
)
const NOX_OFFICE_BACKGROUND := (
	"res://assets/ui/backgrounds/nox_office_review_usable_v1.png"
)
const NOX_TITLE_BACKGROUND := (
	"res://assets/ui/backgrounds/nox_title_office_v1.png"
)
const NOX_ARCHIVE_BACKGROUND := (
	"res://assets/ui/backgrounds/nox_archive_desk_v1.png"
)
const NOX_LOST_BACKGROUND := (
	"res://assets/ui/backgrounds/nox_lost_archive_v1.png"
)
const COLOR_BG := UIPalette.BACKGROUND
const COLOR_PANEL := UIPalette.PANEL
const COLOR_PANEL_ALT := UIPalette.PANEL_SOFT
const COLOR_TEXT := UIPalette.TEXT
const COLOR_MUTED := UIPalette.TEXT_MUTED
const COLOR_ACCENT := UIPalette.ACCENT
const COLOR_DANGER := UIPalette.DANGER

var _screen: VBoxContainer
var _root_margin: MarginContainer
var _root_scroll: ScrollContainer
var _background_plate: TextureRect
var _background_scrim: ColorRect
var _ambient_layer: ColorRect
var _attribute_sets: Array[Dictionary] = []
var _selected_attribute_index: int = -1
var _occupation_ids: Array[String] = []
var _adaptive_boxes: Array[BoxContainer] = []
var _adaptive_grids: Array[GridContainer] = []
var _scenario_cards: Array[ScenarioCard] = []
var _status_label: Label
var _choice_panel: ChoiceListPanel
var _active_story_panel: StoryTextPanel
var _back_action: Callable
var _input_locked := false
var _active_dice_panel: DiceRollPanel
var _active_creation_screen: InvestigatorCreationScreen
var _active_original_creation_screen: OriginalInvestigatorCreationScreen
var _active_boundary_panel: BoundaryRingCheckPanel
var _active_skill_overlay: Control
var _original_last_ending_result: Dictionary = {}
var _original_inline_result: Dictionary = {}
var _original_pending_notifications: Array[Dictionary] = []
var _last_ending_new := true
var _runtime_settings := {
	"bgm_volume": 0.8,
	"se_volume": 0.8,
	"voice_volume": 0.8,
	"text_speed": 1.0,
	"dice_speed": 1.0,
	"ui_scale": 1.0,
	"log_amount": "standard",
	"screen_mode": "windowed",
	"resolution": "1600x900",
	"allow_unused_creation_points": false
}
var _sound_hooks := UISoundHooks.new()
var _procedural_audio: ProceduralAudioPlayer
var _visual_resolver := VisualAssetResolver.new()
var _responsive_rebuild: Callable
var _responsive_initialized := false
var _last_mobile_layout := false
var _last_short_layout := false
var _responsive_rebuild_pending := false
var _tutorial_overlay: TutorialOverlay
var _last_voice_context := ""
var _active_v3_screen: V3GameScreen

func _ready() -> void:
	_sync_content_scale()
	_build_shell()
	_procedural_audio = ProceduralAudioPlayer.new()
	add_child(_procedural_audio)
	_procedural_audio.setup()
	_sound_hooks.play_requested.connect(_procedural_audio.play_event)
	_apply_audio_settings(_current_settings())
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_show_title()


func _on_viewport_size_changed() -> void:
	_sync_content_scale()
	_update_responsive_layout()
	call_deferred("_apply_formal_typography")


func _apply_formal_typography() -> void:
	if is_instance_valid(_screen):
		FormalTypography.apply(_screen, _layout_size().x < UIPalette.BREAKPOINT_MOBILE)


func _sync_content_scale() -> void:
	var window_size := get_window().size
	var target := (
		window_size
		if window_size.x < int(UIPalette.BREAKPOINT_MOBILE)
		else Vector2i(1600, 900)
	)
	if get_tree().root.content_scale_size != target:
		get_tree().root.content_scale_size = target


func _build_shell() -> void:
	theme = load("res://ui/theme/trpg_theme.tres")
	var background := ColorRect.new()
	background.color = COLOR_BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	_background_plate = TextureRect.new()
	_background_plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background_plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background_plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_background_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background_plate.visible = false
	add_child(_background_plate)

	_background_scrim = ColorRect.new()
	_background_scrim.color = UIPalette.NOX_INK
	_background_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background_scrim.visible = false
	add_child(_background_scrim)

	_ambient_layer = ColorRect.new()
	_ambient_layer.color = UIPalette.BACKGROUND_RAISED
	_ambient_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ambient_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ambient_layer.modulate.a = 0.35
	add_child(_ambient_layer)

	_root_margin = MarginContainer.new()
	_root_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root_margin)

	_root_scroll = ScrollContainer.new()
	_root_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_root_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_margin.add_child(_root_scroll)

	_screen = VBoxContainer.new()
	_screen.custom_minimum_size = Vector2(320, 0)
	_screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_screen.add_theme_constant_override("separation", UIPalette.SPACE_MD)
	_root_scroll.add_child(_screen)
	_update_responsive_layout()

func _style_box(color: Color, radius: int, content_margin: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.corner_radius_top_left = radius
	box.corner_radius_top_right = radius
	box.corner_radius_bottom_left = radius
	box.corner_radius_bottom_right = radius
	box.content_margin_left = content_margin
	box.content_margin_right = content_margin
	box.content_margin_top = content_margin
	box.content_margin_bottom = content_margin
	return box

func _clear_screen() -> void:
	get_viewport().gui_release_focus()
	if is_instance_valid(_active_skill_overlay):
		_active_skill_overlay.queue_free()
	_active_skill_overlay = null
	var children := _screen.get_children()
	children.reverse()
	for child in children:
		child.queue_free()
	_adaptive_boxes.clear()
	_adaptive_grids.clear()
	_scenario_cards.clear()
	_choice_panel = null
	_active_story_panel = null
	_active_creation_screen = null
	_active_v3_screen = null
	_back_action = Callable()
	_input_locked = false
	_root_scroll.scroll_vertical = 0
	_screen.custom_minimum_size.y = 0
	_background_plate.visible = false
	_background_scrim.visible = false
	_ambient_layer.visible = true
	call_deferred("_apply_formal_typography")

func _activate_nox_backdrop(
	texture_path: String = "",
	darkness: float = 0.18
	) -> void:
	var resolved_path := (
		NOX_OFFICE_BACKGROUND if texture_path.is_empty() else texture_path
	)
	if not ResourceLoader.exists(resolved_path):
		resolved_path = NOX_OFFICE_BACKGROUND
	_background_plate.texture = load(resolved_path)
	_background_plate.visible = true
	_background_scrim.color = UIPalette.NOX_INK
	_background_scrim.color.a = clampf(darkness, 0.0, 0.8)
	_background_scrim.visible = true
	_ambient_layer.visible = false
	_screen.custom_minimum_size.y = maxf(
		640.0,
		_layout_size().y - float(UIPalette.SPACE_XL)
	)

func _activate_archive_backdrop(darkness: float = 0.28) -> void:
	_activate_nox_backdrop(NOX_ARCHIVE_BACKGROUND, darkness)
	if is_instance_valid(_procedural_audio):
		_procedural_audio.set_ambience("nox_office")

func _activate_current_backdrop(darkness: float = 0.36) -> void:
	if AppState.active_runner == null:
		_activate_archive_backdrop(darkness)
		return
	var assets := _visual_resolver.resolve(
		str(AppState.current_scenario().get("scenario_id", "")),
		AppState.current_scene()
	)
	_activate_nox_backdrop(
		str(assets.get("background_image", NOX_ARCHIVE_BACKGROUND)),
		darkness
	)
	_set_scene_audio(assets)


func _set_scene_audio(assets: Dictionary) -> void:
	if not is_instance_valid(_procedural_audio):
		return
	var ambience_id := str(assets.get("ambience", ""))
	if not ambience_id.is_empty():
		_procedural_audio.set_ambience(ambience_id)
	var cue_id := str(assets.get("voice_cue", ""))
	var context := "%s:%s:%s" % [
		str(AppState.current_scenario().get("scenario_id", "")),
		str(AppState.current_scene().get("scene_id", "")),
		cue_id
	]
	if not cue_id.is_empty() and context != _last_voice_context:
		_last_voice_context = context
		_procedural_audio.play_voice_cue(cue_id)

func _constrain_width(control: Control, limit: float = 920.0) -> void:
	control.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	control.custom_minimum_size.x = minf(
		limit,
		maxf(300.0, _layout_size().x - 48.0)
	)

func _layout_size() -> Vector2:
	# Canvas stretch keeps the viewport at its design resolution. Layout
	# breakpoints must follow the actual window, especially after live resize.
	return Vector2(get_window().size)

func _heading(text: String, subtitle: String = "") -> void:
	var eyebrow := UIFactory.label(
		"NOX  /  PRIVATE INVESTIGATION OFFICE",
		&"NoxLatinCaption"
	)
	_screen.add_child(eyebrow)
	var title := UIFactory.label(text, &"NoxHubTitle")
	_screen.add_child(title)
	if not subtitle.is_empty():
		var description := UIFactory.label(subtitle, &"NoxCaptionLabel")
		_screen.add_child(description)
	_screen.add_child(UIFactory.separator())

func _label(text: String, muted: bool = false) -> Label:
	return UIFactory.label(text, &"CaptionLabel" if muted else &"")

func _button(
	text: String,
	callback: Callable,
	disabled: bool = false,
	variation: StringName = &""
	) -> Button:
	return UIFactory.button(text, callback, variation, disabled)

func _loadout_toggle(label_text: String, changed: Callable) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"NoxChoiceButton"
	button.toggle_mode = true
	button.button_pressed = true
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.set_meta("loadout_toggle", true)
	var refresh_text := func(enabled: bool) -> void:
		button.text = "%s  %s" % ["◆" if enabled else "◇", label_text]
	refresh_text.call(true)
	button.toggled.connect(func(enabled: bool) -> void:
		refresh_text.call(enabled)
		changed.call(enabled)
	)
	return button

func _card(variation: StringName = &"") -> VBoxContainer:
	var content := UIFactory.panel_content(variation)
	var panel := UIFactory.panel_from_content(content)
	_constrain_width(panel, 760.0)
	_screen.add_child(panel)
	return content

func _adaptive_box() -> BoxContainer:
	var box := BoxContainer.new()
	_constrain_width(box, 980.0)
	box.add_theme_constant_override("separation", 14)
	_adaptive_boxes.append(box)
	_update_box_orientation(box)
	return box

func _adaptive_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UIPalette.SPACE_XS)
	grid.add_theme_constant_override("v_separation", UIPalette.SPACE_XS)
	_adaptive_grids.append(grid)
	grid.columns = (
		2
		if _layout_size().x < UIPalette.BREAKPOINT_COMPACT
		else 4
	)
	return grid

func _update_responsive_layout() -> void:
	if not is_instance_valid(_root_margin):
		return
	var width := _layout_size().x
	var mobile_layout := width < UIPalette.BREAKPOINT_MOBILE
	var short_layout := _layout_size().y < 800.0
	var layout_changed := (
		_responsive_initialized
		and (
			mobile_layout != _last_mobile_layout
			or short_layout != _last_short_layout
		)
	)
	_last_mobile_layout = mobile_layout
	_last_short_layout = short_layout
	_responsive_initialized = true
	var horizontal_margin := (
		UIPalette.SPACE_SM
		if width < UIPalette.BREAKPOINT_MOBILE
		else (UIPalette.SPACE_MD if width < UIPalette.BREAKPOINT_COMPACT else UIPalette.SPACE_LG)
	)
	_root_margin.add_theme_constant_override("margin_left", horizontal_margin)
	_root_margin.add_theme_constant_override("margin_right", horizontal_margin)
	_root_margin.add_theme_constant_override("margin_top", UIPalette.SPACE_MD)
	_root_margin.add_theme_constant_override("margin_bottom", UIPalette.SPACE_MD)
	for box in _adaptive_boxes:
		if is_instance_valid(box):
			_update_box_orientation(box)
	for grid in _adaptive_grids:
		if is_instance_valid(grid):
			grid.columns = (
				2
				if width < UIPalette.BREAKPOINT_COMPACT
				else 4
			)
	for card in _scenario_cards:
		if is_instance_valid(card):
			card.set_compact(width < UIPalette.BREAKPOINT_COMPACT)
	if (
		layout_changed
		and _responsive_rebuild.is_valid()
		and not _input_locked
		and not _responsive_rebuild_pending
	):
		_responsive_rebuild_pending = true
		call_deferred("_rebuild_responsive_screen")


func _rebuild_responsive_screen() -> void:
	_responsive_rebuild_pending = false
	if _responsive_rebuild.is_valid() and not _input_locked:
		_responsive_rebuild.call()

func _update_box_orientation(box: BoxContainer) -> void:
	box.vertical = (
		_layout_size().x < UIPalette.BREAKPOINT_COMPACT
	)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit or focus is SpinBox:
		return
	if event.keycode in [KEY_ENTER, KEY_SPACE] and is_instance_valid(_active_story_panel):
		if _active_story_panel.is_revealing():
			_active_story_panel.reveal_all()
			get_viewport().set_input_as_handled()
			return
		if _active_story_panel.has_unread_pages():
			_active_story_panel.advance_page()
			get_viewport().set_input_as_handled()
			return
	if _input_locked:
		if event.keycode in [KEY_ENTER, KEY_SPACE, KEY_ESCAPE]:
			if is_instance_valid(_active_dice_panel):
				_active_dice_panel._skip_requested = true
			get_viewport().set_input_as_handled()
		return
	if event.keycode >= KEY_1 and event.keycode <= KEY_9:
		if (
			is_instance_valid(_choice_panel)
			and _choice_panel.visible
			and _choice_panel.activate_number(event.keycode - KEY_0)
		):
			get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_UP and is_instance_valid(_choice_panel) and _choice_panel.visible:
		if _choice_panel.focus_relative(-1):
			get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_DOWN and is_instance_valid(_choice_panel) and _choice_panel.visible:
		if _choice_panel.focus_relative(1):
			get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_ESCAPE and _back_action.is_valid():
		_sound_hooks.request(UISoundHooks.CANCEL)
		_back_action.call()
		get_viewport().set_input_as_handled()
		return
	if str(AppState.scenario_session.get("session_state", "")) == "ACTIVE":
		match event.keycode:
			KEY_L:
				_show_log_screen()
			KEY_I:
				_show_collection_screen()
			KEY_C:
				_show_investigator_status()
			_:
				return
		get_viewport().set_input_as_handled()

func _show_title() -> void:
	_clear_screen()
	_responsive_rebuild = _show_title
	_back_action = func() -> void: get_tree().quit()
	_activate_nox_backdrop(NOX_TITLE_BACKGROUND, 0.1)
	if is_instance_valid(_procedural_audio):
		_procedural_audio.set_ambience("nox_office")
	var spacer_top := Control.new()
	spacer_top.custom_minimum_size.y = (
		30
		if _layout_size().x < UIPalette.BREAKPOINT_MOBILE
		else 72
	)
	_screen.add_child(spacer_top)
	var title_block := VBoxContainer.new()
	title_block.custom_minimum_size.x = minf(
		390.0,
		_layout_size().x - 32.0
	)
	title_block.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	title_block.add_theme_constant_override("separation", UIPalette.SPACE_XS)
	_screen.add_child(title_block)
	var archive := UIFactory.label(
		"NOX ARCHIVE",
		&"NoxLatinCaption",
		false
	)
	title_block.add_child(archive)
	var logo := UIFactory.label("TRPG", &"NoxLatinTitle", false)
	logo.add_theme_font_size_override(
		"font_size",
		46
		if _layout_size().x < UIPalette.BREAKPOINT_MOBILE
		else 58
	)
	title_block.add_child(logo)
	var concept := UIFactory.label(
		"継続探索者型 ORIGINAL RULE HORROR RPG",
		&"NoxCaptionLabel"
	)
	title_block.add_child(concept)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 56
	_screen.add_child(spacer)
	var menu := VBoxContainer.new()
	menu.custom_minimum_size.x = minf(
		320.0,
		_layout_size().x - 32.0
	)
	menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	menu.add_theme_constant_override("separation", UIPalette.SPACE_XS)
	_screen.add_child(menu)
	menu.add_child(UIFactory.label("調査記録", &"NoxSectionLabel", false))
	var v3_game := NoxMenuButton.new()
	v3_game.setup("ORIGINAL RULE v3  /  一本の旅", _show_v3_mode)
	menu.add_child(v3_game)
	var new_game := NoxMenuButton.new()
	new_game.setup("はじめから", _show_player_creation)
	menu.add_child(new_game)
	var continue_game := NoxMenuButton.new()
	continue_game.setup(
		"続きから",
		_show_save_select,
		not AppState.save_service.has_save() and not AppState.original_flow.has_save()
	)
	menu.add_child(continue_game)
	var settings := NoxMenuButton.new()
	settings.setup("設定", func() -> void: _show_settings(_show_title))
	menu.add_child(settings)
	var exit := NoxMenuButton.new()
	exit.setup("終了", func() -> void: get_tree().quit())
	menu.add_child(exit)
	_status_label = _label(AppState.last_message, true)
	menu.add_child(_status_label)
	var page_space := Control.new()
	page_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_screen.add_child(page_space)
	var version := UIFactory.label(VERSION_LABEL, &"NoxCaptionLabel", false)
	_screen.add_child(version)
	v3_game.grab_focus()

func _show_v3_mode() -> void:
	_clear_screen()
	_responsive_rebuild = Callable()
	_back_action = _show_title
	_activate_nox_backdrop(NOX_TITLE_BACKGROUND, 0.14)
	_active_v3_screen = V3GameScreenScript.new()
	_active_v3_screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_active_v3_screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_active_v3_screen.exit_requested.connect(_show_title)
	_active_v3_screen.backdrop_requested.connect(func(path: String, darkness: float) -> void:
		_activate_nox_backdrop(path, darkness)
	)
	_screen.add_child(_active_v3_screen)

func _show_save_select() -> void:
	# Prefer the legacy slot while a legacy player is already active.  The two
	# rule systems intentionally keep independent saves, so the mere presence of
	# a v2 save must not hide a legacy slot that the current flow just created.
	if AppState.player_account.is_empty() and AppState.original_flow.has_save():
		_show_original_save_select()
		return
	_clear_screen()
	_responsive_rebuild = _show_save_select
	_back_action = _show_title
	_activate_archive_backdrop(0.26)
	_heading("続きから", "保存されている探索者記録を選択します。")
	var loaded := AppState.save_service.load_all()
	if loaded.is_empty():
		var empty_card := _card()
		empty_card.add_child(_label(
			"利用可能なセーブデータはありません。",
			true
		))
		empty_card.add_child(_button(
			"タイトルへ戻る",
			_show_title,
			false,
			&"BackButton"
		))
		return
	var account: Dictionary = loaded.get("player_account", {})
	var investigator: Dictionary = loaded.get("investigator", {})
	var session: Dictionary = loaded.get("scenario_session", {})
	var card := _card(&"MajorPanel")
	card.add_child(UIFactory.section_label("SAVE SLOT 01"))
	card.add_child(UIFactory.label(
		str(investigator.get("name", "探索者未作成")),
		&"NoxNameLabel"
	))
	if not investigator.is_empty():
		card.add_child(_label(
			"SAN %d / %d  /  HP %d / %d" % [
				int(investigator.get("current_san", 0)),
				int(investigator.get("derived_stats", {}).get("max_san", 99)),
				int(investigator.get("current_hp", 0)),
				int(investigator.get("derived_stats", {}).get("max_hp", 0))
			]
		))
	var scenario_title := "拠点"
	var scenario_id := str(session.get("scenario_id", ""))
	if not scenario_id.is_empty():
		var scenario := AppState.scenario_repository.get_scenario(scenario_id)
		scenario_title = str(scenario.get("title", "進行中シナリオ"))
	card.add_child(_label(
		"プレイ中  %s\n最終保存  %s\nプレイ時間  記録なし（既存形式に項目なし）\n状態  %s" % [
			scenario_title,
			str(loaded.get("saved_at", account.get("updated_at", "不明"))),
			"ロスト" if str(investigator.get("status", "")) == "LOST" else "継続可能"
		],
		true
	))
	card.add_child(_button("この記録から続ける", _continue_game))
	card.add_child(_button(
		"記録を削除",
		_confirm_delete_save,
		false,
		&"DangerButton"
	))
	_screen.add_child(_button(
		"タイトルへ戻る",
		_show_title,
		false,
		&"BackButton"
	))


func _show_original_save_select() -> void:
	_clear_screen()
	_responsive_rebuild = _show_original_save_select
	_back_action = _show_title
	_activate_archive_backdrop(0.26)
	_heading("続きから", "Original Rule v2の主人公記録を読み込みます。")
	var loaded := AppState.original_flow.load_game()
	if not bool(loaded.get("success", false)):
		_screen.add_child(UIFactory.label("記録を読み込めませんでした。", &"NoxCaptionLabel"))
		_screen.add_child(_button("タイトルへ戻る", _show_title, false, &"BackButton"))
		return
	var protagonist := AppState.original_flow.protagonist()
	var investigator := AppState.original_flow.active_investigator()
	var content := UIFactory.panel_content(&"NoxOverlayPanel", UIPalette.SPACE_MD)
	content.add_child(UIFactory.section_label("ORIGINAL RULE / SAVE V2"))
	content.add_child(UIFactory.label("主人公　%s" % protagonist.get("name", "あなた"), &"NoxNameLabel"))
	content.add_child(UIFactory.label(
		"探索者　%s\n頁 %d　頁片 %d\n状態　%s" % [
			investigator.get("name", "未作成"), protagonist.get("pages", 0),
			protagonist.get("page_fragments", 0),
			"調査中" if AppState.original_flow.runtime != null else "拠点"
		], &"NoxBodyLabel"
	))
	content.add_child(_button("この記録から続ける", _continue_original_game))
	_screen.add_child(UIFactory.panel_from_content(content))
	_screen.add_child(_button("タイトルへ戻る", _show_title, false, &"BackButton"))


func _continue_original_game() -> void:
	AppState.use_original_v2 = true
	var flow = AppState.original_flow
	if flow.active_investigator().is_empty():
		if flow.prologue_stage() == "meeting":
			_show_nox_prologue(false)
		else:
			_show_investigator_creation()
	elif flow.runtime != null:
		_show_scenario_play()
	elif not flow.prologue_completed():
		_show_nox_prologue(true)
	else:
		_show_home()

func _confirm_delete_save() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "セーブデータの削除"
	dialog.dialog_text = (
		"この探索者記録と内部バックアップを削除します。\n"
		+ "この操作は元に戻せません。"
	)
	dialog.exclusive = true
	dialog.ok_button_text = "削除する"
	dialog.cancel_button_text = "キャンセル"
	add_child(dialog)
	dialog.confirmed.connect(func() -> void:
		if AppState.save_service.delete_all():
			AppState.player_account = {}
			AppState.investigator = {}
			AppState.scenario_session = {}
			AppState.active_runner = null
			dialog.queue_free()
			_show_save_select()
		else:
			dialog.dialog_text = AppState.save_service.last_error
	)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(560, 260))

func _continue_game() -> void:
	if not AppState.load_game():
		if is_instance_valid(_status_label):
			_status_label.text = AppState.last_message
		else:
			_show_dialog("ロードできません", AppState.last_message)
		return
	_apply_display_settings(_current_settings())
	if AppState.player_account.is_empty():
		_show_title()
	elif AppState.investigator.is_empty():
		if _prologue_stage() == "meeting":
			_show_nox_prologue(false)
		else:
			_show_investigator_creation()
	elif not _prologue_completed():
		_show_nox_prologue(true)
	elif str(AppState.scenario_session.get("session_state", "")) == "ACTIVE":
		_show_scenario_play()
	else:
		_show_home()

func _show_player_creation() -> void:
	_clear_screen()
	_responsive_rebuild = _show_player_creation
	_back_action = _show_title
	_activate_archive_backdrop(0.24)
	_heading("物語を始める", "ノクスから届いた招待状には、あなたの名前を書く欄がある。")
	var card := _card(&"MajorPanel")
	card.add_child(_label("主人公の名前"))
	var display_name := LineEdit.new()
	display_name.placeholder_text = "ノクスがあなたを呼ぶ名前"
	display_name.max_length = 24
	card.add_child(display_name)
	var message := _label("", true)
	card.add_child(message)
	card.add_child(_label(
		"これは物語を受け継ぐ主人公の名前です。現場へ向かう探索者の名前・能力・技能は、ノクスと出会った後に別の記録として作成します。",
		true
	))
	card.add_child(_button("この名前で扉を開く", func() -> void:
		var entered := display_name.text.strip_edges()
		if entered.is_empty():
			message.text = "表示名を入力してください。"
			return
		AppState.use_original_v2 = true
		var result := AppState.original_flow.new_game(entered)
		if not bool(result.get("success", false)):
			message.text = "新しい記録を作成できません。"
			return
		_show_nox_prologue(false)
	))
	card.add_child(_button("戻る", _show_title))

func _show_investigator_creation() -> void:
	if AppState.use_original_v2:
		_show_original_investigator_creation()
		return
	_clear_screen()
	_responsive_rebuild = _show_investigator_creation
	_back_action = _show_title
	_activate_archive_backdrop(0.34)
	var draft := AppState.get_creation_draft()
	if draft.is_empty():
		draft = AppState.investigator_service.creation_service.new_draft()
		if not AppState.player_account.is_empty():
			draft["name"] = str(AppState.player_account.get("display_name", ""))
		AppState.save_creation_draft(draft)
	var creation_screen := InvestigatorCreationScreen.new()
	_active_creation_screen = creation_screen
	creation_screen.setup(
		AppState.investigator_service.creation_service,
		draft,
		_layout_size().x < UIPalette.BREAKPOINT_MOBILE,
		AppState.investigator_service.roll_attribute_set,
		bool(AppState.player_account.get("settings", {}).get(
			"allow_unused_creation_points", false
		))
	)
	creation_screen.draft_changed.connect(func(updated_draft: Dictionary) -> void:
		AppState.save_creation_draft(updated_draft)
	)
	creation_screen.creation_confirmed.connect(func(final_draft: Dictionary) -> void:
		AppState.create_investigator(
			str(final_draft.get("name", "")).strip_edges(),
			int(final_draft.get("age", 28)),
			str(final_draft.get("occupation_id", "")),
			final_draft.get("attributes", {}),
			final_draft
		)
		if _prologue_completed():
			_show_investigator_status()
		else:
			_set_prologue_progress("registered", false)
			_show_nox_prologue(true)
	)
	creation_screen.cancel_requested.connect(func() -> void:
		_show_title()
	)
	_screen.add_child(creation_screen)


func _show_nox_prologue(after_registration: bool) -> void:
	if AppState.use_original_v2:
		_show_original_nox_prologue(after_registration)
		return
	_clear_screen()
	_responsive_rebuild = func() -> void: _show_nox_prologue(after_registration)
	_back_action = _show_title
	_activate_nox_backdrop("", 0.16)
	if is_instance_valid(_procedural_audio):
		_procedural_audio.set_ambience("nox_office")
	if is_instance_valid(_procedural_audio) and _last_voice_context != "prologue:nox":
		_last_voice_context = "prologue:nox"
		_procedural_audio.play_voice_cue("nox")
	var prologue := NoxPrologueScreen.new()
	prologue.setup(
		str(AppState.player_account.get("display_name", "あなた")),
		after_registration,
		_layout_size().x < UIPalette.BREAKPOINT_MOBILE
	)
	prologue.motive_chosen.connect(func(motive_id: String, motive_label: String) -> void:
		var progress: Dictionary = AppState.player_account.get(
			"global_progress", {}
		).duplicate(true)
		progress["investigator_motive"] = motive_id
		progress["investigator_motive_label"] = motive_label
		AppState.player_account["global_progress"] = progress
		AppState.autosave()
	)
	prologue.completed.connect(func() -> void:
		if after_registration:
			_set_prologue_progress("complete", true)
			_show_home()
		else:
			_set_prologue_progress("creation", false)
			_show_investigator_creation()
	)
	_screen.add_child(prologue)


func _show_original_nox_prologue(after_registration: bool) -> void:
	_clear_screen()
	_responsive_rebuild = func() -> void: _show_original_nox_prologue(after_registration)
	_back_action = _show_title
	_activate_nox_backdrop("", 0.16)
	var flow = AppState.original_flow
	var prologue := NoxPrologueScreen.new()
	prologue.setup(
		str(flow.protagonist().get("name", "あなた")), after_registration,
		_layout_size().x < UIPalette.BREAKPOINT_MOBILE
	)
	prologue.motive_chosen.connect(flow.set_motive)
	prologue.completed.connect(func() -> void:
		if after_registration:
			flow.set_prologue("complete", true)
			_show_original_home()
		else:
			flow.set_prologue("creation", false)
			_show_original_investigator_creation()
	)
	_screen.add_child(prologue)


func _show_original_investigator_creation() -> void:
	_clear_screen()
	_responsive_rebuild = _show_original_investigator_creation
	_back_action = _show_title
	_activate_archive_backdrop(0.34)
	var flow = AppState.original_flow
	var creation := OriginalInvestigatorCreationScreen.new()
	_active_original_creation_screen = creation
	creation.setup(
		flow.drafts, {}, str(flow.protagonist().get("name", "あなた")),
		_layout_size().x < UIPalette.BREAKPOINT_MOBILE
	)
	creation.creation_confirmed.connect(func(investigator: Dictionary) -> void:
		var registration := flow.register_created_investigator(investigator)
		if not bool(registration.get("success", false)):
			_show_dialog("記録できません", "%s" % [registration.get("errors", [])])
			return
		flow.set_prologue("registered", false)
		_show_original_nox_prologue(true)
	)
	creation.cancel_requested.connect(_show_title)
	_screen.add_child(creation)


func _show_original_home() -> void:
	_clear_screen()
	_responsive_rebuild = _show_original_home
	_back_action = _show_title
	_activate_nox_backdrop(
		_visual_resolver.asset_path("bg_hub_nox_office", FormalUIAssets.HUB_BACKGROUND),
		0.08
	)
	var flow = AppState.original_flow
	var investigator := flow.active_investigator()
	var protagonist := flow.protagonist()
	var has_active := flow.runtime != null and str(flow.runtime.session.get("session_state", "")) == "ACTIVE"
	var hub := OriginalHubScreenScript.new()
	hub.setup(protagonist, investigator, flow.eligible_draw_count(), {
		"continue": _show_original_scenario_play,
		"scenarios": _show_original_scenario_select,
		"grimoire": _show_original_grimoire,
		"investigator": _show_original_investigator_status,
		"archive": _show_original_scenario_select,
		"settings": func() -> void: _show_settings(_show_original_home),
		"save": func() -> void: flow.saves.save_game(); _show_inline_feedback("セーブ", "主人公と探索者の記録を保存しました。", "neutral", 0.9),
		"title": _show_title
	}, _layout_size().x < UIPalette.BREAKPOINT_MOBILE, has_active)
	_screen.add_child(hub)
	if flow.development_review_enabled():
		var review_button := _button(
			"開発レビュー：頁片を10片補う",
			func() -> void:
				var grant := flow.grant_development_fragments(10)
				if bool(grant.get("success", false)):
					_show_original_home()
				else:
					_show_dialog("補助できません", str(grant.get("error", "不明な理由"))),
			false, &"BackButton"
		)
		review_button.tooltip_text = "--midgame-review を指定したdevelopment版だけに表示されます。"
		_screen.add_child(review_button)


func _show_original_grimoire() -> void:
	_clear_screen()
	_responsive_rebuild = _show_original_grimoire
	_back_action = _show_original_home
	_activate_nox_backdrop(FormalUIAssets.GRIMOIRE_BACKGROUND, 0.1)
	var flow = AppState.original_flow
	var grimoire_screen := OriginalGrimoireScreenScript.new()
	grimoire_screen.setup(flow.protagonist(), flow.eligible_draw_count(), _layout_size().x < UIPalette.BREAKPOINT_MOBILE)
	grimoire_screen.draw_requested.connect(func() -> void:
		var result := flow.draw_scenario("draw_%d" % Time.get_ticks_usec())
		await _present_scenario_draw(result)
		_show_original_grimoire())
	grimoire_screen.back_requested.connect(_show_original_home)
	_screen.add_child(grimoire_screen)


func _show_original_investigator_status() -> void:
	_clear_screen()
	_responsive_rebuild = _show_original_investigator_status
	_back_action = _show_original_home
	_activate_nox_backdrop(FormalUIAssets.INVESTIGATOR_BACKGROUND, 0.12)
	var investigator := AppState.original_flow.active_investigator()
	var record := OriginalInvestigatorRecordScreenScript.new()
	record.setup(investigator, _layout_size().x < UIPalette.BREAKPOINT_MOBILE)
	record.growth_requested.connect(func(skill_id: String) -> void:
		var result := AppState.original_flow.grow_skill(skill_id)
		if bool(result.get("success", false)):
			_show_original_investigator_status()
		else:
			_show_inline_feedback("成長できません", "成長点または条件を確認してください。", "erosion", 0.9)
	)
	record.relic_equip_requested.connect(func(relic_id: String) -> void: AppState.original_flow.equip_relic(relic_id); _show_original_investigator_status())
	record.relic_unequip_requested.connect(func() -> void: AppState.original_flow.unequip_relic(); _show_original_investigator_status())
	record.back_requested.connect(_show_original_home)
	_screen.add_child(record)


func _show_original_scenario_select() -> void:
	_clear_screen()
	_responsive_rebuild = _show_original_scenario_select
	_back_action = _show_original_home
	_activate_nox_backdrop(FormalUIAssets.SCENARIO_ARCHIVE_BACKGROUND, 0.12)
	var heading := SectionHeading.new()
	heading.setup("SCENARIO ARCHIVE / 調査目録", "シナリオを選ぶ")
	_screen.add_child(heading)
	_screen.add_child(UIFactory.label("ノクスの魔導書に記された事件。未解放の記録も輪郭だけが残っています。", &"ArchiveMeta"))
	var entries := AppState.original_flow.scenario_library_entries()
	var catalog := ScenarioCatalogScript.new()
	catalog.setup(entries, _layout_size().x < UIPalette.BREAKPOINT_MOBILE)
	catalog.launch_requested.connect(_start_original_scenario)
	_screen.add_child(catalog)
	var back := TextChoice.new(); back.setup(0, "拠点へ戻る", _show_original_home); _screen.add_child(back)


func _present_scenario_draw(draw_result: Dictionary) -> void:
	var overlay := ColorRect.new()
	overlay.name = "ScenarioDrawOverlay"
	overlay.color = Color(0.015, 0.012, 0.018, 0.96)
	overlay.z_index = 120
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var grimoire := ScenarioDrawGrimoire.new()
	grimoire.setup(_layout_size().x < UIPalette.BREAKPOINT_MOBILE)
	center.add_child(grimoire)
	await grimoire.present(draw_result)
	_sound_hooks.request(UISoundHooks.SCENARIO_REVEAL)
	await get_tree().create_timer(0.85).timeout
	overlay.queue_free()


func _start_original_scenario(scenario_id: String) -> void:
	var result := AppState.original_flow.start_scenario(scenario_id)
	if not bool(result.get("success", false)):
		_show_dialog("開始できません", str(result.get("error", result.get("errors", "不明な理由"))))
		return
	_show_original_scenario_play()


func _show_original_scenario_play() -> void:
	var flow = AppState.original_flow
	if flow.runtime == null:
		_show_original_home()
		return
	if str(flow.runtime.session.get("session_state", "")) != "ACTIVE":
		_show_original_ending()
		return
	_clear_screen()
	_responsive_rebuild = _show_original_scenario_play
	_back_action = func(): _show_dialog("調査中です", "進行は自動保存されています。")
	var scenario: Dictionary = flow.current_scenario
	var scene: Dictionary = flow.runtime.current_scene()
	var present_scene := scene.duplicate(true)
	present_scene["background_id"] = str(scene.get("metadata", {}).get("background_id", ""))
	var assets := _visual_resolver.resolve(str(scenario.get("scenario_id", "")), present_scene)
	# Keep authored scenario art dominant; foreground UI supplies its own local
	# contrast and does not require a heavy full-screen scrim.
	_activate_nox_backdrop(str(assets.get("background_image", NOX_ARCHIVE_BACKGROUND)), 0.14)
	var view_model := OriginalInvestigationPresenter.build(
		scenario, scene, flow.runtime.investigator, flow.runtime.session,
		flow.runtime.available_choices(), OriginalInvestigationPresenter.MODE_DETAIL
	)
	view_model["character_portrait_ids"] = assets.get(
		"character_portrait_ids", []
	).duplicate()
	if not _original_inline_result.is_empty():
		var result_text := str(_original_inline_result.get("text", ""))
		if not result_text.is_empty():
			view_model["body"] = "%s\n\n―― %s ――\n%s" % [
				view_model.get("body", ""),
				BoundaryRingCheckPanel.outcome_text(str(_original_inline_result.get("outcome_id", ""))),
				result_text
			]
		_original_inline_result = {}
	view_model["text_speed"] = float(_current_settings().get("text_speed", 1.0))
	view_model["reveal_story_immediately"] = true
	var investigation := NoxInvestigationScreen.new()
	_choice_panel = investigation.setup(
		view_model, {"hub": _show_original_home, "collection": func(): _show_dialog("手掛かり", "取得した情報は調査記録へ統合されています。"), "records": func(): _show_dialog("記録", "判定と状態変化は自動保存されています。")},
		_layout_size().x < UIPalette.BREAKPOINT_MOBILE, _layout_size().y < 800.0
	)
	investigation.choice_requested.connect(_resolve_original_choice)
	_screen.add_child(investigation)
	_show_pending_original_notifications()


func _resolve_original_choice(choice_id: String) -> void:
	if _input_locked: return
	var flow = AppState.original_flow
	var choice: Dictionary = {}
	for value in flow.runtime.available_choices():
		if str(value.get("choice_id", "")) == choice_id: choice = value; break
	var check_id := str(choice.get("check_id", ""))
	var check: Dictionary = {}
	for value in flow.current_scenario.get("checks", []):
		if str(value.get("check_id", "")) == check_id: check = value; break
	if str(check.get("type", "")) == "skill_any":
		var selection := OriginalSkillCheckSelection.build(
			flow.runtime.config, flow.runtime.skill_catalog, flow.runtime.investigator,
			check.get("skill_ids", []), "", str(check.get("difficulty", "normal")),
			int(check.get("scenario_modifier", 0))
		)
		_active_skill_overlay = SkillSelectionOverlayScript.new()
		_active_skill_overlay.setup(
			selection.get("candidates", []), flow.runtime.skill_catalog,
			_layout_size().x < UIPalette.BREAKPOINT_MOBILE
		)
		_active_skill_overlay.skill_selected.connect(func(skill_id: String) -> void:
			if is_instance_valid(_active_skill_overlay): _active_skill_overlay.queue_free()
			_active_skill_overlay = null
			_commit_original_choice(choice_id, skill_id)
		)
		_active_skill_overlay.cancelled.connect(func() -> void:
			if is_instance_valid(_active_skill_overlay): _active_skill_overlay.queue_free()
			_active_skill_overlay = null
			if is_instance_valid(_choice_panel): _choice_panel.unlock()
		)
		add_child(_active_skill_overlay)
		return
	_commit_original_choice(choice_id)


func _commit_original_choice(choice_id: String, skill_id: String = "") -> void:
	_input_locked = true
	var result := AppState.original_flow.choose(choice_id, skill_id)
	if not bool(result.get("success", false)):
		_input_locked = false
		if is_instance_valid(_choice_panel): _choice_panel.unlock()
		_show_dialog("選択できません", str(result.get("error", result.get("errors", "不明な理由"))))
		return
	var roll: Dictionary = result.get("roll", {})
	if not roll.is_empty() and not bool(roll.get("automatic", false)):
		await _present_original_check(roll)
	_queue_erosion_notifications(result)
	_input_locked = false
	if not result.get("ending", {}).is_empty():
		_original_last_ending_result = result.duplicate(true)
		_show_original_ending()
		return
	var outcome_text := str(result.get("outcome", {}).get("text", ""))
	_original_inline_result = {"outcome_id": str(result.get("outcome_id", "")), "text": outcome_text}
	_show_original_scenario_play()


func _present_original_check(roll: Dictionary) -> void:
	var overlay := ColorRect.new()
	overlay.name = "BoundaryOverlay"
	overlay.color = UIPalette.NOX_INK
	overlay.color.a = 0.9
	overlay.z_index = 100
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	_active_boundary_panel = BoundaryRingCheckPanel.new()
	_active_boundary_panel.special_se_requested.connect(func(hook_id: String) -> void:
		_sound_hooks.request(hook_id)
	)
	center.add_child(_active_boundary_panel)
	await _active_boundary_panel.present(roll, BoundaryRingCheckPanel.MODE_NORMAL)
	await get_tree().create_timer(0.06).timeout
	overlay.queue_free()
	_active_boundary_panel = null


func _show_original_ending() -> void:
	var flow = AppState.original_flow
	var result := _original_last_ending_result
	if result.is_empty(): result = flow.last_result
	var ending: Dictionary = result.get("ending", {})
	_clear_screen()
	_responsive_rebuild = _show_original_ending
	_back_action = _finish_original_ending
	_activate_nox_backdrop(FormalUIAssets.INVESTIGATOR_BACKGROUND, 0.2)
	var heading := SectionHeading.new()
	heading.setup("LOST RECORD / 喪失" if bool(result.get("lost", false)) else "RETURN RECORD / 帰還", str(ending.get("title", "ENDING")))
	_screen.add_child(heading)
	_screen.add_child(UIFactory.label(str(ending.get("text", "")), &"ArchiveBody"))
	var reward: Dictionary = result.get("ending_reward", {})
	var reward_panel := ReturnRewardPanelScript.new()
	reward_panel.setup(result, _ending_growth_gain(ending))
	reward_panel.reward_se_requested.connect(func(hook_id: String) -> void: _sound_hooks.request(hook_id))
	_screen.add_child(reward_panel)
	var home := TextChoice.new(); home.setup(1, "ノクスの拠点へ戻る", _finish_original_ending); _screen.add_child(home)
	if int(reward.get("pages_gained", 0)) > 0:
		call_deferred("_present_page_restoration", int(reward.get("pages_gained", 0)))


func _ending_growth_gain(ending: Dictionary) -> int:
	for effect_value in ending.get("effects", []):
		if effect_value is Dictionary and str(effect_value.get("type", "")) == "add_growth_points":
			return maxi(0, int(effect_value.get("amount", 0)))
	return 0


func _finish_original_ending() -> void:
	AppState.original_flow.return_to_hub()
	_original_last_ending_result = {}
	_show_original_home()


func _present_page_restoration(pages_gained: int) -> void:
	_sound_hooks.request(UISoundHooks.PAGE_RESTORED)
	var overlay := PageRestorationOverlayScript.new()
	overlay.setup(pages_gained)
	add_child(overlay)
	overlay.present()


func _queue_erosion_notifications(result: Dictionary) -> void:
	var all_events: Array = []
	for key in ["effect_events", "outcome_effect_events", "scene_enter_effect_events", "ending_effect_events"]:
		all_events.append_array(result.get(key, []))
	for event_value in all_events:
		if not event_value is Dictionary or str(event_value.get("type", "")) != "modify_erosion" or not bool(event_value.get("applied", false)):
			continue
		var amount := int(event_value.get("after", 0)) - int(event_value.get("before", 0))
		_original_pending_notifications.append({
			"title": "侵食 %+d" % amount,
			"body": "境界が近づく。　侵食 %d / 100" % int(event_value.get("after", 0)),
			"kind": "erosion"
		})


func _show_pending_original_notifications() -> void:
	while not _original_pending_notifications.is_empty():
		var notification: Dictionary = _original_pending_notifications.pop_front()
		_show_inline_feedback(
			str(notification.get("title", "")), str(notification.get("body", "")),
			str(notification.get("kind", "neutral")), 0.95
		)


func _show_inline_feedback(title: String, body: String, kind: String, duration: float) -> void:
	var margins := MarginContainer.new()
	# Position is calculated in viewport coordinates, so keep the anchors at the
	# top-left.  Combining a centred anchor with the same half-width offset put
	# notifications beyond the right edge at 1600x900.
	margins.set_anchors_preset(Control.PRESET_TOP_LEFT)
	margins.position = Vector2(maxf(24.0, (_layout_size().x - 460.0) * 0.5), 72.0)
	margins.z_index = 180
	var panel := OriginalFeedbackOverlay.new()
	panel.setup(title, body, kind)
	margins.add_child(panel)
	add_child(margins)
	panel.fade_and_close(duration)


func _prologue_stage() -> String:
	var progress: Dictionary = AppState.player_account.get("global_progress", {})
	if not progress.has("prologue_completed"):
		return "complete"
	return str(progress.get("prologue_stage", "meeting"))


func _prologue_completed() -> bool:
	var progress: Dictionary = AppState.player_account.get("global_progress", {})
	# Accounts created before the prologue update must continue at the hub.
	if not progress.has("prologue_completed"):
		return true
	return bool(progress.get("prologue_completed", false))


func _set_prologue_progress(stage: String, completed: bool) -> void:
	var progress: Dictionary = AppState.player_account.get(
		"global_progress", {}
	).duplicate(true)
	progress["prologue_stage"] = stage
	progress["prologue_completed"] = completed
	AppState.player_account["global_progress"] = progress
	AppState.autosave()

func _format_attributes(attributes: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key in ["STR", "CON", "POW", "DEX", "APP", "SIZ", "INT", "EDU"]:
		parts.append("%s %d" % [key, int(attributes.get(key, 0))])
	return "  ".join(parts)

func _format_attribute_detail(attributes: Dictionary) -> String:
	var hp := ceili(float(int(attributes.CON) + int(attributes.SIZ)) / 2.0)
	return "%s\nHP %d  |  SAN %d  |  MP %d" % [
		_format_attributes(attributes),
		hp,
		int(attributes.POW) * 5,
		int(attributes.POW)
	]

func _show_investigator_status() -> void:
	_clear_screen()
	_responsive_rebuild = _show_investigator_status
	_back_action = (
		_show_scenario_play
		if str(AppState.scenario_session.get("session_state", "")) == "ACTIVE"
		else _show_home
	)
	_activate_current_backdrop(0.42)
	_heading("探索者ステータス", "能力、技能、状態、探索履歴を確認します。")
	var investigator: Dictionary = AppState.investigator
	if investigator.is_empty():
		var empty := _card()
		empty.add_child(_label("現在の探索者はいません。", true))
		empty.add_child(_button("戻る", _back_action, false, &"BackButton"))
		return
	var status_names: Array[String] = []
	for status_value in investigator.get("conditions", []):
		var metadata: Dictionary = investigator.get(
			"condition_metadata", {}
		).get(str(status_value), {})
		status_names.append(str(metadata.get("name", "永続状態")))
	var status_panel := InvestigatorStatusPanel.new()
	status_panel.setup(
		investigator,
		status_names,
		int(AppState.scenario_session.get("elapsed_time", 0))
	)
	_constrain_width(status_panel, 900.0)
	_screen.add_child(status_panel)
	var identity := _card()
	identity.add_child(UIFactory.section_label("PROFILE"))
	identity.add_child(_label("%s  /  %d歳" % [
		investigator.name,
		investigator.age
	]))
	identity.add_child(_label(
		"職業  %s" % AppState.investigator_service.occupation_name(
			investigator.occupation_id
		),
		true
	))
	var motive_label := str(AppState.player_account.get(
		"global_progress", {}
	).get("investigator_motive_label", ""))
	if not motive_label.is_empty():
		identity.add_child(_label("調査を続ける理由  %s" % motive_label, true))
	var value_layout := _adaptive_box()
	_screen.add_child(value_layout)
	var attributes := UIFactory.panel_content()
	attributes.add_child(UIFactory.section_label("ATTRIBUTES"))
	attributes.add_child(_label(_format_attributes(investigator.attributes)))
	value_layout.add_child(UIFactory.panel_from_content(attributes))
	var derived := UIFactory.panel_content()
	derived.add_child(UIFactory.section_label("DERIVED"))
	derived.add_child(_label(
		"Idea %d  /  Luck %d  /  Knowledge %d\n最大SAN %d" % [
			int(investigator.derived_stats.get("idea", 0)),
			int(investigator.derived_stats.get("luck", 0)),
			int(investigator.derived_stats.get("knowledge", 0)),
			int(investigator.derived_stats.get("max_san", 99))
		]
	))
	value_layout.add_child(UIFactory.panel_from_content(derived))
	var skill_parts: PackedStringArray = []
	for skill_name in investigator.skills:
		skill_parts.append("%s %d" % [skill_name, investigator.skills[skill_name]])
	var skills := _card()
	skills.add_child(UIFactory.section_label("SKILLS"))
	skills.add_child(_label("  /  ".join(skill_parts), true))
	var records := _card()
	records.add_child(UIFactory.section_label("RECORDS"))
	records.add_child(_label(
		"クトゥルフ神話技能  %d\n一時状態  %s\n永続状態  %s\n成長候補  %s\n挑戦済みシナリオ  %s\n生還履歴  %d件" % [
			int(investigator.skills.get("クトゥルフ神話", 0)),
			"なし" if AppState.scenario_session.get("temporary_statuses", []).is_empty() else "継続中",
			"なし" if status_names.is_empty() else "、".join(status_names),
			"なし" if AppState.scenario_session.get("growth_marks", []).is_empty() else "、".join(AppState.scenario_session.get("growth_marks", [])),
			"なし" if investigator.get("attempted_scenarios", []).is_empty() else "%d件" % investigator.get("attempted_scenarios", []).size(),
			AppState.player_account.get("completed_scenarios", []).size()
		],
		true
	))
	_screen.add_child(_button(
		"戻る",
		_back_action,
		false,
		&"BackButton"
	))

func _show_home() -> void:
	if AppState.use_original_v2:
		_show_original_home()
		return
	_clear_screen()
	_responsive_rebuild = _show_home
	_back_action = _show_title
	_activate_nox_backdrop("", 0.1)
	if is_instance_valid(_procedural_audio):
		_procedural_audio.set_ambience("nox_office")
	if is_instance_valid(_procedural_audio) and _last_voice_context != "home:nox":
		_last_voice_context = "home:nox"
		_procedural_audio.play_voice_cue("nox")
	var has_active := (
		AppState.active_runner != null
		and str(AppState.scenario_session.get("session_state", "")) == "ACTIVE"
	)
	var session := AppState.scenario_session.duplicate(true)
	if has_active:
		session["scenario_title"] = str(
			AppState.current_scenario().get("title", "")
		)
	var hub := NoxHubScreen.new()
	hub.setup(
		AppState.investigator,
		session,
		AppState.scenario_session.get("event_log", []),
		AppState.scenario_session.get("clues", []).size(),
		_active_item_count(),
		has_active,
		{
			"continue": _show_scenario_play,
			"scenarios": _show_scenario_select,
			"records": _show_hub_records,
			"clues": _show_collection_screen,
			"items": _show_collection_screen,
			"investigator": _show_investigator_status,
			"tutorial": func() -> void: _show_tutorial(true),
			"settings": func() -> void: _show_settings(_show_home),
			"save": _save_from_hub,
			"title": _show_title
		},
		_layout_size().x < UIPalette.BREAKPOINT_MOBILE,
		_layout_size().y < 800.0,
		AppState.player_account.get("completed_scenarios", []).size()
	)
	_screen.add_child(hub)
	if not _tutorial_was_completed():
		call_deferred("_show_tutorial", false)


func _tutorial_was_completed() -> bool:
	if AppState.player_account.is_empty():
		return true
	return bool(AppState.player_account.get(
		"global_progress", {}
	).get("tutorial_completed", false))


func _show_tutorial(replay: bool = false) -> void:
	if is_instance_valid(_tutorial_overlay):
		return
	_tutorial_overlay = TutorialOverlay.new()
	add_child(_tutorial_overlay)
	move_child(_tutorial_overlay, get_child_count() - 1)
	_tutorial_overlay.closed.connect(func() -> void:
		if not replay and not AppState.player_account.is_empty():
			var progress: Dictionary = AppState.player_account.get(
				"global_progress", {}
			).duplicate(true)
			progress["tutorial_completed"] = true
			AppState.player_account["global_progress"] = progress
			AppState.autosave()
		_tutorial_overlay = null
	)


func _active_item_count() -> int:
	var identifiers: Array[String] = []
	for values in [
		AppState.scenario_session.get("temporary_items", []),
		AppState.scenario_session.get("carried_items", [])
	]:
		for value in values:
			var item_id := str(value)
			if not item_id.is_empty() and item_id not in identifiers:
				identifiers.append(item_id)
	return identifiers.size()

func _show_scenario_select() -> void:
	if AppState.use_original_v2:
		_show_original_scenario_select()
		return
	_clear_screen()
	_responsive_rebuild = _show_scenario_select
	_back_action = _show_home
	_activate_nox_backdrop("", 0.42)
	var scenario_list := NoxScenarioListScreen.new()
	scenario_list.setup(
		AppState.scenario_repository.list_all(false),
		AppState.investigator,
		AppState.player_account,
		_show_home,
		_layout_size().x < UIPalette.BREAKPOINT_MOBILE,
		_layout_size().y < 800.0
	)
	scenario_list.details_requested.connect(_show_scenario_detail)
	_screen.add_child(scenario_list)

func _show_scenario_detail(scenario_id: String) -> void:
	_clear_screen()
	_responsive_rebuild = func() -> void: _show_scenario_detail(scenario_id)
	_back_action = _show_scenario_select
	var scenario := AppState.scenario_repository.get_scenario(scenario_id)
	var assets := _visual_resolver.resolve(scenario_id, {})
	_activate_nox_backdrop(
		str(assets.get("background_image", NOX_ARCHIVE_BACKGROUND)),
		0.42
	)
	_set_scene_audio(assets)
	_heading(str(scenario.get("title", "")), "シナリオ詳細  /  公開情報")
	var card := _card(&"MajorPanel")
	card.add_child(UIFactory.section_label("INTRODUCTION"))
	card.add_child(_label(UIFactory.public_text(
		str(scenario.get("summary", ""))
	)))
	card.add_child(UIFactory.separator())
	card.add_child(_label(
		"想定時間  %d分\n難易度  %s\nロスト危険度  %s\n推奨技能  %s" % [
			int(scenario.get("estimated_minutes", 0)),
			str(scenario.get("difficulty", "")),
			str(scenario.get("danger_level", "")),
			"なし" if scenario.get("recommended_skills", []).is_empty() else "、".join(scenario.get("recommended_skills", []))
		],
		true
	))
	card.add_child(UIFactory.separator())
	card.add_child(UIFactory.label(
		"注意事項\n同じ探索者はこのシナリオへ一度だけ挑戦できます。"
		+ "未発見の真相・エンディング条件は表示されません。",
		&"StatusLabel"
	))
	var item_card := _card()
	item_card.add_child(UIFactory.section_label("STARTING EQUIPMENT"))
	item_card.add_child(_label("開始時支給", false))
	var start_item_ids: Array[String] = []
	for item_value in scenario.get("items", []):
		if item_value is Dictionary and bool(item_value.get("start_owned", false)):
			start_item_ids.append(str(item_value.get("item_id", "")))
	var selected_start_items: Array[String] = start_item_ids.duplicate()
	if start_item_ids.is_empty():
		item_card.add_child(_label("支給品はありません。", true))
	else:
		item_card.add_child(_label(
			"必要な支給品を選んでください。外した品は今回の調査へ持参しません。",
			true
		))
		for start_item_id in start_item_ids:
			var definition := AppState.scenario_repository.find_item(start_item_id)
			var toggle := _loadout_toggle(UIFactory.public_text(str(
				definition.get("name", start_item_id)
			)), func(enabled: bool) -> void:
				if enabled and start_item_id not in selected_start_items:
					selected_start_items.append(start_item_id)
				elif not enabled:
					selected_start_items.erase(start_item_id)
			)
			item_card.add_child(toggle)
	item_card.add_child(UIFactory.separator())
	item_card.add_child(_label("持ち込みアイテムを選ぶ", false))
	var selected_carried: Array[String] = []
	var inventory: Array = AppState.investigator.get("inventory", [])
	if inventory.is_empty():
		item_card.add_child(_label("持ち込める所持品はありません。", true))
	else:
		item_card.add_child(_label(
			"チェックを外した品は拠点へ置いていきます。消費はされません。",
			true
		))
		for item_id_value in inventory:
			var carried_id := str(item_id_value)
			var definition := AppState.scenario_repository.find_item(carried_id)
			selected_carried.append(carried_id)
			var toggle := _loadout_toggle(UIFactory.public_text(str(
				definition.get("name", "名称不明の所持品")
			)), func(enabled: bool) -> void:
				if enabled and carried_id not in selected_carried:
					selected_carried.append(carried_id)
				elif not enabled:
					selected_carried.erase(carried_id)
			)
			item_card.add_child(toggle)
	var attempted: bool = scenario_id in AppState.investigator.get(
		"attempted_scenarios", []
	)
	item_card.add_child(_button(
		"挑戦済み" if attempted else "挑戦開始",
		func() -> void:
			if AppState.start_scenario(
				scenario_id,
				selected_carried,
				selected_start_items
			):
				_show_scenario_play(),
		attempted
	))
	item_card.add_child(_button(
		"一覧へ戻る",
		_show_scenario_select,
		false,
		&"BackButton"
	))

func _show_scenario_play() -> void:
	if AppState.use_original_v2:
		_show_original_scenario_play()
		return
	if AppState.active_runner == null:
		_show_home()
		return
	if str(AppState.scenario_session.get("session_state", "")) != "ACTIVE":
		_show_ending()
		return
	_clear_screen()
	_responsive_rebuild = _show_scenario_play
	_back_action = func() -> void:
		_show_dialog(
			"調査中です",
			"進行中の調査は自動保存されています。"
			+ "タイトルへ戻る場合は設定メニューから選択してください。"
		)
	var scenario := AppState.current_scenario()
	var scene := AppState.current_scene()
	var choices: Array = AppState.active_runner.available_choices()
	var visual_assets := _visual_resolver.resolve(
		str(scenario.get("scenario_id", "")),
		scene
	)
	var view_model := InvestigationPresenter.build(
		scenario,
		scene,
		AppState.investigator,
		AppState.scenario_session,
		choices,
		AppState.scenario_repository.all_item_definitions(),
		visual_assets.get("character_portrait_ids", [])
	)
	view_model["session"] = AppState.scenario_session
	var authored_objective := str(visual_assets.get("objective", ""))
	if not authored_objective.is_empty():
		view_model["objective"] = authored_objective
	var settings := _current_settings()
	view_model["text_speed"] = float(settings.get("text_speed", 1.0))
	view_model["reveal_story_immediately"] = (
		bool(settings.get("skip_read", false))
		and _scene_was_read(str(scene.get("scene_id", "")))
	)
	_activate_nox_backdrop(
		str(visual_assets.get("background_image", "")),
		0.2
	)
	_set_scene_audio(visual_assets)
	var investigation := NoxInvestigationScreen.new()
	_choice_panel = investigation.setup(
		view_model,
		{
			"hub": _show_home,
			"collection": _show_collection_screen,
			"records": _show_log_screen
		},
		_layout_size().x < UIPalette.BREAKPOINT_MOBILE,
		_layout_size().y < 800.0
	)
	investigation.choice_requested.connect(_resolve_choice)
	investigation.modulate.a = 0.0
	_screen.add_child(investigation)
	var scene_fade := create_tween()
	scene_fade.tween_property(investigation, "modulate:a", 1.0, 0.32)
	_active_story_panel = investigation.story_panel
	if not AppState.scenario_session.get("pending_rolls", []).is_empty():
		_input_locked = true
		_choice_panel.lock()
		call_deferred("_present_saved_pending_rolls")

func _show_hub_records() -> void:
	if AppState.active_runner != null:
		_show_log_screen()
	else:
		_show_records()

func _save_from_hub() -> void:
	var saved := AppState.autosave()
	_show_dialog(
		"セーブ",
		"調査記録を保存しました。" if saved else "保存できませんでした。"
	)

func _show_collection_screen() -> void:
	if AppState.active_runner == null:
		return
	_clear_screen()
	_responsive_rebuild = _show_collection_screen
	_back_action = _show_scenario_play
	_activate_current_backdrop(0.5)
	_heading(
		"手掛かり・所持品",
		"調査中に確認した情報だけを表示します。"
	)
	var view_model := InvestigationPresenter.build(
		AppState.current_scenario(),
		AppState.current_scene(),
		AppState.investigator,
		AppState.scenario_session,
		AppState.active_runner.available_choices(),
		AppState.scenario_repository.all_item_definitions()
	)
	var collection := CollectionPanel.new()
	collection.setup(view_model.clues, view_model.items, true)
	_constrain_width(collection, 900.0)
	_screen.add_child(collection)
	_screen.add_child(_button(
		"調査へ戻る",
		_show_scenario_play,
		false,
		&"BackButton"
	))

func _entry_names(entries: Array) -> String:
	var names: Array[String] = []
	for entry_value in entries:
		if entry_value is Dictionary:
			names.append(str(entry_value.get("name", "名称不明")))
	return "なし" if names.is_empty() else "\n".join(names)

func _show_log_screen() -> void:
	if AppState.active_runner == null:
		return
	_clear_screen()
	_responsive_rebuild = _show_log_screen
	_back_action = _show_scenario_play
	_activate_current_backdrop(0.52)
	_heading("履歴ログ", "物語、判定、取得、状態の記録を確認します。")
	var log := HistoryLogPanel.new()
	log.setup(
		AppState.scenario_session.get("event_log", []),
		true,
		str(_current_settings().get("log_amount", "standard"))
	)
	_constrain_width(log, 900.0)
	_screen.add_child(log)
	_screen.add_child(_button(
		"調査へ戻る",
		_show_scenario_play,
		false,
		&"BackButton"
	))

func _resolve_choice(choice_id: String) -> void:
	if AppState.use_original_v2:
		_resolve_original_choice(choice_id)
		return
	if _input_locked:
		return
	if _is_voluntary_exit_choice(choice_id):
		var dialog := ConfirmationDialog.new()
		dialog.title = "調査を終了しますか？"
		dialog.dialog_text = (
			"この場所から退去すると、現在の挑戦は完了します。\n"
			+ "進行状況は自動保存されています。"
		)
		dialog.exclusive = true
		dialog.ok_button_text = "退去する"
		dialog.cancel_button_text = "調査を続ける"
		add_child(dialog)
		dialog.confirmed.connect(func() -> void:
			dialog.queue_free()
			_commit_choice(choice_id)
		)
		dialog.canceled.connect(func() -> void:
			dialog.queue_free()
			if is_instance_valid(_choice_panel):
				_choice_panel.unlock()
		)
		dialog.popup_centered(Vector2i(520, 240))
		return
	var skill_options := _player_select_skill_options(choice_id)
	if skill_options.size() > 1:
		var dialog := AcceptDialog.new()
		dialog.title = "使用する技能を選択"
		dialog.dialog_text = "この判定に使用する技能を選んでください。"
		dialog.exclusive = true
		dialog.get_ok_button().hide()
		var choices := VBoxContainer.new()
		choices.add_theme_constant_override("separation", 10)
		dialog.add_child(choices)
		for option_value in skill_options:
			var option := str(option_value)
			var definition := (
				AppState.investigator_service.skill_catalog.get_skill_by_name(option)
			)
			var value := int(AppState.investigator.get("skills", {}).get(option, 0))
			var option_button := _button(
				"%s　%d\n%s" % [
					option,
					value,
					definition.get("description", "この技能で状況へ働きかける。")
				],
				func() -> void:
				dialog.hide()
				dialog.queue_free()
				_commit_choice(choice_id, option)
			)
			option_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			option_button.custom_minimum_size.y = 72
			choices.add_child(option_button)
		add_child(dialog)
		dialog.close_requested.connect(func() -> void:
			dialog.queue_free()
			if is_instance_valid(_choice_panel):
				_choice_panel.unlock()
		)
		dialog.popup_centered(Vector2i(520, 320))
		return
	_commit_choice(choice_id)

func _commit_choice(choice_id: String, selected_skill_option: String = "") -> void:
	if _input_locked:
		return
	_input_locked = true
	var before := _capture_play_state()
	var result := AppState.choose(choice_id, selected_skill_option)
	if result.has("error"):
		_input_locked = false
		if is_instance_valid(_choice_panel):
			_choice_panel.unlock()
		_show_dialog("選択できません", str(result.error))
		return
	var rolls: Array[Dictionary] = []
	for pre_roll_value in result.get("pre_rolls", []):
		if pre_roll_value is Dictionary:
			rolls.append(pre_roll_value)
	var roll: Dictionary = result.get("roll", {})
	if not roll.is_empty():
		rolls.append(roll)
	for enter_roll_value in result.get("enter_rolls", []):
		if enter_roll_value is Dictionary:
			rolls.append(enter_roll_value)
	for roll_value in rolls:
		await _present_roll(roll_value)
	if not result.get("enter_rolls", []).is_empty():
		AppState.acknowledge_pending_rolls()
	var outcome := _format_outcome(before, result)
	_input_locked = false
	if not result.get("ending", {}).is_empty():
		_last_ending_new = str(
			result.get("ending", {}).get("ending_id", "")
		) not in before.get("discovered_endings", [])
		_show_ending()
	else:
		_show_scenario_play()
		if not outcome.is_empty():
			_show_dialog("行動結果", outcome)


func _present_saved_pending_rolls() -> void:
	if AppState.active_runner == null:
		_input_locked = false
		return
	var rolls := AppState.acknowledge_pending_rolls()
	for roll in rolls:
		await _present_roll(roll)
	_input_locked = false
	if is_instance_valid(_choice_panel):
		_choice_panel.unlock()

func _present_roll(roll: Dictionary) -> void:
	var overlay := ColorRect.new()
	overlay.name = "DiceOverlay"
	overlay.color = UIPalette.NOX_INK
	overlay.color.a = 0.96
	overlay.z_index = 100
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	_active_dice_panel = DiceRollPanel.new()
	center.add_child(_active_dice_panel)
	_sound_hooks.request(UISoundHooks.DICE_START)
	var dice_speed := float(_current_settings().get("dice_speed", 1.0))
	await _active_dice_panel.present(roll, dice_speed)
	_sound_hooks.request(UISoundHooks.DICE_SETTLE)
	var rank := str(roll.get("rank", ""))
	_sound_hooks.request(
		UISoundHooks.SUCCESS
		if DiceService.is_success(rank)
		else UISoundHooks.FAILURE
	)
	if (
		str(roll.get("check_type", "")) == "san"
		and int(roll.get("resource_loss", 0)) > 0
	):
		_sound_hooks.request(UISoundHooks.SAN_LOSS)
	var settle_hold := (
		0.18
		if _active_dice_panel._skip_requested
		else clampf(0.55 / maxf(dice_speed, 0.5), 0.18, 0.8)
	)
	await get_tree().create_timer(settle_hold).timeout
	overlay.queue_free()
	_active_dice_panel = null

func _is_voluntary_exit_choice(choice_id: String) -> bool:
	if AppState.active_runner == null:
		return false
	var scene := AppState.current_scene()
	return (
		bool(scene.get("allow_voluntary_exit", false))
		and choice_id == "%s_exit" % str(scene.get("scene_id", ""))
	)

func _player_select_skill_options(choice_id: String) -> Array:
	if AppState.active_runner == null:
		return []
	var selected_choice: Dictionary = {}
	var available := AppState.active_runner.available_choices()
	for choice_value in available:
		if str(choice_value.get("choice_id", "")) == choice_id:
			selected_choice = choice_value
			break
	var check_id := str(selected_choice.get("required_check", ""))
	if check_id.is_empty():
		return []
	var check: Dictionary = {}
	for check_value in AppState.current_scenario().get("checks", []):
		if str(check_value.get("check_id", "")) == check_id:
			check = check_value
			break
	if (
		str(check.get("type", "")) != "skill_any"
		or str(check.get("selection_mode", "")) != "player_select"
	):
		return []
	var options: Array = check.get("target_skill", [])
	var encoded_options: Array[String] = []
	for choice_value in available:
		if str(choice_value.get("required_check", "")) != check_id:
			continue
		var encoded := str(choice_value.get("check_skill_option", ""))
		if not encoded.is_empty() and encoded not in encoded_options:
			encoded_options.append(encoded)
	return [] if encoded_options.size() >= options.size() else options

func _capture_play_state() -> Dictionary:
	return {
		"hp": int(AppState.investigator.get("current_hp", 0)),
		"san": int(AppState.investigator.get("current_san", 0)),
		"mp": int(AppState.investigator.get("current_mp", 0)),
		"clues": AppState.scenario_session.get("clues", []).duplicate(),
		"items": AppState.scenario_session.get("temporary_items", []).duplicate(),
		"growth_marks": AppState.scenario_session.get("growth_marks", []).duplicate(),
		"discovered_endings": AppState.player_account.get(
			"discovered_endings", []
		).duplicate()
	}


func _scene_was_read(scene_id: String) -> bool:
	if scene_id.is_empty():
		return false
	for choice_value in AppState.scenario_session.get("choice_history", []):
		if (
			choice_value is Dictionary
			and str(choice_value.get("scene_id", "")) == scene_id
		):
			return true
	return false

func _format_outcome(before: Dictionary, result: Dictionary) -> String:
	var parts: PackedStringArray = []
	for pre_roll_value in result.get("pre_rolls", []):
		if pre_roll_value is Dictionary:
			parts.append("選択直前判定\n%s" % _format_roll(pre_roll_value))
	var roll: Dictionary = result.get("roll", {})
	if not roll.is_empty():
		parts.append(_format_roll(roll))
	for enter_roll_value in result.get("enter_rolls", []):
		if enter_roll_value is Dictionary:
			parts.append("場面開始時判定\n%s" % _format_roll(enter_roll_value))
	var branch: Dictionary = result.get("branch", {})
	var result_text := str(branch.get("text", ""))
	if not result_text.is_empty():
		parts.append(result_text)
	var resource_changes: PackedStringArray = []
	for resource_value in [
		["HP", "hp", "current_hp"],
		["SAN", "san", "current_san"],
		["MP", "mp", "current_mp"]
	]:
		var delta := int(AppState.investigator.get(resource_value[2], 0)) - int(before.get(resource_value[1], 0))
		if delta != 0:
			resource_changes.append("%s %s%d" % [
				resource_value[0],
				"+" if delta > 0 else "",
				delta
			])
	if not resource_changes.is_empty():
		parts.append("状態変化: %s" % " / ".join(resource_changes))
	var scenario := AppState.current_scenario()
	var new_clues := _new_values(
		before.get("clues", []),
		AppState.scenario_session.get("clues", [])
	)
	if not new_clues.is_empty():
		parts.append("新しい手掛かり: %s" % _display_names(
			new_clues,
			scenario.get("clues", []),
			"clue_id",
			"name"
		))
	var new_items := _new_values(
		before.get("items", []),
		AppState.scenario_session.get("temporary_items", [])
	)
	if not new_items.is_empty():
		parts.append("新しい所持品: %s" % _display_names(
			new_items,
			scenario.get("items", []),
			"item_id",
			"name"
		))
	var new_growth_marks := _new_values(
		before.get("growth_marks", []),
		AppState.scenario_session.get("growth_marks", [])
	)
	if not new_growth_marks.is_empty():
		parts.append("成長対象に記録: %s" % ", ".join(new_growth_marks))
	return "\n\n".join(parts)

func _format_roll(roll: Dictionary) -> String:
	var text := "%s  %d\n1D100 → %d\n%s" % [
		roll.get("skill", ""),
		roll.get("target", 0),
		roll.get("roll", 0),
		_rank_display(str(roll.get("rank", "")))
	]
	if roll.has("resource_loss"):
		text += "\nSAN減少: %d\nSAN判定は技能成長の対象外です" % int(
			roll.get("resource_loss", 0)
		)
	return text

func _rank_display(rank: String) -> String:
	match rank:
		DiceService.CRITICAL:
			return "◎ クリティカル"
		DiceService.SPECIAL:
			return "◇ スペシャル"
		DiceService.SUCCESS:
			return "○ 成功"
		DiceService.FAILURE:
			return "× 失敗"
		DiceService.FUMBLE:
			return "！ ファンブル"
		_:
			return "— 判定完了"

func _new_values(before: Array, after: Array) -> Array:
	var result: Array = []
	for value in after:
		if value not in before:
			result.append(value)
	return result

func _display_names(
		values: Array,
		definitions: Array,
		id_key: String,
		name_key: String
	) -> String:
	var result: PackedStringArray = []
	for value in values:
		var identifier := str(value)
		var display_name := identifier
		for definition_value in definitions:
			if (
				definition_value is Dictionary
				and str(definition_value.get(id_key, "")) == identifier
			):
				display_name = str(definition_value.get(name_key, identifier))
				break
		result.append(UIFactory.public_text(display_name))
	return "なし" if result.is_empty() else ", ".join(result)

func _format_event_log(event_log: Array) -> String:
	var lines: PackedStringArray = []
	for event_value in event_log:
		if not event_value is Dictionary:
			continue
		if str(event_value.get("type", "")) == "scene":
			lines.append("── %s ──\n%s" % [
				event_value.get("scene_id", ""),
				event_value.get("body", "")
			])
		elif str(event_value.get("type", "")) == "choice":
			var line := "▶ %s" % str(event_value.get("label", ""))
			var result_text := str(event_value.get("result_text", ""))
			if not result_text.is_empty():
				line += "\n%s" % result_text
			lines.append(line)
	return "\n\n".join(lines)

func _show_dialog(title: String, text: String) -> void:
	var dialog := AcceptDialog.new()
	dialog.title = title
	dialog.dialog_text = text
	dialog.exclusive = true
	add_child(dialog)
	dialog.popup_centered(Vector2i(520, 300))
	dialog.confirmed.connect(dialog.queue_free)

func _show_ending() -> void:
	if AppState.use_original_v2:
		_show_original_ending()
		return
	if AppState.active_runner == null:
		_show_home()
		return
	var ending := AppState.active_runner.ending()
	if bool(ending.get("lost", false)):
		_show_loss_screen()
		return
	_clear_screen()
	_responsive_rebuild = _show_ending
	_back_action = _show_home
	_activate_current_backdrop(0.46)
	_heading("調査完了", "事件記録は探索者記録へ保存されました。")
	var scenario := AppState.current_scenario()
	var discovered_count := _discovered_ending_count(scenario)
	var summary := EndingSummaryPanel.new()
	summary.setup(
		ending,
		AppState.investigator,
		AppState.active_runner.growth_results,
		_current_status_names(),
		discovered_count,
		scenario.get("endings", []).size(),
		_last_ending_new
	)
	_constrain_width(summary, 860.0)
	_screen.add_child(summary)
	var actions := _adaptive_box()
	_screen.add_child(actions)
	var home_button := _button("タイトルへ", _show_title)
	home_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(home_button)
	var record_button := _button(
		"探索者記録を見る",
		_show_investigator_status
	)
	record_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(record_button)
	_sound_hooks.request(UISoundHooks.ENDING)

func _show_loss_screen() -> void:
	_clear_screen()
	_responsive_rebuild = _show_loss_screen
	_back_action = _show_title
	_activate_nox_backdrop(NOX_LOST_BACKGROUND, 0.24)
	var ending := AppState.active_runner.ending()
	_heading(
		"探索者ロスト",
		"この探索者は現在の調査から帰還しませんでした。"
	)
	var scenario := AppState.current_scenario()
	var discovered_count := _discovered_ending_count(scenario)
	var summary := EndingSummaryPanel.new()
	summary.setup(
		ending,
		AppState.investigator,
		AppState.active_runner.growth_results,
		_current_status_names(),
		discovered_count,
		scenario.get("endings", []).size(),
		_last_ending_new
	)
	_constrain_width(summary, 860.0)
	_screen.add_child(summary)
	var used_skills: Array[String] = []
	for roll_value in AppState.scenario_session.get("roll_history", []):
		if not roll_value is Dictionary:
			continue
		var skill_name := str(roll_value.get("skill", ""))
		if not skill_name.is_empty() and skill_name not in used_skills:
			used_skills.append(skill_name)
	var record := _card()
	record.add_child(UIFactory.section_label("FINAL RECORD"))
	record.add_child(UIFactory.label(
		(
			"%s\nロスト理由  %s\n到達エンディング  %s\n"
			+ "生還したシナリオ数  %d\n発見した手掛かり数  %d\n"
			+ "使用した技能  %s\n探索者記録へ保存済み"
		) % [
			str(AppState.investigator.get("name", "探索者")),
			str(ending.get("classification", "帰還不能")),
			str(ending.get("name", "名称不明")),
			maxi(
				0,
				AppState.investigator.get(
					"attempted_scenarios", []
				).size() - 1
			),
			AppState.scenario_session.get("clues", []).size(),
			"なし" if used_skills.is_empty() else "、".join(used_skills)
		],
		&"CaptionLabel"
	))
	var actions := _adaptive_box()
	_screen.add_child(actions)
	var new_investigator := _button(
		"新しい探索者を作成",
		func() -> void:
			AppState.create_replacement_ready()
			_show_investigator_creation()
	)
	new_investigator.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(new_investigator)
	var title_button := _button(
		"タイトルへ",
		_show_title,
		false,
		&"BackButton"
	)
	title_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(title_button)
	_sound_hooks.request(UISoundHooks.LOST)

func _discovered_ending_count(scenario: Dictionary) -> int:
	var count := 0
	var discovered: Array = AppState.player_account.get(
		"discovered_endings", []
	)
	for ending_value in scenario.get("endings", []):
		if (
			ending_value is Dictionary
			and str(ending_value.get("ending_id", "")) in discovered
		):
			count += 1
	return count

func _current_status_names() -> Array[String]:
	var result: Array[String] = []
	for identifier_value in AppState.investigator.get("conditions", []):
		var metadata: Dictionary = AppState.investigator.get(
			"condition_metadata", {}
		).get(str(identifier_value), {})
		result.append(str(metadata.get("name", "永続状態")))
	return result

func _show_history() -> void:
	_clear_screen()
	_responsive_rebuild = _show_history
	_activate_archive_backdrop(0.34)
	_heading("歴代探索者")
	var card := _card()
	var history: Array = AppState.player_account.get("historical_investigators", [])
	if history.is_empty():
		card.add_child(_label("記録はまだありません。", true))
	for record in history:
		var status := str(record.get("status", ""))
		card.add_child(_label("%s  /  %s  /  %s" % [
			record.get("name", ""),
			"ロスト" if status == "LOST" else ("生還" if status == "ACTIVE" else status),
			_ending_display_name(str(record.get("ending_id", "")))
		]))
	card.add_child(_button("拠点へ戻る", _show_home))

func _ending_display_name(ending_id: String) -> String:
	if ending_id.is_empty():
		return "記録なし"
	for scenario_value in AppState.scenario_repository.list_all(false):
		for ending_value in scenario_value.get("endings", []):
			if (
				ending_value is Dictionary
				and str(ending_value.get("ending_id", "")) == ending_id
			):
				return UIFactory.public_text(
					str(ending_value.get("name", "名称不明"))
				)
	return "名称不明"

func _show_records() -> void:
	_clear_screen()
	_responsive_rebuild = _show_records
	_activate_archive_backdrop(0.34)
	_heading("記録")
	var card := _card()
	var scenarios := AppState.scenario_repository.list_all(false)
	card.add_child(_label("踏破シナリオ: %s" % _display_names(
		AppState.player_account.get("completed_scenarios", []),
		scenarios,
		"scenario_id",
		"title"
	)))
	card.add_child(_label("エンディング記録"))
	var discovered: Array = AppState.player_account.get("discovered_endings", [])
	for scenario_value in scenarios:
		card.add_child(_label(str(scenario_value.get("title", "")), true))
		for ending_value in scenario_value.get("endings", []):
			var ending_id := str(ending_value.get("ending_id", ""))
			if ending_id in discovered:
				card.add_child(_label("発見済み: %s — %s" % [
					ending_value.get("name", ""),
					ending_value.get("classification", "")
				]))
			else:
				card.add_child(_label("？？？（未発見・条件非表示）", true))
	card.add_child(_label("称号: %s" % ", ".join(AppState.player_account.get("titles", [])), true))
	card.add_child(_button("拠点へ戻る", _show_home))

func _show_settings(back: Callable) -> void:
	_clear_screen()
	_responsive_rebuild = func() -> void: _show_settings(back)
	_back_action = back
	_activate_archive_backdrop(0.4)
	_heading("設定", "表示、操作、演出の基本設定を変更します。")
	var settings := _current_settings().duplicate(true)
	var layout := _adaptive_box()
	_screen.add_child(layout)

	var reading := UIFactory.panel_content()
	reading.add_child(UIFactory.section_label("READING"))
	reading.add_child(_label("文字表示速度", true))
	var text_speed := HSlider.new()
	text_speed.min_value = 0.5
	text_speed.max_value = 3.0
	text_speed.step = 0.5
	text_speed.value = float(settings.get("text_speed", 1.0))
	reading.add_child(text_speed)
	reading.add_child(_label(
		"判定演出速度（すべてスキップ可能）",
		true
	))
	var dice_speed := HSlider.new()
	dice_speed.min_value = 0.5
	dice_speed.max_value = 3.0
	dice_speed.step = 0.5
	dice_speed.value = float(settings.get("dice_speed", 1.0))
	reading.add_child(dice_speed)
	var read_skip := CheckButton.new()
	read_skip.text = "既読送り"
	read_skip.button_pressed = bool(settings.get("skip_read", false))
	reading.add_child(read_skip)
	reading.add_child(_label("ログ表示量", true))
	var log_amount := ItemList.new()
	log_amount.select_mode = ItemList.SELECT_SINGLE
	log_amount.custom_minimum_size.y = 110
	for value in [
		["compact", "簡潔"],
		["standard", "標準"],
		["detailed", "詳細"]
	]:
		log_amount.add_item(value[1])
		log_amount.set_item_metadata(log_amount.item_count - 1, value[0])
		if str(settings.get("log_amount", "standard")) == value[0]:
			log_amount.select(log_amount.item_count - 1)
	reading.add_child(log_amount)
	var allow_unused_creation := CheckButton.new()
	allow_unused_creation.text = "探索者作成で未使用技能ポイントを許可"
	allow_unused_creation.button_pressed = bool(settings.get(
		"allow_unused_creation_points", false
	))
	reading.add_child(allow_unused_creation)
	layout.add_child(UIFactory.panel_from_content(reading))

	var display := UIFactory.panel_content()
	display.add_child(UIFactory.section_label("DISPLAY"))
	display.add_child(_label("UIスケール", true))
	var ui_scale := HSlider.new()
	ui_scale.min_value = 0.8
	ui_scale.max_value = 1.4
	ui_scale.step = 0.1
	ui_scale.value = float(settings.get("ui_scale", 1.0))
	display.add_child(ui_scale)
	display.add_child(_label("画面モード", true))
	var screen_mode := CheckButton.new()
	screen_mode.text = "フルスクリーン"
	screen_mode.button_pressed = (
		str(settings.get("screen_mode", "windowed")) == "fullscreen"
	)
	display.add_child(screen_mode)
	display.add_child(_label("解像度", true))
	var resolution := ItemList.new()
	resolution.select_mode = ItemList.SELECT_SINGLE
	resolution.custom_minimum_size.y = 130
	for value in [
		"1280x720", "1600x900", "900x900", "430x932"
	]:
		resolution.add_item(value)
		if str(settings.get("resolution", "1600x900")) == value:
			resolution.select(resolution.item_count - 1)
	display.add_child(resolution)
	layout.add_child(UIFactory.panel_from_content(display))

	var audio := UIFactory.panel_content()
	audio.add_child(UIFactory.section_label("AUDIO"))
	audio.add_child(_label(
		"拠点の環境音と判定・操作音の音量を調整します。",
		true
	))
	audio.add_child(_label("BGM音量", true))
	var bgm_volume := HSlider.new()
	bgm_volume.min_value = 0.0
	bgm_volume.max_value = 1.0
	bgm_volume.step = 0.05
	bgm_volume.value = float(settings.get("bgm_volume", 0.8))
	audio.add_child(bgm_volume)
	audio.add_child(_label("SE音量", true))
	var se_volume := HSlider.new()
	se_volume.min_value = 0.0
	se_volume.max_value = 1.0
	se_volume.step = 0.05
	se_volume.value = float(settings.get("se_volume", 0.8))
	audio.add_child(se_volume)
	audio.add_child(_label("ボイスキュー音量", true))
	var voice_volume := HSlider.new()
	voice_volume.min_value = 0.0
	voice_volume.max_value = 1.0
	voice_volume.step = 0.05
	voice_volume.value = float(settings.get("voice_volume", 0.8))
	audio.add_child(voice_volume)
	layout.add_child(UIFactory.panel_from_content(audio))

	var actions := _card()
	actions.add_child(_button("保存して戻る", func() -> void:
		settings["text_speed"] = text_speed.value
		settings["dice_speed"] = dice_speed.value
		settings["skip_read"] = read_skip.button_pressed
		settings["allow_unused_creation_points"] = (
			allow_unused_creation.button_pressed
		)
		settings["ui_scale"] = ui_scale.value
		settings["screen_mode"] = (
			"fullscreen"
			if screen_mode.button_pressed
			else "windowed"
		)
		var selected_resolution := resolution.get_selected_items()
		settings["resolution"] = (
			resolution.get_item_text(selected_resolution[0])
			if not selected_resolution.is_empty()
			else "1600x900"
		)
		var selected_log_amount := log_amount.get_selected_items()
		settings["log_amount"] = (
			str(log_amount.get_item_metadata(selected_log_amount[0]))
			if not selected_log_amount.is_empty()
			else "standard"
		)
		settings["bgm_volume"] = bgm_volume.value
		settings["se_volume"] = se_volume.value
		settings["voice_volume"] = voice_volume.value
		_runtime_settings.merge(settings, true)
		if not AppState.player_account.is_empty():
			AppState.player_account["settings"] = settings
			AppState.autosave()
		_apply_display_settings(settings)
		_sound_hooks.request(UISoundHooks.CONFIRM)
		back.call()
	))
	actions.add_child(_button(
		"設定を初期化",
		func() -> void:
			_runtime_settings = {
				"bgm_volume": 0.8,
				"se_volume": 0.8,
				"voice_volume": 0.8,
				"text_speed": 1.0,
				"dice_speed": 1.0,
				"skip_read": false,
				"ui_scale": 1.0,
				"log_amount": "standard",
				"screen_mode": "windowed",
				"resolution": "1600x900",
				"allow_unused_creation_points": false
			}
			if not AppState.player_account.is_empty():
				AppState.player_account["settings"] = _runtime_settings.duplicate(
					true
				)
				AppState.autosave()
			_apply_display_settings(_runtime_settings)
			_show_settings(back),
		false,
		&"DangerButton"
	))
	actions.add_child(_button(
		"変更せず戻る",
		back,
		false,
		&"BackButton"
	))

func _current_settings() -> Dictionary:
	if AppState.player_account.is_empty():
		return _runtime_settings
	var saved: Dictionary = AppState.player_account.get("settings", {})
	var merged := _runtime_settings.duplicate(true)
	merged.merge(saved, true)
	return merged

func _apply_display_settings(settings: Dictionary) -> void:
	_apply_audio_settings(settings)
	var ui_scale := clampf(float(settings.get("ui_scale", 1.0)), 0.8, 1.4)
	get_tree().root.content_scale_factor = ui_scale
	var resolution_parts := str(
		settings.get("resolution", "1600x900")
	).split("x")
	if resolution_parts.size() == 2:
		get_window().size = Vector2i(
			int(resolution_parts[0]),
			int(resolution_parts[1])
		)
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN
		if str(settings.get("screen_mode", "windowed")) == "fullscreen"
		else DisplayServer.WINDOW_MODE_WINDOWED
	)


func _apply_audio_settings(settings: Dictionary) -> void:
	if not is_instance_valid(_procedural_audio):
		return
	_procedural_audio.apply_volume(
		float(settings.get("bgm_volume", 0.8)),
		float(settings.get("se_volume", 0.8)),
		float(settings.get("voice_volume", 0.8))
	)

func _show_debug() -> void:
	if not OS.has_feature("debug"):
		_show_home()
		return
	_clear_screen()
	_responsive_rebuild = _show_debug
	_activate_archive_backdrop(0.52)
	_heading("DEBUG", "開発ビルド限定")
	var dice_card := _card()
	dice_card.add_child(_label("次のD100出目を固定"))
	for value in [1, 50, 100]:
		dice_card.add_child(_button(str(value), func() -> void:
			AppState.dice.force_next_roll(value)
			_show_dialog("DEBUG", "次のD100を%dに固定しました。" % value)
		))
	var validation_card := _card()
	validation_card.add_child(_button("シナリオ検証を再実行", func() -> void:
		AppState.scenario_repository.load_all()
		_show_dialog("検証結果", "エラーなし" if AppState.scenario_repository.errors.is_empty() else "\n".join(AppState.scenario_repository.errors))
	))
	validation_card.add_child(_label("シナリオを指定して開始", true))
	for scenario in AppState.scenario_repository.list_all():
		var debug_scenario_id := str(scenario.scenario_id)
		validation_card.add_child(_button("START  " + debug_scenario_id, func() -> void:
			if AppState.start_scenario(debug_scenario_id):
				_show_scenario_play()
			else:
				_show_dialog("DEBUG", AppState.last_message)
		, AppState.investigator.is_empty()))
	if AppState.active_runner != null and str(AppState.scenario_session.get("session_state", "")) == "ACTIVE":
		var session_card := _card()
		session_card.add_child(_label("FLAGS\n%s" % JSON.stringify(AppState.scenario_session.flags, "\t"), true))
		session_card.add_child(_button("debug_flag を切り替える", func() -> void:
			var current := bool(AppState.scenario_session.flags.get("debug_flag", false))
			EffectExecutor.new().apply({"type": "set_flag", "key": "debug_flag", "value": not current}, AppState.active_runner._context())
			AppState.autosave()
			_show_debug()
		))
		session_card.add_child(_button("手掛かりを追加", func() -> void:
			var clues: Array = AppState.current_scenario().get("clues", [])
			if not clues.is_empty():
				EffectExecutor.new().apply({"type": "add_clue", "clue_id": clues[0].clue_id}, AppState.active_runner._context())
				AppState.autosave()
				_show_debug()
		))
		session_card.add_child(_button("アイテムを追加", func() -> void:
			var items: Array = AppState.current_scenario().get("items", [])
			if not items.is_empty():
				EffectExecutor.new().apply({"type": "add_item", "item_id": items[0].item_id}, AppState.active_runner._context())
				AppState.autosave()
				_show_debug()
		))
		for effect_value in [
			["HP -1", "damage_hp"], ["HP +1", "heal_hp"],
			["SAN -1", "damage_san"], ["SAN +1", "restore_san"],
			["MP -1", "spend_mp"], ["MP +1", "restore_mp"]
		]:
			var effect_label: String = effect_value[0]
			var debug_effect_type: String = effect_value[1]
			session_card.add_child(_button(effect_label, func() -> void:
				EffectExecutor.new().apply({"type": debug_effect_type, "amount": 1}, AppState.active_runner._context())
				AppState.autosave()
				_show_debug()
			))
		session_card.add_child(_label("任意シーンへ移動", true))
		for scene in AppState.current_scenario().get("scenes", []):
			var scene_id := str(scene.scene_id)
			session_card.add_child(_button(scene_id, func() -> void:
				AppState.scenario_session.current_scene_id = scene_id
				AppState.autosave()
				_show_scenario_play()
			))
		session_card.add_child(_label("任意エンディングを実行", true))
		for ending in AppState.current_scenario().get("endings", []):
			var ending_id := str(ending.ending_id)
			session_card.add_child(_button(ending_id, func() -> void:
				AppState.active_runner.force_ending(ending_id)
				AppState.autosave()
				_show_ending()
			))
		session_card.add_child(_label("SAVE\n%s" % JSON.stringify({
			"player_account": AppState.player_account,
			"investigator": AppState.investigator,
			"scenario_session": AppState.scenario_session
		}, "\t"), true))
	_screen.add_child(_button("ゲームへ戻る", _show_scenario_play if AppState.active_runner != null else _show_home))

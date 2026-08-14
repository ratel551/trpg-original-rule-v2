extends SceneTree

const SAVE_PATH := "user://tests/trpg_ui_phase1_save.json"
const DELETE_SAVE_PATH := "user://tests/trpg_ui_phase1_delete.json"

var _assertions := 0
var _failures := 0
var _app_state: Node
var _main: Control
var _original_save_service: SaveService

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	print("TRPG UI phase 1 tests")
	_app_state = root.get_node("AppState")
	_original_save_service = _app_state.save_service
	_cleanup_save_files(SAVE_PATH)
	_cleanup_save_files(DELETE_SAVE_PATH)
	_app_state.save_service = SaveService.new(SAVE_PATH)
	root.content_scale_size = Vector2i(1600, 900)
	root.size = Vector2i(1600, 900)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame

	await _test_shared_theme_and_title()
	await _test_title_new_game_transition()
	await _test_nox_prologue_flow()
	await _test_save_select_and_creation()
	await _test_settings_screen()
	await _test_production_assets_and_tutorial()
	await _test_nox_portraits()
	await _test_scenario_browsing()
	await _test_story_and_choice_components()
	await _test_roll_presentation()
	await _test_collections_status_and_log()
	await _test_scenarios_and_special_choices()
	await _test_save_resume_and_input_lock()
	await _test_loadout_and_pending_rolls()
	await _test_responsive_layouts()
	await _test_ending_and_loss()

	_app_state.save_service = _original_save_service
	_app_state.player_account = {}
	_app_state.investigator = {}
	_app_state.scenario_session = {}
	_app_state.active_runner = null
	root.remove_child(_main)
	_main.free()
	await process_frame
	await process_frame
	await create_timer(0.1).timeout
	_cleanup_save_files(SAVE_PATH)
	_cleanup_save_files(DELETE_SAVE_PATH)
	print("%d assertions, %d failures" % [_assertions, _failures])
	quit(1 if _failures > 0 else 0)

func _test_shared_theme_and_title() -> void:
	var shared_theme: Resource = load("res://ui/theme/trpg_theme.tres")
	_expect(shared_theme is Theme, "共通Themeを読み込める")
	_expect(_main.theme == shared_theme, "メインUIが共通Themeを使用")
	_main.call("_show_title")
	_expect(_tree_contains_text(_main, "はじめから"), "タイトルにはじめからを表示")
	_expect(_tree_contains_text(_main, "続きから"), "タイトルに続きからを表示")
	_expect(_tree_contains_text(_main, "設定"), "タイトルに設定を表示")
	_expect(_tree_contains_text(_main, "終了"), "タイトルに終了を表示")
	_expect(_tree_contains_text(_main, "v0.2.0"), "タイトルにバージョンを表示")

func _test_title_new_game_transition() -> void:
	_main.call("_show_title")
	await process_frame
	var new_game_button := _find_button_with_text(_main, "はじめから")
	_expect(new_game_button != null, "はじめからボタンを取得")
	if new_game_button != null:
		new_game_button.pressed.emit()
		await process_frame
		_expect(
			_tree_contains_text(_main, "主人公の名前"),
			"シグナル押下中でも安全にプレイヤー作成へ遷移"
		)
	_main.call("_show_title")
	await process_frame

func _test_nox_prologue_flow() -> void:
	_app_state.new_game("導線確認主人公")
	_expect(
		not bool(_app_state.player_account.get("global_progress", {}).get(
			"prologue_completed", true
		)),
		"新規主人公はプロローグ未完了で作成"
	)
	_main.call("_show_nox_prologue", false)
	await process_frame
	var prologue := _find_prologue(_main)
	_expect(prologue != null, "ノクスとの初対面画面を表示")
	_expect(_tree_contains_text(_main, "地図にない事務所"), "招待状から始まる導入を表示")
	if prologue != null:
		prologue.call("_next")
		prologue.call("_next")
		_expect(_tree_contains_text(_main, "なぜ人間が調べるのか"), "探索者が必要な理由を説明")
		prologue.call("_next")
		_expect(_tree_contains_text(_main, "探索者記録が必要な理由"), "探索者作成の物語上の理由を説明")
		prologue.call("_next")
	await process_frame
	_expect(_tree_contains_text(_main, "基本情報"), "初対面後に探索者作成へ遷移")
	_expect(
		_tree_contains_text(_main, "出発前のあなたをノクスの台帳へ固定"),
		"探索者作成画面にも存在固定の意味を表示"
	)
	var name_input := _find_first(_main, "LineEdit") as LineEdit
	_expect(
		name_input != null and name_input.text == "導線確認主人公",
		"主人公名を探索者名へ引き継ぐ"
	)

	_app_state.create_investigator(
		"導線確認主人公",
		28,
		"investigator",
		{
			"STR": 10, "CON": 10, "POW": 10, "DEX": 10,
			"APP": 10, "SIZ": 10, "INT": 10, "EDU": 10
		}
	)
	_main.call("_set_prologue_progress", "registered", false)
	_main.call("_show_nox_prologue", true)
	await process_frame
	prologue = _find_prologue(_main)
	_expect(prologue != null, "探索者作成後の契約説明を表示")
	_expect(_tree_contains_text(_main, "最初の記録"), "作成した記録が錨になると説明")
	if prologue != null:
		prologue.call("_next")
		_expect(_tree_contains_text(_main, "扉を開く理由"), "主人公の調査動機を選択")
		prologue.call("_choose_motive", "truth", "知らないままではいられない")
		_expect(_tree_contains_text(_main, "調査の始まり"), "動機決定後に最初の事件を案内")
		prologue.call("_next")
	await process_frame
	_expect(bool(_app_state.player_account.get("global_progress", {}).get(
		"prologue_completed", false
	)), "拠点到着時にプロローグ完了を保存")
	_expect(
		str(_app_state.player_account.get("global_progress", {}).get(
			"investigator_motive", ""
		)) == "truth",
		"主人公が探索を続ける動機を保存"
	)
	_expect(_tree_contains_text(_main, "最初の調査"), "初回拠点で推奨事件の目印を案内")
	_main.call("_show_scenario_select")
	await process_frame
	_expect(_tree_contains_text(_main, "空室の灯"), "初回シナリオ一覧に最初の事件を表示")
	_expect(_tree_contains_text(_main, "最初の調査"), "最初の事件をデータ順で明示")

	var legacy_account := ModelFactory.new_player_account("旧セーブ")
	legacy_account["global_progress"].erase("prologue_completed")
	legacy_account["global_progress"].erase("prologue_stage")
	_app_state.player_account = legacy_account
	_expect(bool(_main.call("_prologue_completed")), "旧セーブはプロローグを強制されない")

func _test_save_select_and_creation() -> void:
	_new_investigator("保存表示 探索者")
	_main.call("_show_save_select")
	_expect(_tree_contains_text(_main, "SAVE SLOT 01"), "セーブスロットを表示")
	_expect(_tree_contains_text(_main, "保存表示 探索者"), "セーブに探索者名を表示")
	_expect(_tree_contains_text(_main, "記録を削除"), "セーブ削除操作を表示")
	_main.call("_confirm_delete_save")
	_expect(
		_find_first(_main, "ConfirmationDialog") != null,
		"セーブ削除に確認ダイアログを表示"
	)
	for dialog in _find_all(_main, "ConfirmationDialog"):
		dialog.free()
	var delete_service := SaveService.new(DELETE_SAVE_PATH)
	_expect(delete_service.save_all(
		_app_state.player_account,
		_app_state.investigator,
		_app_state.scenario_session
	), "削除テスト用セーブを作成")
	_expect(delete_service.delete_all(), "セーブとバックアップを安全に削除")
	_expect(not delete_service.has_save(), "削除後にセーブが残らない")
	_main.call("_show_investigator_creation")
	await process_frame
	_expect(_tree_contains_text(_main, "基本情報"), "段階式探索者作成を表示")

func _test_settings_screen() -> void:
	_main.call("_show_settings", Callable(_main, "_show_title"))
	await process_frame
	_expect(_tree_contains_text(_main, "BGM音量"), "BGM設定を表示")
	_expect(_tree_contains_text(_main, "SE音量"), "SE設定を表示")
	_expect(_tree_contains_text(_main, "判定演出速度"), "判定演出速度を表示")
	_expect(_tree_contains_text(_main, "UIスケール"), "UIスケール設定を表示")
	_expect(_tree_contains_text(_main, "画面モード"), "画面モード設定を表示")
	_expect(_tree_contains_text(_main, "解像度"), "解像度設定を表示")
	_expect(_tree_contains_text(_main, "ログ表示量"), "ログ量設定を表示")
	_expect(_tree_contains_text(_main, "ボイスキュー音量"), "ボイスキュー音量設定を表示")


func _test_production_assets_and_tutorial() -> void:
	var resolver := VisualAssetResolver.new()
	for scenario_id in ["SCN_001", "SCN_002", "SCN_003"]:
		var scenario: Dictionary = _app_state.scenario_repository.get_scenario(scenario_id)
		for scene_value in scenario.get("scenes", []):
			var scene: Dictionary = scene_value
			var assets: Dictionary = resolver.resolve(scenario_id, scene)
			var background_path := str(assets.get("background_image", ""))
			_expect(
				not background_path.is_empty() and ResourceLoader.exists(background_path),
				"%s/%s の固有背景を読み込める" % [scenario_id, scene.get("scene_id", "")]
			)
	var manager_assets: Dictionary = resolver.resolve("SCN_001", {"scene_id": "s_manager"})
	_expect(
		manager_assets.get("character_portrait_ids", []) == ["npc_mori"],
		"管理人場面に森の表示用立ち絵を割り当て"
	)
	var intro_assets: Dictionary = resolver.resolve("SCN_002", {"scene_id": "s_intro"})
	_expect(
		intro_assets.get("character_portrait_ids", []) == ["npc_seno", "npc_kuze"],
		"SCN_002導入で複数NPC立ち絵を並べる"
	)
	var combat_assets: Dictionary = resolver.resolve("SCN_003", {"scene_id": "s_combat"})
	_expect(
		combat_assets.get("character_portrait_ids", []) == ["enemy_crossing_vessel"],
		"SCN_003戦闘で専用ボス立ち絵を表示"
	)
	_expect(
		str(combat_assets.get("objective", "")).contains("退ける"),
		"SCN_003戦闘の現在目的を表示データへ定義"
	)
	for portrait_id in [
		"npc_mori", "npc_tachibana", "npc_chizuru", "npc_seno",
		"npc_takamine", "npc_kuze", "npc_makihara", "npc_miwa",
		"npc_katase", "npc_kuze_scn003", "npc_minato",
		"enemy_crossing_vessel"
	]:
		_expect(
			ResourceLoader.exists("res://assets/characters/%s.png" % portrait_id),
			"%s の立ち絵を読み込める" % portrait_id
		)
	for ambience_id in [
		"nox_office", "apartment", "mansion", "index_room", "coast",
		"coast_tension", "still_sea", "still_sea_combat"
	]:
		var ambience_path := "res://assets/audio/ambience/%s.wav" % ambience_id
		_expect(
			ResourceLoader.exists(ambience_path),
			"%s 環境音を読み込める" % ambience_id
		)
		var ambience_stream := load(ambience_path) as AudioStreamWAV
		_expect(ambience_stream != null, "%s BGMがWAVとして読める" % ambience_id)
		if ambience_stream != null:
			_expect(ambience_stream.get_length() >= 59.9, "%s BGMが60秒以上" % ambience_id)
			_expect(ambience_stream.mix_rate == 48000, "%s BGMが48kHz" % ambience_id)
			_expect(ambience_stream.stereo, "%s BGMがステレオ" % ambience_id)
	for cue_id in [
		"nox", "mori", "tachibana", "chizuru", "seno", "takamine",
		"kuze", "makihara", "miwa", "katase", "kuze_scn003", "minato"
	]:
		_expect(
			ResourceLoader.exists("res://assets/audio/voices/%s.wav" % cue_id),
			"%s ボイスキューを読み込める" % cue_id
		)
	var account := ModelFactory.new_player_account("チュートリアル確認")
	_expect(
		not bool(account.get("global_progress", {}).get("tutorial_completed", true)),
		"新規アカウントは初回チュートリアル未完了"
	)
	var tutorial := TutorialOverlay.new()
	root.add_child(tutorial)
	await process_frame
	_expect(_tree_contains_text(tutorial, "ノクスの拠点"), "チュートリアル第1頁を表示")
	tutorial.call("_next")
	_expect(_tree_contains_text(tutorial, "探索と選択"), "チュートリアルを次頁へ進める")
	tutorial.call("_previous")
	_expect(_tree_contains_text(tutorial, "ノクスの拠点"), "チュートリアルを前頁へ戻せる")
	root.remove_child(tutorial)
	tutorial.free()
	_expect(AudioServer.get_bus_index("BGM") >= 0, "BGM音量バスを実装")
	_expect(AudioServer.get_bus_index("SE") >= 0, "SE音量バスを実装")
	_expect(AudioServer.get_bus_index("VOICE") >= 0, "VOICE音量バスを実装")


func _test_nox_portraits() -> void:
	_expect(
		ResourceLoader.exists(NoxPortrait.NORMAL_TEXTURE_PATH),
		"ノクス通常立ち絵を読み込める"
	)
	_expect(
		ResourceLoader.exists(NoxPortrait.COMBAT_TEXTURE_PATH),
		"ノクス戦闘立ち絵を読み込める"
	)
	var combat_portrait := NoxPortrait.new()
	combat_portrait.setup(NoxPortrait.Mode.COMBAT)
	root.add_child(combat_portrait)
	await process_frame
	_expect(
		combat_portrait.texture != null
		and combat_portrait.asset_path() == NoxPortrait.COMBAT_TEXTURE_PATH,
		"戦闘モードは1枚目の立ち絵を使用"
	)
	combat_portrait.queue_free()

	_new_investigator("ノクス立ち絵確認 探索者")
	_main.call("_show_home")
	await process_frame
	var hub_portraits := _find_nox_portraits(_main)
	_expect(not hub_portraits.is_empty(), "ノクス拠点の発話に通常立ち絵を表示")
	var hub_dialogues := _find_nox_dialogues(_main)
	_expect(
		not hub_dialogues.is_empty()
		and hub_dialogues[0].get_child_count() >= 2
		and not _find_nox_portraits(hub_dialogues[0].get_child(0)).is_empty()
		and hub_dialogues[0].get_child(1) is PanelContainer
		and _find_nox_portraits(hub_dialogues[0].get_child(1)).is_empty(),
		"ノクス立ち絵を台詞ウィンドウの上へ配置"
	)
	_expect(
		not hub_portraits.is_empty()
		and hub_portraits[0].portrait_mode == NoxPortrait.Mode.NORMAL,
		"通常会話は2枚目の立ち絵を使用"
	)
	var hub_stages := _find_character_stages(_main)
	_expect(
		not hub_stages.is_empty()
		and absf(
			hub_portraits[0].get_global_rect().get_center().x
			- hub_stages[0].get_global_rect().get_center().x
		) < 1.0,
		"単独キャラクターを画面中央基準に配置"
	)
	_main.call("_show_scenario_select")
	await process_frame
	_expect(
		not _find_nox_portraits(_main).is_empty(),
		"シナリオ一覧のノクス発話にも立ち絵を表示"
	)

	var normal_investigation := NoxInvestigationScreen.new()
	normal_investigation.setup(
		_nox_investigation_view_model("npc_nox", "ノクス"),
		{},
		false
	)
	root.add_child(normal_investigation)
	await process_frame
	var normal_portraits := _find_nox_portraits(normal_investigation)
	_expect(
		not normal_portraits.is_empty()
		and normal_portraits[0].portrait_mode == NoxPortrait.Mode.NORMAL,
		"探索中のノクス通常会話へ2枚目を自動表示"
	)
	normal_investigation.free()

	var combat_investigation := NoxInvestigationScreen.new()
	combat_investigation.setup(
		_nox_investigation_view_model("npc_nox_combat", "ノクス"),
		{},
		false
	)
	root.add_child(combat_investigation)
	await process_frame
	var combat_portraits := _find_nox_portraits(combat_investigation)
	_expect(
		not combat_portraits.is_empty()
		and combat_portraits[0].portrait_mode == NoxPortrait.Mode.COMBAT,
		"探索中の戦闘ノクス会話へ1枚目を自動表示"
	)
	combat_investigation.free()

	var other_investigation := NoxInvestigationScreen.new()
	other_investigation.setup(
		_nox_investigation_view_model("npc_manager", "管理人"),
		{},
		false
	)
	root.add_child(other_investigation)
	await process_frame
	_expect(
		_find_nox_portraits(other_investigation).is_empty(),
		"ノクス以外の探索中会話へノクス立ち絵を誤表示しない"
	)
	other_investigation.free()

	var group_host := VBoxContainer.new()
	group_host.custom_minimum_size = Vector2(800, 100)
	root.add_child(group_host)
	var group := NoxPortrait.add_group_above_dialogue(
		group_host,
		[NoxPortrait.Mode.NORMAL, NoxPortrait.Mode.COMBAT],
		false,
		false
	)
	await process_frame
	var group_stages := _find_character_stages(group_host)
	_expect(
		group.size() == 2
		and not group_stages.is_empty()
		and group_stages[0].portrait_count() == 2,
		"複数キャラクターを共通ステージへ横並びにできる"
	)
	_expect(
		absf(
			(group[0].get_global_rect().get_center().x
			+ group[1].get_global_rect().get_center().x) / 2.0
			- group_stages[0].get_global_rect().get_center().x
		) < 1.0,
		"複数キャラクター列全体を画面中央基準に配置"
	)
	group_host.free()

	var multi_investigation := NoxInvestigationScreen.new()
	var multi_view_model := _nox_investigation_view_model("npc_nox", "ノクス")
	multi_view_model["character_portrait_ids"] = [
		"npc_nox", "npc_nox_combat"
	]
	multi_investigation.setup(multi_view_model, {}, false)
	root.add_child(multi_investigation)
	await process_frame
	_expect(
		_find_nox_portraits(multi_investigation).size() == 2,
		"複数portrait IDを探索画面で横並び表示"
	)
	multi_investigation.free()

func _test_scenario_browsing() -> void:
	_new_investigator("一覧確認 探索者")
	_main.call("_show_scenario_select")
	_expect(_tree_contains_text(_main, "空室の灯"), "SCN_001を一覧表示")
	_expect(_tree_contains_text(_main, "蒐集家の家"), "SCN_002を一覧表示")
	_expect(_tree_contains_text(_main, "凪の鐘"), "SCN_003を一覧表示")
	_expect(_tree_contains_text(_main, "発見済みエンディング"), "エンディング進捗を表示")
	_expect(not _tree_contains_text(_main, "e_release"), "一覧に内部ending IDを表示しない")
	_main.call("_show_scenario_detail", "SCN_001")
	_expect(_tree_contains_text(_main, "INTRODUCTION"), "シナリオ導入を表示")
	_expect(_tree_contains_text(_main, "ロスト危険度"), "危険度を表示")
	_expect(_tree_contains_text(_main, "挑戦開始"), "挑戦開始を表示")

func _test_story_and_choice_components() -> void:
	var story := StoryTextPanel.new()
	var long_text := "静かな廊下に調査記録が続く。" .repeat(40)
	story.setup("長文確認地点", long_text)
	root.add_child(story)
	await process_frame
	_expect(_tree_contains_text(story, long_text), "長文本文を保持")
	var rich_text := _find_first(story, "RichTextLabel") as RichTextLabel
	_expect(rich_text != null and rich_text.selection_enabled, "本文を選択可能")
	story.queue_free()

	var paged_story := StoryTextPanel.new()
	var completed_count := [0]
	paged_story.reading_completed.connect(func() -> void: completed_count[0] += 1)
	paged_story.setup("会話確認", "状況説明。\n\n片瀬「ここからが本題です」", "片瀬", false, false, true)
	root.add_child(paged_story)
	await process_frame
	_expect(paged_story.has_unread_pages(), "複数段落をADV形式の本文送りにする")
	_expect(_tree_contains_text(paged_story, "状況説明"), "本文送りの先頭段落を表示")
	paged_story.advance_page()
	paged_story.reveal_all()
	_expect(_tree_contains_text(paged_story, "ここからが本題"), "続きを読むでNPC会話へ進む")
	paged_story.advance_page()
	_expect(not paged_story.has_unread_pages(), "最終段落から選択肢へ進める")
	_expect(completed_count[0] == 1, "本文読了を一度だけ通知")
	paged_story.queue_free()

	var one_choice := ChoiceListPanel.new()
	one_choice.setup([_choice("only", "一件だけの選択肢")])
	root.add_child(one_choice)
	await process_frame
	_expect(_find_all(one_choice, "Button").size() == 1, "選択肢1件を表示")
	one_choice.queue_free()

	var many_choices: Array[Dictionary] = []
	for index in 8:
		many_choices.append(_choice(
			"choice_%d" % index,
			"選択肢 %d" % (index + 1),
			index != 6
		))
	var choice_panel := ChoiceListPanel.new()
	choice_panel.setup(many_choices)
	root.add_child(choice_panel)
	await process_frame
	var buttons := _find_all(choice_panel, "Button")
	_expect(buttons.size() == 8, "選択肢7件以上を縦表示")
	_expect((buttons[6] as Button).disabled, "無効選択肢を無効状態で表示")
	_expect(not (buttons[6] as Button).tooltip_text.is_empty(), "無効理由をツールチップ表示")
	var selected_count := [0]
	choice_panel.choice_requested.connect(func(_choice_id: String) -> void:
		selected_count[0] += 1
	)
	_expect(choice_panel.activate_number(1), "数字キー相当で選択可能")
	_expect(not choice_panel.activate_number(1), "入力ロックで二重選択を防止")
	_expect(selected_count[0] == 1, "二重クリック相当でも一度だけ通知")
	choice_panel.queue_free()

func _test_roll_presentation() -> void:
	var ranks := [
		[1, 55, DiceService.CRITICAL],
		[5, 55, DiceService.SPECIAL],
		[32, 55, DiceService.SUCCESS],
		[72, 55, DiceService.FAILURE],
		[100, 55, DiceService.FUMBLE]
	]
	for rank_value in ranks:
		_expect(
			DiceService.evaluate_rank(rank_value[0], rank_value[1]) == rank_value[2],
			"判定段階 %s" % rank_value[2]
		)
		var panel := DiceRollPanel.new()
		panel.settle_immediately({
			"skill": "目星",
			"target": rank_value[1],
			"roll": rank_value[0],
			"rank": rank_value[2],
			"check_type": "skill"
		})
		root.add_child(panel)
		await process_frame
		_expect(
			panel._d100_view is D100ThreeDView,
			"判定演出に3Dの100面ダイスを表示"
		)
		_expect(
			panel._d100_view.displayed_result() == rank_value[0],
			"3Dダイスの最終表示値が確定済み判定値と一致"
		)
		_expect(
			not panel._d100_view.is_rolling(),
			"即時表示では3Dダイスを着地状態にする"
		)
		_expect(
			_tree_contains_text(panel, DiceRollPanel._rank_text(rank_value[2])),
			"判定演出に段階名を文字表示"
		)
		_expect(_tree_contains_text(panel, "目標値以下で成功"), "判定ルールを演出中に明示")
		panel.queue_free()
	var san_panel := DiceRollPanel.new()
	san_panel.settle_immediately({
		"skill": "SAN",
		"target": 50,
		"roll": 70,
		"rank": DiceService.FAILURE,
		"check_type": "san",
		"resource_loss": 2
	})
	root.add_child(san_panel)
	await process_frame
	_expect(_tree_contains_text(san_panel, "SAN CHECK"), "SANチェックを明示")
	_expect(_tree_contains_text(san_panel, "成長の対象外"), "SANが成長対象外と表示")
	san_panel.queue_free()

func _test_collections_status_and_log() -> void:
	var collection := CollectionPanel.new()
	collection.setup([
		{
			"name": "確認済みの手掛かり",
			"description": "説明文",
			"found_location": "玄関",
			"read": true
		}
	], [
		{
			"name": "合鍵",
			"description": "道具",
			"found_location": "管理人室",
			"usable": true,
			"consumable": false,
			"persistent": true
		}
	])
	root.add_child(collection)
	await process_frame
	_expect(_tree_contains_text(collection, "確認済みの手掛かり"), "手掛かり名を表示")
	collection.call("_show_entries", collection._items, false)
	_expect(_tree_contains_text(collection, "合鍵"), "アイテム名を表示")
	_expect(not _tree_contains_text(collection, "item_spare_key"), "アイテム内部IDを表示しない")
	collection.queue_free()

	var status := InvestigatorStatusPanel.new()
	_new_investigator("状態確認 探索者")
	status.setup(_app_state.investigator, ["空室の残響"], 15)
	root.add_child(status)
	await process_frame
	_expect(_tree_contains_text(status, "HP"), "HPを状態表示")
	_expect(_tree_contains_text(status, "SAN"), "SANを状態表示")
	_expect(_tree_contains_text(status, "空室の残響"), "状態異常名を表示")
	status.queue_free()

	var log := HistoryLogPanel.new()
	log.setup([
		{"type": "roll", "source": "scene_enter", "roll": {
			"skill": "SAN", "target": 60, "roll": 75,
			"rank": "failure", "resource_loss": 2
		}},
		{"type": "damage_hp"},
		{"type": "damage_san"},
		{"type": "add_clue"},
		{"type": "add_item"},
		{"type": "add_status"},
		{"type": "add_nox_affinity"}
	])
	root.add_child(log)
	await process_frame
	_expect(_tree_contains_text(log, "HPが減少"), "HP減少をログ表示")
	_expect(_tree_contains_text(log, "SANが減少"), "SAN減少をログ表示")
	_expect(_tree_contains_text(log, "新しい手掛かり"), "手掛かり取得をログ表示")
	_expect(_tree_contains_text(log, "所持品を取得"), "アイテム取得をログ表示")
	_expect(_tree_contains_text(log, "新しい状態"), "状態付与をログ表示")
	_expect(_tree_contains_text(log, "ノクスは"), "Nox反応を文章表示")
	_expect(_tree_contains_text(log, "場面開始判定"), "判定イベントを履歴表示")
	_expect(_tree_contains_text(log, "SAN減少 2"), "SAN減少量を履歴表示")
	_expect(not _tree_contains_text(log, "好感度"), "Nox affinity数値を表示しない")
	log.queue_free()

	var story := StoryTextPanel.new()
	story.setup("場所", "ゆっくり表示する本文", "", false, false, true, 0.5, false)
	root.add_child(story)
	await process_frame
	_expect(story.is_revealing(), "文字表示速度を本文アニメーションへ反映")
	story.reveal_all()
	_expect(not story.is_revealing(), "本文表示を入力で即時完了可能")
	story.queue_free()

func _test_scenarios_and_special_choices() -> void:
	_new_investigator("SCN001 UI 探索者")
	_expect(_app_state.start_scenario("SCN_001"), "SCN_001開始")
	_main.call("_show_scenario_play")
	_expect(_tree_contains_text(_main, "空室の灯"), "SCN_001探索画面を表示")
	_expect(not _tree_contains_text(_main, "s_intro"), "探索画面にscene IDを表示しない")

	_new_investigator("SCN002 UI 探索者")
	_expect(_app_state.start_scenario("SCN_002"), "SCN_002開始")
	_app_state.choose("s_intro_c1")
	_main.call("_show_scenario_play")
	var options: Array = _main.call(
		"_player_select_skill_options",
		"action_s_foyer_k1"
	)
	_expect(options.size() == 2, "skill_anyの選択技能をUIへ提示")
	var voluntary := false
	for choice_value in _app_state.active_runner.available_choices():
		if str(choice_value.get("choice_id", "")).ends_with("_exit"):
			voluntary = true
	_expect(voluntary, "任意退去選択肢を表示")
	_press_key(KEY_L)
	_expect(_tree_contains_text(_main, "履歴ログ"), "Lキーで履歴を表示")
	_press_key(KEY_I)
	_expect(_tree_contains_text(_main, "手掛かり・所持品"), "Iキーで取得情報を表示")
	_press_key(KEY_C)
	_expect(_tree_contains_text(_main, "探索者ステータス"), "Cキーで探索者状態を表示")
	_press_key(KEY_ESCAPE)
	_expect(_tree_contains_text(_main, "調査記録"), "Escapeで調査画面へ戻る")

	_new_investigator("SCN003 UI 探索者")
	_expect(_app_state.start_scenario("SCN_003"), "SCN_003開始")
	_main.call("_show_scenario_play")
	await process_frame
	_expect(_tree_contains_text(_main, "現在の目的"), "探索画面に現在目的を常時表示")
	_expect(
		_tree_contains_text(_main, "消えた乗員の手掛かり"),
		"SCN_003導入の具体的な目的を表示"
	)
	_expect(_tree_contains_text(_main, "久世"), "表示用portrait別名から正式NPC名を解決")
	var story_panel: StoryTextPanel = _main.get("_active_story_panel")
	var choice_panel: ChoiceListPanel = _main.get("_choice_panel")
	_expect(not choice_panel.visible, "NPC会話の読了前は選択肢を隠す")
	story_panel.reveal_all()
	story_panel.advance_page()
	story_panel.reveal_all()
	_expect(_tree_contains_text(_main, "片瀬「"), "本文送りでSCN_003のNPC会話を表示")
	while story_panel.has_unread_pages():
		story_panel.reveal_all()
		story_panel.advance_page()
	_expect(choice_panel.visible, "NPC会話の読了後に選択肢を表示")

func _test_save_resume_and_input_lock() -> void:
	_expect(_app_state.autosave(), "UI進行状態を既存形式で保存")
	var saved_scenario := str(_app_state.scenario_session.get("scenario_id", ""))
	_app_state.player_account = {}
	_app_state.investigator = {}
	_app_state.scenario_session = {}
	_app_state.active_runner = null
	_expect(_app_state.load_game(), "既存セーブを再開")
	_expect(
		str(_app_state.scenario_session.get("scenario_id", "")) == saved_scenario,
		"再開時にシナリオを維持"
	)
	_expect(_app_state.active_runner != null, "再開時にScenarioRunnerを復元")
	_app_state._processing_choice = true
	var locked_result: Dictionary = _app_state.choose("invalid")
	_expect(locked_result.has("error"), "処理中の二重入力を拒否")
	_app_state._processing_choice = false

func _test_loadout_and_pending_rolls() -> void:
	_new_investigator("持ち込み・再開試験 探索者")
	_app_state.investigator.inventory = ["item_key"]
	_main.call("_show_scenario_detail", "SCN_001")
	await process_frame
	_expect(_count_loadout_toggles(_main) >= 3, "開始支給品と持ち込みアイテム選択を表示")
	_expect(
		_app_state.start_scenario(
			"SCN_001", ["item_key", "unknown_item"], []
		),
		"選択した持ち込みアイテムで調査を開始"
	)
	_expect(
		_app_state.scenario_session.get("carried_items", []) == ["item_key"],
		"所有している選択アイテムだけをsessionへ保存"
	)
	_expect(
		"item_flashlight" not in _app_state.scenario_session.get("temporary_items", []),
		"外した開始支給品を調査へ持ち込まない"
	)
	var replay_roll := {
		"roll_id": "resume_roll_1", "check_id": "resume_check_1",
		"skill": "SAN", "target": 60, "roll": 70,
		"rank": "failure", "check_type": "san", "resource_loss": 1
	}
	_app_state.scenario_session.pending_rolls = [replay_roll]
	var history_count: int = _app_state.scenario_session.get("roll_history", []).size()
	_expect(_app_state.autosave(), "pending rollを含む進行状態を保存")
	_app_state.player_account = {}
	_app_state.investigator = {}
	_app_state.scenario_session = {}
	_app_state.active_runner = null
	_expect(_app_state.load_game(), "pending rollを含む進行状態を再開")
	_expect(
		_app_state.scenario_session.get("pending_rolls", []).size() == 1,
		"未表示の確定済み判定演出を再開時まで保持"
	)
	var replayed: Array = _app_state.acknowledge_pending_rolls()
	_expect(replayed.size() == 1, "確定済み判定を再抽選せず表示対象として取得")
	_expect(
		_app_state.scenario_session.get("roll_history", []).size() == history_count,
		"再開時の判定表示でroll historyを増やさない"
	)
	_expect(_app_state.scenario_session.pending_rolls.is_empty(), "表示済みpending rollを消費")

func _test_responsive_layouts() -> void:
	var sizes := [
		Vector2i(1280, 720),
		Vector2i(1600, 900),
		Vector2i(900, 900),
		Vector2i(430, 932)
	]
	for size_value in sizes:
		root.content_scale_size = size_value
		root.size = size_value
		await process_frame
		_main.call("_show_scenario_play")
		await process_frame
		_expect(_main.size.x > 0.0, "%dx%dでUIを構築" % [
			size_value.x, size_value.y
		])
		var current_body := str(_app_state.current_scene().get("body", "")).left(12)
		_expect(_tree_contains_text(_main, current_body), "%dx%dで本文導線を維持" % [
			size_value.x, size_value.y
		])
	root.content_scale_size = Vector2i(1600, 900)
	root.size = Vector2i(1600, 900)
	await process_frame
	_main.call("_show_scenario_play")
	await process_frame
	root.content_scale_size = Vector2i(430, 932)
	root.size = Vector2i(430, 932)
	await process_frame
	await process_frame
	var responsive_screen := _find_investigation_screen(_main)
	_expect(
		responsive_screen != null and responsive_screen.mobile_layout,
		"表示中の探索画面をモバイル境界で自動再構築"
	)
	root.content_scale_size = Vector2i(1600, 900)
	root.size = Vector2i(1600, 900)
	await process_frame
	await process_frame

func _test_ending_and_loss() -> void:
	_new_investigator("生還画面 探索者")
	_expect(_app_state.start_scenario("SCN_001"), "生還画面用シナリオ開始")
	var survival_ending := _find_ending(false)
	_app_state.active_runner.force_ending(
		str(survival_ending.get("ending_id", ""))
	)
	_main.call("_show_ending")
	_expect(_tree_contains_text(_main, "CASE CLOSED"), "生還エンディングを表示")
	_expect(_tree_contains_text(_main, "発見済み"), "発見済み数を表示")
	_main.call("_show_home")
	await process_frame
	_expect(_tree_contains_text(_main, "生きて持ち帰った経験"), "最初の帰還をノクスが物語として受け止める")

	_new_investigator("ロスト画面 探索者")
	_expect(_app_state.start_scenario("SCN_001"), "ロスト画面用シナリオ開始")
	var lost_ending := _find_ending(true)
	_app_state.active_runner.force_ending(
		str(lost_ending.get("ending_id", ""))
	)
	_main.call("_show_ending")
	_expect(_tree_contains_text(_main, "探索者ロスト"), "ロスト専用画面を表示")
	_expect(_tree_contains_text(_main, "探索者記録へ保存済み"), "ロスト記録保存を表示")
	_expect(not _tree_contains_text(_main, "リトライ"), "ロスト画面にリトライを表示しない")

func _new_investigator(investigator_name: String) -> void:
	_app_state.new_game("UIフェーズ1試験")
	_app_state.create_investigator(
		investigator_name,
		30,
		"investigator",
		{
			"STR": 10, "CON": 10, "POW": 10, "DEX": 10,
			"APP": 10, "SIZ": 10, "INT": 10, "EDU": 10
		}
	)

func _find_ending(lost: bool) -> Dictionary:
	for ending_value in _app_state.current_scenario().get("endings", []):
		if ending_value is Dictionary and bool(ending_value.get("lost", false)) == lost:
			return ending_value
	return {}

func _choice(
	choice_id: String,
	label: String,
	enabled: bool = true
	) -> Dictionary:
	return {
		"choice_id": choice_id,
		"label": label,
		"enabled": enabled,
		"disabled_reason": "手掛かりが不足しています" if not enabled else ""
	}


func _nox_investigation_view_model(
	character_portrait_id: String,
	npc_name: String
	) -> Dictionary:
	return {
		"scenario_title": "立ち絵確認",
		"location_name": "境界",
		"body": "確認用の台詞。",
		"npc_name": npc_name,
		"character_portrait_id": character_portrait_id,
		"investigator": {
			"name": "確認用探索者",
			"current_hp": 10,
			"current_san": 50,
			"current_mp": 10
		},
		"session": {},
		"clues": [],
		"items": [],
		"choices": []
	}

func _press_key(keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	_main.call("_unhandled_key_input", event)

func _find_first(node: Node, class_name_value: String) -> Node:
	if node.get_class() == class_name_value:
		return node
	for child in node.get_children():
		var found := _find_first(child, class_name_value)
		if found != null:
			return found
	return null

func _find_button_with_text(node: Node, text: String) -> Button:
	if node is Button and node.text == text:
		return node
	for child in node.get_children():
		var found := _find_button_with_text(child, text)
		if found != null:
			return found
	return null

func _find_all(node: Node, class_name_value: String) -> Array[Node]:
	var result: Array[Node] = []
	if node.get_class() == class_name_value:
		result.append(node)
	for child in node.get_children():
		result.append_array(_find_all(child, class_name_value))
	return result


func _find_nox_portraits(node: Node) -> Array[NoxPortrait]:
	var result: Array[NoxPortrait] = []
	if node is NoxPortrait:
		result.append(node as NoxPortrait)
	for child in node.get_children():
		result.append_array(_find_nox_portraits(child))
	return result


func _find_nox_dialogues(node: Node) -> Array[NoxDialoguePanel]:
	var result: Array[NoxDialoguePanel] = []
	if node is NoxDialoguePanel:
		result.append(node as NoxDialoguePanel)
	for child in node.get_children():
		result.append_array(_find_nox_dialogues(child))
	return result


func _find_character_stages(node: Node) -> Array[CharacterPortraitStage]:
	var result: Array[CharacterPortraitStage] = []
	if node is CharacterPortraitStage:
		result.append(node as CharacterPortraitStage)
	for child in node.get_children():
		result.append_array(_find_character_stages(child))
	return result


func _find_investigation_screen(node: Node) -> NoxInvestigationScreen:
	if node is NoxInvestigationScreen:
		return node as NoxInvestigationScreen
	for child in node.get_children():
		var found := _find_investigation_screen(child)
		if found != null:
			return found
	return null

func _find_prologue(node: Node) -> NoxPrologueScreen:
	if node is NoxPrologueScreen:
		return node as NoxPrologueScreen
	for child in node.get_children():
		var found := _find_prologue(child)
		if found != null:
			return found
	return null

func _tree_contains_text(node: Node, fragment: String) -> bool:
	if node is Label and fragment in node.text:
		return true
	if node is Button and fragment in node.text:
		return true
	if node is RichTextLabel and fragment in node.text:
		return true
	for child in node.get_children():
		if _tree_contains_text(child, fragment):
			return true
	return false

func _count_loadout_toggles(node: Node) -> int:
	var result := 1 if node.has_meta("loadout_toggle") else 0
	for child in node.get_children():
		result += _count_loadout_toggles(child)
	return result

func _expect(condition: bool, label: String) -> void:
	_assertions += 1
	if condition:
		return
	_failures += 1
	push_error("FAIL: %s" % label)

func _cleanup_save_files(path: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	for suffix in ["", ".tmp", ".bak1", ".bak2", ".bak3"]:
		var candidate: String = absolute + str(suffix)
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(candidate)

class_name V3GameScreen
extends Control

signal exit_requested
signal backdrop_requested(path: String, darkness: float)

const BG_HUB := "res://assets/ui/formal_reference_v2/backgrounds/hub_office_1600x900_v1.png"
const BG_LEDGER := "res://assets/ui/formal_reference_v2/backgrounds/investigator_ledger_1600x900_v1.png"
const BG_TITLE := "res://assets/ui/backgrounds/nox_title_office_v1.png"
const BG_DEATH := "res://assets/ui/backgrounds/nox_lost_archive_v1.png"
const EVENT_BACKGROUNDS := {
	"battle":"res://assets/ui/backgrounds/mansion_hall_review_v1.png",
	"treasure":"res://assets/ui/backgrounds/mansion_study_v3.png",
	"library":"res://assets/ui/backgrounds/mansion_west_archive_v3.png",
	"town":"res://assets/ui/backgrounds/coast_harbor_v1.png",
	"anomaly":"res://assets/ui/backgrounds/mansion_impossible_corridor_v3.png",
	"boss":"res://assets/ui/backgrounds/coast_offshore_bell_v1.png"
}

var flow: V3GameFlow
var body: VBoxContainer
var draft_name := "旅人"
var draft_abilities: Dictionary = V3AbilityCore.create_default()
var selected_weapon := "weapon_sword"
var last_receipt: Dictionary = {}
var last_battle_result: Dictionary = {}
var screen_id := ""

func _ready() -> void:
	custom_minimum_size = Vector2(1320, 820)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	flow = V3GameFlow.new()
	if flow.has_save() and bool(flow.load_game().get("ok", false)):
		_show_hub()
	else:
		_show_introduction()

func _clear() -> void:
	for child in get_children():
		child.queue_free()
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	add_child(body)

func _request_background(path: String, darkness: float = 0.18) -> void:
	backdrop_requested.emit(path, darkness)

func _header(kicker: String, title: String, subtitle: String = "") -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	body.add_child(top)
	var headings := VBoxContainer.new()
	headings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(headings)
	headings.add_child(UIFactory.label(kicker, &"NoxLatinCaption", false))
	var title_label := UIFactory.label(title, &"NoxHubTitle")
	title_label.add_theme_font_size_override("font_size", 32)
	headings.add_child(title_label)
	if not subtitle.is_empty(): headings.add_child(UIFactory.label(subtitle, &"NoxCaptionLabel"))
	var exit := _text_button("タイトルへ", func() -> void: exit_requested.emit())
	exit.custom_minimum_size.x = 150
	top.add_child(exit)
	body.add_child(UIFactory.separator())

func _show_introduction() -> void:
	screen_id = "introduction"
	_clear()
	_request_background(BG_TITLE, 0.14)
	_header("ORIGINAL RULE v3  /  RECONSTRUCTION", "死者のための旅支度")
	var stage := HBoxContainer.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.alignment = BoxContainer.ALIGNMENT_CENTER
	stage.add_theme_constant_override("separation", 48)
	body.add_child(stage)
	var nox := NoxPortrait.new()
	nox.setup(NoxPortrait.Mode.SARCASTIC, false, false)
	nox.custom_minimum_size = Vector2(430, 500)
	stage.add_child(nox)
	var dialogue := _panel("panel_dialogue", 630)
	_mount(stage, dialogue)
	dialogue.add_child(_section("NOX  /  境界管理人"))
	dialogue.add_child(_body_text("目が覚めた？　それは結構。\n\n先に悪い知らせをしよう。きみは、もう死んでいる。ここにいる身体は、残っていた記録からぼくが組み直したものだ。\n\nこの先に怪異の源がある。武器も、道具も、術も用意する。倒れたらまたここへ戻すよ――同じきみかどうかは、数えない方が気分がいいと思うけど。"))
	var start := _choice_button("1.  自分の身体を組み直す", _show_creation)
	dialogue.add_child(start)
	if flow.has_save():
		dialogue.add_child(_choice_button("2.  前回の記録を開く", func() -> void:
			if bool(flow.load_game().get("ok", false)): _show_hub()
		))
	start.grab_focus()

func _show_creation() -> void:
	screen_id = "ability_allocation"
	_clear()
	_request_background(BG_LEDGER, 0.08)
	_header("RECONSTRUCTION RECORD", "八つの能力を定める", "全能力3から開始。追加12点、上限8、合計36。職業はありません。")
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 24)
	body.add_child(columns)
	var left := _panel("panel_archive", 390)
	_mount(columns, left)
	left.add_child(_section("名前と配分"))
	var name_edit := LineEdit.new()
	name_edit.text = draft_name
	name_edit.placeholder_text = "旅人の名前"
	name_edit.text_changed.connect(func(value: String) -> void: draft_name = value)
	left.add_child(name_edit)
	left.add_child(_body_text("ノクスは魂ではなく、残された輪郭を読んで身体を組み直す。ここで定めた能力だけが、死後も失われない。"))
	left.add_child(_choice_button("均衡配分にする", func() -> void:
		draft_abilities = {"strength":5,"constitution":5,"willpower":5,"agility":5,"appearance":4,"size":4,"intelligence":4,"knowledge":4}
		_show_creation()
	))
	var right := _panel("panel_archive", 780)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mount(columns, right)
	right.add_child(_section("ABILITY ALLOCATION"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 8)
	right.add_child(grid)
	var labels: Dictionary = V3RuleConfig.rules().get("ability_labels", {})
	for ability_id in V3AbilityCore.ABILITY_IDS:
		var row := HBoxContainer.new()
		row.custom_minimum_size = Vector2(350, 54)
		var label := UIFactory.label("%s\n%s" % [str(labels.get(ability_id, ability_id)), ability_id.to_upper()], &"NoxBodyLabel")
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		row.add_child(_small_button("−", _change_ability.bind(ability_id, -1)))
		var value_label := UIFactory.label(str(draft_abilities.get(ability_id, 3)), &"NoxHubTitle", false)
		value_label.custom_minimum_size.x = 42
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(value_label)
		row.add_child(_small_button("＋", _change_ability.bind(ability_id, 1)))
		grid.add_child(row)
	var remaining := V3AbilityCore.remaining_points(draft_abilities)
	right.add_child(_meta("未配分 %d  /  合計 %d / 36" % [remaining, 36 - remaining]))
	right.add_child(_choice_button("この輪郭で再構成する", _show_diagnosis, remaining != 0))

func _change_ability(ability_id: String, amount: int) -> void:
	draft_abilities = V3AbilityCore.set_value(draft_abilities, ability_id, int(draft_abilities.get(ability_id, 3)) + amount)
	_show_creation()

func _show_diagnosis() -> void:
	screen_id = "diagnosis"
	_clear()
	_request_background(BG_HUB, 0.13)
	_header("NOX DIAGNOSIS", "ノクスの診断", "職業ではなく、能力の傾向だけを読み取ります。")
	var stage := HBoxContainer.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.alignment = BoxContainer.ALIGNMENT_CENTER
	stage.add_theme_constant_override("separation", 34)
	body.add_child(stage)
	var nox := NoxPortrait.new()
	nox.setup(NoxPortrait.Mode.INTERESTED, false, false)
	nox.custom_minimum_size = Vector2(430, 500)
	stage.add_child(nox)
	var panel := _panel("panel_dialogue", 680)
	_mount(stage, panel)
	var diagnosis := V3AbilityCore.diagnosis(draft_abilities)
	panel.add_child(_section("NOX  /  再構成所見"))
	panel.add_child(_body_text("「%s」\n\n最初の武器を一つ選んで。ここで選ぶ型は、次に組み直す身体にも記録しておく。" % str(diagnosis.comment)))
	for weapon_id in ["weapon_sword", "weapon_dagger", "weapon_staff"]:
		var weapon := V3RuleConfig.by_id(V3RuleConfig.equipment().get("weapons", []), weapon_id)
		var suffix := "  ◆" if selected_weapon == weapon_id else ""
		panel.add_child(_choice_button("%s%s  /  威力%d・速度%+d" % [str(weapon.name), suffix, int(weapon.power), int(weapon.speed_modifier)], _select_weapon.bind(weapon_id)))
	panel.add_child(_choice_button("記録を確定する", _confirm_profile))

func _select_weapon(weapon_id: String) -> void:
	selected_weapon = weapon_id
	_show_diagnosis()

func _confirm_profile() -> void:
	var created := flow.new_game(draft_name, draft_abilities, selected_weapon)
	if bool(created.get("ok", false)): _show_hub()

func _show_hub() -> void:
	screen_id = "hub"
	_clear()
	_request_background(BG_HUB, 0.1)
	_header("NOX ARCHIVE  /  HUB", "ノクスの古い調査事務所", "死と次の旅のあいだにだけ存在する部屋。")
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 24)
	body.add_child(columns)
	var nav := _panel("panel_sidebar_a", 300)
	_mount(columns, nav)
	nav.add_child(_section("JOURNEY"))
	var has_run := not (flow.save_data.get("active_run", {}) as Dictionary).is_empty()
	if has_run and str(flow.save_data.active_run.get("status", "")) == "dead":
		nav.add_child(_choice_button("再構成を行う", _show_death))
	elif has_run:
		nav.add_child(_choice_button("旅を続ける", _show_journey))
	else:
		nav.add_child(_choice_button("旅を始める", _begin_journey))
	nav.add_child(_text_button("記録を見る", _show_profile_record))
	nav.add_child(_text_button("魔法と遺物", _show_profile_record))
	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_child(center)
	var nox_space := Control.new()
	nox_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_child(nox_space)
	var nox := NoxPortrait.new()
	nox.setup(NoxPortrait.Mode.NORMAL, false, false)
	nox.set_anchors_preset(Control.PRESET_CENTER)
	nox.position = Vector2(-210, -250)
	nox.custom_minimum_size = Vector2(420, 500)
	nox_space.add_child(nox)
	var dialogue := _panel("panel_dialogue", 720)
	_mount(center, dialogue)
	dialogue.add_child(_section("NOX"))
	dialogue.add_child(_body_text("「次に開く扉を選ぶ必要はないよ。歩けば、向こうから何かが来る。きみはただ、先へ進むか決めればいい。」"))
	var status := _panel("panel_sidebar_b", 330)
	_mount(columns, status)
	status.add_child(_section("ACTIVE PROTAGONIST"))
	var profile: Dictionary = flow.save_data.get("profile", {})
	status.add_child(_body_text(str(profile.get("name", "旅人"))))
	status.add_child(UIFactory.separator())
	status.add_child(_meta("最高深度  %d" % int(profile.get("maximum_depth", 0))))
	status.add_child(_meta("再構成回数  %d" % int(profile.get("reconstruction_count", 0))))
	status.add_child(_meta("境界知識  %d" % int(profile.get("boundary_knowledge", 0))))
	status.add_child(_meta("永続通貨  %d" % int(profile.get("permanent_currency", 0))))
	status.add_child(_meta("撃破Boss  %d" % (profile.get("boss_kill_ids", []) as Array).size()))

func _begin_journey() -> void:
	flow.begin_journey()
	_show_journey()

func _show_profile_record() -> void:
	screen_id = "profile"
	_clear()
	_request_background(BG_LEDGER, 0.08)
	_header("RECONSTRUCTION LEDGER", "主人公の永続記録")
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 20)
	body.add_child(columns)
	var profile: Dictionary = flow.save_data.profile
	var left := _panel("panel_archive", 420)
	_mount(columns, left)
	left.add_child(_section(str(profile.name)))
	var labels: Dictionary = V3RuleConfig.rules().get("ability_labels", {})
	for ability_id in V3AbilityCore.ABILITY_IDS:
		left.add_child(_meta("%-8s  %d" % [str(labels.get(ability_id, ability_id)), int(profile.base_abilities.get(ability_id, 3))]))
	var center := _panel("panel_archive", 430)
	_mount(columns, center)
	center.add_child(_section("UNLOCKED SPELLS"))
	for spell_id in profile.get("unlocked_spell_ids", []):
		var spell := V3RuleConfig.by_id(V3RuleConfig.spells().get("spells", []), str(spell_id))
		center.add_child(_body_text("・%s" % str(spell.get("name", spell_id))))
	var right := _panel("panel_archive", 360)
	_mount(columns, right)
	right.add_child(_section("PERSISTENT"))
	right.add_child(_meta("境界知識  %d" % int(profile.boundary_knowledge)))
	right.add_child(_meta("永続通貨  %d" % int(profile.permanent_currency)))
	right.add_child(_meta("遺物  %d" % (profile.persistent_relic_ids as Array).size()))
	right.add_child(_meta("図鑑  %d" % (profile.encyclopedia_ids as Array).size()))
	right.add_child(_choice_button("拠点へ戻る", _show_hub))

func _show_journey() -> void:
	screen_id = "journey"
	_clear()
	_request_background(_journey_background(), 0.2)
	_header("THE LONG JOURNEY", "一本の遥かな旅", "地図も分岐ノードもない。進むたび、必ず一つの出来事が待つ。")
	if flow.journey == null: flow.begin_journey()
	var run: Dictionary = flow.save_data.active_run
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 28)
	body.add_child(columns)
	var status := _panel("panel_sidebar_a", 350)
	_mount(columns, status)
	status.add_child(_section("CURRENT BODY"))
	_status_lines(status, run)
	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.alignment = BoxContainer.ALIGNMENT_END
	columns.add_child(center)
	var message := _panel("panel_dialogue", 760)
	_mount(center, message)
	message.add_child(_section("DEPTH  %02d" % int(run.depth)))
	message.add_child(_body_text("道は暗がりの向こうへ一本だけ続いている。次に何が現れるかは選べない。戻ることも、今はできない。"))
	var pending := not (flow.journey.state.current_event as Dictionary).is_empty()
	message.add_child(_choice_button("先へ進む", _advance_journey, pending))
	if pending: message.add_child(_choice_button("目の前の出来事へ戻る", _show_event))
	var gear := _panel("panel_sidebar_b", 330)
	_mount(columns, gear)
	gear.add_child(_section("RUN LOADOUT"))
	var weapon := V3RuleConfig.by_id(V3RuleConfig.equipment().get("weapons", []), str(run.equipment.weapon))
	gear.add_child(_body_text(str(weapon.get("name", "素手"))))
	gear.add_child(_meta("銀片  %d" % int(run.money)))
	gear.add_child(_meta("所持品  %d" % (run.inventory as Dictionary).size()))
	gear.add_child(_meta("直近記録  %d件" % (run.event_history as Array).size()))

func _advance_journey() -> void:
	var result := flow.advance()
	if bool(result.get("ok", false)): _show_event()

func _show_event() -> void:
	var event: Dictionary = flow.journey.state.current_event
	if event.is_empty(): _show_journey(); return
	screen_id = str(event.get("category", "event"))
	_clear()
	var category := str(event.get("category", "anomaly"))
	_request_background(str(EVENT_BACKGROUNDS.get(category, BG_HUB)), 0.24)
	_header("JOURNEY EVENT  /  %s" % category.to_upper(), str(event.get("title", "名もなき出来事")), "深度 %d" % int(flow.save_data.active_run.depth))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(spacer)
	var event_panel := _panel("panel_dialogue", 930)
	(event_panel.get_parent() as PanelContainer).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_mount(body, event_panel)
	event_panel.add_child(_body_text(str(event.get("text", ""))))
	event_panel.add_child(UIFactory.separator())
	var index := 1
	for choice in flow.journey.available_choices():
		var rate := ""
		if choice.has("success_rate"):
			var label := str(V3RuleConfig.rules().get("ability_labels", {}).get(str(choice.ability), str(choice.ability)))
			rate = "  [%s %d%%]" % [label, int(choice.success_rate)]
		event_panel.add_child(_choice_button("%d.  %s%s" % [index, str(choice.text), rate], _resolve_event_choice.bind(str(choice.id))))
		index += 1

func _resolve_event_choice(choice_id: String) -> void:
	last_receipt = flow.resolve_event_choice(choice_id)
	if not bool(last_receipt.get("ok", false)): _show_event(); return
	if int(flow.save_data.active_run.get("hp", 1)) <= 0: _show_death(); return
	if not (last_receipt.get("check", {}) as Dictionary).is_empty(): _show_ability_check()
	elif flow.battle != null: _show_battle()
	else: _show_event_result()

func _show_ability_check() -> void:
	screen_id = "ability_check"
	_clear()
	_request_background(_journey_background(), 0.34)
	_header("ABILITY CHECK  /  1D100", "境界判定")
	var check: Dictionary = last_receipt.get("check", {})
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(center)
	var panel := _panel("panel_archive", 700)
	_mount(center, panel)
	var labels: Dictionary = V3RuleConfig.rules().get("ability_labels", {})
	panel.add_child(_section(str(labels.get(str(check.get("ability", "")), "能力判定"))))
	var result_label := UIFactory.label("%d" % int(check.get("roll", 0)), &"NoxLatinTitle", false)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.add_theme_font_size_override("font_size", 72)
	result_label.add_theme_color_override("font_color", UIPalette.NOX_BRASS_BRIGHT if bool(check.get("success", false)) else UIPalette.NOX_DANGER)
	panel.add_child(result_label)
	panel.add_child(_body_text("成功率 %d%%  /  1D100 → %d\n%s" % [int(check.get("success_rate",0)), int(check.get("roll",0)), "成功" if bool(check.get("success",false)) else "失敗――代償が適用された"]))
	panel.add_child(_choice_button("結果を受け入れる", _after_check))

func _after_check() -> void:
	if flow.battle != null: _show_battle()
	elif int(flow.save_data.active_run.hp) <= 0: _show_death()
	else: _show_event_result()

func _show_event_result() -> void:
	screen_id = "event_result"
	_clear()
	_request_background(_journey_background(), 0.28)
	_header("EVENT RESOLVED", "出来事は記録された")
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(center)
	var panel := _panel("panel_dialogue", 760)
	_mount(center, panel)
	panel.add_child(_body_text("成功も失敗も、旅の形を変える。何も起きなかったことにはならない。\n\n現在の身体と記録へ結果を反映しました。"))
	_status_lines(panel, flow.save_data.active_run)
	panel.add_child(_choice_button("旅へ戻る", _show_journey))

func _show_battle() -> void:
	if flow.battle == null: _show_journey(); return
	screen_id = "boss" if not str(flow.battle.state.get("boss_id", "")).is_empty() else "battle"
	_clear()
	_request_background(str(EVENT_BACKGROUNDS.get("boss" if screen_id == "boss" else "battle", BG_HUB)), 0.2)
	_header("BOSS ENCOUNTER" if screen_id == "boss" else "BATTLE", "境界戦闘  /  ROUND %d" % int(flow.battle.state.round), "ノクスは戦闘に参加しない。行動速度順に解決されます。")
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 20)
	body.add_child(columns)
	var player_panel := _panel("panel_sidebar_a", 300)
	_mount(columns, player_panel)
	player_panel.add_child(_section(str(flow.save_data.profile.name)))
	_status_lines(player_panel, flow.save_data.active_run)
	var arena := _panel("panel_archive", 620)
	arena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mount(columns, arena)
	arena.add_child(_section("ENEMIES"))
	for enemy: Dictionary in flow.battle.state.enemies:
		if int(enemy.hp) > 0:
			arena.add_child(_body_text("%s\nHP %d / %d   速度 %d%s" % [str(enemy.name), int(enemy.hp), int(enemy.max_hp), int(enemy.speed), "   ◆次の大技を予兆" if bool(enemy.get("pending_strong_attack",false)) else ""]))
	arena.add_child(UIFactory.separator())
	arena.add_child(_section("BATTLE LOG"))
	var logs: Array = flow.battle.state.get("log", [])
	for index in range(maxi(0, logs.size() - 5), logs.size()): arena.add_child(_meta(str(logs[index])))
	var command := _panel("panel_sidebar_b", 360)
	_mount(columns, command)
	command.add_child(_section("COMMAND"))
	var target_id := _first_enemy_id()
	command.add_child(_choice_button("攻撃", _battle_command.bind({"type":"attack","target_id":target_id})))
	for spell_id in flow.save_data.profile.get("unlocked_spell_ids", []):
		var spell := V3RuleConfig.by_id(V3RuleConfig.spells().get("spells", []), str(spell_id))
		var erosion_text := "・侵食+%d" % int(spell.get("erosion",0)) if int(spell.get("erosion",0)) > 0 else ""
		command.add_child(_choice_button("魔法  %s  / MP%d%s" % [str(spell.name), int(spell.mp_cost), erosion_text], _battle_command.bind({"type":"magic","spell_id":str(spell.id),"target_id":target_id}), int(flow.save_data.active_run.mp) < int(spell.mp_cost)))
	if int(flow.save_data.active_run.inventory.get("item_red_tincture", 0)) > 0:
		command.add_child(_choice_button("道具  赤い薬液 ×%d" % int(flow.save_data.active_run.inventory.item_red_tincture), _battle_command.bind({"type":"item","item_id":"item_red_tincture"})))
	command.add_child(_choice_button("防御  /  速度+30・被害半減", _battle_command.bind({"type":"defend"})))
	command.add_child(_choice_button("逃走", _battle_command.bind({"type":"escape"}), not bool(flow.battle.state.escape_allowed)))

func _battle_command(action: Dictionary) -> void:
	last_battle_result = flow.battle_action(action)
	match str(last_battle_result.get("status", "")):
		"victory", "escaped": _show_battle_result()
		"defeat": _show_death()
		_: _show_battle()

func _show_battle_result() -> void:
	screen_id = "battle_result"
	_clear()
	_request_background(_journey_background(), 0.24)
	_header("BATTLE RESULT", "境界を越えた")
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(center)
	var panel := _panel("panel_archive", 760)
	_mount(center, panel)
	panel.add_child(_section("VICTORY" if str(last_battle_result.get("status", "")) == "victory" else "ESCAPED"))
	panel.add_child(_body_text("獲得経験値  %d\n現在Lv  %d\n深度  %d" % [int(last_battle_result.get("xp_reward",0)), int(flow.save_data.active_run.level), int(flow.save_data.active_run.depth)]))
	panel.add_child(_choice_button("先の道へ戻る", _show_journey))

func _show_death() -> void:
	screen_id = "death"
	_clear()
	_request_background(BG_DEATH, 0.16)
	_header("RECONSTRUCTION REQUIRED", "死と、次の身体")
	var stage := HBoxContainer.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.alignment = BoxContainer.ALIGNMENT_CENTER
	stage.add_theme_constant_override("separation", 34)
	body.add_child(stage)
	var nox := NoxPortrait.new()
	nox.setup(NoxPortrait.Mode.SERIOUS, false, false)
	nox.custom_minimum_size = Vector2(430, 500)
	stage.add_child(nox)
	var panel := _panel("panel_dialogue", 680)
	_mount(stage, panel)
	panel.add_child(_section("NOX"))
	var run: Dictionary = flow.save_data.get("active_run", {})
	panel.add_child(_body_text("「おかえり。また死んだね。」\n\n「Lv%d、深度%dまでの身体はここで終わり。拾った普通の装備も持ち物も、向こうに置いてきた。能力と、覚えた術と、きみ自身の記録は残っているよ。」" % [int(run.get("level",1)), int(run.get("depth",0))]))
	panel.add_child(_choice_button("新しい身体を組み直す", _reconstruct))

func _reconstruct() -> void:
	if bool(flow.reconstruct().get("ok", false)): _show_hub()

func debug_show(requested_screen: String) -> void:
	if flow.save_data.is_empty():
		draft_abilities = {"strength":5,"constitution":5,"willpower":5,"agility":5,"appearance":4,"size":4,"intelligence":4,"knowledge":4}
		flow = V3GameFlow.new(V3SaveService.new("user://v3_capture/save.json"))
		flow.new_game("アカリ", draft_abilities, "weapon_sword")
	if requested_screen == "introduction": _show_introduction(); return
	if requested_screen == "ability_allocation": _show_creation(); return
	if requested_screen == "diagnosis": _show_diagnosis(); return
	if requested_screen == "hub": _show_hub(); return
	if (flow.save_data.active_run as Dictionary).is_empty(): flow.begin_journey(24680)
	if requested_screen == "journey": _show_journey(); return
	var event_ids := {"normal_event":"event_anomaly_reverse_rain","treasure":"event_treasure_coffer","library":"event_library_black_index","town":"event_town_last_lamp"}
	if requested_screen in event_ids:
		var event := V3RuleConfig.by_id(V3RuleConfig.events().get("events", []), str(event_ids[requested_screen]))
		event.event_instance_id = "capture:%s" % requested_screen
		flow.journey.state.current_event = event
		_show_event(); return
	if requested_screen == "ability_check":
		last_receipt = {"check":{"ability":"knowledge","success_rate":63,"roll":41,"success":true}}
		_show_ability_check(); return
	if requested_screen in ["battle", "boss"]:
		var request := {"enemy_ids":["enemy_boundary_hound","enemy_lantern_mite"]}
		if requested_screen == "boss": request = {"enemy_ids":["boss_first_gate"],"boss_id":"boss_first_gate"}
		flow.journey.state.active_battle = request
		flow.battle = V3BattleRuntime.new(flow.save_data.profile, flow.save_data.active_run, V3RandomSource.new(9))
		flow.battle.start(request)
		_show_battle(); return
	if requested_screen == "death":
		flow.save_data.active_run.status = "dead"
		flow.save_data.active_run.hp = 0
		_show_death(); return

func _status_lines(parent: VBoxContainer, run: Dictionary) -> void:
	var stats := V3PlayerModel.derived_stats(flow.save_data.profile, run)
	parent.add_child(_meta("Lv %d   XP %d" % [int(run.level), int(run.xp)]))
	parent.add_child(_meta("生命力  %d / %d" % [int(run.hp), int(stats.max_hp)]))
	parent.add_child(_meta("集中力  %d / %d" % [int(run.mp), int(stats.max_mp)]))
	parent.add_child(_meta("侵食  %d / 100" % int(run.erosion)))
	parent.add_child(_meta("速度  %d   回避 %d%%" % [int(stats.speed), int(stats.evasion)]))

func _first_enemy_id() -> String:
	if flow.battle == null: return ""
	for enemy: Dictionary in flow.battle.state.enemies:
		if int(enemy.hp) > 0: return str(enemy.instance_id)
	return ""

func _journey_background() -> String:
	var depth := int(flow.save_data.get("active_run", {}).get("depth", 0))
	var paths := ["res://assets/ui/backgrounds/apartment_corridor_review_v1.png", "res://assets/ui/backgrounds/mansion_hall_review_v1.png", "res://assets/ui/backgrounds/coast_breakwater_v1.png"]
	return paths[depth % paths.size()]

func _panel(asset_id: String, width: float) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = width
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	FormalUIAssets.apply_panel(panel, asset_id)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)
	return content

func _mount(parent: Node, content: VBoxContainer) -> void:
	parent.add_child(content.get_parent())

func _choice_button(text: String, callback: Callable, disabled: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = disabled
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size.y = 52
	button.theme_type_variation = &"NoxChoiceButton"
	FormalUIAssets.apply_choice(button)
	button.pressed.connect(callback)
	return button

func _text_button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.flat = true
	button.custom_minimum_size.y = 46
	button.pressed.connect(callback)
	return button

func _small_button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(44, 42)
	button.pressed.connect(callback)
	return button

func _section(text: String) -> Label:
	var label := UIFactory.label(text, &"NoxSectionLabel", false)
	label.add_theme_color_override("font_color", UIPalette.NOX_BRASS_BRIGHT)
	return label

func _body_text(text: String) -> Label:
	var label := UIFactory.label(text, &"NoxBodyLabel")
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color", UIPalette.NOX_TEXT)
	label.add_theme_font_size_override("font_size", 21)
	label.add_theme_constant_override("line_spacing", 10)
	return label

func _meta(text: String) -> Label:
	var label := UIFactory.label(text, &"NoxCaptionLabel")
	label.add_theme_color_override("font_color", UIPalette.NOX_TEXT_MUTED)
	label.add_theme_font_size_override("font_size", 16)
	return label

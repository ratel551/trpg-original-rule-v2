class_name DiceRollPanel
extends PanelContainer

var _die_label: Label
var _rank_label: Label
var _d100_view: D100ThreeDView
var _skip_requested := false

func _init() -> void:
	theme_type_variation = &"MajorPanel"
	custom_minimum_size = Vector2(420, 390)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

func setup(roll: Dictionary) -> void:
	for child in get_children():
		child.queue_free()
	_skip_requested = false
	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", UIPalette.SPACE_MD)
	add_child(content)
	var is_san := str(roll.get("check_type", "")) == "san"
	var title := UIFactory.label(
		"SAN CHECK ／ 正気度判定" if is_san else "技能判定",
		&"SectionLabel"
	)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title)
	var skill := UIFactory.label(
		"%s  %d" % [
			roll.get("skill", "判定"),
			int(roll.get("target", 0))
		],
		&"NoxNameLabel"
	)
	skill.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(skill)
	var guidance := UIFactory.label(
		"現在の行動が成功するか、1D100で判定します\n目標値以下で成功",
		&"NoxCaptionLabel"
	)
	guidance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(guidance)
	if is_san:
		var note := UIFactory.label(
			"SAN判定は技能成長の対象外です",
			&"CaptionLabel"
		)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(note)
	_d100_view = D100ThreeDView.new()
	content.add_child(_d100_view)
	_die_label = UIFactory.label("1D100  →  …", &"NoxDiceValueLabel")
	_die_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_die_label)
	_rank_label = UIFactory.label("", &"MetricLabel")
	_rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_rank_label)
	var skip := UIFactory.button(
		"演出をスキップ",
		func() -> void: _skip_requested = true,
		&"BackButton"
	)
	content.add_child(skip)

func present(roll: Dictionary, speed: float = 1.0) -> void:
	setup(roll)
	var duration := clampf(1.35 / maxf(speed, 0.25), 0.45, 2.2)
	var started := Time.get_ticks_msec()
	var final_roll := int(roll.get("roll", 0))
	_d100_view.start_roll(final_roll, duration)
	while (
		not _skip_requested
		and float(Time.get_ticks_msec() - started) / 1000.0 < duration
	):
		_die_label.text = "1D100  →  %02d" % randi_range(1, 100)
		await get_tree().create_timer(0.055).timeout
	_d100_view.settle(final_roll)
	_die_label.text = "1D100  →  %02d" % final_roll
	var rank := str(roll.get("rank", ""))
	_rank_label.text = _rank_text(rank)
	_rank_label.add_theme_color_override("font_color", _rank_color(rank))

func settle_immediately(roll: Dictionary) -> void:
	setup(roll)
	var final_roll := int(roll.get("roll", 0))
	_d100_view.settle(final_roll)
	_die_label.text = "1D100  →  %02d" % final_roll
	var rank := str(roll.get("rank", ""))
	_rank_label.text = _rank_text(rank)
	_rank_label.add_theme_color_override("font_color", _rank_color(rank))

static func _rank_text(rank: String) -> String:
	match rank:
		DiceService.CRITICAL:
			return "◎  クリティカル"
		DiceService.SPECIAL:
			return "◇  スペシャル"
		DiceService.SUCCESS:
			return "○  成功"
		DiceService.FAILURE:
			return "×  失敗"
		DiceService.FUMBLE:
			return "！  ファンブル"
		_:
			return "—  判定完了"

static func _rank_color(rank: String) -> Color:
	return (
		UIPalette.SUCCESS
		if DiceService.is_success(rank)
		else UIPalette.FAILURE
	)

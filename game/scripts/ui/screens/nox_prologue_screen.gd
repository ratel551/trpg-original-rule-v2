class_name NoxPrologueScreen
extends VBoxContainer

signal completed
signal motive_chosen(motive_id: String, motive_label: String)

const INTRO_PAGES: Array[Dictionary] = [
	{
		"index": "01  /  THE LETTER",
		"title": "地図にない事務所",
		"line": "雨の夜、あなたの郵便受けに差出人のない封筒が届いた。中には住所と、たった一行。『帰ってこられた君へ』。住所の先にあったのは、古い地下の調査事務所だった。",
		"description": "扉を開けると、本を抱えた大きな黒猫が、最初からあなたを待っていたように目を細める。"
	},
	{
		"index": "02  /  NOX",
		"title": "ノクスとの出会い",
		"line": "「ノクス。ここの記録係で、君を呼んだ者だ。驚かなくていい。猫が話すことより、君が地図にない道から帰ってきたことの方が、ずっと珍しい」",
		"description": "あなたは以前、現実から一時的に外れた場所へ迷い込み、それでも自分の名前と帰路を失わなかった。ノクスはそれを“帰還適性”と呼んだ。"
	},
	{
		"index": "03  /  THE THRESHOLD",
		"title": "なぜ人間が調べるのか",
		"line": "「私は境界を見つけ、記録し、帰り道を保つことはできる。でも私が直接向こうへ渡れば、細い亀裂を門に変えてしまう。だから現場へ行き、見て、選び、戻る人間が必要なんだ」",
		"description": "調査対象は怪物だけではない。消える記憶、食い違う時間、存在しない場所。倒せない異常から誰かを救い、被害を小さくして帰ることも探索者の仕事になる。"
	},
	{
		"index": "04  /  THE RECORD",
		"title": "探索者記録が必要な理由",
		"line": "「怪異は傷だけでなく、名前や記憶まで書き換える。出発前の君をここへ記録しておけば、何を見失っても帰るべき輪郭を照合できる。能力も、技能も、君を現実につなぐ錨になる」",
		"description": "このあと作成する探索者は、主人公であるあなたが境界へ送り出す固有の人物だ。主人公名と探索者名は別々に記録される。"
	}
]

const REGISTERED_PAGES: Array[Dictionary] = [
	{
		"index": "05  /  ANCHOR",
		"title": "最初の記録",
		"line": "「記録はできた。これで、向こう側が君の過去を塗り替えても、ここには出発前の君が残る。無事に帰れば経験は次の調査へ引き継がれる。帰れなければ、その結末も私が消さずに残す」",
		"description": "生命力、集中力、侵食、技能、永続状態は探索者の記録として調査を越えて残る。主人公は帰還した記録と頁を受け継ぐ。"
	},
	{
		"index": "06  /  YOUR REASON",
		"title": "それでも扉を開く理由",
		"line": "「最後に一つ。危険だと分かっていて、君はなぜ調べる？　立派な答えでなくていい。帰りたくなった時、自分で思い出せる理由を選びな」",
		"description": "選んだ理由に能力補正はない。これは、主人公が危険な調査を続ける動機として記録される。",
		"motive": true
	},
	{
		"index": "07  /  FIRST CASE",
		"title": "調査の始まり",
		"line": "「よし。机の上に三冊の事件記録がある。現場へ行く前に概要と危険度を読み、必要な道具を選ぶ。調べて、決めて、生きてここへ戻る。それが私たちの仕事だ」",
		"description": "拠点の『シナリオを選ぶ』から事件を選択する。初めてなら、短く戦闘のない『空室の灯』が最初の調査に向いている。"
	}
]

const MOTIVES: Array[Dictionary] = [
	{"id": "protect", "label": "同じ被害に遭う人を減らしたい"},
	{"id": "truth", "label": "知らないままではいられない"},
	{"id": "return", "label": "帰れなかった誰かを連れ戻したい"},
	{"id": "survivor", "label": "自分だけが帰れた理由を知りたい"}
]

var _pages: Array[Dictionary]
var _page := 0
var _mobile := false
var _display_name := ""
var _dialogue_host: VBoxContainer
var _index_label: Label
var _title_label: Label
var _previous_button: Button
var _next_button: Button


func setup(display_name: String, after_registration: bool, mobile: bool) -> void:
	_display_name = display_name
	_mobile = mobile
	_pages = REGISTERED_PAGES if after_registration else INTRO_PAGES
	_page = 0
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", UIPalette.SPACE_MD)
	_build()
	_refresh()


func _build() -> void:
	for child in get_children():
		child.queue_free()
	var heading := HBoxContainer.new()
	var identity := VBoxContainer.new()
	identity.add_theme_constant_override("separation", 0)
	identity.add_child(UIFactory.label("The First Record", &"NoxLatinTitle", false))
	identity.add_child(UIFactory.label("ノクスとの最初の記録", &"NoxCaptionLabel", false))
	heading.add_child(identity)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(spacer)
	heading.add_child(UIFactory.label("NOX ARCHIVE　／　ORIGIN", &"NoxLatinCaption", false))
	add_child(heading)

	var visual_space := Control.new()
	visual_space.custom_minimum_size.y = 175 if _mobile else 315
	visual_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	visual_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(visual_space)

	var wrapper := MarginContainer.new()
	wrapper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not _mobile:
		wrapper.add_theme_constant_override("margin_left", 240)
		wrapper.add_theme_constant_override("margin_right", 240)
	add_child(wrapper)
	var panel := VBoxContainer.new()
	panel.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	wrapper.add_child(panel)
	_index_label = UIFactory.label("", &"NoxSectionLabel", false)
	panel.add_child(_index_label)
	_title_label = UIFactory.label(
		"",
		&"NoxMobileTitle" if _mobile else &"NoxHubTitle",
		false
	)
	panel.add_child(_title_label)
	_dialogue_host = VBoxContainer.new()
	panel.add_child(_dialogue_host)

	var navigation := HBoxContainer.new()
	navigation.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	panel.add_child(navigation)
	_previous_button = UIFactory.button("‹　前へ", _previous, &"BackButton")
	navigation.add_child(_previous_button)
	var nav_spacer := Control.new()
	nav_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	navigation.add_child(nav_spacer)
	_next_button = UIFactory.button("次へ　›", _next)
	navigation.add_child(_next_button)


func _refresh() -> void:
	var definition: Dictionary = _pages[_page]
	_index_label.text = str(definition.get("index", ""))
	_title_label.text = str(definition.get("title", ""))
	for child in _dialogue_host.get_children():
		child.queue_free()
	var dialogue := NoxDialoguePanel.new()
	dialogue.setup(
		"ノクス",
		str(definition.get("line", "")).replace("君", _display_name),
		str(definition.get("description", "")),
		NoxPortrait.Mode.NORMAL,
		_mobile,
		false
	)
	_dialogue_host.add_child(dialogue)
	var asks_motive := bool(definition.get("motive", false))
	if asks_motive:
		var motive_list := VBoxContainer.new()
		motive_list.add_theme_constant_override("separation", UIPalette.SPACE_XS)
		_dialogue_host.add_child(motive_list)
		for motive in MOTIVES:
			var motive_id := str(motive.id)
			var motive_label := str(motive.label)
			motive_list.add_child(UIFactory.button(
				motive_label,
				func() -> void: _choose_motive(motive_id, motive_label),
				&"NoxChoiceButton"
			))
	_previous_button.disabled = _page == 0
	_next_button.visible = not asks_motive
	_next_button.text = "拠点へ　›" if _page == _pages.size() - 1 else "次へ　›"
	if _next_button.visible:
		_next_button.call_deferred("grab_focus")


func _previous() -> void:
	_page = maxi(0, _page - 1)
	_refresh()


func _next() -> void:
	if _page >= _pages.size() - 1:
		completed.emit()
		return
	_page += 1
	_refresh()


func _choose_motive(motive_id: String, motive_label: String) -> void:
	motive_chosen.emit(motive_id, motive_label)
	_page = mini(_pages.size() - 1, _page + 1)
	_refresh()

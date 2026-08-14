extends SceneTree

var assertions := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_font_resources()
	_test_theme_roles()
	_test_safe_areas()
	_test_overflow_contracts()
	print("Formal typography: %d assertions, %d failures" % [assertions, failures])
	quit(1 if failures > 0 else 0)


func _test_font_resources() -> void:
	for path in [
		"res://assets/fonts/formal/NotoSerifJP-Regular.otf",
		"res://assets/fonts/formal/NotoSerifJP-SemiBold.otf",
		"res://assets/fonts/formal/EBGaramond-Variable.ttf",
		"res://assets/fonts/formal/OFL-NotoSerifCJK.txt",
		"res://assets/fonts/formal/OFL-EBGaramond.txt"
	]:
		_expect(FileAccess.file_exists(path), "bundled resource: %s" % path)
	for path in [
		"res://ui/fonts/font_title_japanese.tres",
		"res://ui/fonts/font_body_japanese.tres",
		"res://ui/fonts/font_small_japanese.tres",
		"res://ui/fonts/font_title_latin.tres",
		"res://ui/fonts/font_body_latin.tres",
		"res://ui/fonts/font_numeric.tres"
	]:
		_expect(load(path) is FontVariation, "font role loads without SystemFont: %s" % path)


func _test_theme_roles() -> void:
	var theme: Theme = load("res://ui/theme/trpg_theme.tres")
	_expect(theme.default_font_size == 22, "PC default body is 22px")
	_expect(theme.get_font_size("font_size", &"NoxHubTitle") == 38, "PC screen title is 38px")
	_expect(theme.get_font_size("font_size", &"ArchiveTitle") == 30, "scenario title is 30px")
	_expect(theme.get_font_size("font_size", &"ArchiveBody") == 22, "archive body is 22px")
	_expect(theme.get_font_size("font_size", &"NoxDialogueLabel") == 23, "dialogue is 23px")
	_expect(theme.get_font_size("font_size", &"ArchiveTextChoice") == 22, "choice is 22px")
	_expect(theme.get_font_size("font_size", &"NoxMenuButton") == 21, "navigation is 21px")
	_expect(theme.get_font_size("font_size", &"ArchiveMeta") == 16, "caption is 16px")
	_expect(int(FormalTypography.MOBILE_SIZES[&"ArchiveBody"]) == 20, "mobile body is 20px")
	_expect(int(FormalTypography.MOBILE_SIZES[&"ArchiveTextChoice"]) == 20, "mobile choice is 20px")
	_expect(int(FormalTypography.MOBILE_SIZES[&"ArchiveMeta"]) == 14, "mobile caption is 14px")


func _test_safe_areas() -> void:
	_expect(FormalUIAssets.SAFE_NAVIGATION.x >= 24 and FormalUIAssets.SAFE_NAVIGATION.z >= 20, "navigation horizontal safe area")
	_expect(FormalUIAssets.SAFE_CHOICE.x >= 30 and FormalUIAssets.SAFE_CHOICE.z >= 24, "choice horizontal safe area")
	_expect(FormalUIAssets.SAFE_DIALOGUE.y >= 20 and FormalUIAssets.SAFE_DIALOGUE.w >= 20, "dialogue vertical safe area")
	var button := TextChoice.new()
	button.setup(1, "長い選択肢は二行までで安全に折り返す", func() -> void: pass)
	_expect(button.custom_minimum_size.y >= 64, "choice provides two-line height")
	button.free()


func _test_overflow_contracts() -> void:
	var menu := NoxMenuButton.new()
	menu.setup("探索者・成長", func() -> void: pass)
	_expect(menu.autowrap_mode == TextServer.AUTOWRAP_OFF, "navigation remains one line")
	var choice := TextChoice.new()
	choice.setup(1, "扉の奥に残された長い記録を確かめる", func() -> void: pass)
	_expect(choice.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART, "choice wraps")
	var caption := UIFactory.label("長い補助説明", &"ArchiveMeta")
	FormalTypography.apply(caption, true)
	_expect(caption.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS, "caption uses ellipsis")
	_expect(caption.get_theme_font_size("font_size") == 14, "mobile caption override applied")
	menu.free()
	choice.free()
	caption.free()


func _expect(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures += 1
		push_error(message)

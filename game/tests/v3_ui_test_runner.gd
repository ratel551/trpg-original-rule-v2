extends SceneTree

const Screen = preload("res://scripts/v3/ui/v3_game_screen.gd")
const GameFlow = preload("res://scripts/v3/core/v3_game_flow.gd")
const SaveService = preload("res://scripts/v3/save/v3_save_service.gd")

var assertions := 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func expect(condition: bool, message: String) -> void:
	assertions += 1
	if not condition: failures.append(message)

func _run() -> void:
	root.content_scale_size = Vector2i(1600, 900)
	root.size = Vector2i(1600, 900)
	var screen := Screen.new()
	root.add_child(screen)
	await process_frame
	screen.flow = GameFlow.new(SaveService.new("user://v3_ui_test_%d/save.json" % OS.get_process_id()))
	for screen_id in ["introduction","ability_allocation","diagnosis","hub","journey","normal_event","ability_check","battle","treasure","library","town","boss","death"]:
		screen.debug_show(screen_id)
		await process_frame
		expect(screen.screen_id != "", "%s renders" % screen_id)
		expect(screen.get_child_count() == 1, "%s uses one screen root" % screen_id)
		expect(not screen.find_children("*", "Button", true, false).is_empty(), "%s has an action" % screen_id)
	screen.debug_show("journey")
	await process_frame
	var found_advance := false
	for button: Node in screen.find_children("*", "Button", true, false):
		if (button as Button).text == "先へ進む": found_advance = true
	expect(found_advance, "Journey exposes the single advance action")
	screen.debug_show("battle")
	await process_frame
	var texts: Array[String] = []
	for button: Node in screen.find_children("*", "Button", true, false): texts.append((button as Button).text)
	expect("攻撃" in texts, "battle attack command")
	expect(texts.any(func(value: String) -> bool: return value.begins_with("魔法")), "battle magic command")
	expect(texts.any(func(value: String) -> bool: return value.begins_with("防御")), "battle defend command")
	expect("逃走" in texts, "battle escape command")
	print("%d assertions, %d failures" % [assertions, failures.size()])
	for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)

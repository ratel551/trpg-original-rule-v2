extends Node

const OriginalGameFlow = preload("res://scripts/core/original_game_flow.gd")

var player_account: Dictionary = {}
var investigator: Dictionary = {}
var scenario_session: Dictionary = {}
var dice := DiceService.new()
var investigator_service: InvestigatorService
var scenario_repository := ScenarioRepository.new()
var save_service := SaveService.new()
var active_runner: ScenarioRunner
var last_message: String = ""
var _processing_choice: bool = false
var original_flow := OriginalGameFlow.new()
var use_original_v2 := false

func _ready() -> void:
	investigator_service = InvestigatorService.new(dice)
	scenario_repository.load_all()

func new_game(display_name: String) -> void:
	player_account = ModelFactory.new_player_account(display_name)
	investigator = {}
	scenario_session = {}
	active_runner = null

func create_investigator(
		investigator_name: String,
		age: int,
		occupation_id: String,
		attributes: Dictionary,
		creation_data: Dictionary = {}
	) -> void:
	investigator = investigator_service.create_investigator(
		investigator_name,
		age,
		occupation_id,
		attributes,
		creation_data
	)
	player_account.erase("investigator_creation_draft")
	scenario_session = {}
	active_runner = null
	autosave()

func save_creation_draft(draft: Dictionary) -> bool:
	if player_account.is_empty():
		return false
	player_account["investigator_creation_draft"] = draft.duplicate(true)
	return autosave()

func get_creation_draft() -> Dictionary:
	return player_account.get(
		"investigator_creation_draft", {}
	).duplicate(true)

func clear_creation_draft() -> bool:
	player_account.erase("investigator_creation_draft")
	return autosave()

func can_start_scenario(scenario_id: String) -> bool:
	return (
		not investigator.is_empty()
		and InvestigatorService.can_attempt(investigator, scenario_id)
		and not scenario_repository.get_scenario(scenario_id).is_empty()
	)

func start_scenario(
	scenario_id: String,
	carried_item_ids: Array = [],
	starting_item_ids: Variant = null
	) -> bool:
	if not can_start_scenario(scenario_id):
		last_message = "この探索者ではシナリオを開始できません。"
		return false
	var scenario := scenario_repository.get_scenario(scenario_id)
	scenario_session = ModelFactory.new_scenario_session(scenario, str(investigator.investigator_id))
	for item_value in carried_item_ids:
		var item_id := str(item_value)
		if (
			item_id in investigator.get("inventory", [])
			and item_id not in scenario_session.carried_items
		):
			scenario_session.carried_items.append(item_id)
	active_runner = ScenarioRunner.new(
		scenario,
		player_account,
		investigator,
		scenario_session,
		dice
	)
	active_runner.start(starting_item_ids)
	autosave()
	return true

func choose(choice_id: String, selected_skill_option: String = "") -> Dictionary:
	if _processing_choice:
		return {"error": "選択結果を処理中です。"}
	if active_runner == null:
		return {"error": "進行中のシナリオがありません。"}
	_processing_choice = true
	var result := active_runner.choose(choice_id, selected_skill_option)
	autosave()
	_processing_choice = false
	return result

func load_game() -> bool:
	var loaded := save_service.load_all()
	if loaded.is_empty():
		last_message = save_service.last_error if not save_service.last_error.is_empty() else "セーブがありません。"
		return false
	player_account = loaded.get("player_account", {})
	investigator = loaded.get("investigator", {})
	if not investigator.has("condition_metadata"):
		investigator["condition_metadata"] = {}
	investigator_service.migrate_legacy_investigator(investigator)
	scenario_session = loaded.get("scenario_session", {})
	active_runner = null
	var migrated := false
	if str(scenario_session.get("session_state", "")) == "ACTIVE":
		if not scenario_session.has("carried_items"):
			scenario_session["carried_items"] = investigator.get(
				"inventory", []
			).duplicate()
			migrated = true
		var latest_scenario := scenario_repository.get_scenario(
			str(scenario_session.get("scenario_id", ""))
		)
		migrated = ScenarioMigration.migrate_session(
			scenario_session,
			latest_scenario
		) or migrated
		var scenario: Dictionary = scenario_session.get("scenario_snapshot", {})
		if scenario.is_empty():
			scenario = latest_scenario
		if not scenario.is_empty():
			active_runner = ScenarioRunner.new(
				scenario,
				player_account,
				investigator,
				scenario_session,
				dice
			)
	if migrated:
		autosave()
	last_message = save_service.last_error
	return true


func acknowledge_pending_rolls() -> Array[Dictionary]:
	if active_runner == null:
		return []
	var rolls := active_runner.consume_pending_rolls()
	if not rolls.is_empty():
		autosave()
	return rolls

func autosave() -> bool:
	if player_account.is_empty():
		return false
	player_account["updated_at"] = ModelFactory.now_iso()
	var saved := save_service.save_all(player_account, investigator, scenario_session)
	last_message = save_service.last_error
	return saved

func current_scenario() -> Dictionary:
	if scenario_session.is_empty():
		return {}
	var snapshot: Dictionary = scenario_session.get("scenario_snapshot", {})
	if not snapshot.is_empty():
		return snapshot
	return scenario_repository.get_scenario(str(scenario_session.get("scenario_id", "")))

func current_scene() -> Dictionary:
	return {} if active_runner == null else active_runner.current_scene()

func create_replacement_ready() -> void:
	if str(investigator.get("status", "")) != "LOST":
		return
	investigator = {}
	scenario_session = {}
	active_runner = null
	autosave()

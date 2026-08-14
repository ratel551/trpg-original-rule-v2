class_name EffectExecutor
extends RefCounted

const ALLOWED_EFFECTS := [
	"set_flag", "clear_flag", "increment_flag",
	"add_clue", "remove_clue", "add_item", "remove_item",
	"damage_hp", "heal_hp", "damage_san", "restore_san",
	"spend_mp", "restore_mp", "advance_time", "move_scene",
	"trigger_ending", "mark_growth", "add_nox_affinity",
	"add_status", "remove_status"
]

func apply_all(effects: Array, context: Dictionary) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for effect_value in effects:
		if effect_value is Dictionary:
			var event := apply(effect_value, context)
			if not event.is_empty():
				events.append(event)
	return events

func apply(effect: Dictionary, context: Dictionary) -> Dictionary:
	var effect_type := str(effect.get("type", ""))
	if effect_type not in ALLOWED_EFFECTS:
		return {}
	if not ConditionEvaluator.new().evaluate(effect.get("conditions", []), context):
		return {}
	var session: Dictionary = context.get("session", {})
	var investigator: Dictionary = context.get("investigator", {})
	var account: Dictionary = context.get("account", {})
	var amount := _resolve_amount(effect, context)
	match effect_type:
		"set_flag":
			session.flags[str(effect.get("key", ""))] = effect.get("value", true)
		"clear_flag":
			session.flags.erase(str(effect.get("key", "")))
		"increment_flag":
			var key := str(effect.get("key", ""))
			session.flags[key] = int(session.flags.get(key, 0)) + int(effect.get("amount", 1))
		"add_clue":
			_add_unique(session.clues, str(effect.get("clue_id", "")))
		"remove_clue":
			session.clues.erase(str(effect.get("clue_id", "")))
		"add_item":
			_add_unique(session.temporary_items, str(effect.get("item_id", "")))
		"remove_item":
			var item_id := str(effect.get("item_id", ""))
			if item_id in session.temporary_items:
				session.temporary_items.erase(item_id)
			else:
				session.get("carried_items", []).erase(item_id)
				investigator.get("inventory", []).erase(item_id)
		"damage_hp":
			investigator.current_hp = maxi(0, int(investigator.get("current_hp", 0)) - amount)
		"heal_hp":
			investigator.current_hp = mini(
				int(investigator.get("derived_stats", {}).get("max_hp", 0)),
				int(investigator.get("current_hp", 0)) + amount
			)
		"damage_san":
			investigator.current_san = maxi(0, int(investigator.get("current_san", 0)) - amount)
		"restore_san":
			investigator.current_san = mini(
				int(investigator.get("derived_stats", {}).get("max_san", 99)),
				int(investigator.get("current_san", 0)) + amount
			)
		"spend_mp":
			investigator.current_mp = maxi(0, int(investigator.get("current_mp", 0)) - amount)
		"restore_mp":
			investigator.current_mp = mini(
				int(investigator.get("derived_stats", {}).get("max_mp", 0)),
				int(investigator.get("current_mp", 0)) + amount
			)
		"advance_time":
			session.elapsed_time = maxi(0, int(session.get("elapsed_time", 0)) + amount)
		"move_scene":
			session.current_scene_id = str(effect.get("scene_id", ""))
		"trigger_ending":
			session.ending_id = str(effect.get("ending_id", ""))
		"mark_growth":
			GrowthService.mark_growth(session, str(effect.get("skill", "")))
		"add_nox_affinity":
			account.nox_affinity = int(account.get("nox_affinity", 0)) + amount
		"add_status":
			var add_scope := str(effect.get("scope", "session"))
			var add_status_id := str(effect.get("status_id", ""))
			_add_unique(
				_status_values(add_scope, context),
				add_status_id
			)
			if add_scope == "investigator":
				var definition := _status_definition(add_status_id, context)
				if not definition.is_empty():
					investigator.get("condition_metadata", {})[add_status_id] = (
						definition.duplicate(true)
					)
		"remove_status":
			var remove_scope := str(effect.get("scope", "session"))
			var remove_status_id := str(effect.get("status_id", ""))
			_status_values(remove_scope, context).erase(remove_status_id)
			if remove_scope == "investigator":
				investigator.get("condition_metadata", {}).erase(remove_status_id)
	session.revision = int(session.get("revision", 0)) + 1
	var event := {
		"type": effect_type,
		"at": ModelFactory.now_iso(),
		"revision": session.revision
	}
	session.get("event_log", []).append(event)
	return event

static func _add_unique(values: Array, value: String) -> void:
	if not value.is_empty() and value not in values:
		values.append(value)

static func _status_values(scope: String, context: Dictionary) -> Array:
	if scope == "investigator":
		return context.get("investigator", {}).get("conditions", [])
	return context.get("session", {}).get("temporary_statuses", [])

static func _resolve_amount(effect: Dictionary, context: Dictionary) -> int:
	if effect.has("amount_expression"):
		var dice: Variant = context.get("dice")
		if dice is DiceService:
			return dice.roll_expression(effect["amount_expression"])
	return int(effect.get("amount", 0))

static func _status_definition(
		status_id: String,
		context: Dictionary
	) -> Dictionary:
	for status_value in context.get("scenario", {}).get("statuses", []):
		if (
			status_value is Dictionary
			and str(status_value.get("status_id", "")) == status_id
		):
			return status_value
	return {}

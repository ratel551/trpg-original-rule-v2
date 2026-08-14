class_name UISoundHooks
extends RefCounted

signal play_requested(event_name: String)

const CONFIRM := "ui_confirm"
const CANCEL := "ui_cancel"
const CHOICE_HOVER := "choice_hover"
const DICE_START := "dice_start"
const DICE_SETTLE := "dice_settle"
const SUCCESS := "success"
const FAILURE := "failure"
const SAN_LOSS := "san_loss"
const CLUE_GAINED := "clue_gained"
const ITEM_GAINED := "item_gained"
const DANGER_WARNING := "danger_warning"
const ENDING := "ending"
const LOST := "lost"
const NOX_APPEAR := "nox_appear"
const BOUNDARY_RESONANCE := "boundary_resonance"
const BOUNDARY_EROSION := "boundary_erosion"
const PAGE_RESTORED := "page_restored"
const REWARD_GROWTH := "reward_growth"
const REWARD_FRAGMENT := "reward_fragment"
const REWARD_RELIC := "reward_relic"
const SCENARIO_REVEAL := "scenario_reveal"

func request(event_name: String) -> void:
	play_requested.emit(event_name)

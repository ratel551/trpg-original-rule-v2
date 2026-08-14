class_name NoxPortrait
extends TextureRect

enum Mode {
	NORMAL,
	COMBAT,
	SMILE,
	SARCASTIC,
	ANNOYED,
	INTERESTED,
	WARNING,
	EERIE,
	SERIOUS,
	SOFT
}

const NORMAL_TEXTURE_PATH := "res://assets/characters/nox/game/nox_normal.png"
const COMBAT_TEXTURE_PATH := "res://assets/characters/nox/game/nox_combat.png"
const LEGACY_NORMAL_TEXTURE_PATH := "res://assets/characters/nox/nox_normal.png"
const LEGACY_COMBAT_TEXTURE_PATH := "res://assets/characters/nox/nox_combat.png"
const VisualAssets = preload("res://scripts/ui/presenters/visual_asset_catalog.gd")

var portrait_mode := Mode.NORMAL


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _ready() -> void:
	modulate.a = 0.0
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, 0.22)


func setup(
	mode: Mode = Mode.NORMAL,
	mobile: bool = false,
	compact: bool = false
	) -> void:
	portrait_mode = mode
	var path := asset_path()
	texture = load(path) as Texture2D if not path.is_empty() else null
	if compact:
		custom_minimum_size = Vector2(104, 128) if mobile else Vector2(140, 158)
	else:
		custom_minimum_size = Vector2(180, 220) if mobile else Vector2(380, 440)
	tooltip_text = "ノクス（戦闘）" if mode == Mode.COMBAT else "ノクス"


func asset_path() -> String:
	var catalog := VisualAssets.new()
	return catalog.resolve_path(_asset_id(), _legacy_path())


func _asset_id() -> String:
	match portrait_mode:
		Mode.COMBAT: return "nox_combat"
		Mode.SMILE: return "nox_smile"
		Mode.SARCASTIC: return "nox_sarcastic"
		Mode.ANNOYED: return "nox_annoyed"
		Mode.INTERESTED: return "nox_interested"
		Mode.WARNING: return "nox_warning"
		Mode.EERIE: return "nox_eerie"
		Mode.SERIOUS: return "nox_serious"
		Mode.SOFT: return "nox_soft"
		_: return "nox_normal"


func _legacy_path() -> String:
	return (
		LEGACY_COMBAT_TEXTURE_PATH
		if portrait_mode == Mode.COMBAT
		else LEGACY_NORMAL_TEXTURE_PATH
	)


static func add_above_dialogue(
	parent: Container,
	mode: Mode = Mode.NORMAL,
	mobile: bool = false,
	compact: bool = false
	) -> NoxPortrait:
	var portraits := add_group_above_dialogue(
		parent,
		[mode],
		mobile,
		compact
	)
	return portraits[0]


static func add_group_above_dialogue(
	parent: Container,
	modes: Array,
	mobile: bool = false,
	compact: bool = false
	) -> Array[NoxPortrait]:
	var portraits: Array[NoxPortrait] = []
	var controls: Array[Control] = []
	for mode_value in modes:
		var portrait := NoxPortrait.new()
		portrait.setup(int(mode_value), mobile, compact)
		portraits.append(portrait)
		controls.append(portrait)
	var portrait_layer := CharacterPortraitStage.new()
	portrait_layer.setup(controls, mobile, compact)
	parent.add_child(portrait_layer)
	return portraits


static func mode_for_character_id(character_portrait_id: String) -> Mode:
	match character_portrait_id.to_lower():
		"npc_nox_combat", "nox_combat": return Mode.COMBAT
		"npc_nox_smile", "nox_smile": return Mode.SMILE
		"npc_nox_sarcastic", "nox_sarcastic": return Mode.SARCASTIC
		"npc_nox_annoyed", "nox_annoyed": return Mode.ANNOYED
		"npc_nox_interested", "nox_interested": return Mode.INTERESTED
		"npc_nox_warning", "nox_warning": return Mode.WARNING
		"npc_nox_eerie", "nox_eerie": return Mode.EERIE
		"npc_nox_serious", "nox_serious": return Mode.SERIOUS
		"npc_nox_soft", "nox_soft": return Mode.SOFT
		_: return Mode.NORMAL


static func is_nox_character(
	character_portrait_id: String,
	public_name: String = ""
	) -> bool:
	return (
		character_portrait_id.to_lower()
		in [
			"npc_nox", "npc_nox_normal", "npc_nox_combat", "nox",
			"nox_normal", "nox_combat", "nox_smile", "nox_sarcastic",
			"nox_annoyed", "nox_interested", "nox_warning", "nox_eerie",
			"nox_serious", "nox_soft"
		]
		or public_name.strip_edges() == "ノクス"
	)

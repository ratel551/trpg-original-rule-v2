class_name FormalUIAssets
extends RefCounted

const ROOT := "res://assets/ui/formal_reference_v2/slices/"
const BACKGROUNDS := "res://assets/ui/formal_reference_v2/backgrounds/"

const HUB_BACKGROUND := BACKGROUNDS + "hub_office_1600x900_v1.png"
const SCENARIO_ARCHIVE_BACKGROUND := BACKGROUNDS + "scenario_archive_ledger_1600x900_v1.png"
const INVESTIGATOR_BACKGROUND := BACKGROUNDS + "investigator_ledger_1600x900_v1.png"
const GRIMOIRE_BACKGROUND := BACKGROUNDS + "grimoire_altar_1600x900_v1.png"
const VisualAssets = preload("res://scripts/ui/presenters/visual_asset_catalog.gd")

const SAFE_NAVIGATION := Vector4(28, 13, 24, 13)
const SAFE_CHOICE := Vector4(34, 12, 28, 12)
const SAFE_ARCHIVE_ROW := Vector4(28, 12, 24, 12)
const SAFE_DIALOGUE := Vector4(30, 24, 30, 24)
const SAFE_PANEL := Vector4(26, 22, 26, 22)

const ICONS := {
	"scenario": "icon_scenario", "grimoire": "icon_grimoire",
	"investigator": "icon_investigator", "archive": "icon_archive",
	"settings": "icon_settings", "vitality": "resource_vitality",
	"focus": "resource_focus", "erosion": "resource_erosion",
	"boundary": "resource_boundary", "page_fragment": "icon_page_fragment",
	"restored_page": "icon_restored_page", "growth": "icon_growth",
	"relic": "icon_relic", "equipment": "icon_equipment",
	"persistent_status": "icon_persistent_status", "lock": "icon_lock",
	"warning": "icon_warning", "new": "marker_new"
}

const SKILL_ICONS := {
	"sense": "skill_observation", "intellect": "skill_investigation",
	"agility": "skill_investigation", "body": "skill_combat",
	"social": "skill_social", "will": "skill_occult"
}


static func texture(asset_id: String) -> Texture2D:
	var path := ROOT + asset_id + ".png"
	return load(path) if ResourceLoader.exists(path) else null


static func icon(icon_id: String) -> Texture2D:
	var formal_id := str(ICONS.get(icon_id, icon_id))
	var manifest_id := str({
		"vitality": "icon_life", "focus": "icon_focus",
		"erosion": "icon_erosion", "boundary": "icon_boundary_knowledge",
		"page_fragment": "icon_page_fragment", "restored_page": "icon_page",
		"growth": "icon_growth_point", "scenario": "icon_scenario",
		"grimoire": "icon_grimoire", "investigator": "icon_investigator",
		"archive": "icon_archive", "settings": "icon_settings"
	}.get(icon_id, ""))
	if not manifest_id.is_empty():
		var path := VisualAssets.new().resolve_path(manifest_id)
		if not path.is_empty():
			return load(path) as Texture2D
	return texture(formal_id)


static func manifest_texture(asset_id: String) -> Texture2D:
	var path := VisualAssets.new().resolve_path(asset_id)
	return load(path) as Texture2D if not path.is_empty() else null


static func rarity_asset_id(value: Variant) -> String:
	var rarity := str(value).strip_edges().to_upper()
	if rarity not in ["N", "R", "SR", "SSR", "EX"]:
		rarity = "N"
	return "icon_rarity_%s" % rarity.to_lower()


static func danger_asset_id(value: Variant) -> String:
	var danger := str(value).strip_edges().to_lower()
	if danger.contains("低") or danger in ["low", "safe", "1"]:
		return "icon_danger_low"
	if danger.contains("高") or danger in ["high", "severe", "critical", "3"]:
		return "icon_danger_high"
	return "icon_danger_mid"


static func skill_icon(ability_id: String) -> Texture2D:
	return texture(str(SKILL_ICONS.get(ability_id, "skill_boundary")))


static func texture_style(
	asset_id: String,
	margins: Vector4,
	content: Vector4 = Vector4(16, 10, 16, 10)
	) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture(asset_id)
	style.texture_margin_left = margins.x
	style.texture_margin_top = margins.y
	style.texture_margin_right = margins.z
	style.texture_margin_bottom = margins.w
	style.content_margin_left = content.x
	style.content_margin_top = content.y
	style.content_margin_right = content.z
	style.content_margin_bottom = content.w
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return style


static func apply_navigation(button: Button) -> void:
	button.add_theme_stylebox_override("normal", texture_style("nav_normal", Vector4(28, 22, 28, 22), SAFE_NAVIGATION))
	button.add_theme_stylebox_override("hover", texture_style("nav_hover", Vector4(28, 22, 28, 22), SAFE_NAVIGATION))
	button.add_theme_stylebox_override("pressed", texture_style("nav_selected", Vector4(28, 22, 28, 22), SAFE_NAVIGATION))
	button.add_theme_stylebox_override("focus", texture_style("nav_selected", Vector4(28, 22, 28, 22), SAFE_NAVIGATION))


static func apply_choice(button: Button) -> void:
	button.add_theme_stylebox_override("normal", texture_style("choice_normal", Vector4(32, 16, 32, 16), SAFE_CHOICE))
	button.add_theme_stylebox_override("hover", texture_style("choice_hover", Vector4(32, 16, 32, 16), SAFE_CHOICE))
	button.add_theme_stylebox_override("pressed", texture_style("choice_selected", Vector4(32, 16, 32, 16), SAFE_CHOICE))
	button.add_theme_stylebox_override("focus", texture_style("choice_selected", Vector4(32, 16, 32, 16), SAFE_CHOICE))


static func apply_archive_row(button: Button) -> void:
	button.add_theme_stylebox_override("normal", texture_style("nav_normal", Vector4(28, 22, 28, 22), SAFE_ARCHIVE_ROW))
	button.add_theme_stylebox_override("hover", texture_style("nav_hover", Vector4(28, 22, 28, 22), SAFE_ARCHIVE_ROW))
	button.add_theme_stylebox_override("pressed", texture_style("nav_selected", Vector4(28, 22, 28, 22), SAFE_ARCHIVE_ROW))
	button.add_theme_stylebox_override("focus", texture_style("nav_selected", Vector4(28, 22, 28, 22), SAFE_ARCHIVE_ROW))


static func apply_panel(panel: PanelContainer, asset_id: String = "panel_archive") -> void:
	var safe := SAFE_DIALOGUE if asset_id == "panel_dialogue" else SAFE_PANEL
	panel.add_theme_stylebox_override("panel", texture_style(asset_id, Vector4(28, 28, 28, 28), safe))


static func apply_sidebar(
	panel: PanelContainer,
	asset_id: String = "panel_sidebar_a",
	decoration_alpha: float = 1.0
	) -> void:
	var style := texture_style(asset_id, Vector4(22, 22, 22, 22), Vector4(20, 18, 20, 18))
	style.modulate_color = Color(1.0, 1.0, 1.0, clampf(decoration_alpha, 0.0, 1.0))
	panel.add_theme_stylebox_override("panel", style)


static func image(asset_id: String, minimum: Vector2 = Vector2.ZERO) -> TextureRect:
	var result := TextureRect.new()
	result.texture = texture(asset_id)
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	result.custom_minimum_size = minimum
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result

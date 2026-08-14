class_name CharacterPortrait
extends TextureRect

const VisualAssets = preload("res://scripts/ui/presenters/visual_asset_catalog.gd")

var portrait_id := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED


func setup(
	id: String,
	mobile: bool = false,
	compact: bool = false,
	scenario_id: String = "",
	variant: String = "neutral"
	) -> bool:
	portrait_id = id.strip_edges()
	if not portrait_id.is_valid_identifier():
		return false
	var candidates: Array[String] = []
	var catalog := VisualAssets.new()
	var manifest_path := catalog.resolve_entity_path(
		scenario_id,
		portrait_id,
		["portrait"],
		variant
	)
	if manifest_path.is_empty() and variant != "":
		manifest_path = catalog.resolve_entity_path(
			scenario_id, portrait_id, ["portrait"]
		)
	if not manifest_path.is_empty():
		candidates.append(manifest_path)
	candidates.append_array([
		"res://assets/characters/%s.png" % portrait_id,
		"res://assets/characters/%s/%s.png" % [portrait_id, portrait_id]
	])
	var texture_path := ""
	for candidate in candidates:
		if ResourceLoader.exists(candidate):
			texture_path = candidate
			break
	if texture_path.is_empty():
		return false
	texture = load(texture_path) as Texture2D
	if compact:
		custom_minimum_size = Vector2(104, 128) if mobile else Vector2(140, 158)
	else:
		custom_minimum_size = Vector2(180, 220) if mobile else Vector2(380, 440)
	tooltip_text = portrait_id
	return texture != null

class_name ArchiveMetadataBadge
extends HBoxContainer


func setup(
	asset_id: String,
	label_text: String,
	theme_variation: StringName = &"ArchiveResourceValue",
	mobile: bool = false
	) -> void:
	add_theme_constant_override("separation", UIPalette.SPACE_XS)
	var icon := TextureRect.new()
	icon.name = "MetadataIcon"
	icon.texture = FormalUIAssets.manifest_texture(asset_id)
	icon.custom_minimum_size = Vector2(22, 22) if mobile else Vector2(26, 26)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon)
	var label := UIFactory.label(label_text, theme_variation, false)
	label.name = "MetadataLabel"
	FormalTypography.configure_label(label, &"resource_label", mobile)
	add_child(label)


static func rarity(value: Variant, mobile: bool = false) -> ArchiveMetadataBadge:
	var text := str(value).strip_edges().to_upper()
	if text not in ["N", "R", "SR", "SSR", "EX"]:
		text = "N"
	var badge := ArchiveMetadataBadge.new()
	badge.setup(FormalUIAssets.rarity_asset_id(text), "希少度 %s" % text, &"ArchiveResourceValue", mobile)
	return badge


static func danger(value: Variant, mobile: bool = false) -> ArchiveMetadataBadge:
	var public_value := UIFactory.public_text(str(value).strip_edges())
	if public_value.is_empty():
		public_value = "不明"
	var badge := ArchiveMetadataBadge.new()
	badge.setup(FormalUIAssets.danger_asset_id(value), "危険度 %s" % public_value, &"ArchiveResourceValue", mobile)
	return badge

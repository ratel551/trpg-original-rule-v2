extends SceneTree

const OUTPUT_ROOT := "res://assets/ui/icons/"
const SOURCE_ROOT := "res://assets/ui/formal_reference_v2/slices/"
const MASTER_ROOT := "res://art_source/ui/icons/masters/"

const DERIVED := {
	"icon_life": "resource_vitality.png",
	"icon_focus": "resource_focus.png",
	"icon_erosion": "resource_erosion.png",
	"icon_growth_point": "icon_growth.png",
	"icon_scenario": "icon_scenario.png",
	"icon_grimoire": "icon_grimoire.png",
	"icon_archive": "icon_archive.png",
	"icon_settings": "icon_settings.png"
}

const ORIGINAL := [
	"icon_boundary_knowledge", "icon_page_fragment", "icon_page", "icon_investigator",
	"icon_danger_low", "icon_danger_mid", "icon_danger_high",
	"icon_rarity_n", "icon_rarity_r", "icon_rarity_sr",
	"icon_rarity_ssr", "icon_rarity_ex"
]

const CONTACT_ORDER := [
	"icon_life", "icon_focus", "icon_erosion", "icon_boundary_knowledge", "icon_growth_point",
	"icon_page_fragment", "icon_page", "icon_scenario", "icon_grimoire", "icon_investigator",
	"icon_archive", "icon_settings", "icon_danger_low", "icon_danger_mid", "icon_danger_high",
	"icon_rarity_n", "icon_rarity_r", "icon_rarity_sr", "icon_rarity_ssr", "icon_rarity_ex"
]


func _init() -> void:
	var output_global := ProjectSettings.globalize_path(OUTPUT_ROOT)
	DirAccess.make_dir_recursive_absolute(output_global)
	var failures := 0
	for asset_id in DERIVED:
		if not _normalize_candidate(asset_id, str(DERIVED[asset_id])):
			failures += 1
	for asset_id in ORIGINAL:
		if not _render_svg(asset_id):
			failures += 1
	if failures == 0 and not _save_contact_sheet():
		failures += 1
	if failures == 0 and (not _save_scale_sheet(32) or not _save_scale_sheet(24)):
		failures += 1
	print("Formal UI icon build: %d assets, %d failures" % [DERIVED.size() + ORIGINAL.size(), failures])
	quit(1 if failures > 0 else 0)


func _normalize_candidate(asset_id: String, source_name: String) -> bool:
	var source_path := ProjectSettings.globalize_path(SOURCE_ROOT + source_name)
	var image := Image.load_from_file(source_path)
	if image == null or image.is_empty():
		push_error("Cannot load candidate: %s" % source_path)
		return false
	image.convert(Image.FORMAT_RGBA8)
	var limit := 224.0
	var scale_factor := minf(limit / float(image.get_width()), limit / float(image.get_height()))
	var target := Vector2i(
		maxi(1, roundi(image.get_width() * scale_factor)),
		maxi(1, roundi(image.get_height() * scale_factor))
	)
	image.resize(target.x, target.y, Image.INTERPOLATE_LANCZOS)
	var canvas := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))
	var position := Vector2i((256 - target.x) / 2, (256 - target.y) / 2)
	canvas.blend_rect(image, Rect2i(Vector2i.ZERO, target), position)
	return _save(asset_id, canvas)


func _render_svg(asset_id: String) -> bool:
	var source_path := ProjectSettings.globalize_path(MASTER_ROOT + asset_id + ".svg")
	var svg := FileAccess.get_file_as_string(source_path)
	if svg.is_empty():
		push_error("Cannot read SVG master: %s" % source_path)
		return false
	var image := Image.new()
	var error := image.load_svg_from_string(svg, 1.0)
	if error != OK:
		push_error("Cannot render SVG master: %s (%d)" % [source_path, error])
		return false
	image.convert(Image.FORMAT_RGBA8)
	if image.get_width() != 256 or image.get_height() != 256:
		image.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	return _save(asset_id, image)


func _save(asset_id: String, image: Image) -> bool:
	var output_path := ProjectSettings.globalize_path(OUTPUT_ROOT + asset_id + ".png")
	var error := image.save_png(output_path)
	if error != OK:
		push_error("Cannot save icon: %s (%d)" % [output_path, error])
		return false
	return true


func _save_contact_sheet() -> bool:
	var sheet := Image.create(1320, 1056, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("171310"))
	for index in CONTACT_ORDER.size():
		var asset_id: String = CONTACT_ORDER[index]
		var icon := Image.load_from_file(ProjectSettings.globalize_path(OUTPUT_ROOT + asset_id + ".png"))
		if icon == null or icon.is_empty():
			return false
		var column := index % 5
		var row := index / 5
		sheet.blend_rect(icon, Rect2i(0, 0, 256, 256), Vector2i(column * 264 + 4, row * 264 + 4))
	var review_dir := ProjectSettings.globalize_path("res://docs/screenshots/formal_asset_review/ui_icons_v1/")
	DirAccess.make_dir_recursive_absolute(review_dir)
	return sheet.save_png(review_dir.path_join("ui_icons_contact_sheet.png")) == OK


func _save_scale_sheet(icon_size: int) -> bool:
	var cell := 56
	var sheet := Image.create(cell * 5, cell * 4, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("171310"))
	for index in CONTACT_ORDER.size():
		var asset_id: String = CONTACT_ORDER[index]
		var icon := Image.load_from_file(ProjectSettings.globalize_path(OUTPUT_ROOT + asset_id + ".png"))
		if icon == null or icon.is_empty():
			return false
		icon.resize(icon_size, icon_size, Image.INTERPOLATE_LANCZOS)
		var column := index % 5
		var row := index / 5
		var inset := (cell - icon_size) / 2
		sheet.blend_rect(icon, Rect2i(0, 0, icon_size, icon_size), Vector2i(column * cell + inset, row * cell + inset))
	var review_dir := ProjectSettings.globalize_path("res://docs/screenshots/formal_asset_review/ui_icons_v1/")
	DirAccess.make_dir_recursive_absolute(review_dir)
	return sheet.save_png(review_dir.path_join("ui_icons_%dpx.png" % icon_size)) == OK

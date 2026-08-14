extends SceneTree

const Catalog = preload("res://scripts/ui/presenters/visual_asset_catalog.gd")
const Resolver = preload("res://scripts/ui/presenters/visual_asset_resolver.gd")
const Character = preload("res://scripts/ui/components/character_portrait.gd")
const Nox = preload("res://scripts/ui/components/nox_portrait.gd")

var assertions := 0
var failures := 0


func _init() -> void:
	_test_manifest_catalog()
	_test_background_resolution()
	_test_character_resolution()
	_test_nox_fallbacks()
	_test_formal_ui_icons()
	print("Visual asset catalog tests: %d assertions, %d failures" % [assertions, failures])
	quit(1 if failures > 0 else 0)


func _test_manifest_catalog() -> void:
	var catalog := Catalog.new()
	_expect(catalog.is_ready(), "manifest loads")
	_expect(catalog.manifest_version == "1.0.2", "manifest version")
	_expect(catalog.entries_for_scope("SCN_001").size() == 37, "SCN_001 inventory count")
	_expect(catalog.entries_for_scope("SCN_002").size() == 37, "SCN_002 inventory count")
	_expect(
		catalog.resolve_path("bg_hub_nox_office")
		== "res://assets/backgrounds/hub/bg_hub_nox_office.png",
		"Hub resolves the approved stable export"
	)


func _test_background_resolution() -> void:
	var resolver := Resolver.new()
	var manager := resolver.resolve("SCN_001", {
		"scene_id": "scene_manager",
		"background_id": "loc_manager",
		"metadata": {"speaker_id": "npc_mori"}
	})
	_expect(
		str(manager.get("background_image", ""))
		== "res://assets/ui/backgrounds/apartment_manager_room_v3.png",
		"SCN_001 manager manifest candidate resolves"
	)
	_expect(manager.get("character_portrait_ids", []) == ["npc_mori"], "speaker fallback resolves")
	var climax := resolver.resolve("SCN_001", {
		"scene_id": "scene_climax",
		"background_id": "loc_room_living",
		"metadata": {"background_id": "loc_room_living"}
	})
	_expect(
		str(climax.get("background_image", ""))
		== "res://assets/ui/backgrounds/apartment_living_v2.png",
		"unproduced abnormal room safely falls back to authored mapping"
	)
	_expect(
		resolver.entity_path("SCN_001", "loc_room_living", ["background"], "normal")
		== "res://assets/backgrounds/scn001/bg_scn001_room_305.png",
		"approved normal room 305 background resolves through the manifest"
	)
	var kitchen := resolver.resolve("SCN_001", {
		"scene_id": "scene_kitchen", "background_id": "loc_room_kitchen"
	})
	_expect(
		str(kitchen.get("background_image", ""))
		== "res://assets/ui/backgrounds/apartment_kitchen_v2.png",
		"kitchen formal entry resolves"
	)


func _test_character_resolution() -> void:
	var character := Character.new()
	_expect(character.setup("npc_mori", false, false, "SCN_001"), "SCN_001 Mori candidate loads")
	_expect(character.texture != null, "SCN_001 Mori texture assigned")
	character.free()


func _test_nox_fallbacks() -> void:
	var normal := Nox.new()
	normal.setup(Nox.Mode.NORMAL)
	_expect(normal.texture != null, "Nox normal resolves through manifest")
	var warning := Nox.new()
	warning.setup(Nox.Mode.WARNING)
	_expect(warning.texture != null, "unproduced Nox expression falls back to normal identity")
	normal.free()
	warning.free()


func _test_formal_ui_icons() -> void:
	var catalog := Catalog.new()
	var ui_entries := catalog.entries_for_scope("shared", "ui_icon")
	_expect(ui_entries.size() == 20, "20 formal UI icons are registered")
	for entry in ui_entries:
		_expect(str(entry.get("status", "")) == "approved", "%s is approved" % entry.get("asset_id", ""))
		_expect(ResourceLoader.exists(catalog.resolve_path(str(entry.get("asset_id", "")))), "%s stable export loads" % entry.get("asset_id", ""))
	_expect(FormalUIAssets.rarity_asset_id("SSR") == "icon_rarity_ssr", "rarity mapping")
	_expect(FormalUIAssets.danger_asset_id("低") == "icon_danger_low", "low danger mapping")
	_expect(FormalUIAssets.danger_asset_id("高") == "icon_danger_high", "high danger mapping")


func _expect(condition: bool, message: String) -> void:
	assertions += 1
	if condition:
		return
	failures += 1
	push_error("FAIL: %s" % message)

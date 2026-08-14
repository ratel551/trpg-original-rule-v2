extends SceneTree

const Drafts = preload("res://scripts/rules/v2/original_investigator_draft.gd")
const Relics = preload("res://scripts/rules/v2/original_relic_service.gd")
const Runtime = preload("res://scripts/rules/v2/original_rule_runtime.gd")
const SaveModel = preload("res://scripts/save/v2/save_v2_model.gd")
const SaveLoader = preload("res://scripts/save/v2/save_v2_loader.gd")
const SafeStorage = preload("res://scripts/save/v2/safe_save_v2_service.gd")

class FixedRandom:
	extends RefCounted
	func sample_1_to_100() -> int: return 50

var assertions := 0
var failures: Array[String] = []

func _init() -> void:
	var investigator := make_investigator()
	var definition := {"id":"relic_missing_index","display_name":"欠番の索引片","description":"test","rarity":"R","effect":{"type":"success_rate_modifier","amount":5,"skill_ids":["investigation"]},"source_scenario":"v2:SCN_002"}
	var acquired := Relics.acquire(investigator,definition,"reward_a","2026-08-13T00:00:00Z")
	expect(bool(acquired.applied),"relic acquired")
	expect(investigator.inventory.relics.size()==1,"owned list")
	expect(not bool(Relics.acquire(investigator,definition,"reward_a").applied),"same reward idempotent")
	expect(investigator.inventory.relics.size()==1,"no duplicate relic")
	expect(not bool(Relics.equip(investigator,"missing").success),"cannot equip unowned")
	expect(bool(Relics.equip(investigator,"relic_missing_index").applied),"equip")
	expect(str(investigator.inventory.relic)=="relic_missing_index","slot set")
	var check := {"check_id":"relic_check","ability_id":"intellect","skill_id":"investigation","difficulty":"normal","records_skill_use":true}
	var with_relic := Runtime.new(null,FixedRandom.new()).resolve_check(check,investigator,{"used_skill_ids":[]})
	expect(int(with_relic.modifiers.relic)==5,"relic modifier payload")
	expect(int(with_relic.modifiers.equipment)==5,"runtime equipment pipeline")
	expect(str(with_relic.modifiers.relic_label)=="欠番の索引片","relic label")
	Relics.unequip(investigator)
	var without_relic := Runtime.new(null,FixedRandom.new()).resolve_check(check,investigator,{"used_skill_ids":[]})
	expect(int(with_relic.final_success_rate)==int(without_relic.final_success_rate)+5,"success rate +5")
	expect(str(investigator.inventory.relic).is_empty(),"unequip")
	expect(bool(Relics.equip(investigator,"relic_missing_index").applied),"re-equip before persistence")
	var save := SaveModel.create_new("主人公","p","2026-08-13T00:00:00Z")
	save.investigators[investigator.investigator_id]={"record_type":"original_v2","schema_major":2,"snapshot":investigator}
	save.protagonist.active_investigator_id=investigator.investigator_id
	var loaded := SaveLoader.new().load(JSON.parse_string(JSON.stringify(save)))
	expect(bool(loaded.success),"relic save loads: %s" % [loaded.get("errors",[])])
	expect(loaded.payload.investigators[investigator.investigator_id].snapshot.inventory.relics.size()==1,"owned relic survives")
	expect(str(loaded.payload.investigators[investigator.investigator_id].snapshot.inventory.relic)=="relic_missing_index","equipped slot survives loader")
	var path := "user://tests/relic_persistence_%d.json" % OS.get_process_id()
	var storage := SafeStorage.new(path)
	expect(bool(storage.save(save).success),"equipped relic writes to disk")
	var disk_loaded := storage.load()
	expect(bool(disk_loaded.success),"equipped relic reloads from disk")
	expect(str(disk_loaded.payload.investigators[investigator.investigator_id].snapshot.inventory.relic)=="relic_missing_index","equipped slot survives disk roundtrip")
	print("Checkpoint R relic: %d assertions, %d failures" % [assertions,failures.size()])
	for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)

func make_investigator() -> Dictionary:
	var drafts:=Drafts.new(); var d:=drafts.create(); drafts.set_name(d,"Relic Tester"); drafts.set_occupation(d,"journalist"); drafts.apply_recommended_build(d)
	return drafts.finalize(d,"relic_tester","2026-08-13T00:00:00Z").investigator

func expect(value: bool,message:String)->void:
	assertions+=1
	if not value: failures.append(message)

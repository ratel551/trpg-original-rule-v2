#!/usr/bin/env python3
"""Checkpoint D importer contract tests."""

from __future__ import annotations

import json
import tempfile
from pathlib import Path

from jsonschema import Draft202012Validator

from import_scenarios_v2 import import_file, normalized_v2
from validate_scenarios_v2 import SCHEMA_PATH, SKILLS_PATH, load_json


assertions = 0


def expect(condition: bool, message: str) -> None:
    global assertions
    assertions += 1
    if not condition:
        raise AssertionError(message)


def main() -> int:
    schema_validator = Draft202012Validator(load_json(SCHEMA_PATH))
    valid_skills = {entry["id"] for entry in load_json(SKILLS_PATH)["skills"]}
    fixture = load_json(Path(__file__).resolve().parents[1] / "data" / "scenarios_v2" / "DEV_TEST_V2.json")
    with tempfile.TemporaryDirectory(prefix="trpg_v2_import_") as temp:
        root = Path(temp)
        source = root / "valid.json"
        source.write_text(json.dumps(fixture, ensure_ascii=False), encoding="utf-8")
        output = root / "out"
        result = import_file(source, output, schema_validator, valid_skills)
        expect(result["status"] == "imported", f"valid import: {result}")
        destination = output / "DEV_TEST_V2.json"
        expect(destination.exists(), "destination created")
        imported = load_json(destination)
        expect(imported["schema_major"] == 2, "major retained")
        expect(result["scenario_key"] == "v2:DEV_TEST_V2", "composite key emitted")
        expect(len(result["sha256"]) == 64, "hash emitted")
        expect(not destination.with_suffix(".json.tmp").exists(), "temporary removed")
        minimal = {
            "schema_version": "2.0", "schema_major": 2,
            "ruleset_id": "original_rule_system_v1", "scenario_id": "SCN_MIN",
            "scenario_version": "0.1", "title": "min", "summary": "",
            "initial_scene_id": "scene_start",
            "scenes": [{"scene_id": "scene_start", "title": "s", "text": "", "choices": [{"choice_id": "choice_end", "text": "end", "ending_id": "end_return"}]}],
            "checks": [], "endings": [{"ending_id": "end_return", "title": "e", "text": "", "lost": False}],
        }
        normalized = normalized_v2(minimal)
        expect(normalized["statuses"] == [], "deterministic root default")
        expect(normalized["scenes"][0]["enter_effects"] == [], "deterministic scene default")
        expect(normalized["endings"][0]["effects"] == [], "deterministic ending default")
        legacy = dict(fixture)
        legacy["schema_version"] = "1.0"
        legacy["schema_major"] = 1
        legacy_source = root / "legacy.json"
        legacy_source.write_text(json.dumps(legacy), encoding="utf-8")
        legacy_result = import_file(legacy_source, output, schema_validator, valid_skills)
        expect(legacy_result["status"] == "rejected", "v1 source rejected")
        expect("v2_importer_rejects_non_v2_source" in legacy_result["errors"], "v1 rejection explicit")
        invalid = dict(fixture)
        invalid["checks"] = [dict(fixture["checks"][0])]
        invalid["checks"][0]["skill_id"] = "legacy_skill"
        invalid_source = root / "invalid.json"
        invalid_source.write_text(json.dumps(invalid), encoding="utf-8")
        invalid_result = import_file(invalid_source, output, schema_validator, valid_skills)
        expect(invalid_result["status"] == "rejected", "semantic invalid source rejected")
        expect(any("invalid_skill" in error for error in invalid_result["errors"]), "semantic error reported")
    print(f"v2 importer tests: {assertions} assertions, 0 failures")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

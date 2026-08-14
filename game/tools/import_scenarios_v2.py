#!/usr/bin/env python3
"""Validate and atomically import canonical scenario 2.0 source JSON files."""

from __future__ import annotations

import argparse
import hashlib
import json
from datetime import UTC, datetime
from pathlib import Path
from typing import Any

from jsonschema import Draft202012Validator

from validate_scenarios_v2 import SCHEMA_PATH, SKILLS_PATH, load_json, semantic_errors


GAME_ROOT = Path(__file__).resolve().parents[1]
DEFAULT_SOURCE = GAME_ROOT.parent / "シナリオ" / "03_完成"
DEFAULT_DESTINATION = GAME_ROOT / "data" / "scenarios_v2"
DEFAULT_MANIFEST = GAME_ROOT / "scenario-v2-import-manifest.json"


def normalized_v2(raw: dict[str, Any]) -> dict[str, Any]:
    """Supply only schema-defined deterministic defaults; never translate v1 fields."""
    scenario = json.loads(json.dumps(raw, ensure_ascii=False))
    scenario.setdefault("development_only", False)
    scenario.setdefault("statuses", [])
    scenario.setdefault("items", [])
    scenario.setdefault("magic", [])
    for scene in scenario.get("scenes", []):
        scene.setdefault("conditions", [])
        scene.setdefault("enter_effects", [])
        for choice in scene.get("choices", []):
            choice.setdefault("conditions", [])
            choice.setdefault("effects", [])
    for check in scenario.get("checks", []):
        check.setdefault("scenario_modifier", 0)
        check.setdefault("modifiers", [])
        check.setdefault("records_skill_use", check.get("type") not in {"automatic_success", "automatic_failure"})
        for outcome in check.get("outcomes", {}).values():
            outcome.setdefault("effects", [])
    for ending in scenario.get("endings", []):
        ending.setdefault("conditions", [])
        ending.setdefault("effects", [])
    return scenario


def source_files(root: Path, scenario_id: str) -> list[Path]:
    if root.is_file():
        return [root]
    candidates = sorted(root.glob("*/scenario_v2.json")) + sorted(root.glob("*.json"))
    result: list[Path] = []
    for path in candidates:
        try:
            raw = load_json(path)
        except (OSError, json.JSONDecodeError):
            result.append(path)
            continue
        if not scenario_id or isinstance(raw, dict) and raw.get("scenario_id") == scenario_id:
            result.append(path)
    return result


def import_file(
    source: Path,
    destination_root: Path,
    validator: Draft202012Validator,
    valid_skills: set[str],
) -> dict[str, Any]:
    result: dict[str, Any] = {"source": str(source), "status": "rejected"}
    try:
        raw = load_json(source)
        if not isinstance(raw, dict):
            raise ValueError("root_must_be_object")
        if raw.get("schema_major") != 2 or raw.get("schema_version") != "2.0":
            raise ValueError("v2_importer_rejects_non_v2_source")
        scenario = normalized_v2(raw)
        errors = [
            f"schema:{'/'.join(map(str, error.absolute_path)) or '<root>'}:{error.message}"
            for error in validator.iter_errors(scenario)
        ]
        errors.extend(semantic_errors(scenario, valid_skills))
        if errors:
            result["errors"] = sorted(errors)
            return result
        scenario_id = str(scenario["scenario_id"])
        destination_root.mkdir(parents=True, exist_ok=True)
        destination = destination_root / f"{scenario_id}.json"
        temporary = destination.with_suffix(".json.tmp")
        payload = json.dumps(scenario, ensure_ascii=False, indent=2) + "\n"
        temporary.write_text(payload, encoding="utf-8")
        written = load_json(temporary)
        if written != scenario:
            temporary.unlink(missing_ok=True)
            raise ValueError("temporary_round_trip_mismatch")
        temporary.replace(destination)
        result.update({
            "status": "imported",
            "scenario_id": scenario_id,
            "scenario_key": f"v2:{scenario_id}",
            "destination": str(destination),
            "sha256": hashlib.sha256(payload.encode("utf-8")).hexdigest().upper(),
        })
        return result
    except (OSError, UnicodeError, json.JSONDecodeError, ValueError) as error:
        result["errors"] = [str(error)]
        return result


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=DEFAULT_SOURCE)
    parser.add_argument("--output-dir", type=Path, default=DEFAULT_DESTINATION)
    parser.add_argument("--manifest", type=Path, default=DEFAULT_MANIFEST)
    parser.add_argument("--scenario-id", default="")
    args = parser.parse_args()
    schema = load_json(SCHEMA_PATH)
    skills = load_json(SKILLS_PATH)
    validator = Draft202012Validator(schema)
    valid_skills = {entry["id"] for entry in skills["skills"]}
    results = [
        import_file(path, args.output_dir, validator, valid_skills)
        for path in source_files(args.source, args.scenario_id)
    ]
    manifest = {
        "format": "scenario_v2_import_manifest",
        "schema_major": 2,
        "imported_at": datetime.now(UTC).isoformat(),
        "source": str(args.source),
        "destination": str(args.output_dir),
        "results": results,
    }
    args.manifest.parent.mkdir(parents=True, exist_ok=True)
    args.manifest.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    if not results:
        print(f"No canonical v2 sources found: {args.source}")
        return 2
    for result in results:
        print(f"{result['status']}: {result['source']}")
        for error in result.get("errors", []):
            print(f"  - {error}")
    return 1 if any(result["status"] != "imported" for result in results) else 0


if __name__ == "__main__":
    raise SystemExit(main())

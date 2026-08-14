#!/usr/bin/env python3
"""Validate canonical scenario schema 2.0 files without importing them."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any

try:
    from jsonschema import Draft202012Validator
except ImportError as exc:  # pragma: no cover - clear author-facing setup error
    raise SystemExit("jsonschema is required: python -m pip install jsonschema") from exc


GAME_ROOT = Path(__file__).resolve().parents[1]
SCHEMA_PATH = GAME_ROOT / "data" / "config" / "scenario_v2.schema.json"
SKILLS_PATH = GAME_ROOT / "data" / "rules" / "v2" / "skills.json"
DEFAULT_DIRECTORY = GAME_ROOT / "data" / "scenarios_v2"


def load_json(path: Path) -> Any:
    with path.open("r", encoding="utf-8") as source:
        return json.load(source)


def semantic_errors(scenario: dict[str, Any], valid_skills: set[str]) -> list[str]:
    errors: list[str] = []
    collections = {
        "scene": (scenario.get("scenes", []), "scene_id"),
        "check": (scenario.get("checks", []), "check_id"),
        "ending": (scenario.get("endings", []), "ending_id"),
        "status": (scenario.get("statuses", []), "status_id"),
        "item": (scenario.get("items", []), "item_id"),
        "magic": (scenario.get("magic", []), "magic_id"),
    }
    ids: dict[str, set[str]] = {}
    for label, (values, key) in collections.items():
        found: set[str] = set()
        for value in values:
            identifier = str(value.get(key, ""))
            if identifier in found:
                errors.append(f"duplicate_{label}_id:{identifier}")
            found.add(identifier)
        ids[label] = found
    if scenario.get("initial_scene_id") not in ids["scene"]:
        errors.append(f"missing_initial_scene_reference:{scenario.get('initial_scene_id', '')}")

    checks = {check["check_id"]: check for check in scenario.get("checks", [])}
    graph: dict[str, set[str]] = {scene_id: set() for scene_id in ids["scene"]}
    for check in checks.values():
        skill_ids = [check.get("skill_id", "")] if check.get("type") == "original_check" else check.get("skill_ids", [])
        for skill_id in skill_ids:
            if skill_id not in valid_skills:
                errors.append(f"invalid_skill:{check.get('check_id')}:{skill_id}")
        for outcome_id, outcome in check.get("outcomes", {}).items():
            _validate_destination(outcome, ids, f"outcome:{check.get('check_id')}:{outcome_id}", errors)
    for scene in scenario.get("scenes", []):
        source_id = scene.get("scene_id", "")
        for choice in scene.get("choices", []):
            _validate_destination(choice, ids, f"choice:{choice.get('choice_id')}", errors)
            check_id = choice.get("check_id")
            if check_id and check_id not in ids["check"]:
                errors.append(f"missing_check_reference:{check_id}")
            if choice.get("next_scene_id"):
                graph[source_id].add(choice["next_scene_id"])
            if check_id in checks:
                for outcome in checks[check_id].get("outcomes", {}).values():
                    if outcome.get("next_scene_id"):
                        graph[source_id].add(outcome["next_scene_id"])

    reachable = {scenario.get("initial_scene_id", "")}
    changed = True
    while changed:
        changed = False
        for source_id in tuple(reachable):
            for target in graph.get(source_id, set()):
                if target not in reachable:
                    reachable.add(target)
                    changed = True
    for scene_id in ids["scene"] - reachable:
        errors.append(f"unreachable_scene:{scene_id}")
    return errors


def _validate_destination(value: dict[str, Any], ids: dict[str, set[str]], context: str, errors: list[str]) -> None:
    if value.get("next_scene_id") and value["next_scene_id"] not in ids["scene"]:
        errors.append(f"missing_scene_reference:{context}:{value['next_scene_id']}")
    if value.get("ending_id") and value["ending_id"] not in ids["ending"]:
        errors.append(f"missing_ending_reference:{context}:{value['ending_id']}")


def validate_file(path: Path, schema_validator: Draft202012Validator, valid_skills: set[str]) -> list[str]:
    try:
        scenario = load_json(path)
    except (OSError, json.JSONDecodeError) as exc:
        return [f"json_error:{exc}"]
    errors = [
        f"schema:{'/'.join(str(part) for part in error.absolute_path) or '<root>'}:{error.message}"
        for error in sorted(schema_validator.iter_errors(scenario), key=lambda item: list(item.absolute_path))
    ]
    if isinstance(scenario, dict):
        errors.extend(semantic_errors(scenario, valid_skills))
    return errors


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("paths", nargs="*", type=Path, help="v2 JSON file or directory")
    args = parser.parse_args()
    schema = load_json(SCHEMA_PATH)
    skills = load_json(SKILLS_PATH)
    valid_skills = {entry["id"] for entry in skills["skills"]}
    validator = Draft202012Validator(schema)
    files: list[Path] = []
    for path in args.paths or [DEFAULT_DIRECTORY]:
        files.extend(sorted(path.glob("*.json")) if path.is_dir() else [path])
    if not files:
        print("No scenario v2 JSON files found.", file=sys.stderr)
        return 2
    failure_count = 0
    for path in files:
        errors = validate_file(path, validator, valid_skills)
        if errors:
            failure_count += 1
            print(f"NG {path}")
            for error in errors:
                print(f"  - {error}")
        else:
            print(f"OK {path}")
    return 1 if failure_count else 0


if __name__ == "__main__":
    raise SystemExit(main())

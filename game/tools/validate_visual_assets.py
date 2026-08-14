#!/usr/bin/env python3
"""Validate the presentation-only visual asset production manifest."""

from __future__ import annotations

import json
import sys
from collections import Counter
from pathlib import Path


GAME_ROOT = Path(__file__).resolve().parents[1]
MANIFEST_PATH = GAME_ROOT / "data" / "assets" / "assets_manifest.json"
SCHEMA_PATH = GAME_ROOT / "data" / "assets" / "assets_manifest.schema.json"


def fail(message: str) -> None:
    print(f"ERROR: {message}", file=sys.stderr)
    raise SystemExit(1)


def main() -> int:
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    schema = json.loads(SCHEMA_PATH.read_text(encoding="utf-8"))

    try:
        from jsonschema import Draft202012Validator
    except ImportError:
        fail("jsonschema is required: python -m pip install jsonschema")

    errors = sorted(Draft202012Validator(schema).iter_errors(manifest), key=lambda error: list(error.path))
    if errors:
        for error in errors:
            location = "/".join(str(part) for part in error.absolute_path) or "<root>"
            print(f"SCHEMA: {location}: {error.message}", file=sys.stderr)
        return 1

    assets = manifest["assets"]
    ids = [asset["asset_id"] for asset in assets]
    paths = [asset["path"] for asset in assets]
    duplicate_ids = [asset_id for asset_id, count in Counter(ids).items() if count > 1]
    duplicate_paths = [path for path, count in Counter(paths).items() if count > 1]
    if duplicate_ids:
        fail(f"duplicate asset_id values: {', '.join(sorted(duplicate_ids))}")
    if duplicate_paths:
        fail(f"duplicate runtime paths: {', '.join(sorted(duplicate_paths))}")

    for asset in assets:
        scope = asset["scope"]
        scenario_id = asset.get("scenario_id")
        if scope.startswith("SCN_") and scenario_id != scope:
            fail(f"{asset['asset_id']}: scenario scope requires matching scenario_id")
        if scope == "shared" and scenario_id is not None:
            fail(f"{asset['asset_id']}: shared asset cannot declare scenario_id")
        if asset["status"] == "approved":
            runtime_path = GAME_ROOT / asset["path"].removeprefix("res://")
            if not runtime_path.is_file():
                fail(f"{asset['asset_id']}: approved runtime file is missing: {runtime_path}")

    print(f"manifest_version={manifest['manifest_version']}")
    print(f"assets={len(assets)}")
    for tier, count in sorted(Counter(asset["tier"] for asset in assets).items()):
        print(f"tier_{tier}={count}")
    for scope, count in sorted(Counter(asset["scope"] for asset in assets).items()):
        print(f"scope_{scope}={count}")
    for asset_type, count in sorted(Counter(asset["type"] for asset in assets).items()):
        print(f"type_{asset_type}={count}")

    coverage = Counter()
    for asset in assets:
        runtime_path = GAME_ROOT / asset["path"].removeprefix("res://")
        candidate_paths = [
            GAME_ROOT / path.removeprefix("res://")
            for path in asset.get("existing_candidates", [])
        ]
        if asset["status"] == "approved" and runtime_path.is_file():
            coverage["formal_runtime"] += 1
        elif (
            (asset["status"] != "approved" and runtime_path.is_file())
            or any(path.is_file() for path in candidate_paths)
        ):
            coverage["candidate_only"] += 1
        else:
            coverage["missing"] += 1
    for bucket in ["formal_runtime", "candidate_only", "missing"]:
        print(f"coverage_{bucket}={coverage[bucket]}")
    print("validation=OK")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

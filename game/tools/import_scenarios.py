"""Import validated completed scenarios without modifying source files."""

from __future__ import annotations

import argparse
import json
from datetime import UTC, datetime
from pathlib import Path
from typing import Any

from scenario_tools import normalize_scenario, validate_scenario


GAME_ROOT = Path(__file__).resolve().parents[1]
SOURCE_ROOT = GAME_ROOT.parent / "シナリオ" / "03_完成"
DESTINATION_ROOT = GAME_ROOT / "data" / "scenarios"
LOG_PATH = GAME_ROOT / "import-log.json"


def _arguments() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Import canonical scenario JSON.")
    parser.add_argument("--source-root", type=Path, default=SOURCE_ROOT)
    parser.add_argument("--output-dir", type=Path, default=DESTINATION_ROOT)
    parser.add_argument("--scenario-id", default="")
    return parser.parse_args()


def main() -> int:
    arguments = _arguments()
    source_root: Path = arguments.source_root
    destination_root: Path = arguments.output_dir
    destination_root.mkdir(parents=True, exist_ok=True)
    results: list[dict[str, Any]] = []
    failed = False
    for source_path in sorted(source_root.glob("*/scenario.json")):
        result: dict[str, Any] = {"source": str(source_path), "status": "rejected"}
        try:
            raw = json.loads(source_path.read_text(encoding="utf-8"))
            if not isinstance(raw, dict):
                raise ValueError("ルートはJSONオブジェクトである必要があります。")
            normalized = normalize_scenario(raw, source_path.parent)
            if (
                arguments.scenario_id
                and normalized.get("scenario_id") != arguments.scenario_id
            ):
                continue
            errors = validate_scenario(normalized)
            if errors:
                result["errors"] = errors
                failed = True
            else:
                scenario_id = normalized["scenario_id"]
                destination = destination_root / f"{scenario_id}.json"
                temporary = destination.with_suffix(".json.tmp")
                temporary.write_text(
                    json.dumps(normalized, ensure_ascii=False, indent="\t") + "\n",
                    encoding="utf-8",
                )
                temporary.replace(destination)
                result.update(
                    {
                        "status": "imported",
                        "scenario_id": scenario_id,
                        "destination": str(destination),
                    }
                )
        except (OSError, UnicodeError, json.JSONDecodeError, ValueError) as error:
            result["errors"] = [str(error)]
            failed = True
        results.append(result)

    log = {
        "imported_at": datetime.now(UTC).isoformat(),
        "source_root": str(source_root),
        "results": results,
    }
    LOG_PATH.write_text(
        json.dumps(log, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    if not results:
        print(f"完成シナリオはありません: {source_root}")
    for result in results:
        print(f"{result['status']}: {result['source']}")
        for error in result.get("errors", []):
            print(f"  - {error}")
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())

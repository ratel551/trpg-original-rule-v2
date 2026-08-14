"""Validate imported scenarios or paths supplied on the command line."""

from __future__ import annotations

import json
import sys
from pathlib import Path

from scenario_tools import normalize_scenario, validate_scenario


GAME_ROOT = Path(__file__).resolve().parents[1]


def main(arguments: list[str]) -> int:
    paths = (
        [Path(argument) for argument in arguments]
        if arguments
        else sorted((GAME_ROOT / "data" / "scenarios").glob("*.json"))
    )
    failed = False
    if not paths:
        print("検証対象がありません。")
        return 0
    for path in paths:
        try:
            raw = json.loads(path.read_text(encoding="utf-8"))
            normalized = (
                normalize_scenario(raw, path.parent) if isinstance(raw, dict) else raw
            )
            errors = validate_scenario(normalized)
        except (OSError, UnicodeError, json.JSONDecodeError) as error:
            errors = [str(error)]
        if errors:
            failed = True
            print(f"NG: {path}")
            for error in errors:
                print(f"  - {error}")
        else:
            print(f"OK: {path}")
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))

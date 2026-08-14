"""Generate the game's BGM through the SongForge MCP server.

This intentionally speaks MCP over stdio instead of importing SongForge's
generation code. Raw renders stay outside the Godot project until they are
reviewed and mastered.
"""

from __future__ import annotations

import argparse
import asyncio
import json
import os
import sys
import time
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client


GAME_ROOT = Path(__file__).resolve().parents[1]
MANIFEST_PATH = Path(__file__).with_name("songforge_bgm_manifest.json")
TOOLS_ROOT = GAME_ROOT.parents[2] / "tools"
SONGFORGE_ROOT = TOOLS_ROOT / "SongForge-MCP"
ACESTEP_ROOT = TOOLS_ROOT / "ACE-Step-1.5"
SERVER_EXE = SONGFORGE_ROOT / ".venv310" / "Scripts" / "songforge-mcp.exe"
OUTPUT_ROOT = SONGFORGE_ROOT / "output" / "trpg_bgm"
LOG_PATH = GAME_ROOT / "docs" / "bgm_mcp_generation_log.json"


def _parse_tool_result(result: Any) -> dict[str, Any]:
    structured = getattr(result, "structuredContent", None)
    if isinstance(structured, dict):
        return structured
    for block in getattr(result, "content", []):
        text = getattr(block, "text", None)
        if not text:
            continue
        try:
            parsed = json.loads(text)
        except json.JSONDecodeError:
            continue
        if isinstance(parsed, dict):
            return parsed
    raise RuntimeError(f"MCP tool returned no JSON object: {result!r}")


def _server_environment() -> dict[str, str]:
    env = dict(os.environ)
    env.update(
        {
            "PYTHONUTF8": "1",
            "SONGFORGE_ACESTEP_HOME": str(ACESTEP_ROOT),
            "SONGFORGE_ACESTEP_CHECKPOINT": "acestep-v15-sft",
            "SONGFORGE_OUTPUT_DIR": str(OUTPUT_ROOT),
            "SONGFORGE_AUTO_PLAY": "0",
            "SONGFORGE_SERVER_STARTUP_TIMEOUT": "900",
            "SONGFORGE_SEPARATOR_PYTHON": str(
                SONGFORGE_ROOT / ".separator_env" / "Scripts" / "python.exe"
            ),
            "SONGFORGE_YTDLP_PYTHON": str(
                SONGFORGE_ROOT / ".venv310" / "Scripts" / "python.exe"
            ),
        }
    )
    return env


def _save_log(log: dict[str, Any]) -> None:
    LOG_PATH.parent.mkdir(parents=True, exist_ok=True)
    LOG_PATH.write_text(json.dumps(log, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


async def run(selected: list[str], list_only: bool) -> int:
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    tracks = manifest["tracks"]
    missing = [track_id for track_id in selected if track_id not in tracks]
    if missing:
        raise ValueError(f"Unknown track IDs: {', '.join(missing)}")
    if not SERVER_EXE.is_file():
        raise FileNotFoundError(f"SongForge MCP executable not found: {SERVER_EXE}")

    OUTPUT_ROOT.mkdir(parents=True, exist_ok=True)
    server = StdioServerParameters(
        command=str(SERVER_EXE),
        args=[],
        env=_server_environment(),
    )
    async with stdio_client(server) as (reader, writer):
        async with ClientSession(reader, writer) as session:
            await session.initialize()
            listed = await session.list_tools()
            names = [tool.name for tool in listed.tools]
            print("MCP tools:", ", ".join(names), flush=True)
            required = {"generate_vocal_track", "check_vocal_track_status"}
            if not required.issubset(names):
                raise RuntimeError(f"SongForge MCP is missing required tools: {sorted(required - set(names))}")
            if list_only:
                return 0

            log: dict[str, Any] = {
                "generator": manifest["generator"],
                "mcp_transport": "stdio",
                "checkpoint": "acestep-v15-sft",
                "started_at": datetime.now(timezone.utc).isoformat(),
                "tracks": {},
            }
            _save_log(log)

            for index, track_id in enumerate(selected, start=1):
                spec = tracks[track_id]
                print(f"[{index}/{len(selected)}] requesting {track_id}: {spec['title']}", flush=True)
                started = time.monotonic()
                generation = await session.call_tool(
                    "generate_vocal_track",
                    {
                        "caption": spec["caption"],
                        "lyrics": "[instrumental]",
                        "advanced_settings": {
                            "Audio Duration (seconds)": manifest["duration_seconds"],
                            "BPM (Beats Per Minute)": spec["bpm"],
                            "Key": spec["key"],
                            "DiT Inference Steps": manifest["inference_steps"],
                        },
                        "output_format": manifest["output_format"],
                        "song_title": f"trpg-{track_id}-{spec['title']}",
                        "split_stems": False,
                    },
                )
                generation_data = _parse_tool_result(generation)
                job_id = generation_data.get("job_id")
                if not job_id:
                    raise RuntimeError(f"Generation did not return job_id: {generation_data}")
                print(f"  job_id={job_id}", flush=True)

                while True:
                    status_result = await session.call_tool(
                        "check_vocal_track_status", {"job_id": job_id, "wait_seconds": 25.0}
                    )
                    status = _parse_tool_result(status_result)
                    state = status.get("status", "unknown")
                    progress = status.get("progress")
                    message = status.get("message", "")
                    print(f"  status={state} progress={progress} {message}", flush=True)
                    if state == "complete":
                        log["tracks"][track_id] = {
                            "title": spec["title"],
                            "caption": spec["caption"],
                            "bpm": spec["bpm"],
                            "key": spec["key"],
                            "job_id": job_id,
                            "elapsed_seconds": round(time.monotonic() - started, 2),
                            "result": status.get("result", status),
                        }
                        _save_log(log)
                        break
                    if state == "error":
                        print(
                            "  generation_error=" + json.dumps(status, ensure_ascii=False),
                            file=sys.stderr,
                            flush=True,
                        )
                        log["tracks"][track_id] = {
                            "title": spec["title"],
                            "job_id": job_id,
                            "status": status,
                        }
                        log["failed_at"] = datetime.now(timezone.utc).isoformat()
                        _save_log(log)
                        return 1
                    await asyncio.sleep(2.0)

            log["completed_at"] = datetime.now(timezone.utc).isoformat()
            _save_log(log)
            return 0


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--list-tools", action="store_true")
    parser.add_argument("--track", action="append", default=[])
    parser.add_argument("--all", action="store_true")
    args = parser.parse_args()

    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    selected = list(manifest["tracks"]) if args.all else args.track
    if not args.list_tools and not selected:
        parser.error("use --list-tools, --track TRACK_ID, or --all")
    try:
        return asyncio.run(run(selected, args.list_tools))
    except KeyboardInterrupt:
        return 130
    except Exception as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())

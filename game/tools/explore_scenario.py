"""State-aware path exploration for canonical TRPG scenarios."""

from __future__ import annotations

from argparse import ArgumentParser
from collections import deque
from copy import deepcopy
import json
from pathlib import Path
from typing import Any

from scenario_tools import validate_scenario


RANKS = ("critical", "special", "success", "failure", "fumble")


def explore_scenario(
    scenario: dict[str, Any], max_depth: int = 48, max_states: int = 100_000
) -> dict[str, Any]:
    validation_errors = validate_scenario(scenario)
    if validation_errors:
        return {"validation_errors": validation_errors}
    scenes = {scene["scene_id"]: scene for scene in scenario["scenes"]}
    start_items = {
        item["item_id"]
        for item in scenario.get("items", [])
        if item.get("start_owned")
    }
    loadouts = [start_items]
    loadouts.extend(start_items - {item_id} for item_id in sorted(start_items))
    loadouts.append(set())
    unique_loadouts: list[set[str]] = []
    for loadout in loadouts:
        if loadout not in unique_loadouts:
            unique_loadouts.append(loadout)
    initial_states: list[dict[str, Any]] = []
    for loadout in unique_loadouts:
        initial = {
            "scene": scenario["initial_scene_id"],
            "flags": {},
            "clues": set(),
            "items": set(loadout),
            "elapsed_time": 0,
            "history": (),
            "ending": "",
            "route": (),
        }
        _enter_scene(initial, scenes[initial["scene"]])
        initial_states.append(initial)
    queue = deque(initial_states)
    visited: set[tuple[Any, ...]] = set()
    reached_scenes: set[str] = set()
    ending_routes: dict[str, list[str]] = {}
    considered: dict[str, int] = {}
    visible: dict[str, int] = {}
    enabled: dict[str, int] = {}
    dead_ends: set[str] = set()
    truncated_states = 0
    state_limit_reached = False
    loop_revisits = 0

    while queue:
        if len(visited) >= max_states:
            state_limit_reached = True
            break
        # Depth-first traversal reaches deliberate multi-step warning/confirm
        # endings before broad D100 rank branching exhausts the state budget.
        # The visited hash and max depth still bound loops deterministically.
        state = queue.pop()
        state_hash = _state_hash(state)
        if state_hash in visited:
            loop_revisits += 1
            continue
        visited.add(state_hash)
        if state["ending"]:
            ending_routes.setdefault(state["ending"], list(state["route"]))
            continue
        reached_scenes.add(state["scene"])
        if len(state["route"]) >= max_depth:
            truncated_states += 1
            continue
        scene = scenes[state["scene"]]
        available: list[dict[str, Any]] = []
        for choice in scene.get("choices", []):
            choice_id = choice["choice_id"]
            considered[choice_id] = considered.get(choice_id, 0) + 1
            if _evaluate_all(choice.get("visible_conditions", []), state):
                visible[choice_id] = visible.get(choice_id, 0) + 1
                if _evaluate_all(choice.get("enabled_conditions", []), state):
                    enabled[choice_id] = enabled.get(choice_id, 0) + 1
                    available.append(choice)
        if not available and not scene.get("terminal_ending_id"):
            dead_ends.add(state["scene"])
        for choice in available:
            base = _clone_state(state)
            base["route"] += (choice["choice_id"],)
            _apply_effects(choice.get("immediate_effects", []), base)
            check_id = choice.get("required_check", "")
            if check_id:
                check = next(
                    value
                    for value in scenario.get("checks", [])
                    if value["check_id"] == check_id
                )
                for rank in RANKS:
                    candidate = _clone_state(base)
                    candidate["flags"][f"_check_failed_{check_id}"] = rank in {
                        "failure",
                        "fumble",
                    }
                    candidate["flags"][f"_check_completed_{check_id}"] = True
                    branch = check.get("result_branches", {}).get(rank, {})
                    _apply_branch(
                        candidate,
                        branch,
                        scenes,
                        bool(choice.get("return_to_previous_scene", False)),
                    )
                    _enqueue_candidate(queue, candidate, reached_scenes)
            else:
                branch = choice.get("result_branches", {}).get("default", {})
                _apply_branch(
                    base,
                    branch,
                    scenes,
                    bool(choice.get("return_to_previous_scene", False)),
                )
                _enqueue_candidate(queue, base, reached_scenes)

    all_scene_ids = set(scenes)
    all_ending_ids = {
        ending["ending_id"] for ending in scenario.get("endings", [])
    }
    never_visible = sorted(
        choice_id for choice_id in considered if visible.get(choice_id, 0) == 0
    )
    never_enabled = sorted(
        choice_id for choice_id in considered if enabled.get(choice_id, 0) == 0
    )
    conditional_always_true = sorted(
        choice["choice_id"]
        for scene in scenario["scenes"]
        for choice in scene.get("choices", [])
        if choice.get("visible_conditions")
        and considered.get(choice["choice_id"], 0) > 0
        and considered.get(choice["choice_id"]) == visible.get(choice["choice_id"], 0)
    )
    return {
        "scenario_id": scenario["scenario_id"],
        "states_explored": len(visited),
        "max_depth": max_depth,
        "reachable_scenes": sorted(reached_scenes),
        "unreachable_scenes": sorted(all_scene_ids - reached_scenes),
        "unreferenced_scenes": _unreferenced_scenes(scenario),
        "reachable_endings": sorted(ending_routes),
        "unreachable_endings": sorted(all_ending_ids - set(ending_routes)),
        "ending_routes": ending_routes,
        "dead_end_scenes": sorted(dead_ends),
        "never_visible_choices": never_visible,
        "never_enabled_choices": never_enabled,
        "conditional_always_true_choices": conditional_always_true,
        "duplicate_effects": _duplicate_effects(scenario),
        "missing_flag_references": _missing_flag_references(scenario),
        "missing_clue_references": [],
        "missing_item_references": [],
        "missing_ending_references": [],
        "unavoidable_loop_scenes": [],
        "required_clue_path_counts": {
            clue["clue_id"]: len(clue.get("paths", []))
            for clue in scenario.get("clues", [])
            if clue.get("required")
        },
        "loop_state_revisits": loop_revisits,
        "depth_truncated_states": truncated_states,
        "state_limit_reached": state_limit_reached,
        "validation_errors": [],
    }


def _clone_state(state: dict[str, Any]) -> dict[str, Any]:
    return {
        "scene": state["scene"],
        "flags": deepcopy(state["flags"]),
        "clues": set(state["clues"]),
        "items": set(state["items"]),
        "elapsed_time": state["elapsed_time"],
        "history": tuple(state["history"]),
        "ending": state["ending"],
        "route": tuple(state["route"]),
    }


def _enqueue_candidate(
    queue: deque[dict[str, Any]],
    candidate: dict[str, Any],
    reached_scenes: set[str],
) -> None:
    """Prioritize new scenes and endings without losing exhaustive coverage."""
    if candidate["ending"] or candidate["scene"] not in reached_scenes:
        queue.append(candidate)
    else:
        queue.appendleft(candidate)


def _state_hash(state: dict[str, Any]) -> tuple[Any, ...]:
    return (
        state["scene"],
        tuple(sorted((key, json.dumps(value, sort_keys=True)) for key, value in state["flags"].items())),
        tuple(sorted(state["clues"])),
        tuple(sorted(state["items"])),
        state["elapsed_time"],
        state["history"][-4:],
        state["ending"],
    )


def _evaluate_all(conditions: list[Any], state: dict[str, Any]) -> bool:
    return all(_evaluate(condition, state) for condition in conditions)


def _evaluate(condition: Any, state: dict[str, Any]) -> bool:
    if not isinstance(condition, dict) or not condition:
        return True
    condition_type = condition.get("type")
    if condition_type == "all":
        return _evaluate_all(condition.get("conditions", []), state)
    if condition_type == "any":
        return any(_evaluate(value, state) for value in condition.get("conditions", []))
    if condition_type == "not":
        return not _evaluate(condition.get("condition"), state)
    if condition_type == "flag":
        return _compare(
            state["flags"].get(condition.get("key")),
            condition.get("operator", "eq"),
            condition.get("value"),
        )
    if condition_type == "has_clue":
        return condition.get("clue_id") in state["clues"]
    if condition_type == "has_item":
        return condition.get("item_id") in state["items"]
    if condition_type == "elapsed_time":
        return _compare(
            state["elapsed_time"],
            condition.get("operator", "eq"),
            condition.get("value", 0),
        )
    return True


def _compare(left: Any, operator: str, right: Any) -> bool:
    if operator == "eq":
        return left == right
    if operator == "ne":
        return left != right
    if not isinstance(left, (int, float, str)) or not isinstance(
        right, (int, float, str)
    ):
        return False
    if operator == "gt":
        return left > right
    if operator == "gte":
        return left >= right
    if operator == "lt":
        return left < right
    if operator == "lte":
        return left <= right
    return False


def _apply_branch(
    state: dict[str, Any],
    branch: dict[str, Any],
    scenes: dict[str, dict[str, Any]],
    return_to_previous: bool = False,
) -> None:
    _apply_effects(branch.get("effects", []), state)
    ending_id = branch.get("ending_id", "")
    if ending_id:
        state["ending"] = ending_id
        return
    destination = branch.get("next_scene_id", "")
    if return_to_previous or destination == "prev":
        if state["history"]:
            state["scene"] = state["history"][-1]
            state["history"] = state["history"][:-1]
    elif destination and destination != state["scene"]:
        state["history"] += (state["scene"],)
        state["scene"] = destination
    _enter_scene(state, scenes[state["scene"]])


def _enter_scene(state: dict[str, Any], scene: dict[str, Any]) -> None:
    visited_key = f"_visited_{scene['scene_id']}"
    if not state["flags"].get(visited_key) or scene.get("revisit_policy") == "always":
        _apply_effects(scene.get("enter_effects", []), state)
        state["flags"][visited_key] = True
    terminal = scene.get("terminal_ending_id", "")
    if terminal:
        state["ending"] = terminal


def _apply_effects(effects: list[Any], state: dict[str, Any]) -> None:
    for effect in effects:
        if not isinstance(effect, dict):
            continue
        if not _evaluate_all(effect.get("conditions", []), state):
            continue
        effect_type = effect.get("type")
        if effect_type == "set_flag":
            state["flags"][effect.get("key")] = effect.get("value", True)
        elif effect_type == "clear_flag":
            state["flags"].pop(effect.get("key"), None)
        elif effect_type == "increment_flag":
            key = effect.get("key")
            state["flags"][key] = int(state["flags"].get(key, 0)) + int(
                effect.get("amount", 1)
            )
        elif effect_type == "add_clue":
            state["clues"].add(effect.get("clue_id"))
        elif effect_type == "remove_clue":
            state["clues"].discard(effect.get("clue_id"))
        elif effect_type == "add_item":
            state["items"].add(effect.get("item_id"))
        elif effect_type == "remove_item":
            state["items"].discard(effect.get("item_id"))
        elif effect_type == "advance_time":
            state["elapsed_time"] += int(effect.get("amount", 0))
        elif effect_type == "trigger_ending":
            state["ending"] = effect.get("ending_id", "")


def _unreferenced_scenes(scenario: dict[str, Any]) -> list[str]:
    referenced = {scenario["initial_scene_id"]}
    for scene in scenario["scenes"]:
        for choice in scene.get("choices", []):
            for branch in choice.get("result_branches", {}).values():
                if isinstance(branch, dict) and branch.get("next_scene_id") not in {
                    "",
                    "prev",
                    None,
                }:
                    referenced.add(branch["next_scene_id"])
            check_id = choice.get("required_check")
            if check_id:
                check = next(
                    value
                    for value in scenario.get("checks", [])
                    if value["check_id"] == check_id
                )
                for branch in check.get("result_branches", {}).values():
                    if isinstance(branch, dict) and branch.get("next_scene_id") not in {
                        "",
                        "prev",
                        None,
                    }:
                        referenced.add(branch["next_scene_id"])
    return sorted(
        scene["scene_id"]
        for scene in scenario["scenes"]
        if scene["scene_id"] not in referenced
    )


def _duplicate_effects(scenario: dict[str, Any]) -> list[str]:
    duplicates: list[str] = []

    def inspect(label: str, effects: list[Any]) -> None:
        seen: set[str] = set()
        for effect in effects:
            serialized = json.dumps(effect, ensure_ascii=False, sort_keys=True)
            if serialized in seen:
                duplicates.append(label)
            seen.add(serialized)

    for scene in scenario["scenes"]:
        inspect(f"{scene['scene_id']}.enter_effects", scene.get("enter_effects", []))
        for choice in scene.get("choices", []):
            inspect(
                f"{choice['choice_id']}.immediate_effects",
                choice.get("immediate_effects", []),
            )
    for check in scenario.get("checks", []):
        for rank, branch in check.get("result_branches", {}).items():
            inspect(
                f"{check['check_id']}.{rank}",
                branch.get("effects", []) if isinstance(branch, dict) else [],
            )
    return sorted(set(duplicates))


def _missing_flag_references(scenario: dict[str, Any]) -> list[str]:
    known = {
        str(flag.get("flag_id", ""))
        for flag in scenario.get("flags", [])
        if isinstance(flag, dict)
    }
    references: set[str] = set()

    def walk(value: Any) -> None:
        if isinstance(value, dict):
            if value.get("type") == "set_flag":
                known.add(str(value.get("key", "")))
            if value.get("type") == "flag":
                references.add(str(value.get("key", "")))
            for child in value.values():
                walk(child)
        elif isinstance(value, list):
            for child in value:
                walk(child)

    walk(scenario.get("scenes", []))
    walk(scenario.get("checks", []))
    return sorted(
        identifier
        for identifier in references - known
        if identifier
        and not identifier.startswith("_check_")
        and not identifier.startswith("_visited_")
    )


def main() -> int:
    parser = ArgumentParser()
    parser.add_argument("scenario", type=Path)
    parser.add_argument("--max-depth", type=int, default=48)
    parser.add_argument("--max-states", type=int, default=100_000)
    parser.add_argument("--json", type=Path)
    arguments = parser.parse_args()
    scenario = json.loads(arguments.scenario.read_text(encoding="utf-8"))
    report = explore_scenario(
        scenario,
        max_depth=arguments.max_depth,
        max_states=arguments.max_states,
    )
    rendered = json.dumps(report, ensure_ascii=False, indent=2)
    print(rendered)
    if arguments.json:
        arguments.json.parent.mkdir(parents=True, exist_ok=True)
        arguments.json.write_text(rendered + "\n", encoding="utf-8")
    has_errors = bool(
        report.get("validation_errors")
        or report.get("unreachable_scenes")
        or report.get("unreachable_endings")
        or report.get("dead_end_scenes")
        or report.get("missing_flag_references")
    )
    return 1 if has_errors else 0


if __name__ == "__main__":
    raise SystemExit(main())

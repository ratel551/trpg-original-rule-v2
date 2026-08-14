"""Scenario normalization and validation without third-party dependencies."""

from __future__ import annotations

from copy import deepcopy
import hashlib
import re
from pathlib import Path
from typing import Any


REQUIRED_ROOT = (
    "scenario_id",
    "schema_version",
    "title",
    "summary",
    "difficulty",
    "danger_level",
    "estimated_minutes",
    "initial_scene_id",
    "scenes",
    "endings",
)

OPTIONAL_ARRAYS = (
    "choices",
    "checks",
    "conditions",
    "effects",
    "flags",
    "clues",
    "items",
    "npcs",
    "locations",
    "enemies",
    "flavor_texts",
    "source_notes",
    "recommended_skills",
    "recommended_items",
    "statuses",
)

ALLOWED_EFFECTS = {
    "set_flag",
    "clear_flag",
    "increment_flag",
    "add_clue",
    "remove_clue",
    "add_item",
    "remove_item",
    "damage_hp",
    "heal_hp",
    "damage_san",
    "restore_san",
    "spend_mp",
    "restore_mp",
    "advance_time",
    "move_scene",
    "trigger_ending",
    "mark_growth",
    "add_nox_affinity",
    "add_status",
    "remove_status",
}

SKILL_ALIASES = {
    "spot": "目星",
    "listen": "聞き耳",
    "library": "図書館",
    "persuade": "説得",
    "fasttalk": "言いくるめ",
    "psychology": "心理学",
    "locksmith": "鍵開け",
    "idea": "@IDEA",
    "first_aid": "応急手当",
    "dodge": "回避",
}


def normalize_scenario(
    raw: dict[str, Any], source_directory: Path | None = None
) -> dict[str, Any]:
    if str(raw.get("schema_version", "")).endswith("-draft"):
        if source_directory is None:
            raise ValueError("draftスキーマの正規化にはMarkdown正本の場所が必要です。")
        if str(raw.get("schema_version", "")).startswith("0.2-"):
            return _normalize_formal_draft(raw, source_directory)
        return _normalize_draft(raw, source_directory)
    scenario = deepcopy(raw)
    if str(scenario.get("schema_version", "")) == "1":
        scenario["schema_version"] = "1.0"
    for key in OPTIONAL_ARRAYS:
        scenario.setdefault(key, [])
    scenario.setdefault("attempt_rules", {"once_per_investigator": True})
    scenario.setdefault("statuses", [])
    scenario.setdefault("development_only", False)
    for scene in scenario.get("scenes", []):
        if not isinstance(scene, dict):
            continue
        scene.setdefault("visible_conditions", [])
        scene.setdefault("enter_effects", [])
        scene.setdefault("choices", [])
        scene.setdefault("terminal_ending_id", "")
        scene.setdefault("revisit_policy", "once")
        scene.setdefault("allow_voluntary_exit", False)
        scene.setdefault("exit_ending_id", "")
        for choice in scene["choices"]:
            if not isinstance(choice, dict):
                continue
            choice.setdefault("visible_conditions", [])
            choice.setdefault("enabled_conditions", [])
            choice.setdefault("disabled_reason", "")
            choice.setdefault("required_check", "")
            choice.setdefault("pre_check_ids", [])
            choice.setdefault("return_to_previous_scene", False)
            choice.setdefault("immediate_effects", [])
            choice.setdefault("result_branches", {})
    for check in scenario.get("checks", []):
        if not isinstance(check, dict):
            continue
        targets = check.get("target_skill", [])
        if not isinstance(targets, list):
            check["target_skill"] = [targets] if str(targets) else []
        check.setdefault(
            "selection_mode",
            "player_select"
            if len(check.get("target_skill", [])) > 1
            else "automatic",
        )
    for ending in scenario.get("endings", []):
        if not isinstance(ending, dict):
            continue
        ending.setdefault("requirements", [])
        ending.setdefault("via_choice_id", "")
        ending.setdefault("on_reach_effects", [])
    return scenario


def _normalize_draft(raw: dict[str, Any], source_directory: Path) -> dict[str, Any]:
    scene_source = _read_utf8(source_directory / "scenes.md")
    ending_source = _read_utf8(source_directory / "endings.md")
    overview_source = _read_utf8(source_directory / "overview.md")
    clue_source = _read_utf8(source_directory / "clues.md")
    item_source = _read_utf8(source_directory / "items.md")
    character_source = _read_utf8(source_directory / "characters.md")
    location_source = _read_utf8(source_directory / "locations.md")
    parsed_scenes = _parse_markdown_sections(scene_source, "s_")
    parsed_endings = _parse_markdown_sections(ending_source, "e_")
    clue_names = _parse_heading_names(clue_source, "clue_")
    item_names = _parse_heading_names(item_source, "item_")
    npc_names = _parse_heading_names(character_source, "npc_")
    location_names = _parse_heading_names(location_source, "loc_")
    _assert_draft_markdown_consistency(
        raw,
        source_directory,
        parsed_scenes,
        parsed_endings,
        clue_names,
        item_names,
        npc_names,
        location_names,
    )

    ending_ids = {
        str(ending.get("id", ""))
        for ending in raw.get("endings", [])
        if isinstance(ending, dict)
    }
    clue_by_flag = {
        str(clue.get("flag", "")): str(clue.get("id", ""))
        for clue in raw.get("clues", [])
        if isinstance(clue, dict)
    }
    declared_item_ids = {
        str(item.get("id", ""))
        for item in raw.get("items", [])
        if isinstance(item, dict)
    }
    declared_flag_ids = {
        str(flag.get("id", ""))
        for flag in raw.get("flags", [])
        if isinstance(flag, dict)
    }
    ignored_legacy_requirements: list[dict[str, str]] = []
    checks: list[dict[str, Any]] = []
    scenes: list[dict[str, Any]] = []
    for scene_index, scene_value in enumerate(raw.get("scenes", [])):
        if not isinstance(scene_value, dict):
            continue
        scene_id = str(scene_value.get("id", f"scene_{scene_index + 1}"))
        normalized_scene_source, ignored_scene_requirements = (
            _filter_draft_requirements(
                scene_value,
                declared_flag_ids,
                declared_item_ids,
            )
        )
        for ignored_identifier in ignored_scene_requirements:
            ignored_entry = {
                "scene_id": scene_id,
                "identifier": ignored_identifier,
            }
            if ignored_entry not in ignored_legacy_requirements:
                ignored_legacy_requirements.append(ignored_entry)
        markdown = parsed_scenes.get(scene_id, {})
        scene_choices: list[dict[str, Any]] = []
        check_labels = markdown.get("check_labels", [])
        for check_index, check_value in enumerate(scene_value.get("checks", [])):
            if not isinstance(check_value, dict):
                continue
            check_id = f"{scene_id}_k{check_index + 1}"
            label = (
                check_labels[check_index]
                if check_index < len(check_labels)
                else str(check_value.get("purpose", check_id))
            )
            skill_expression = str(check_value.get("skill", ""))
            target_options, automatic = _normalize_skill_options(skill_expression)
            success_branch = _draft_success_branch(
                check_value.get("success", check_value.get("result")),
                clue_by_flag,
                ending_ids,
                raw.get("clues", []),
                declared_item_ids,
            )
            failure_text = _stringify_source_value(
                check_value.get("fail", check_value.get("failure", ""))
            )
            if automatic:
                scene_choices.append(
                    _canonical_choice(
                        f"action_{check_id}_auto" if target_options else f"action_{check_id}",
                        f"{label}（自動）" if target_options else label,
                        check_value,
                        {"default": success_branch},
                    )
                )
                if not target_options:
                    if "action" in {
                        token.strip() for token in skill_expression.split("|")
                    }:
                        checks.append(
                            {
                                "check_id": check_id,
                                "type": "action",
                                "target_skill": [],
                                "growth_eligible": False,
                                "result_branches": {
                                    rank: deepcopy(success_branch)
                                    for rank in (
                                        "critical",
                                        "special",
                                        "success",
                                        "failure",
                                        "fumble",
                                    )
                                },
                            }
                        )
                    continue
            check = {
                "check_id": check_id,
                "type": "skill",
                "target_skill": target_options,
                "growth_eligible": bool(check_value.get("growth", True)),
                "result_branches": {
                    "critical": deepcopy(success_branch),
                    "special": deepcopy(success_branch),
                    "success": deepcopy(success_branch),
                    "failure": {"text": failure_text, "effects": []},
                    "fumble": {"text": failure_text, "effects": []},
                },
            }
            checks.append(check)
            for option_index, target_option in enumerate(target_options):
                has_multiple_options = len(target_options) > 1 or automatic
                action_choice = _canonical_choice(
                        (
                            f"action_{check_id}_o{option_index + 1}"
                            if has_multiple_options
                            else f"action_{check_id}"
                        ),
                        (
                            f"{label}（{target_option}）"
                            if has_multiple_options
                            else label
                        ),
                        check_value,
                        {},
                        required_check=check_id,
                    )
                action_choice["check_skill_option"] = target_option
                action_choice["visible_conditions"].append(
                    {
                        "type": "not",
                        "condition": {
                            "type": "flag",
                            "key": f"_check_completed_{check_id}",
                            "operator": "eq",
                            "value": True,
                        },
                    }
                )
                if scene_value.get("type") == "branch_danger":
                    action_choice["visible_conditions"].append(
                        {
                            "type": "not",
                            "condition": {
                                "type": "flag",
                                "key": f"_check_failed_{check_id}",
                                "operator": "eq",
                                "value": True,
                            },
                        }
                    )
                scene_choices.append(action_choice)

        san_check = scene_value.get("san_check")
        enter_check_id = ""
        if isinstance(san_check, dict):
            enter_check_id = f"{scene_id}_san"
            checks.append(
                {
                    "check_id": enter_check_id,
                    "type": "san",
                    "target_skill": ["@SAN"],
                    "growth_eligible": False,
                    "success_loss": san_check.get("success", 0),
                    "failure_loss": san_check.get("fail", 0),
                    "result_branches": {
                        rank: {"text": str(san_check.get("context", "")), "effects": []}
                        for rank in ("critical", "special", "success", "failure", "fumble")
                    },
                }
            )

        source_choices = [
            (choice, False) for choice in scene_value.get("choices", [])
        ]
        source_choices.extend(
            (choice, True) for choice in scene_value.get("choices_after_fail", [])
        )
        for choice_index, choice_entry in enumerate(source_choices):
            choice_value, after_failure = choice_entry
            if not isinstance(choice_value, dict):
                continue
            normalized_choice_source, ignored_requirements = (
                _filter_draft_requirements(
                    choice_value,
                    declared_flag_ids,
                    declared_item_ids,
                )
            )
            for ignored_identifier in ignored_requirements:
                ignored_entry = {
                    "scene_id": scene_id,
                    "identifier": ignored_identifier,
                }
                if ignored_entry not in ignored_legacy_requirements:
                    ignored_legacy_requirements.append(ignored_entry)
            destination = str(
                choice_value.get(
                    "to",
                    choice_value.get("on_success", ""),
                )
            )
            branch: dict[str, Any] = {"effects": []}
            if destination in ending_ids:
                branch["ending_id"] = destination
            elif destination:
                branch["next_scene_id"] = destination
            retry_check_id = ""
            if choice_value.get("reroll") or choice_value.get("recheck"):
                retry_scene_id = str(choice_value.get("recheck", scene_id))
                retry_check_id = f"{retry_scene_id}_k1"
            canonical_choice = _canonical_choice(
                    f"{scene_id}_c{choice_index + 1}",
                    str(choice_value.get("text", "")),
                    normalized_choice_source,
                    {} if retry_check_id else {"default": branch},
                    required_check=retry_check_id,
                    clue_definitions=raw.get("clues", []),
                )
            if after_failure or choice_value.get("recheck"):
                failure_check_id = retry_check_id or f"{scene_id}_k1"
                canonical_choice["visible_conditions"].append(
                    {
                        "type": "flag",
                        "key": f"_check_failed_{failure_check_id}",
                        "operator": "eq",
                        "value": True,
                    }
                )
            scene_choices.append(canonical_choice)

        enter_effects: list[dict[str, Any]] = []
        for set_value in san_check.get("sets", []) if isinstance(san_check, dict) else []:
            enter_effects.append(
                {"type": "set_flag", "key": str(set_value), "value": True}
            )
        scenes.append(
            {
                "scene_id": scene_id,
                "body": str(markdown.get("body", "")),
                "background_id": str(scene_value.get("location", "")),
                "character_portrait_id": "",
                "visible_conditions": _requirements_to_conditions(
                    normalized_scene_source
                ),
                "enter_effects": enter_effects,
                "enter_check_id": enter_check_id,
                "choices": scene_choices,
                "terminal_ending_id": "",
                "revisit_policy": "once",
            }
        )

    endings: list[dict[str, Any]] = []
    for ending_value in raw.get("endings", []):
        if not isinstance(ending_value, dict):
            continue
        ending_id = str(ending_value.get("id", ""))
        markdown = parsed_endings.get(ending_id, {})
        endings.append(
            {
                "ending_id": ending_id,
                "name": str(ending_value.get("name", ending_id)),
                "classification": str(ending_value.get("class", "")),
                "body": str(markdown.get("body", "")),
                "lost": bool(ending_value.get("lost", False)),
                "priority": int(ending_value.get("priority", 999)),
                "titles": deepcopy(ending_value.get("titles", [])),
                "aftereffect": ending_value.get("aftereffect"),
                "rewards": [],
            }
        )

    normalized_clues: list[dict[str, Any]] = []
    for clue_value in raw.get("clues", []):
        if not isinstance(clue_value, dict):
            continue
        clue_id = str(clue_value.get("id", ""))
        normalized_clues.append(
            {
                "clue_id": clue_id,
                "name": clue_names.get(clue_id, clue_id),
                "flag_id": str(clue_value.get("flag", "")),
                "required": bool(clue_value.get("required", False)),
                "paths": deepcopy(clue_value.get("paths", [])),
                "requires": deepcopy(clue_value.get("requires", [])),
            }
        )

    normalized_items: list[dict[str, Any]] = []
    for item_value in raw.get("items", []):
        if not isinstance(item_value, dict):
            continue
        item_id = str(item_value.get("id", ""))
        normalized_items.append(
            {
                "item_id": item_id,
                "name": item_names.get(item_id, str(item_value.get("name", item_id))),
                "category": str(item_value.get("category", "")),
                "start_owned": bool(item_value.get("start", False)),
                "source": deepcopy(item_value.get("source")),
            }
        )

    first_scene_id = ""
    for scene_value in raw.get("scenes", []):
        if isinstance(scene_value, dict) and scene_value.get("entry") == "start":
            first_scene_id = str(scene_value.get("id", ""))
            break
    if not first_scene_id and raw.get("scenes"):
        first_scene_id = str(raw["scenes"][0].get("id", ""))
    playtime_min = int(raw.get("playtime_min", 1))
    playtime_max = int(raw.get("playtime_max", playtime_min))
    lost_risk = max(0, min(5, int(raw.get("lost_risk", 0))))
    normalized = {
        "scenario_id": str(raw.get("id", "")),
        "schema_version": "1.0",
        "source_schema_version": str(raw.get("schema_version", "")),
        "scenario_version": _parse_readme_version(
            _read_utf8(source_directory / "README.md")
        ),
        "title": str(raw.get("title", "")),
        "title_kana": str(raw.get("title_kana", "")),
        "summary": _parse_markdown_summary(overview_source),
        "difficulty": str(raw.get("difficulty", "")),
        "danger_level": "★" * lost_risk + "☆" * (5 - lost_risk),
        "estimated_minutes": playtime_max,
        "estimated_minutes_min": playtime_min,
        "estimated_minutes_max": playtime_max,
        "initial_scene_id": first_scene_id,
        "development_only": False,
        "ending_visibility": "discovered_only",
        "recommended_skills": _all_recommended_skills(checks),
        "recommended_items": [
            item["item_id"] for item in normalized_items if item["start_owned"]
        ],
        "attempt_rules": {"once_per_investigator": True},
        "scenes": scenes,
        "choices": [],
        "checks": checks,
        "conditions": [],
        "effects": [],
        "flags": [
            {
                "flag_id": str(flag.get("id", "")),
                "description": str(flag.get("desc", "")),
                "requires": deepcopy(flag.get("requires", [])),
            }
            for flag in raw.get("flags", [])
            if isinstance(flag, dict)
        ],
        "clues": normalized_clues,
        "items": normalized_items,
        "npcs": [
            {
                "npc_id": str(npc.get("id", "")),
                "name": npc_names.get(
                    str(npc.get("id", "")), str(npc.get("name", ""))
                ),
                "role": str(npc.get("role", "")),
                "present": bool(npc.get("present", True)),
                "gives": deepcopy(npc.get("gives", [])),
                "clue_paths": deepcopy(npc.get("clue_paths", [])),
                "unlocks": deepcopy(npc.get("unlocks", [])),
            }
            for npc in raw.get("npcs", [])
            if isinstance(npc, dict)
        ],
        "locations": [
            {
                "location_id": str(location.get("id", "")),
                "name": location_names.get(
                    str(location.get("id", "")), str(location.get("name", ""))
                ),
                "scene_ids": (
                    deepcopy(location.get("scenes", []))
                    if location.get("scenes")
                    else [str(location.get("scene", ""))]
                ),
            }
            for location in raw.get("locations", [])
            if isinstance(location, dict)
        ],
        "enemies": [],
        "endings": endings,
        "flavor_texts": [
            {
                "flavor_id": "source_markdown",
                "body": _read_utf8(source_directory / "flavor_texts.md"),
            }
        ],
        "source_notes": [_read_utf8(source_directory / "source_notes.md")],
        "metadata": {
            "category": raw.get("category"),
            "setting": deepcopy(raw.get("setting", {})),
            "format": raw.get("format"),
            "themes": deepcopy(raw.get("themes", [])),
            "no_monster_combat": raw.get("no_monster_combat", False),
            "survivable_without_full_resolution": raw.get(
                "survivable_without_full_resolution", False
            ),
            "nox_motifs": deepcopy(raw.get("meta_motifs", [])),
            "rights_notes": raw.get("rights_notes", ""),
            "open_questions": deepcopy(raw.get("open_questions", [])),
            "source_manifest": _source_manifest(source_directory),
            "ignored_legacy_requirements": ignored_legacy_requirements,
        },
    }
    _assert_integration_registry(source_directory, normalized)
    return normalized


def _normalize_formal_draft(
    raw: dict[str, Any], source_directory: Path
) -> dict[str, Any]:
    """Normalize the finalized 0.2 authoring format into canonical schema v1."""
    scene_source = _read_utf8(source_directory / "scenes.md")
    ending_source = _read_utf8(source_directory / "endings.md")
    overview_source = _read_utf8(source_directory / "overview.md")
    parsed_scenes = _parse_markdown_sections(scene_source, "s_")
    parsed_endings = _parse_markdown_sections(ending_source, "e_")
    clue_names = _parse_heading_names(
        _read_utf8(source_directory / "clues.md"), "clue_"
    )
    item_names = _parse_heading_names(
        _read_utf8(source_directory / "items.md"), "item_"
    )
    npc_names = _parse_heading_names(
        _read_utf8(source_directory / "characters.md"), "npc_"
    )
    location_names = _parse_heading_names(
        _read_utf8(source_directory / "locations.md"), "loc_"
    )
    _assert_draft_markdown_consistency(
        raw,
        source_directory,
        parsed_scenes,
        parsed_endings,
        clue_names,
        item_names,
        npc_names,
        location_names,
    )

    ending_ids = {
        str(value.get("id", ""))
        for value in raw.get("endings", [])
        if isinstance(value, dict)
    }
    clue_by_flag = {
        str(value.get("flag", "")): str(value.get("id", ""))
        for value in raw.get("clues", [])
        if isinstance(value, dict)
    }
    declared_item_ids = {
        str(value.get("id", ""))
        for value in raw.get("items", [])
        if isinstance(value, dict)
    }
    item_grants = {
        str(value.get("id", "")): [
            str(item_id) for item_id in value.get("also_grants", [])
        ]
        for value in raw.get("items", [])
        if isinstance(value, dict)
    }

    statuses: dict[str, dict[str, Any]] = {}
    for scene_value in raw.get("scenes", []):
        if not isinstance(scene_value, dict):
            continue
        for check_value in scene_value.get("checks", []):
            if not isinstance(check_value, dict):
                continue
            effect = check_value.get("effect", {})
            if isinstance(effect, dict) and effect.get("status"):
                status_id = str(effect["status"])
                statuses[status_id] = {
                    "status_id": status_id,
                    "display_name": status_id,
                    "persistence": "temporary",
                    "scope": "session",
                    "numeric_penalty": False,
                    "lost_on_investigator_lost": False,
                    "usage": "",
                }
    for ending_value in raw.get("endings", []):
        if not isinstance(ending_value, dict):
            continue
        for effect in ending_value.get("on_reach_effects", []):
            if isinstance(effect, dict) and effect.get("add_status"):
                status_id = str(effect["add_status"])
                statuses[status_id] = {
                    "status_id": status_id,
                    "display_name": str(effect.get("display_name", status_id)),
                    "persistence": (
                        "persistent" if bool(effect.get("persistent", False))
                        else "temporary"
                    ),
                    "scope": (
                        "investigator"
                        if str(effect.get("bound_to", "")) == "investigator"
                        else "session"
                    ),
                    "numeric_penalty": bool(effect.get("numeric_penalty", False)),
                    "lost_on_investigator_lost": bool(
                        effect.get("lost_on_investigator_lost", False)
                    ),
                    "usage": str(effect.get("usage", "")),
                }

    checks: list[dict[str, Any]] = []
    scenes: list[dict[str, Any]] = []
    for scene_index, scene_value in enumerate(raw.get("scenes", [])):
        if not isinstance(scene_value, dict):
            continue
        scene_id = str(scene_value.get("id", f"scene_{scene_index + 1}"))
        markdown = parsed_scenes.get(scene_id, {})
        check_labels = markdown.get("check_labels", [])
        scene_choices: list[dict[str, Any]] = []
        scene_check_ids: list[str] = []

        for check_index, check_value in enumerate(scene_value.get("checks", [])):
            if not isinstance(check_value, dict):
                continue
            check_id = str(
                check_value.get("check_id", f"{scene_id}_k{check_index + 1}")
            )
            scene_check_ids.append(check_id)
            label = (
                check_labels[check_index]
                if check_index < len(check_labels)
                else str(check_value.get("purpose", check_id))
            )
            check_type = str(check_value.get("type", "skill"))
            target_options = _formal_check_targets(check_value)
            success_branch = _formal_success_branch(
                check_value.get("success", check_value.get("result")),
                clue_by_flag,
                ending_ids,
                raw.get("clues", []),
                declared_item_ids,
                item_grants,
            )
            if check_type == "hazard":
                success_branch = _formal_hazard_branch(check_value.get("effect", {}))
            failure_text = _stringify_source_value(
                check_value.get("fail", check_value.get("failure", ""))
            )
            check = {
                "check_id": check_id,
                "type": check_type,
                "target_skill": target_options,
                "selection_mode": str(
                    check_value.get(
                        "selection_mode",
                        "player_select" if len(target_options) > 1 else "automatic",
                    )
                ),
                "growth_eligible": bool(
                    check_value.get("growth_eligible", check_value.get("growth", True))
                ),
                "result_branches": {
                    "critical": deepcopy(success_branch),
                    "special": deepcopy(success_branch),
                    "success": deepcopy(success_branch),
                    "failure": {"text": failure_text, "effects": []},
                    "fumble": {"text": failure_text, "effects": []},
                },
            }
            checks.append(check)

            action_options = target_options if target_options else [""]
            for option_index, target_option in enumerate(action_options):
                has_multiple = len(action_options) > 1
                action_choice = _canonical_choice(
                    (
                        f"action_{check_id}_o{option_index + 1}"
                        if has_multiple else f"action_{check_id}"
                    ),
                    (
                        f"{label}（{target_option.removeprefix('@')}）"
                        if has_multiple else label
                    ),
                    check_value,
                    {},
                    required_check=check_id,
                )
                if target_option:
                    action_choice["check_skill_option"] = target_option
                action_choice["visible_conditions"].append(
                    {
                        "type": "not",
                        "condition": {
                            "type": "flag",
                            "key": f"_check_completed_{check_id}",
                            "operator": "eq",
                            "value": True,
                        },
                    }
                )
                source_condition = _source_condition_to_canonical(
                    check_value.get("condition")
                )
                if source_condition:
                    action_choice["visible_conditions"].append(source_condition)
                success_value = check_value.get("success")
                if isinstance(success_value, dict) and success_value.get("clear_status"):
                    action_choice["visible_conditions"].append(
                        {
                            "type": "has_status",
                            "status_id": str(success_value["clear_status"]),
                            "scope": "session",
                        }
                    )
                if str(scene_value.get("type", "")) == "branch_danger":
                    action_choice["visible_conditions"].append(
                        {
                            "type": "not",
                            "condition": {
                                "type": "flag",
                                "key": f"_check_failed_{check_id}",
                                "operator": "eq",
                                "value": True,
                            },
                        }
                    )
                scene_choices.append(action_choice)

        san_check = scene_value.get("san_check")
        enter_check_id = ""
        pre_check_by_choice: dict[str, str] = {}
        if isinstance(san_check, dict):
            san_id = str(san_check.get("check_id", f"{scene_id}_san"))
            applies_on = str(san_check.get("applies_on", ""))
            applies_match = re.search(r"(s_[A-Za-z0-9_]+_c\d+)", applies_on)
            if applies_match:
                pre_check_by_choice[applies_match.group(1)] = san_id
            else:
                enter_check_id = san_id
            checks.append(
                {
                    "check_id": san_id,
                    "type": "san",
                    "target_skill": ["@SAN"],
                    "selection_mode": "automatic",
                    "growth_eligible": False,
                    "success_loss": san_check.get(
                        "loss_success", san_check.get("success", 0)
                    ),
                    "failure_loss": san_check.get(
                        "loss_fail", san_check.get("fail", 0)
                    ),
                    "result_branches": {
                        rank: {
                            "text": str(san_check.get("context", "")),
                            "effects": [],
                        }
                        for rank in (
                            "critical", "special", "success", "failure", "fumble"
                        )
                    },
                }
            )

        source_choices = [
            (choice, False) for choice in scene_value.get("choices", [])
        ]
        source_choices.extend(
            (choice, True) for choice in scene_value.get("choices_after_fail", [])
        )
        for choice_index, (choice_value, after_failure) in enumerate(source_choices):
            if not isinstance(choice_value, dict):
                continue
            choice_id = str(
                choice_value.get("choice_id", f"{scene_id}_c{choice_index + 1}")
            )
            destination = str(
                choice_value.get("to", choice_value.get("on_success", ""))
            )
            branch: dict[str, Any] = {"effects": []}
            if destination in ending_ids:
                branch["ending_id"] = destination
            elif destination:
                branch["next_scene_id"] = destination
            retry_check_id = str(
                choice_value.get("reroll", choice_value.get("recheck", ""))
            )
            if retry_check_id and not re.fullmatch(
                r"s_[A-Za-z0-9_]+_(?:k\d+|san)", retry_check_id
            ):
                retry_check_id = f"{retry_check_id}_k1"
            canonical_choice = _canonical_choice(
                choice_id,
                str(choice_value.get("text", "")),
                choice_value,
                {} if retry_check_id else {"default": branch},
                required_check=retry_check_id,
                clue_definitions=raw.get("clues", []),
            )
            source_enabled = _source_condition_to_canonical(
                choice_value.get("enabled_conditions")
            )
            if source_enabled:
                canonical_choice["enabled_conditions"] = [source_enabled]
            canonical_choice["return_to_previous_scene"] = bool(
                choice_value.get("return_to_previous_scene", False)
            )
            safe_condition = _source_condition_to_canonical(
                choice_value.get("safe_entry_if")
            )
            if safe_condition:
                canonical_choice["safe_entry_conditions"] = [safe_condition]
            if choice_id in pre_check_by_choice:
                canonical_choice["pre_check_ids"] = [pre_check_by_choice[choice_id]]
            if after_failure or retry_check_id:
                failure_check_id = retry_check_id or (
                    scene_check_ids[0] if scene_check_ids else ""
                )
                if failure_check_id:
                    canonical_choice["visible_conditions"].append(
                        {
                            "type": "flag",
                            "key": f"_check_failed_{failure_check_id}",
                            "operator": "eq",
                            "value": True,
                        }
                    )
            scene_choices.append(canonical_choice)

        enter_effects = [
            {"type": "set_flag", "key": str(value), "value": True}
            for value in (
                san_check.get("sets", []) if isinstance(san_check, dict) else []
            )
        ]
        scene_condition = _source_condition_to_canonical(
            scene_value.get("enabled_conditions")
        )
        scenes.append(
            {
                "scene_id": scene_id,
                "body": str(markdown.get("body", "")),
                "background_id": str(scene_value.get("location", "")),
                "character_portrait_id": "",
                "visible_conditions": [scene_condition] if scene_condition else [],
                "enter_effects": enter_effects,
                "enter_check_id": enter_check_id,
                "choices": scene_choices,
                "terminal_ending_id": "",
                "revisit_policy": "once",
                "allow_voluntary_exit": bool(
                    scene_value.get("allow_voluntary_exit", False)
                ),
                "exit_ending_id": str(scene_value.get("exit_ending_id", "")),
            }
        )

    endings: list[dict[str, Any]] = []
    for ending_value in raw.get("endings", []):
        if not isinstance(ending_value, dict):
            continue
        ending_id = str(ending_value.get("id", ""))
        ending_effects: list[dict[str, Any]] = []
        for source_effect in ending_value.get("on_reach_effects", []):
            if not isinstance(source_effect, dict):
                continue
            if source_effect.get("san_loss") is not None:
                ending_effects.append(
                    {
                        "type": "damage_san",
                        "amount_expression": source_effect["san_loss"],
                    }
                )
            if source_effect.get("add_status"):
                status_id = str(source_effect["add_status"])
                ending_effects.append(
                    {
                        "type": "add_status",
                        "status_id": status_id,
                        "scope": str(statuses[status_id]["scope"]),
                    }
                )
        requirement = _source_condition_to_canonical(ending_value.get("requires"))
        endings.append(
            {
                "ending_id": ending_id,
                "name": str(ending_value.get("name", ending_id)),
                "classification": str(ending_value.get("class", "")),
                "body": str(parsed_endings.get(ending_id, {}).get("body", "")),
                "lost": bool(ending_value.get("lost", False)),
                "priority": int(ending_value.get("priority", 999)),
                "titles": deepcopy(ending_value.get("titles", [])),
                "requirements": [requirement] if requirement else [],
                "via_choice_id": str(ending_value.get("via_choice", "")),
                "on_reach_effects": ending_effects,
                "rewards": [],
            }
        )

    normalized_items = [
        {
            "item_id": str(value.get("id", "")),
            "name": item_names.get(
                str(value.get("id", "")),
                str(value.get("name", value.get("id", ""))),
            ),
            "category": str(value.get("category", "")),
            "start_owned": bool(
                value.get("start_owned", value.get("start", False))
            ),
            "source": deepcopy(value.get("source")),
            "also_grants": deepcopy(value.get("also_grants", [])),
        }
        for value in raw.get("items", [])
        if isinstance(value, dict)
    ]
    initial_scene_id = next(
        (
            str(value.get("id", ""))
            for value in raw.get("scenes", [])
            if isinstance(value, dict) and value.get("entry") == "start"
        ),
        str(raw.get("scenes", [{}])[0].get("id", "")) if raw.get("scenes") else "",
    )
    playtime_min = int(raw.get("playtime_min", 1))
    playtime_max = int(raw.get("playtime_max", playtime_min))
    lost_risk = max(0, min(5, int(raw.get("lost_risk", 0))))
    normalized = {
        "scenario_id": str(raw.get("id", "")),
        "schema_version": "1.0",
        "source_schema_version": str(raw.get("schema_version", "")),
        "source_parent_schema_version": str(raw.get("source_schema_version", "")),
        "scenario_version": f"v{str(raw.get('schema_version', '')).split('-')[0]}",
        "title": str(raw.get("title", "")),
        "title_kana": str(raw.get("title_kana", "")),
        "summary": _parse_markdown_summary(overview_source),
        "difficulty": str(raw.get("difficulty", "")),
        "danger_level": "★" * lost_risk + "☆" * (5 - lost_risk),
        "estimated_minutes": playtime_max,
        "estimated_minutes_min": playtime_min,
        "estimated_minutes_max": playtime_max,
        "initial_scene_id": initial_scene_id,
        "development_only": False,
        "ending_visibility": "discovered_only",
        "recommended_skills": _all_recommended_skills(checks),
        "recommended_items": [
            item["item_id"] for item in normalized_items if item["start_owned"]
        ],
        "attempt_rules": {"once_per_investigator": True},
        "scenes": scenes,
        "choices": [],
        "checks": checks,
        "conditions": [],
        "effects": [],
        "statuses": list(statuses.values()),
        "flags": [
            {
                "flag_id": str(value.get("id", "")),
                "description": str(value.get("desc", "")),
                "requires": deepcopy(value.get("requires", [])),
            }
            for value in raw.get("flags", [])
            if isinstance(value, dict)
        ],
        "clues": [
            {
                "clue_id": str(value.get("id", "")),
                "name": clue_names.get(str(value.get("id", "")), str(value.get("id", ""))),
                "flag_id": str(value.get("flag", "")),
                "required": bool(value.get("required", False)),
                "paths": deepcopy(value.get("paths", [])),
                "requires": deepcopy(value.get("requires", [])),
            }
            for value in raw.get("clues", [])
            if isinstance(value, dict)
        ],
        "items": normalized_items,
        "npcs": [
            {
                "npc_id": str(value.get("id", "")),
                "name": npc_names.get(
                    str(value.get("id", "")), str(value.get("name", ""))
                ),
                "role": str(value.get("role", "")),
                "present": bool(value.get("present", True)),
                "gives": deepcopy(value.get("gives", [])),
                "clue_paths": deepcopy(value.get("clue_paths", [])),
                "unlocks": deepcopy(value.get("unlocks", [])),
            }
            for value in raw.get("npcs", [])
            if isinstance(value, dict)
        ],
        "locations": [
            {
                "location_id": str(value.get("id", "")),
                "name": location_names.get(
                    str(value.get("id", "")), str(value.get("name", ""))
                ),
                "scene_ids": (
                    deepcopy(value.get("scenes", []))
                    if value.get("scenes")
                    else [str(value.get("scene", ""))]
                ),
            }
            for value in raw.get("locations", [])
            if isinstance(value, dict)
        ],
        "enemies": [],
        "endings": endings,
        "flavor_texts": [
            {
                "flavor_id": "source_markdown",
                "body": _read_utf8(source_directory / "flavor_texts.md"),
            }
        ],
        "source_notes": [_read_utf8(source_directory / "source_notes.md")],
        "metadata": {
            "category": raw.get("category"),
            "setting": deepcopy(raw.get("setting", {})),
            "format": raw.get("format"),
            "themes": deepcopy(raw.get("themes", [])),
            "no_monster_combat": raw.get("no_monster_combat", False),
            "survivable_without_full_resolution": raw.get(
                "survivable_without_full_resolution", False
            ),
            "nox_motifs": deepcopy(raw.get("meta_motifs", [])),
            "rights_notes": raw.get("rights_notes", ""),
            "open_questions": deepcopy(raw.get("open_questions", [])),
            "resolved_in_source": deepcopy(raw.get("resolved_in_v0_2", [])),
            "voluntary_exit_request": deepcopy(raw.get("voluntary_exit", {})),
            "source_manifest": _source_manifest(source_directory),
            "ignored_legacy_requirements": [],
        },
    }
    _assert_integration_registry(source_directory, normalized)
    return normalized


def _formal_check_targets(check: dict[str, Any]) -> list[str]:
    check_type = str(check.get("type", "skill"))
    tokens: list[str] = []
    if check_type == "skill_any":
        tokens.extend(str(value) for value in check.get("skills", []))
    elif check_type == "skill_or_characteristic":
        tokens.extend(
            [str(check.get("skill", "")), str(check.get("characteristic_roll", ""))]
        )
    elif check_type == "characteristic":
        tokens.append(str(check.get("roll", "")))
    elif check_type == "skill":
        tokens.append(str(check.get("skill", "")))
    result: list[str] = []
    for token in tokens:
        if not token:
            continue
        if re.fullmatch(r"[A-Z]{3}\*\d+", token):
            result.append(f"@{token}")
        else:
            result.append(SKILL_ALIASES.get(token, token))
    return result


def _source_condition_to_canonical(value: Any) -> dict[str, Any]:
    if not isinstance(value, dict):
        return {}
    if "all" in value:
        return {
            "type": "all",
            "conditions": [
                condition for child in value["all"]
                if (condition := _source_condition_to_canonical(child))
            ],
        }
    if "any" in value:
        return {
            "type": "any",
            "conditions": [
                condition for child in value["any"]
                if (condition := _source_condition_to_canonical(child))
            ],
        }
    if "not" in value:
        child = _source_condition_to_canonical(value["not"])
        return {"type": "not", "condition": child} if child else {}
    if value.get("flag"):
        return {
            "type": "flag",
            "key": str(value["flag"]),
            "operator": "eq",
            "value": True,
        }
    if value.get("has_item"):
        return {"type": "has_item", "item_id": str(value["has_item"])}
    if value.get("has_status"):
        return {
            "type": "has_status",
            "status_id": str(value["has_status"]),
            "scope": str(value.get("scope", "session")),
        }
    return {}


def _formal_success_branch(
    success: Any,
    clue_by_flag: dict[str, str],
    ending_ids: set[str],
    clue_definitions: list[Any],
    declared_item_ids: set[str],
    item_grants: dict[str, list[str]],
) -> dict[str, Any]:
    if isinstance(success, dict):
        branch = {"text": _stringify_source_value(success), "effects": []}
        if success.get("heal_hp") is not None:
            branch["effects"].append(
                {"type": "heal_hp", "amount": int(success["heal_hp"])}
            )
        if success.get("clear_status"):
            branch["effects"].append(
                {
                    "type": "remove_status",
                    "status_id": str(success["clear_status"]),
                    "scope": "session",
                }
            )
        if success.get("consumes"):
            branch["effects"].append(
                {"type": "remove_item", "item_id": str(success["consumes"])}
            )
        return branch
    branch = _draft_success_branch(
        success,
        clue_by_flag,
        ending_ids,
        clue_definitions,
        declared_item_ids,
    )
    acquired = [
        str(effect.get("item_id", ""))
        for effect in branch["effects"]
        if effect.get("type") == "add_item"
    ]
    for item_id in acquired:
        for granted_id in item_grants.get(item_id, []):
            if granted_id in declared_item_ids and not any(
                effect.get("type") == "add_item"
                and effect.get("item_id") == granted_id
                for effect in branch["effects"]
            ):
                branch["effects"].append({"type": "add_item", "item_id": granted_id})
    return branch


def _formal_hazard_branch(effect: Any) -> dict[str, Any]:
    branch: dict[str, Any] = {"text": _stringify_source_value(effect), "effects": []}
    if not isinstance(effect, dict):
        return branch
    if effect.get("damage_hp") is not None:
        branch["effects"].append(
            {"type": "damage_hp", "amount": int(effect["damage_hp"])}
        )
    if effect.get("status"):
        branch["effects"].append(
            {
                "type": "add_status",
                "status_id": str(effect["status"]),
                "scope": "session",
            }
        )
    return branch


def _canonical_choice(
    choice_id: str,
    label: str,
    source: dict[str, Any],
    branches: dict[str, Any],
    required_check: str = "",
    clue_definitions: list[Any] | None = None,
) -> dict[str, Any]:
    immediate_effects = [
        {"type": "set_flag", "key": str(value), "value": True}
        for value in source.get("sets", [])
    ]
    visible_conditions: list[dict[str, Any]] = []
    enabled_conditions = _requirements_to_conditions(
        source, clue_definitions or []
    )
    legacy_condition = str(source.get("condition", ""))
    if legacy_condition.startswith("no_"):
        visible_conditions.append(
            {
                "type": "not",
                "condition": {
                    "type": "has_item",
                    "item_id": f"item_{legacy_condition.removeprefix('no_')}",
                },
            }
        )
    return {
        "choice_id": choice_id,
        "label": label,
        "visible_conditions": visible_conditions,
        "enabled_conditions": enabled_conditions,
        "disabled_reason": str(
            source.get("disabled_reason", "必要な手がかり・所持品が不足しています")
        ),
        "required_check": required_check,
        "immediate_effects": immediate_effects,
        "result_branches": branches,
    }


def _requirements_to_conditions(
    source: dict[str, Any], clue_definitions: list[Any] | None = None
) -> list[dict[str, Any]]:
    required = [_requirement_condition(value) for value in source.get("requires", [])]
    required_any = [
        _requirement_condition(value) for value in source.get("requires_any", [])
    ]
    result = [value for value in required if value]
    if required_any:
        result.append({"type": "any", "conditions": required_any})
    if source.get("fallback_rule") and len(result) == 1:
        required_identifier = str(next(iter(source.get("requires", [])), ""))
        fallback_requirements: list[Any] = []
        for clue in clue_definitions or []:
            if (
                isinstance(clue, dict)
                and str(clue.get("flag", "")) == required_identifier
                and clue.get("fallback")
            ):
                fallback_requirements = list(clue.get("requires", []))
                break
        if fallback_requirements:
            fallback_conditions = [
                condition
                for value in fallback_requirements
                if (condition := _requirement_condition(value))
            ]
            if fallback_conditions:
                result = [
                    {
                        "type": "any",
                        "conditions": [
                            result[0],
                            {"type": "all", "conditions": fallback_conditions},
                        ],
                    }
                ]
    return result


def _filter_draft_requirements(
    source: dict[str, Any],
    declared_flag_ids: set[str],
    declared_item_ids: set[str],
) -> tuple[dict[str, Any], list[str]]:
    result = deepcopy(source)
    ignored: list[str] = []
    for key in ("requires", "requires_any"):
        retained: list[Any] = []
        for value in source.get(key, []):
            identifier = str(value)
            is_declared = (
                identifier in declared_item_ids
                if identifier.startswith("item_")
                else identifier in declared_flag_ids
            )
            if is_declared:
                retained.append(value)
            else:
                ignored.append(identifier)
        result[key] = retained
    return result, ignored


def _requirement_condition(value: Any) -> dict[str, Any]:
    identifier = str(value)
    if identifier.startswith("item_"):
        return {"type": "has_item", "item_id": identifier}
    return {"type": "flag", "key": identifier, "operator": "eq", "value": True}


def _normalize_skill_options(skill_expression: str) -> tuple[list[str], bool]:
    options: list[str] = []
    automatic = False
    for token in skill_expression.split("|"):
        token = token.strip()
        if token in {"auto", "action", "none", ""}:
            automatic = True
        elif re.fullmatch(r"[A-Z]{3}\*\d+", token):
            options.append(f"@{token}")
        else:
            options.append(SKILL_ALIASES.get(token, token))
    return options, automatic


def _draft_success_branch(
    success: Any,
    clue_by_flag: dict[str, str],
    ending_ids: set[str],
    clue_definitions: list[Any],
    declared_item_ids: set[str],
) -> dict[str, Any]:
    branch: dict[str, Any] = {
        "text": _stringify_source_value(success),
        "effects": [],
    }
    values = success if isinstance(success, list) else [success]
    clue_requires = {
        str(clue.get("flag", "")): list(clue.get("requires", []))
        for clue in clue_definitions
        if isinstance(clue, dict)
    }
    for source_value in values:
        token = re.sub(r"\([^)]*\)", "", str(source_value)).strip()
        if token in ending_ids:
            branch["ending_id"] = token
        elif token.startswith("unlock:"):
            branch["effects"].append(
                {
                    "type": "set_flag",
                    "key": f"unlocked_{token.removeprefix('unlock:')}",
                    "value": True,
                }
            )
        elif token.startswith("f_"):
            effect: dict[str, Any] = {
                "type": "set_flag",
                "key": token,
                "value": True,
            }
            requirements = clue_requires.get(token, [])
            if requirements:
                effect["conditions"] = [
                    _requirement_condition(value) for value in requirements
                ]
            branch["effects"].append(effect)
            if token.startswith("f_has_"):
                matching_item_id = f"item_{token.removeprefix('f_has_')}"
                if matching_item_id in declared_item_ids:
                    branch["effects"].append(
                        {"type": "add_item", "item_id": matching_item_id}
                    )
            clue_id = clue_by_flag.get(token)
            if clue_id:
                clue_effect: dict[str, Any] = {"type": "add_clue", "clue_id": clue_id}
                if requirements:
                    clue_effect["conditions"] = deepcopy(effect["conditions"])
                branch["effects"].append(clue_effect)
        elif token.startswith("item_"):
            branch["effects"].append({"type": "add_item", "item_id": token})
    return branch


def _stringify_source_value(value: Any) -> str:
    if value is None:
        return ""
    if isinstance(value, list):
        return " / ".join(str(item) for item in value)
    return str(value)


def _read_utf8(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def _parse_markdown_sections(text: str, id_prefix: str) -> dict[str, dict[str, Any]]:
    matches = list(
        re.finditer(rf"^## ({re.escape(id_prefix)}[A-Za-z0-9_]+)\b.*$", text, re.M)
    )
    result: dict[str, dict[str, Any]] = {}
    for index, match in enumerate(matches):
        section_id = match.group(1)
        end = matches[index + 1].start() if index + 1 < len(matches) else len(text)
        section = text[match.end() : end]
        body_match = re.search(
            r"^- 本文(?:（[^）]+）)?:\s*\n(?P<body>(?:^>.*\n?)+)",
            section,
            re.M,
        )
        body = ""
        if body_match:
            quote_lines = body_match.group("body").splitlines()
            body = "\n".join(
                line[2:] if line.startswith("> ") else line[1:]
                for line in quote_lines
            ).strip()
        check_labels: list[str] = []
        in_check_table = False
        check_label_column: int | None = None
        for line in section.splitlines():
            if line.startswith("- 判定"):
                in_check_table = True
                continue
            if in_check_table and line.startswith("- 選択肢"):
                break
            if in_check_table and line.startswith("|"):
                cells = [cell.strip() for cell in line.strip("|").split("|")]
                if check_label_column is None and "判定" in cells:
                    check_label_column = cells.index("判定")
                    continue
                if check_label_column is None or check_label_column >= len(cells):
                    continue
                label = cells[check_label_column]
                if label and not set(label) <= {"-", ":"}:
                    check_labels.append(label)
        result[section_id] = {"body": body, "check_labels": check_labels}
    return result


def _parse_heading_names(text: str, id_prefix: str) -> dict[str, str]:
    result: dict[str, str] = {}
    pattern = rf"^## ({re.escape(id_prefix)}[A-Za-z0-9_]+)\s+(.+)$"
    for match in re.finditer(pattern, text, re.M):
        result[match.group(1)] = match.group(2).strip()
    return result


def _parse_markdown_summary(text: str) -> str:
    match = re.search(
        r"^## 概要[^\n]*\n+(?P<body>.*?)(?=^## )",
        text,
        re.M | re.S,
    )
    if not match:
        return ""
    lines = [
        line.strip()
        for line in match.group("body").splitlines()
        if line.strip() and not line.startswith(">")
    ]
    return "\n".join(lines)


def _parse_readme_version(text: str) -> str:
    match = re.search(r"^- 版:\s*([^\s（]+)", text, re.M)
    return match.group(1) if match else "unversioned"


def _all_recommended_skills(checks: list[dict[str, Any]]) -> list[str]:
    result: list[str] = []
    for check in checks:
        if check.get("type") not in {
            "skill", "skill_any", "skill_or_characteristic"
        }:
            continue
        for skill in check.get("target_skill", []):
            if not str(skill).startswith("@") and skill not in result:
                result.append(skill)
    return result


def _assert_draft_markdown_consistency(
    raw: dict[str, Any],
    source_directory: Path,
    parsed_scenes: dict[str, dict[str, Any]],
    parsed_endings: dict[str, dict[str, Any]],
    clue_names: dict[str, str],
    item_names: dict[str, str],
    npc_names: dict[str, str],
    location_names: dict[str, str],
) -> None:
    readme = _read_utf8(source_directory / "README.md")
    scenario_id = str(raw.get("id", ""))
    title = str(raw.get("title", ""))
    if f"シナリオID: {scenario_id}" not in readme:
        raise ValueError("README.mdとscenario.jsonのscenario IDが一致しません。")
    if title not in readme:
        raise ValueError("README.mdとscenario.jsonのtitleが一致しません。")
    json_scene_ids = {
        str(scene.get("id", ""))
        for scene in raw.get("scenes", [])
        if isinstance(scene, dict)
    }
    if json_scene_ids != set(parsed_scenes):
        raise ValueError("scenes.mdとscenario.jsonのscene ID集合が一致しません。")
    json_ending_ids = {
        str(ending.get("id", ""))
        for ending in raw.get("endings", [])
        if isinstance(ending, dict)
    }
    if json_ending_ids != set(parsed_endings):
        raise ValueError("endings.mdとscenario.jsonのending ID集合が一致しません。")
    registry_pairs = (
        ("clue", raw.get("clues", []), clue_names),
        ("item", raw.get("items", []), item_names),
        ("npc", raw.get("npcs", []), npc_names),
        ("location", raw.get("locations", []), location_names),
    )
    for label, json_values, markdown_names in registry_pairs:
        json_ids = {
            str(value.get("id", ""))
            for value in json_values
            if isinstance(value, dict)
        }
        if json_ids != set(markdown_names):
            raise ValueError(
                f"{label} Markdownとscenario.jsonのID集合が一致しません。"
            )
    empty_scene_bodies = [
        scene_id
        for scene_id, section in parsed_scenes.items()
        if not section.get("body")
    ]
    empty_ending_bodies = [
        ending_id
        for ending_id, section in parsed_endings.items()
        if not section.get("body")
    ]
    if empty_scene_bodies or empty_ending_bodies:
        raise ValueError(
            "Markdown正本から本文を抽出できません: "
            + ", ".join(empty_scene_bodies + empty_ending_bodies)
        )


def _assert_integration_registry(
    source_directory: Path, normalized: dict[str, Any]
) -> None:
    manifest_path = source_directory / "integration_manifest.md"
    if not manifest_path.is_file():
        raise ValueError("integration_manifest.mdがありません。")
    manifest = _read_utf8(manifest_path)
    choice_section = _numbered_manifest_section(manifest, 7, 8)
    check_section = _numbered_manifest_section(manifest, 9, 10)
    manifest_choice_ids = set(
        re.findall(r"^\|\s*(s_[A-Za-z0-9_]+_c\d+)\s*\|", choice_section, re.M)
    )
    manifest_check_ids = set(
        re.findall(
            r"^\|\s*(s_[A-Za-z0-9_]+_(?:k\d+|san))\s*\|",
            check_section,
            re.M,
        )
    )
    generated_choice_ids = {
        str(choice.get("choice_id", ""))
        for scene in normalized.get("scenes", [])
        for choice in scene.get("choices", [])
        if re.fullmatch(r"s_[A-Za-z0-9_]+_c\d+", str(choice.get("choice_id", "")))
    }
    generated_check_ids = {
        str(check.get("check_id", ""))
        for check in normalized.get("checks", [])
    }
    if not manifest_choice_ids or manifest_choice_ids != generated_choice_ids:
        raise ValueError(
            "integration_manifest.mdのchoice_id一覧と生成choice_idが一致しません。"
        )
    formal_manifest = str(normalized.get("source_schema_version", "")).startswith(
        "0.2-"
    )
    formal_missing_checks = (
        {
            check_id
            for check_id in generated_check_ids
            if not re.search(rf"\b{re.escape(check_id)}\b", manifest)
        }
        if formal_manifest else set()
    )
    if (
        (formal_manifest and formal_missing_checks)
        or (
            not formal_manifest
            and (not manifest_check_ids or manifest_check_ids != generated_check_ids)
        )
    ):
        raise ValueError(
            "integration_manifest.mdのcheck_id一覧と生成check_idが一致しません。"
        )


def _numbered_manifest_section(text: str, start: int, end: int) -> str:
    match = re.search(
        rf"^## {start}\..*?(?=^## {end}\.)",
        text,
        re.M | re.S,
    )
    return match.group(0) if match else ""


def _source_manifest(source_directory: Path) -> list[dict[str, str]]:
    result: list[dict[str, str]] = []
    for path in sorted(source_directory.iterdir()):
        if path.is_file() and path.suffix in {".md", ".json"}:
            result.append(
                {
                    "file": path.name,
                    "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
                }
            )
    return result


def validate_scenario(value: Any) -> list[str]:
    if not isinstance(value, dict):
        return ["ルートはJSONオブジェクトである必要があります。"]
    errors: list[str] = []
    for key in REQUIRED_ROOT:
        if key not in value:
            errors.append(f"必須項目がありません: {key}")
    if str(value.get("schema_version", "")) not in {"1", "1.0"}:
        errors.append(
            f"未対応のcanonical schema_versionです: {value.get('schema_version')}"
        )
    scenes = value.get("scenes")
    if not isinstance(scenes, list) or not scenes:
        errors.append("scenesは1件以上必要です。")
        return errors

    scene_ids = _collect_ids(scenes, "scene_id", "scene", errors)
    ending_ids = _collect_ids(value.get("endings", []), "ending_id", "ending", errors)
    check_ids = _collect_ids(value.get("checks", []), "check_id", "check", errors)
    item_ids = _collect_ids(value.get("items", []), "item_id", "item", errors)
    clue_ids = _collect_ids(value.get("clues", []), "clue_id", "clue", errors)
    status_ids = _collect_ids(
        value.get("statuses", []), "status_id", "status", errors
    )

    initial_scene_id = value.get("initial_scene_id")
    if initial_scene_id not in scene_ids:
        errors.append(f"initial_scene_idが存在しません: {initial_scene_id}")

    for scene in scenes:
        if not isinstance(scene, dict):
            errors.append("sceneはオブジェクトである必要があります。")
            continue
        scene_id = scene.get("scene_id", "")
        if not isinstance(scene.get("body"), str) or not scene["body"]:
            errors.append(f"scene本文が空です: {scene_id}")
        terminal = scene.get("terminal_ending_id", "")
        if terminal and terminal not in ending_ids:
            errors.append(f"存在しないending_id参照です: {terminal}")
        exit_ending = scene.get("exit_ending_id", "")
        if scene.get("allow_voluntary_exit") and exit_ending not in ending_ids:
            errors.append(f"任意退去のending_idが存在しません: {exit_ending}")
        _validate_conditions(scene.get("visible_conditions", []), errors)
        _validate_effects(
            scene.get("enter_effects", []),
            scene_ids,
            ending_ids,
            item_ids,
            clue_ids,
            errors,
        )
        choices = scene.get("choices", [])
        if not isinstance(choices, list):
            errors.append(f"choicesは配列である必要があります: {scene_id}")
            continue
        for choice in choices:
            if not isinstance(choice, dict):
                errors.append("choiceはオブジェクトである必要があります。")
                continue
            if not choice.get("choice_id") or not choice.get("label"):
                errors.append("choice_idとlabelは必須です。")
            required_check = choice.get("required_check", "")
            if required_check and required_check not in check_ids:
                errors.append(f"存在しないcheck_id参照です: {required_check}")
            for pre_check_id in choice.get("pre_check_ids", []):
                if pre_check_id not in check_ids:
                    errors.append(
                        f"存在しないpre_check_id参照です: {pre_check_id}"
                    )
            _validate_conditions(choice.get("visible_conditions", []), errors)
            _validate_conditions(choice.get("enabled_conditions", []), errors)
            _validate_effects(
                choice.get("immediate_effects", []),
                scene_ids,
                ending_ids,
                item_ids,
                clue_ids,
                errors,
            )
            for branch in choice.get("result_branches", {}).values():
                _validate_branch(
                    branch, scene_ids, ending_ids, item_ids, clue_ids, errors
                )

    for check in value.get("checks", []):
        if not isinstance(check, dict):
            continue
        check_type = check.get("type")
        if check_type not in {
            "skill",
            "skill_any",
            "characteristic",
            "skill_or_characteristic",
            "san",
            "action",
            "hazard",
        }:
            errors.append(f"未対応のcheck typeです: {check_type}")
        if check.get("selection_mode", "automatic") not in {
            "automatic", "player_select"
        }:
            errors.append(
                f"未対応のselection_modeです: {check.get('selection_mode')}"
            )
        if not isinstance(check.get("target_skill", []), list):
            errors.append(
                f"target_skillは配列である必要があります: {check.get('check_id', '')}"
            )
        if check_type == "san" and bool(check.get("growth_eligible", True)):
            errors.append(
                f"SANチェックは成長対象外である必要があります: {check.get('check_id', '')}"
            )
        branches = check.get("result_branches", {})
        for rank in ("critical", "special", "success", "failure", "fumble"):
            if rank not in branches:
                errors.append(f"checkに{rank}分岐がありません: {check.get('check_id', '')}")
        for branch in branches.values():
            _validate_branch(branch, scene_ids, ending_ids, item_ids, clue_ids, errors)
    for ending in value.get("endings", []):
        if not isinstance(ending, dict):
            continue
        _validate_conditions(ending.get("requirements", []), errors)
        _validate_effects(
            ending.get("on_reach_effects", []),
            scene_ids,
            ending_ids,
            item_ids,
            clue_ids,
            errors,
        )
    errors.extend(_flag_reference_errors(value))
    errors.extend(_status_reference_errors(value, status_ids))
    return errors


def _status_reference_errors(
    scenario: dict[str, Any], known_status_ids: set[str]
) -> list[str]:
    references: set[str] = set()

    def walk(value: Any) -> None:
        if isinstance(value, dict):
            if value.get("type") in {
                "add_status", "remove_status", "has_status"
            }:
                references.add(str(value.get("status_id", "")))
            for child in value.values():
                walk(child)
        elif isinstance(value, list):
            for child in value:
                walk(child)

    walk(scenario)
    return [
        f"存在しないstatus_id参照です: {identifier}"
        for identifier in sorted(references - known_status_ids)
        if identifier
    ]


def _flag_reference_errors(scenario: dict[str, Any]) -> list[str]:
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
    missing = sorted(
        identifier
        for identifier in references - known
        if identifier
        and not identifier.startswith("_check_")
        and not identifier.startswith("_visited_")
    )
    return [f"存在しないflag参照です: {identifier}" for identifier in missing]


def _collect_ids(
    values: Any, key: str, label: str, errors: list[str]
) -> set[str]:
    if not isinstance(values, list):
        errors.append(f"{label}一覧は配列である必要があります。")
        return set()
    result: set[str] = set()
    for value in values:
        if not isinstance(value, dict):
            errors.append(f"{label}はオブジェクトである必要があります。")
            continue
        identifier = value.get(key)
        if not isinstance(identifier, str) or not identifier:
            errors.append(f"{label}に{key}がありません。")
        elif identifier in result:
            errors.append(f"{key}が重複しています: {identifier}")
        else:
            result.add(identifier)
    return result


def _validate_branch(
    branch: Any,
    scene_ids: set[str],
    ending_ids: set[str],
    item_ids: set[str],
    clue_ids: set[str],
    errors: list[str],
) -> None:
    if not isinstance(branch, dict):
        errors.append("result branchはオブジェクトである必要があります。")
        return
    next_scene = branch.get("next_scene_id", "")
    if next_scene == "prev":
        errors.append(
            "canonical v1ではprevを使用できません。return_to_previous_sceneを使用してください。"
        )
    elif next_scene and next_scene not in scene_ids:
        errors.append(f"存在しないscene_id参照です: {next_scene}")
    ending_id = branch.get("ending_id", "")
    if ending_id and ending_id not in ending_ids:
        errors.append(f"存在しないending_id参照です: {ending_id}")
    _validate_effects(
        branch.get("effects", []),
        scene_ids,
        ending_ids,
        item_ids,
        clue_ids,
        errors,
    )


def _validate_effects(
    effects: Any,
    scene_ids: set[str],
    ending_ids: set[str],
    item_ids: set[str],
    clue_ids: set[str],
    errors: list[str],
) -> None:
    if not isinstance(effects, list):
        errors.append("effectsは配列である必要があります。")
        return
    for effect in effects:
        if not isinstance(effect, dict):
            errors.append("effectはオブジェクトである必要があります。")
            continue
        effect_type = effect.get("type")
        if effect_type not in ALLOWED_EFFECTS:
            errors.append(f"未対応のeffectです: {effect_type}")
        elif effect_type == "move_scene" and effect.get("scene_id") not in scene_ids:
            errors.append(f"存在しないscene_id参照です: {effect.get('scene_id')}")
        elif (
            effect_type == "trigger_ending"
            and effect.get("ending_id") not in ending_ids
        ):
            errors.append(f"存在しないending_id参照です: {effect.get('ending_id')}")
        elif (
            effect_type in {"add_item", "remove_item"}
            and effect.get("item_id") not in item_ids
        ):
            errors.append(f"存在しないitem_id参照です: {effect.get('item_id')}")
        elif (
            effect_type in {"add_clue", "remove_clue"}
            and effect.get("clue_id") not in clue_ids
        ):
            errors.append(f"存在しないclue_id参照です: {effect.get('clue_id')}")


def _validate_conditions(conditions: Any, errors: list[str]) -> None:
    if not isinstance(conditions, list):
        errors.append("conditionsは配列である必要があります。")
        return
    allowed = {
        "all",
        "any",
        "not",
        "flag",
        "has_clue",
        "has_item",
        "has_status",
        "skill",
        "stat",
        "resource",
        "elapsed_time",
        "previous_choice",
        "attempt_state",
    }
    for condition in conditions:
        if not isinstance(condition, dict):
            errors.append("conditionはオブジェクトである必要があります。")
            continue
        condition_type = condition.get("type")
        if condition_type not in allowed:
            errors.append(f"未対応のconditionです: {condition_type}")
            continue
        if condition_type in {"all", "any"}:
            _validate_conditions(condition.get("conditions", []), errors)
        elif condition_type == "not":
            child = condition.get("condition")
            if not isinstance(child, dict):
                errors.append("not条件にはconditionオブジェクトが必要です。")
            else:
                _validate_conditions([child], errors)
        elif condition_type in {
            "flag",
            "skill",
            "stat",
            "resource",
            "elapsed_time",
            "previous_choice",
            "attempt_state",
        } and condition.get("operator", "eq") not in {
            "eq",
            "ne",
            "gt",
            "gte",
            "lt",
            "lte",
        }:
            errors.append(f"未対応の比較演算子です: {condition.get('operator')}")

# Visual Asset Structure and Naming

Version 1.0.0 / 2026-08-14

## Formal taxonomy

The taxonomy is based on player-facing function, not generation tool or temporary art style.

| Manifest type | Purpose | Runtime root |
|---|---|---|
| `portrait` | Investigator, NPC, and Nox portraits/expressions | `assets/characters/` |
| `background` | Hub and scenario environments | `assets/backgrounds/` |
| `evidence` | Independently inspectable clues and documents | `assets/evidence/` |
| `item_icon` | Weapons, armor, tools, relics, consumables | `assets/items/` |
| `magic_icon` | Original boundary/magic symbols | `assets/magic/` |
| `status_icon` | Conditions, persistent marks, erosion tiers | `assets/status/icons/` |
| `overlay` | Erosion and boundary full-screen effects | `assets/status/overlays/` |
| `page` | Page fragments and restored/special pages | `assets/pages/` |
| `grimoire` | Layered grimoire body/page/shadow/mask | `assets/grimoire/` |
| `thumbnail` | Scenario archive thumbnails | `assets/scenario_thumbnails/` |
| `lost_stamp` | Loss-reason archive stamps | `assets/lost/` |
| `ending_illustration` | Selected ending stills | `assets/endings/` |
| `ui_icon` | Common resource/navigation/danger/rarity icons | `assets/ui/icons/` |

Frames, parchment, brass ornament, and UI effects remain under `assets/ui/` but are not counted as new production targets when already covered by the formal UI reference set.

## Runtime folder structure

```text
game/assets/
  characters/
    investigators/game/
    npcs/
      scn001/game/
      scn002/game/
    nox/game/
  backgrounds/
    hub/
    scn001/
    scn002/
  evidence/
    scn001/text/
    scn002/text/
  items/
    weapons/
    armor/
    tools/
    relics/
    consumables/
  magic/
  status/
    icons/
    overlays/
  grimoire/
  pages/
  scenario_thumbnails/
  endings/
    scn001/
    scn002/
  lost/
  ui/
    icons/
    frames/
    parchment/
    brass/
    effects/
```

`magic/`, `weapons/`, and `armor/` are reserved even though SCN_001/002 currently require no assets in those categories.

## Source folder structure

```text
game/art_source/
  characters/
    investigators/{masters,refs}/
    npcs/scn001/{masters,refs}/
    npcs/scn002/{masters,refs}/
    nox/{masters,refs}/
  backgrounds/{hub,scn001,scn002}/
  evidence/scn001/masters/
  evidence/scn002/masters/
  items/masters/
  grimoire/{masters,refs}/
  pages/masters/
  scenario_thumbnails/masters/
  endings/scn001/masters/
  endings/scn002/masters/
  prompt_records/
```

The runtime tree is replaceable. The source tree retains identity and reproduction history.

## Naming grammar

All paths and asset IDs use lower-case ASCII snake case. Japanese appears in metadata and text source files, never in runtime filenames.

General grammar:

```text
<category>_<scope-or-role>_<entity>[_<variant>]
```

Rules:

1. Scenario scope is `scn001`, `scn002`, etc. Canonical scenario metadata remains `SCN_001`, `SCN_002`.
2. Stable asset IDs do not contain iteration, date, tool, model, resolution, or approval state.
3. Runtime file basename equals `asset_id` unless a platform variant is deliberately introduced.
4. Iteration exists only in source/review files: `<asset_id>_iter03.png`.
5. Character expressions use a final controlled variant: `neutral`, `concerned`, `fear`, `angry`, `disturbed`, `affected`, or a Nox-specific expression.
6. Background abnormal variants end in `_abnormal`. A normal image has no `_normal` suffix unless multiple normal states require disambiguation.
7. No generic sequential suffix such as `_001` when a semantic name is available. Sequential suffixes are allowed only for intentionally interchangeable props.
8. Texture frames and UI effects do not share IDs with content assets.

Examples:

```text
portrait_inv_doctor_f_30s
npc_scn001_mori_neutral
nox_warning
bg_scn001_room_305
bg_scn002_index_room_abnormal
evidence_scn002_blank_index_128
item_scn001_key_305
relic_scn002_missing_index
status_scn001_echo_empty_room
thumb_scn002_collectors_house
ending_scn002_cataloged
```

## Resolution and alpha matrix

| Category | Master | Runtime target | Alpha |
|---|---:|---:|---|
| Investigator portrait | ≥1024x1365 | 512x683 | no |
| NPC/Nox | 1024x1536 or larger | 1024x1536 | yes |
| Background/ending | preferred 2560x1440, minimum 1920x1080 | source-size import | no |
| Evidence | ≥1600x1200 | source-size/overlay scaling | standalone object: yes |
| Item/relic/magic/status | 512x512 | 512 source, scaled in UI | yes |
| Page | around 1024x1024 | source-size/overlay scaling | yes |
| Grimoire | 1536 square or 2048x1536 | source-size/layered scaling | yes |
| Thumbnail | source can be larger | 640x360 | no |
| Lost stamp | 1024x1024 | scaled over archive record | yes |
| UI icon | 256x256 | 24–64 display | yes |
| Erosion overlay | 2560x1440 | full viewport | yes/mask |

Use sRGB PNG for runtime unless a mask's importer explicitly requires another treatment. Do not bake readable UI text, rarity frames, title text, or selection state into content images.

## Manifest lookup and replacement

`data/assets/assets_manifest.json` is the stable inventory. Scenario entity IDs are linked through `entity_id`; presentation code may map them to `asset_id`. Asset replacement changes the manifest path or the stable file, not scenario JSON.

Required metadata per entry:

- stable `asset_id`;
- taxonomy `type`;
- `scope`, optional `scenario_id`, and `entity_id`;
- semantic `variant` when relevant;
- production `tier` and `status`;
- Godot `path` and optional source/reference/prompt paths;
- `[width, height]`, aspect ratio, and alpha requirement;
- concrete use and prompt template;
- candidate paths, source, license, and fixed text source when applicable.

The schema is `data/assets/assets_manifest.schema.json`. It deliberately does not share or extend scenario schema.

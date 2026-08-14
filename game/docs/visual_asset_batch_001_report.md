# Visual Asset Production Batch 001

Date: 2026-08-15  
Manifest: 1.0.1

## Scope

The first production batch establishes the Nox identity anchor and promotes two
high-priority environment candidates to stable runtime assets. This follows the
small-batch review rule in `visual_asset_generation_spec.md`.

## Approved assets

| Asset ID | Stable runtime export | Master/reference |
|---|---|---|
| `nox_normal` | `res://assets/characters/nox/game/nox_normal.png` | `art_source/characters/nox/masters/nox_normal.png` |
| `nox_combat` | `res://assets/characters/nox/game/nox_combat.png` | `art_source/characters/nox/masters/nox_combat.png` |
| `bg_hub_nox_office` | `res://assets/backgrounds/hub/bg_hub_nox_office.png` | `art_source/backgrounds/hub/bg_hub_nox_office_master.png` |
| `bg_scn001_room_305` | `res://assets/backgrounds/scn001/bg_scn001_room_305.png` | `art_source/backgrounds/scn001/bg_scn001_room_305_master.png` |

Nox now has a composite identity reference at
`art_source/characters/nox/refs/nox_character_sheet.png`. It locks the approved
normal and combat appearance without generating new facial or costume details.

## Production method

- The built-in image-generation service was attempted first with both a
  reference-driven Nox sheet and a reference-free grimoire request. Both calls
  returned HTTP 403 before producing output.
- No unlicensed external image was substituted.
- Existing project-owned, user-approved images were preserved as legacy
  candidates and promoted through non-generative production transforms only.
- Nox normal used ISNet background isolation, alpha-edge normalization, and a
  fixed transparent 1024x1536 canvas. Nox combat retained its original alpha
  and was normalized to the same canvas.
- Backgrounds were exported to 2560x1440 with Lanczos resampling. Their original
  candidates remain under `art_source`.

## QC result

- Identity: pass
- No baked UI or readable text: pass
- Required dimensions: pass
- Character alpha: pass; transparent and opaque pixels both present
- PC 1600x900 framing: pass
- Mobile 430x932 centered cover crop: pass
- Manifest schema: pass
- Godot import: pass
- Visual asset catalog: 14 assertions, 0 failures
- UI Polish 2: 17 assertions, 0 failures
- UI regression: 292 assertions, 0 failures
- SCN_001 v2: 234 assertions, 0 failures
- Normal headless startup: pass

Review images are stored in
`docs/screenshots/formal_asset_review/batch_001/`.

## Held back

`bg_scn001_apartment_exterior` was not approved. Its registered candidate shows
the apartment entrance interior and cannot satisfy the manifest requirement for
an exterior establishing shot with the third-floor room illuminated.

The next production batch remains:

1. a true `bg_scn001_apartment_exterior`;
2. `grimoire_closed` and `grimoire_open_blank` as a shared material family;
3. `page_fragment`;
4. the first investigator portrait pair.

These require new image generation and stay `planned` until the generation
service is available. They were not fabricated from low-resolution UI slices.

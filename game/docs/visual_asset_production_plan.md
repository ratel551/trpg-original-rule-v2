# Visual Asset Production Plan

Version 1.0.0 / 2026-08-14

## Principles

- Produce anchors before variants.
- Generate or commission in small review batches; do not generate all 155 images at once.
- Existing files are candidate references, not automatic finals.
- Approve a character sheet before expression variants.
- Approve a normal environment before its abnormal variant.
- Do not begin a dependent batch when its anchor has failed identity, crop, or rights review.
- Runtime, scenario schema, saves, scenario data, and reward logic remain unchanged throughout this phase.

## Tier counts

| Tier | Count | Purpose |
|---|---:|---|
| Tier 1 | 56 | Core identity and the first playable visual slice |
| Tier 2 | 53 | SCN_001/002 scenario content and implemented relic |
| Tier 3 | 46 | Status/erosion, archive/loss, thumbnails, endings, common icon completion |
| Total | 155 | Formal manifest inventory |

## Tier 1 — 56

1. **Nox identity gate**: review the current normal/combat sources; create one formal Nox character sheet; approve `nox_normal` before the other eight expressions and combat normalization.
2. **Hub anchor**: review or replace `bg_hub_nox_office`; verify 1600x900, 1280x720, and 430x932 focal crops.
3. **Grimoire anchor**: approve closed and open-blank geometry, then derive open, page leaves, shadow, and glow mask.
4. **Page family**: approve page fragment as paper—not a gem—then complete/corrupted/duplicate/special variants.
5. **Investigator pilot set**: first produce four portraits covering both presentations and all age decades. After layout and emotional attachment testing, complete the remaining twenty.
6. **SCN_001 environment family**: approve apartment exterior and 305 room, then manager room, stairwell, corridor, room 304, kitchen, abnormal room, and night exit.

Tier 1 composition: 24 investigator portraits + 10 Nox + 1 Hub + 7 grimoire + 5 pages + 9 SCN_001 backgrounds = **56**.

## Tier 2 — 53

1. **SCN_001 character anchors**: Mori, Tachibana, Fukase, Chizuru neutral/reference sheets; then required variants.
2. **SCN_001 tactile investigation**: notebook, meter log, and ticket/postcard first; then calendar, pawprints, kettle, and contact note.
3. **SCN_001 practical items**: flashlight, bandage, 305 key.
4. **SCN_002 environment family**: exterior and foyer first; then gallery, study, dining, guestroom, west archive, impossible corridor, normal index room, abnormal index room.
5. **SCN_002 character anchors**: Seno first because she is present and affected; then Kuze, Takamine, Mio.
6. **SCN_002 evidence**: catalog cards and blank index first, followed by family registry, annotations, construction ledger, classification journal, transcript, release phrase.
7. **SCN_002 objects**: approve the implemented `relic_missing_index` icon before the four-shelf brass tag.

Tier 2 composition: SCN_001 portraits 12 + evidence 7 + items 3; SCN_002 backgrounds 10 + portraits 11 + evidence 8 + item/relic 2 = **53**.

## Tier 3 — 46

1. Six shared condition icons plus four scenario-specific condition icons.
2. Three erosion overlays, reviewed in actual investigation screens.
3. Five loss stamps, overlaid on investigator records with Godot text.
4. Two scenario thumbnails.
5. Six selected ending illustrations: complete, important special, and representative loss for each scenario.
6. Twenty common UI icons. Existing formal slices are reviewed first; only failed or missing icons are regenerated.

## First ten production targets

The following order maximizes identity and screen impact while minimizing wasted variants:

| Order | Asset | Why first |
|---:|---|---|
| 1 | `nox_normal` + formal Nox sheet | Every Nox expression depends on this identity anchor |
| 2 | `bg_hub_nox_office` | The most frequently seen and strongest world-setting screen |
| 3 | `grimoire_open_blank` | Defines the main medium-loop composition and dynamic text safe area |
| 4 | `grimoire_closed` | Hub/scenario-draw focal object and geometry anchor |
| 5 | `page_fragment` | Core return reward and “play again” motivation |
| 6 | `portrait_inv_journalist_m_30s` | First investigator portrait/layout pilot |
| 7 | `portrait_inv_doctor_f_30s` | Contrasting pilot for identity and clothing treatment |
| 8 | `bg_scn001_apartment_exterior` | SCN_001 opening image and thumbnail art-direction anchor |
| 9 | `bg_scn001_room_305` | Most narratively important investigation location |
| 10 | `npc_scn001_tachibana_neutral` + sheet | First present NPC with substantial emotional/dialogue value |

Items joined by “+ sheet” are one approval target: the sheet is production metadata, not a separately counted runtime asset.

## Review checkpoints

### A. Identity review

Nox normal, two investigator pilots, and one NPC neutral must all look native to the same game without sharing the same face or costume language.

### B. Environment review

Hub, SCN_001 exterior, and room 305 are captured with actual UI at 1600x900 and 430x932. Background remains primary, dialogue remains readable, and central mobile crops preserve location identity.

### C. Object review

Grimoire, page fragment, one evidence document, and one item icon are tested on black/brown and parchment contexts. UI frames are layered separately.

### D. Scenario batch review

Only after A–C pass should all dependent expressions, evidence, and abnormal variants proceed.

### E. Archive review

Loss stamps, thumbnails, and ending stills are tested in archive and return-reward compositions before approval.

## Stop condition for this phase

This phase stops at inventory, structure, prompt specification, and ordered plan. It does not bulk-generate images, alter runtime mappings, export Windows builds, or commit changes.

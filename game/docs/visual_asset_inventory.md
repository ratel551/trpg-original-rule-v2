# Original Rule v2 Visual Asset Inventory

Version 1.0.0 / 2026-08-14

## Inventory basis

The inventory was derived from the formal UI assets, `visual_mappings.json`, Original Rule v2 SCN_001/002 data, and the original scenario character/location/clue documents. Exact machine-readable entries are in `data/assets/assets_manifest.json`.

Total estimate: **155 assets**.

| Scope | Count |
|---|---:|
| Shared | 81 |
| SCN_001 | 37 |
| SCN_002 | 37 |
| Total | 155 |

| Type | Count |
|---|---:|
| Character portraits/expressions | 57 |
| Backgrounds | 20 |
| Evidence | 15 |
| Item/relic icons | 5 |
| Magic icons | 0 currently required |
| Status icons | 10 |
| Erosion overlays | 3 |
| Page resources | 5 |
| Grimoire layers | 7 |
| Scenario thumbnails | 2 |
| Loss stamps | 5 |
| Ending illustrations | 6 |
| Common UI icons | 20 |

The item/relic icons, status icons, and loss stamps bring the wider icon-form total to 40; the requested common UI icon set itself is 20.

## Shared assets — 81

### Investigator portraits — 24

Two formal portrait candidates per occupation, balanced across masculine/feminine presentation and ages in the 20s, 30s, 40s, and 50s:

- journalist: masculine 30s, feminine 40s;
- doctor: masculine 40s, feminine 30s;
- private investigator: masculine 50s, feminine 30s;
- academic: masculine 40s, feminine 50s;
- engineer: masculine 30s, feminine 20s;
- security: masculine 40s, feminine 30s;
- writer: masculine 20s, feminine 50s;
- photographer: masculine 30s, feminine 20s;
- civil servant: masculine 50s, feminine 40s;
- antique dealer: masculine 50s, feminine 40s;
- unemployed: masculine 20s, feminine 30s;
- freelance: masculine 20s, feminine 20s.

These are selectable templates, not a claim that gender presentation is binary or that occupation determines appearance. Later expansion can add variants without changing existing IDs.

### Nox — 10

`nox_normal`, `nox_smile`, `nox_sarcastic`, `nox_annoyed`, `nox_interested`, `nox_warning`, `nox_eerie`, `nox_serious`, `nox_soft`, and retained `nox_combat`.

### Hub, grimoire, and pages — 13

- Hub: `bg_hub_nox_office`.
- Grimoire: closed, open, open blank, left page, right page, shadow, glow mask.
- Pages: fragment, complete, corrupted, duplicate, special.

### System conditions and archive — 14

- Six base conditions: downed, critical injury, erosion low/mid/high, boundary contact.
- Three erosion overlays.
- Five loss stamps: death, disappearance, transformation, mental collapse, otherworld.

### Common UI icon set — 20

- Resources: life, focus, erosion, boundary knowledge, growth point, page fragment, page.
- Navigation: scenario, grimoire, investigator, archive, settings.
- Danger: low, mid, high.
- Rarity: N, R, SR, SSR, EX.

The existing formal UI slices are candidate sources for twelve of these. They require normal asset approval rather than automatic promotion.

## SCN_001 complete inventory — 37

### Backgrounds — 9

| Asset ID | Scene/location purpose |
|---|---|
| `bg_scn001_apartment_exterior` | Introduction; apartment at night, one third-floor room lit |
| `bg_scn001_manager_room` | Mori, key bundle, meter ledger |
| `bg_scn001_stairwell` | Physical transition from entrance to third floor |
| `bg_scn001_third_floor_corridor` | 304/305 doors, listening, wet trace |
| `bg_scn001_room_304` | Tachibana conversation in her lived-in work room |
| `bg_scn001_room_305` | Main living room, lamp, notebook, calendar |
| `bg_scn001_room_305_kitchen` | Dark kitchen/bath, refrigerator, injury risk |
| `bg_scn001_room_abnormal` | Climax; repeated preparation and the offered empty place |
| `bg_scn001_night_exit` | Exit/return aftermath and unresolved lit window |

### NPC portraits — 12

- Mori Keizo: neutral, concerned, angry, fear.
- Tachibana Ayano: neutral, concerned, fear, disturbed.
- Fukase Rui: record-neutral and affected silhouette. The latter remains deliberately indistinct.
- Fukase Chizuru: neutral and concerned, presented as a phone-record portrait rather than physical presence.

### Evidence — 7

| Asset ID | Canonical link |
|---|---|
| `evidence_scn001_ticket_postcard` | `clue_promise` |
| `evidence_scn001_meter_log` | `clue_routine`, `clue_absence` |
| `evidence_scn001_wet_pawprints` | optional `paw_prints` Nox trace |
| `evidence_scn001_fukase_notebook` | `item_fukase_notebook`, promise/closure |
| `evidence_scn001_household_calendar` | `item_household_notes`, routine |
| `evidence_scn001_interrupted_kettle` | `clue_closure` |
| `evidence_scn001_chizuru_contact` | `item_chizuru_number` |

Readable Japanese is supplied by Godot or the adjacent `.ja.txt` source. AI pseudo-text is prohibited.

### Items, status, thumbnail, endings — 7

- Items: flashlight, bandage, 305 key.
- Scenario status: `status_wound_minor`, `echo_of_empty_room`.
- Thumbnail: dark corridor with one room lit; no truth spoiler.
- Ending stills: complete release, linger special, vanish loss.

SCN_001 total: 9 backgrounds + 12 portraits + 7 evidence + 3 item icons + 2 status icons + 1 thumbnail + 3 endings = **37** assets.

## SCN_002 complete inventory — 35

### Backgrounds — 10

| Asset ID | Scene/location purpose |
|---|---|
| `bg_scn002_mansion_exterior` | Gate and four-person nameplate trace |
| `bg_scn002_foyer` | Octagonal hub and voluntary exit |
| `bg_scn002_gallery` | Portrait gallery and year annotations |
| `bg_scn002_study` | Soichiro's journal and classification system |
| `bg_scn002_dining` | Five place settings and repeated call |
| `bg_scn002_guestroom` | Seno's memory replacement/rescue |
| `bg_scn002_west_archive` | Missing shelf number and brass tag |
| `bg_scn002_impossible_corridor` | Growing doors and chase |
| `bg_scn002_index_room` | Truth integration and ending choice |
| `bg_scn002_index_room_abnormal` | Loss confirmation; investigator index emerges |

### NPC portraits — 11

- Seno Azusa: neutral, concerned, fear, angry, affected/disturbed.
- Kuze Ryo: neutral, concerned, used as phone-record portraits.
- Takamine Soichiro: record-neutral and affected late-life record. Recordings never react to the player.
- Takamine Mio: other-time presence and distant trace. She is not redesigned as an attacking ghost.

### Evidence — 8

| Asset ID | Canonical link |
|---|---|
| `evidence_scn002_catalog_cards` | `clue_catalog_gap` |
| `evidence_scn002_family_registry` | `clue_family_mismatch` |
| `evidence_scn002_gallery_annotations` | family mismatch and Mio's name |
| `evidence_scn002_construction_ledger` | `clue_room_rule` |
| `evidence_scn002_classification_journal` | `clue_classification_key` |
| `evidence_scn002_dining_transcript` | fifth name and family mismatch |
| `evidence_scn002_blank_index_128` | `item_blank_index_128`, catalog gap |
| `evidence_scn002_release_phrase` | `clue_release_method` |

Family mismatch is expressed through incompatible ledgers, labels, recordings, and place settings. It does not repeat the “person disappears from a photo” effect.

### Items/relic, status, thumbnail, endings — 8

- Scenario item: four-shelf brass tag.
- Implemented relic: `relic_missing_index`, the missing-index fragment, rarity R.
- Scenario status: temporary catalog shadow and persistent index keeper.
- Thumbnail: mansion, catalog, and collection silhouette without revealing room creation.
- Ending stills: five-person return, index keeper special, cataloged loss.

SCN_002 total: 10 backgrounds + 11 portraits + 8 evidence + 2 item/relic icons + 2 status icons + 1 thumbnail + 3 endings = **37** assets.

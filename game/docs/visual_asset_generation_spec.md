# Original Rule v2 Visual Asset Generation Specification

Version 1.0.0 / 2026-08-14

> 本文中の英語prompt blockは、画像生成ツールへそのまま渡せる再利用可能な制作テンプレートとして意図的に英語で記載している。運用判断、権利、承認、差し替え、Godot利用規則は本書を正本とする。

## 1. Purpose and authority

This document is the production specification for visual assets used by Original Rule v2. It governs production files, generated images, commissioned work, review, export, and replacement. It does **not** change scenario canonical schema, Original Rule Runtime, saves, scenario logic, or reward logic.

The authoritative inventory is `res://data/assets/assets_manifest.json`. An entry means that an asset is required or reserved; it does not mean that an unreviewed image is final.

Manifest validation command:

```powershell
python tools/validate_visual_assets.py
```

Formal visual direction:

> An old investigation office and the investigation records themselves become the UI of a quiet cosmic-horror adventure.

Base colors are black, scorched brown, old paper, muted brass, and warm gray-white. Purple is restricted to boundary contact, magic, erosion, or an intentionally uncanny Nox reaction.

## 2. Production states

| State | Meaning | Runtime use |
|---|---|---|
| `planned` | Required, no reviewable image yet | prohibited |
| `candidate` | Existing or newly generated candidate; QC incomplete | review builds only |
| `approved` | Visual, technical, identity, and rights QC passed | allowed |
| `rejected` | Failed QC; retained only in source history | prohibited |
| `superseded` | Former approved version replaced by a newer approved asset | prohibited for new work |

Existing images are registered as `existing_candidates`. They are not silently promoted to `approved`.

## 3. Source and rights policy

- Allowed sources: `generated_original`, `commissioned_original`, `user_owned`, and `internal_derived`.
- Every approved asset must have a rights value. Normal project production uses `project_owned`; user-supplied work uses `user_provided` until its usage permission is recorded.
- Do not download or incorporate images with unknown licenses.
- Do not request or imitate a named actor, artist, anime, game, studio style, costume, emblem, published occult symbol, or protected character.
- Search results and third-party images may inform factual references only after their license and role are recorded. They are never silently copied into the project.
- Prompts, model/tool version, generation date, source references, edit history, and reviewer decision are kept under `art_source/prompt_records/`.

## 4. Manifest contract and replacement

The runtime-facing path is always the manifest `path`. Source masters, character references, and prompt records live outside `res://` under `art_source/`.

Replacement procedure:

1. Keep `asset_id`, `type`, `scope`, `scenario_id`, and `entity_id` stable.
2. Create a new master and prompt record; never overwrite the only source or reference.
3. Export to a versioned review filename outside the runtime path.
4. Run visual, identity, crop, alpha, mobile-crop, and rights QC.
5. Set the candidate to `approved` in the manifest.
6. Copy the approved export to the stable manifest `path` and let Godot reimport it.
7. Update presentation-only visual mappings if needed. Do not edit scenario JSON or save data.

## 5. Prompt record format

Each generation or commission iteration records a JSON or Markdown ledger with:

```json
{
  "asset_id": "npc_scn001_mori_neutral",
  "iteration": 3,
  "tool": "image-generation-tool-and-version",
  "model": "model-and-version",
  "generated_at": "2026-08-14T00:00:00+09:00",
  "prompt": "full prompt",
  "negative_prompt": "full negative prompt",
  "seed": "tool-specific seed or null",
  "reference_assets": ["art_source/characters/npcs/scn001/refs/npc_scn001_mori_sheet.png"],
  "source_output": "art_source/characters/npcs/scn001/masters/..._iter03.png",
  "post_process": ["alpha cleanup", "edge decontamination", "resize with Lanczos"],
  "rights": {"source": "generated_original", "license": "project_owned"},
  "qc": {"decision": "candidate", "notes": "..."}
}
```

If a tool cannot expose a seed, store `null`; the character reference and accepted master then become the continuity anchor.

## 6. Shared prompt blocks

### Positive direction block

Append this semantic direction to all generative prompts, translated as required by the tool:

> Quiet cosmic-horror adventure game art in the same world as an old investigation office and archived case files; restrained realism with slight painterly treatment; low saturation; black, scorched brown, aged paper, muted brass, and warm gray-white; controlled detail; believable materials and lived-in traces; stillness before spectacle; original design; no embedded UI or text unless explicitly requested.

### Universal negative block

> no anime gacha style, no cartoon mascot rendering, no cyberpunk, no neon palette, no modern web UI, no bright yellow gold, no pure white, no glossy plastic, no excessive fantasy ornament, no known franchise symbol, no recognizable celebrity, no signature, no watermark, no logo, no baked-in interface, no random letters, no gibberish text, no duplicated limbs or objects, no oversharpening, no low-resolution texture

Purple must be absent unless `prompt_notes` explicitly identify boundary, magic, erosion, or Nox as its narrative source.

## 7. Category templates

Every manifest `prompt_template` resolves to one of the following contracts. The asset-specific subject and story notes come from the inventory.

### `investigator_portrait`

- Use: creation, investigator ledger, growth, equipment, archive, loss, ending archive.
- Prompt skeleton: `[subject age/presentation], [occupation-appropriate contemporary clothing], modern Japanese person photographed as an old case-record portrait, bust or shoulders-up, neutral expression, direct or three-quarter gaze, plain dark studio backdrop, restrained photographic lighting, realistic anatomy, slightly painterly game art` + shared direction.
- Negative additions: `selfie, social-media profile photo, glamour shot, broad smile, cosplay, military uniform unless occupation requires it, full body, busy background, celebrity likeness, childlike anime face`.
- Master: at least 1024x1365, 3:4. Game export: 512x683, opaque.
- Camera: 70–100mm portrait equivalent; eye level; head and shoulders inside a common safe frame.
- Lighting: soft key from upper left, faint warm rim, no colored neon.
- Consistency: each of the 24 templates has a reference crop; future state effects alter the presentation layer, not the person's face.
- Post-process: skin and eye artifact check, clothing edge cleanup, background normalization, 3:4 crop, sRGB PNG.

### `npc_portrait`

- Use: scenario dialogue, half-body staging above the dialogue window.
- Prompt skeleton: `[character sheet identity and exact clothing], waist-up or chest-up, [expression], transparent isolated character, coherent quiet-horror game art, restrained realistic Japanese features, readable silhouette, hands only when composition requires` + shared direction.
- Negative additions: `different person, different haircut, different age, costume redesign, portrait frame, floor shadow, background scene, exaggerated screaming, chibi, mascot proportions`.
- Master/export: 1024x1536, approximately 2:3, transparent PNG.
- Camera: fixed lens, height, crop, body angle, and key light across expressions.
- Consistency: generate `neutral` first; approve a character sheet containing front/3/4, palette swatches, clothes, hair, age cues, and silhouette. All variants reference that sheet and accepted neutral master.
- Post-process: alpha edge decontamination, fringe removal, premultiplied-alpha check, common eye-line and foot/torso anchor.

### `npc_affected`

Same contract as `npc_portrait`, but identity, clothes, age, and pose remain recognizable. The abnormal influence is conveyed by gaze, posture, localized shadow, or subtle boundary artifacts—not body horror by default and not a total redesign.

### `nox_expression`

- Identity lock: fat black cat, purple to gray-purple large eyes, long tail, unnaturally broad smile, intelligence, charm, and nonhuman presence. Preserve current formal Nox identity.
- Prompt skeleton: `the approved Nox character, identical proportions, fur, eyes, tail, scarf/accessories and silhouette, [expression and scene intent], centered dialogue character cutout, transparent background` + shared direction.
- Negative additions: `thin cat, kitten proportions, ordinary pet cat, Cheshire Cat imitation, striped Disney-like grin, humanoid cat, different book or jewelry design, different eye color, old-man caricature, chibi mascot`.
- Master/export: 1024x1536 or larger, transparent. Combat can use a wider source but must share the same on-screen anchor.
- Consistency: a formal Nox sheet plus accepted `nox_normal` is mandatory before generating other expressions. Preserve seed/reference where supported.
- Post-process: compare silhouette overlay against normal; eye distance, ear shape, body width, tail length, grin, book/accessory, and palette must pass.

### `environment_background`

- Use: full-screen investigation and Hub backgrounds.
- Prompt skeleton: `[specific location and story time], empty environment, 16:9 cinematic composition, foreground/midground/depth, evidence of ordinary human use, quiet unease expressed through lighting and spatial rhythm, clean center/lower dialogue safe zone, important motif retained in central mobile crop` + shared direction.
- Negative additions: `people, creature reveal, text, UI, buttons, watermark, fisheye, extreme Dutch angle, clutter covering every surface, clue answer prominently displayed, purple magic unless abnormal variant`.
- Master: preferred 2560x1440, minimum 1920x1080, opaque.
- Camera: human eye level, 28–40mm equivalent; use matching camera and architecture for normal/abnormal pairs.
- PC safe area: avoid essential detail in the left 18%, right 18%, and bottom 30% simultaneously. Mobile safe area: the central 42% width must retain location identity.
- Post-process: perspective and repeated-object QC, luminance separation for warm off-white text, 1600x900/1280x720/430x932 cover-crop previews.

### `evidence_document`

- Use: inspectable photo, letter, memo, ledger, plan, diary, card, transcript, or index.
- Prompt skeleton: `[document/object substrate], isolated evidence photographed or scanned for an investigation archive, physically plausible aging and handling, generous blank writing zones, separate from UI, transparent outside object where practical` + shared direction.
- Negative additions: `random readable text, gibberish Japanese, ornate fantasy scroll, UI frame, gold border, perfect new paper, illegible visual noise`.
- Master/export: 1600x1200 or greater, 4:3, transparency when the evidence is a standalone object.
- Text: keep generated surfaces blank. Render readable Japanese through Godot dynamic text. When fixed handwriting is essential, retain exact text in `assets/evidence/<scenario>/text/<asset_id>.ja.txt` and the editable layered source; never leave AI-generated pseudo-writing.
- Post-process: remove pseudo-text, preserve paper fibers, create a clean alpha edge, confirm legibility at 900px and mobile overlay widths.

### `evidence_object`

Same technical specification as evidence documents, but for a physical trace or close-up. No embedded label. Story conclusions must still require player interpretation or accompanying text.

### `item_icon` and `relic_icon`

- Prompt skeleton: `single [object], isolated orthographic three-quarter museum-catalog object study, readable silhouette on transparent background, worn believable material, subtle neutral rim light` + shared direction.
- Relic additions: `original impossible detail limited to one focal feature; muted brass and, only if boundary-related, a restrained gray-purple accent`.
- Negative additions: `UI frame, rarity badge, pedestal, inventory slot background, multiple objects, hand holding object, text, logo, bright gold, loot-box glow`.
- Master/export: 512x512 transparent; derive 128 and 64 at import/display time.
- Post-process: alpha padding 8–12%, silhouette check at 64px, dark-background and parchment-background checks.

### `magic_icon`

- Prompt skeleton: `fully original boundary-working sigil, precise geometric circles, interrupted boundary lines, asymmetrical internal notation, black gray-white and restrained violet, transparent background, readable at icon scale`.
- Negative additions: `known occult seal, pentagram by default, Chaosium or Call of Cthulhu symbol, runes copied from a franchise, text, UI frame, neon`.
- Master/export: 512x512 transparent. No current SCN_001/002 magic icon is required; the namespace is reserved.

### `status_icon`

- Prompt skeleton: `compact symbolic record mark for [state], original simple silhouette, archival stamp and medical/phenomenological notation hybrid, restrained palette, transparent background`.
- Negative additions: `emoji, modern app icon, glossy badge, text label, red cross trademark-like medical logo, neon`.
- Master/export: 512x512 transparent. State must remain identifiable without color.

### `erosion_overlay`

- Prompt skeleton: `transparent full-screen edge treatment for [erosion tier], center mostly clear, subtle typographic displacement traces and boundary distortion at edges, sparse violet-gray signal, quiet and physically restrained`.
- Negative additions: `opaque fill, center obstruction, blood splatter, jump-scare face, heavy film grain, solid purple fog, text`.
- Master/export: 2560x1440 transparent PNG or shader mask. Produce a 9:16 companion mask only if mobile crop QC cannot preserve the clear center.

### `page_asset`

- Prompt skeleton: `[fragment/complete/corrupted/duplicate/special] torn narrative page, visibly paper rather than crystal, fibers and incomplete ruled or printed structure, original archive notation, isolated transparent object` + shared direction.
- Negative additions: `gem, currency coin, loot crystal, magical scroll, readable random text, UI frame, bright purple glow`.
- Master/export: around 1024x1024 transparent.

### `grimoire_asset`

- Prompt skeleton: `ancient black-to-scorched-brown leather investigation grimoire, muted brass fittings, fully original boundary-circle geometry, [closed/open/layer role], orthographic game composition, isolated transparent object` + shared direction.
- Negative additions: `known mythos symbol, pentagram centerpiece, readable title, skull ornament, bright fantasy tome, gold overload, UI, hands, character`.
- Master: 1536 square for closed; 2048x1536 for open/layers. Transparent.
- Layer contract: `open_blank` receives dynamic Godot content; left/right pages, shadow, and glow mask remain separable. Glow mask contains no color information beyond usable alpha/luminance.

### `scenario_thumbnail`

- Prompt skeleton: `[scenario symbolic location], restrained 16:9 cinematic crop, one clear silhouette/value focal point, no character face required, quiet mystery, no reveal of the truth or ending` + shared direction.
- Negative additions: `spoiler monster, ending scene, title text, UI, collage, card border, bright marketing key art`.
- Export: 640x360 opaque; keep important motif within the central 70%.

### `lost_stamp`

- Prompt skeleton: `aged archival loss-classification stamp for [loss concept], original nonverbal symbol, uneven ink absorption, thin geometry, transparent background, designed to overlay a portrait record`.
- Negative additions: `readable words baked in, gore, skull by default, comedy, modern rubber-stamp mockup background, UI panel`.
- Master/export: 1024 square transparent. The loss label and explorer name are Godot text.

### `ending_illustration`

- Prompt skeleton: `[specific ending aftermath], cinematic environmental storytelling, restrained human presence only if narratively necessary, one memorable symbolic action, text-free, emotionally legible without exposing unrelated routes` + shared direction.
- Negative additions: `title text, result UI, reward icons, generic victory pose, monster trophy, spoiler for other endings, excessive spectacle`.
- Master/export: 2560x1440 preferred, minimum 1920x1080, opaque.

### `ui_icon`

- Prompt skeleton: `small original archival pictogram for [resource/navigation/danger/rarity], thin muted-brass or warm-gray linework, simple interior, transparent background, readable at 24–32px`.
- Negative additions: `text, app icon square, glossy bevel, emoji, bright gold, neon, detailed illustration, baked frame`.
- Master/export: 256x256 transparent. Check monochrome silhouette and 24px rendering.

## 8. QC gates

An asset becomes `approved` only after all applicable gates pass:

1. **Narrative:** correct person, place, time, object, state, and spoiler level.
2. **World:** looks part of the formal UI world's material and color language.
3. **Identity:** character reference overlay confirms face, body, clothing, and anchor continuity.
4. **Technical:** exact dimensions, sRGB, alpha, no fringe, no baked UI, no unwanted text.
5. **Responsive:** PC and mobile crop tests retain identity and text-safe areas.
6. **Accessibility:** icon meaning not color-only; dark and parchment contrast tests pass.
7. **Rights:** source, model/tool or artist, permission, and no-IP-imitation review recorded.
8. **Godot:** import preview has no filtering fringe, unexpected compression, or texture bleed.

## 9. Godot usage rules

- Images contain background, material, object, frame, ornament, or effect only. Godot renders formal Japanese/Latin text, values, labels, choices, and status names.
- Item rarity frames, UI gold/brass frames, and selection treatment are separate common assets; item images never bake them in.
- NPCs are centered above the dialogue window. Multiple characters share consistent baseline, eye line, and non-overlapping stage slots.
- Backgrounds use `expand`/cover behavior with planned focal crop; never stretch 16:9.
- Evidence opens in an overlay. It must be independently zoomable and replaceable.
- Full-screen overlays stay under dialogue/interaction UI and do not block pointer input.
- Asset lookup is presentation-only. Manifest asset IDs may be mapped from scenario entity IDs without altering canonical scenario data.

## 10. Batch size and review cadence

Do not mass-generate. A normal review batch is:

- one character neutral plus its sheet, then at most three expressions;
- two backgrounds from the same location family;
- three evidence items sharing one material treatment;
- one icon family contact sheet followed by individual clean exports.

Approve the anchor before producing dependent variants. Stop a batch if identity, architecture, palette, or text handling drifts.

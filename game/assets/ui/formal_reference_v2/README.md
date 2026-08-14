# Original Rule v2 UI Art Assets — Visual Reference v2

参照: `C:\Users\qcraz\Downloads\ChatGPT Image 2026年8月14日 02_02_49.png`

参照画像を完成画面として貼り付けず、Godotで文字・状態・操作を重ねるための背景と透過UI素材へ分解した試作セット。

## 構成

- `backgrounds/`: 画面mode別の文字なし背景。`*_master_v1.png`が生成原寸、`*_1600x900_v1.png`がruntime候補。
- `source/`: クロマキー除去前の生成アトラス。
- `atlases/`: RGBA透過アトラス。
- `slices/`: Godotへ割り当て可能な個別PNG 74点。
- `ui_asset_manifest.json`: ID、用途、実寸、NinePatch推奨margin。
- `ui_asset_contact_sheet_v1.jpg`: 個別UI素材のレビュー一覧。
- `background_contact_sheet_v1.jpg`: mode別背景のレビュー一覧。

## 画面への割り当て案

| visual mode | 背景 | 主なUI素材 |
|---|---|---|
| Hub | `hub_office_1600x900_v1.png` | `nav_*`, `panel_sidebar_*`, `status_*`, menu/resource icons |
| Scenario list / Archive | `scenario_archive_ledger_1600x900_v1.png` | `section_*`, `note_*`, `panel_archive`, `marker_new` |
| Investigation | シナリオ固有背景を維持 | `panel_dialogue`, `choice_*`, `divider_*`, notification icons |
| skill_any | 現在の探索背景を維持 | `panel_archive`, `choice_*`, skill category icons |
| Boundary | 現在の探索背景を暗転 | `boundary_ring_01`〜`06`, `resource_boundary` |
| Investigator / Growth | `investigator_ledger_1600x900_v1.png` | `section_parchment`, skill icons, `frame_*`, `status_*` |
| Return reward | `investigator_ledger_1600x900_v1.png` | `panel_archive`, page/relic/growth icons, notification emblems |
| Grimoire | `grimoire_altar_1600x900_v1.png` | 最小限の`choice_*`, page resource icons |

## Godot利用方針

- `nine_patch`は`NinePatchRect`またはTexture StyleBoxへ割り当てる。
- 文字、数値、正式能力名、クリック領域はGodot側に残す。
- normal/hover/selectedをTexture StyleBoxとしてThemeへ集約する。
- mobileでは背景を中央cropし、UI素材を同じ比率で縮小せず再配置する。
- アトラス内の図案は装飾であり、ゲームデータIDとして扱わない。

## 注意

- 現時点はレビュー用アセット。既存Theme・画面への本組み込みは未実施。
- Runtime、save、schema、scenario、growth、page economyは変更していない。
- 生成にはbuilt-in image generationを使用し、透過素材はクロマキー除去後に目視確認した。

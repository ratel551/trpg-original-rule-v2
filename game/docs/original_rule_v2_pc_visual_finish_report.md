# Original Rule v2 PC Visual Finish Report

更新日: 2026-08-15  
対象: PC 1600x900のみ

## 結果

指定されたHub、Investigator、Growth、Boundary、Return Rewardの正式ビジュアル仕上げを実施した。

- canonical schema変更なし
- save format変更なし
- scenario本文変更なし
- reward / page economy / relic logic変更なし
- Mobile layout変更なし
- commitなし

## Before / After

| Screen | Before | After | 主な差分 |
|---|---|---|---|
| Hub | [Before](screenshots/ui_asset_implementation_review_2026-08-15/pc/05_nox_hub_1600x900.png) | [After](screenshots/pc_visual_finish_2026-08-15/after/01_hub_1600x900.png) | 左285→250px、右335→305px、列間24→16px。装飾alphaを0.72へ抑え、Noxを430x500→455x510へ拡大。情報量は維持。 |
| Investigator | [Before](screenshots/ui_asset_implementation_review_2026-08-15/pc/13_investigator_relic_1600x900.png) | [After](screenshots/pc_visual_finish_2026-08-15/after/02_investigator_1600x900.png) | 左・中央紙面へ薄いparchment washを追加。PC専用の強いink色と1px outlineを適用。能力・現在値・技能Lvを同一行へ固定。 |
| Growth | [Before](screenshots/original_rule_v2_formal_visual/checkpoint_06/pc/growth_1600x900.png) | [After](screenshots/pc_visual_finish_2026-08-15/after/05_growth_1600x900.png) | 未使用成長点、使用技能、Lv遷移、必要点、成功率補正を紙面上で判読可能にした。成長ボタンの折返しを解消。 |
| Boundary | [Before](screenshots/ui_asset_implementation_review_2026-08-15/pc/11_boundary_check_1600x900.png) | [After](screenshots/pc_visual_finish_2026-08-15/after/03_boundary_1600x900.png) | 灰色矩形と外周panelを撤去。透過正式asset `boundary_ring_01`、閾値円弧、光点、観測点、結果文字だけへ整理。 |
| Return Reward | [Before](screenshots/ui_asset_implementation_review_2026-08-15/pc/12_ending_reward_1600x900.png) | [After](screenshots/pc_visual_finish_2026-08-15/after/04_return_reward_1600x900.png) | 既存result payloadから5行の報酬台帳を構成。成長点、頁片、完成頁、遺物、特別報酬を常時表示し、0報酬時も行を維持。 |

## Investigator / Growth

- PCの画面見出しは暗い背景用のwarm off-whiteを維持した。
- 左・中央ページだけへ `PARCHMENT_WASH` を敷き、背景画像の罫線・紙質は残した。
- 紙面文字は `PARCHMENT_INK_STRONG` へ統一した。
- PCでは能力値、現在値、技能Lvをラベルから離さず同一行にした。
- GrowthのボタンはPCで160pxを確保し、番号と「成長」が1行に収まる。
- Mobile用の従来分岐と配置は変更していない。

## Return Reward

表示する固定行:

1. `GROWTH POINTS / 成長点`
2. `PAGE FRAGMENTS / 頁片`
3. `COMPLETED PAGES / 完成頁`
4. `RELIC / 遺物`
5. `SPECIAL REWARD / 特別報酬`

表示値はすべて既存の `ending_reward`、`relic_reward`、`ending_effect_events`、`ending.metadata.special_reward` から取得する。報酬計算、付与順、重複防止、頁変換処理は変更していない。

SCN_002 `end_release` の撮影結果:

- Growth Points: +5
- Page Fragments: +6（0 → 6）
- Completed Pages: +0（0 → 0）
- Relic: 欠番の索引片［R］
- Special Reward: 境界知識 +1

## Boundary Check

- `StyleBoxEmpty` により矩形panelを完全撤去した。
- 透過PNG `boundary_ring_01.png` を `TextureRect` として使用した。
- 共鳴 / 接続 / 断絶 / 侵食は同じ円環・閾値・観測点・結果文字の構造を共有する。
- 結果差は色、中心光、断裂線、侵食亀裂、共鳴粒子だけで表現する。
- RNG、成功率、結果分類、演出時間は変更していない。

## Validation

- Screenshot: 5 / 5 successful
- Resolution: 全5枚 1600x900
- UI Polish 2: 48 assertions / 0 failures
- Boundary presentation: 35 assertions / 0 failures
- UI phase 1 regression: 292 assertions / 0 failures
- Original Investigation UI: 24 assertions / 0 failures
- Page economy: 52 assertions / 0 failures
- Relic v2: 19 assertions / 0 failures
- SCN_001 v2: 234 assertions / 0 failures
- SCN_002 v2: 121 assertions / 0 failures
- 合計: 825 assertions / 0 failures

## 変更ファイル

- `scripts/ui/theme/palette.gd`
- `scripts/ui/theme/formal_ui_assets.gd`
- `scripts/ui/screens/original_hub_screen.gd`
- `scripts/ui/screens/original_investigator_record_screen.gd`
- `scripts/ui/components/original_growth_panel.gd`
- `scripts/ui/components/original_return_reward_panel.gd`
- `scripts/ui/components/boundary_ring_check_panel.gd`
- `tests/ui_polish2_test_runner.gd`
- `tests/boundary_ring_presentation_test_runner.gd`
- `tests/capture_pc_visual_finish.gd`

## 残課題

- Investigator / Growthの「拠点へ戻る」は900px下端付近にあり、初期表示ではスクロール可能であることが弱い。機能は残っているが、次回PC操作導線polishで上部戻る導線を検討する。
- 正式境界円環assetは元画像が約143px四方のため、1600x900表示では輪郭がわずかに柔らかい。将来は同意匠の512px以上の透過masterへ差し替えると改善する。
- Return Rewardのspecial rewardは既存resultに含まれる情報だけを表示する。将来シナリオで固有名称を出したい場合もschema拡張ではなく、既存任意metadata `special_reward` の利用を優先する。

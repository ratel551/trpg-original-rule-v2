# Original Rule v2 Vertical Slice Polish 1 完了報告

実施日: 2026-08-13

## 結論

SCN_001 v2を最初から帰還後までWindows development版でマウス完走し、成長と頁片の次回導線まで実装・確認した。P0/P1/P2は完了。SCN_002/003のv2化、新規シナリオ、canonical schema v2 freeze、commitは行っていない。

## P0

- 三階廊下の侵食+2をgenericな`once_per_session` / `effect_once_key`で一度だけ発火させるようにした。`applied_once_effects`をsessionへ保持するため、再訪・複数往復・save/load後の再訪では再加算されず、新規sessionでは再び初回だけ発火する。
- 侵食変化を小型の半透明overlayで通知する。増減値、現在値/100、帯域名、世界側effectである旨を表示し、通常modalは使用しない。
- 帰還後の探索者記録に技能成長UIを追加した。直前に完了したscenarioの使用技能だけを候補として保持し、現在Lv、次Lv、必要点、成功率補正+8%を表示する。成長直後に保存し、点数不足とLv5は無効化する。
- 頁片/頁の常設表示、10片→1頁の説明、自動変換時の短い復元演出、`新しい頁を開く`導線を追加した。0頁時は無効と必要条件を表示し、`DEV_TEST_V2`は抽選対象外。
- 手動完走で発見したSCN_001の進行不能を修正した。管理人・鍵・隣人の全判定が断絶でも、隣人から書面と非常解錠具を受け取り304号室へ進める。
- v1/v2両セーブ共存時、現在のv1スロットがv2に隠れる競合を修正した。セーブ形式は統合せず独立を維持する。

## P1

- 12職業すべてにdata-drivenな`recommended_abilities`、`recommended_occupation_skill_allocations`、`recommended_free_skill_allocations`を追加した。
- 職業選択後の`おすすめ配分`で有効な配分を一括適用し、その後も戻って手動編集できる。
- 成功率の根拠はruntime modifier payloadをそのまま表示する。能力、技能Lv、基礎、難度等の内訳と最終成功率をhover/tapで確認できる。
- `skill_any`は選択前に各候補の技能名、Lv、成功率を表示し、実際に選んで振った技能だけを成長対象へ登録する。
- 通常判定の大きな灰色modalを撤去し、結果を探索画面内へ連続表示する。

## P2

- 接続/断絶は0.58秒、critical marginは0.68秒、共鳴0.96秒、侵食0.92秒を基準にした。
- 共鳴は三重円環、中心への粒子収束、専用文言/SE hook、薄紫の余韻を追加した。
- 侵食は歪んだ円環、異常粒子、細い亀裂、低音/ノイズSE hookを追加した。判定由来とscene effect由来は通知文で区別する。
- 主要地点は既存background ID切替構造で、管理人室・三階廊下・304号室・305号室を個別指定できることを確認した。外部素材は追加していない。

## QA

Godot 22 suite、合計 **4,710 assertions / 0 failures**。着手前4,558件を維持し、SCN_001進行不能の追加回帰18件を含め152件増加した。

| suite | assertions |
|---|---:|
| rules v2 | 214 |
| investigator v2 | 734 |
| save v2 | 154 |
| scenario v2 validator/runtime/repository | 227 |
| SCN_001 v2 | 234 |
| v2 UI / boundary / economy / draw / vertical slice / loss / final QA | 244 |
| legacy core / investigator / UI | 821 |
| SCN_001/002/003 v1 | 1,948 |
| Polish 1専用 | 134 |

Python v2 importer testは別枠で **13 assertions / 0 failures**。

canonical v1 SHA-256は維持した。

- schema: `01A77EC749C817D2BC0D4089158DC1128D8B6B4E73572B17EBF280349F5900FD`
- SCN_001: `146EB4D5A67D8DD744CE9EA38D7AA33E0109BE95AE1F4D3B8443EB58C17C474C`
- SCN_002: `71CEFBDD026A95325D05F30A3C80EAF3246F9EC3CF7BC8B9B68070F56F7CA6BD`
- SCN_003: `975822D25EDB6254ABB6981554D6C9B712A50AB6817462B0BE399FF39A2AA86F`

## Windows手動プレイ

Windows development版で、主人公`Polish2`、探索者`Mio2`、記者のおすすめ配分を使用し、SCN_001を開始から`end_release`までマウスだけで完走した。

- 探索者作成: Before 約27配分操作/約4分30秒。After 7クリック、約25～35秒。1分以内の目標を達成した。
- 通常判定: Before 大型modalを閉じる操作が必要。After 約0.58秒で自動的に本文へ戻り、操作停止なし。
- 共鳴/侵食: 約0.96秒/0.92秒。通常判定より明確に長いが1秒以内で、特別感とテンポを両立した。
- 三階廊下: 初回だけ侵食+2。再訪しても同effectは再発火しないことを画面とsession記録で確認した。
- 成長: 帰還時4点。使用済みの医療だけをLv0→Lv1へ成長させ、4→3点、即時保存を確認した。
- 頁片: `4 / 10`、頁0、変換説明、0頁時の無効な`新しい頁を開く`を確認した。報酬量は到達endingに依存する。
- 成長候補: 説得、観察、調査、聴取、直感、工作、医療。SCN_001中に実際に使用した技能だけだった。

手動プレイ中のv2 development saveはテスト用主人公/探索者で更新した。v1セーブ形式とv1シナリオデータは変更していない。

## スクリーンショット

- [おすすめ配分後の確認](screenshots/original_rule_v2_polish1/round2_recommended_review.png)
- [成功率内訳付き判定UI](screenshots/original_rule_v2_polish1/round2_climax.png)
- [skill_any候補](screenshots/original_rule_v2_polish1/round2_neighbor_skill_popup.png)
- [エンディング報酬](screenshots/original_rule_v2_polish1/round2_ending_result.png)
- [帰還後の頁片UI](screenshots/original_rule_v2_polish1/round2_hub_after_return2.png)
- [成長前](screenshots/original_rule_v2_polish1/round2_growth_before_final.png)
- [医療Lv0→Lv1、4→3点](screenshots/original_rule_v2_polish1/round2_growth_after_final2.png)

## Windows development build

- 出力: `game/builds/TRPG_Polish1.exe`
- size: 170,736,248 bytes
- SHA-256: `F0C15474F8EE185F9E46B73F09A688C6C1AD5E36E657A6A23833F24FEBC34E28`
- 起動確認: window title `TRPG (DEBUG)`、応答あり

既存`TRPG.exe`が別プロセスで使用中だったため上書きせず、レビュー用別名へ安全に出力した。

## 主な変更ファイル

- `data/config/scenario_v2.schema.json`
- `data/rules/v2/occupations.json`
- `data/scenarios_v2/SCN_001.json`
- `scripts/core/original_game_flow.gd`
- `scripts/rules/v2/original_growth_core.gd`
- `scripts/rules/v2/original_investigator_draft.gd`
- `scripts/rules/v2/original_investigator_factory.gd`
- `scripts/rules/v2/original_occupation_catalog.gd`
- `scripts/rules/v2/original_skill_check_selection.gd`
- `scripts/save/v2/save_v2_loader.gd`
- `scripts/scenario/original_scenario_runtime.gd`
- `scripts/scenario/original_scenario_session.gd`
- `scripts/scenario/scenario_v2_effect_executor.gd`
- `scripts/scenario/scenario_v2_validator.gd`
- `scripts/ui/app_controller.gd`
- `scripts/ui/components/boundary_ring_check_panel.gd`
- `scripts/ui/components/original_feedback_overlay.gd`
- `scripts/ui/components/original_growth_panel.gd`
- `scripts/ui/components/original_page_panel.gd`
- `tests/scn001_v2_test_runner.gd`
- `tests/original_vertical_slice_polish1_test_runner.gd`

## 残課題

- SCN_001全ロケーションの固有背景、NPC立ち絵、収録音声、最終BGM/SE素材は制作仕上げとして残る。
- scenario drawは入口とdata filteringまで。正式な複数v2シナリオを抽選対象へ入れるのはSCN_002以降のv2化承認後。
- canonical schema v2はdraftのまま。freezeは行っていない。
- Windows release Exportと配布署名は今回のdevelopmentレビュー範囲外。

commitは作成していない。

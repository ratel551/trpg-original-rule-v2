# Original Rule v2 Vertical Slice 完了報告

実施日: 2026-08-13  
対象: Checkpoint D〜L  
状態: 実装・総合QA・Windows development Export完了  
commit: 未実施  
canonical scenario schema 2.0: draft・未凍結

## 最終結果

次の縦切りを実際のゲーム画面とsave v2へ接続した。

`新規ゲーム → 主人公登録 → Noxプロローグ → v2探索者作成 → 拠点 → SCN_001 v2 → 新判定 → ending → 成長／頁片 → 生還またはロスト → 拠点 → save/load`

- Godotテスト: 21 suites、4,558 assertions、失敗0
- Checkpoint D〜L追加分: 10 suites、473 assertions、失敗0
- Python importerテスト: 13 assertions、失敗0
- v2 JSON検証: `DEV_TEST_V2.json`、`SCN_001.json`とも成功
- PC／mobileスクリーンショット: 8枚生成・目視確認済み
- Godot通常起動: 成功
- Windows development Export: 成功
- Export EXE起動: 5秒継続稼働を確認
- 既存テストの削除: なし
- commit: なし

## Checkpoint結果

| Checkpoint | 結果 | 実装概要 | 専用assertions |
|---|---:|---|---:|
| D | 成功 | v2 importer、schema major明示repository、`v1:SCN_001`／`v2:SCN_001`分離 | 13 |
| E | 成功 | SCN_001を手動でv2再設計、10 scenes／6 endings、全経路検証 | 216 |
| F | 成功 | 7段階のv2探索者作成UI、主人公と探索者を分離 | 24 |
| G | 成功 | v2探索UI、生命力／集中力／侵食、成功見込み表示 | 24 |
| H | 成功 | ダイス非依存の境界円環判定、normal／fast／skip | 32 |
| I | 成功 | 頁片／頁economy、ending報酬ledger、二重付与防止 | 52 |
| J | 成功 | data-driven最小scenario draw、重複補償、候補不足保護 | 39 |
| K | 成功 | 新規ゲームから拠点帰還までの実プレイ縦切り | 47 |
| L | 成功 | 全回帰、PC/mobile目視、ending直前reload、Export・起動確認 | 26 |

Python importerの13 assertionsは上表とGodot総数に含めず、別系統として記録した。

## Checkpoint D: importer / repository

- `data/scenarios_v2/`を正式なv2検索先として接続した。
- repository APIはschema majorを必須の識別軸として扱う。
- `scenario_id`だけでv1/v2を曖昧取得しない。
- 正式一覧では`development_only: true`を除外する。
- 現在の正式v2は`SCN_001.json`のみ。`DEV_TEST_V2.json`は抽選・正式一覧の対象外である。

主なファイル:

- `scripts/scenario/scenario_repository.gd`
- `tools/import_scenarios_v2.py`
- `tools/validate_scenarios_v2.py`
- `tools/test_import_scenarios_v2.py`
- `tests/scenario_v2_repository_test_runner.gd`

## Checkpoint E: SCN_001 v2

`空室の灯`の人物、場所、日常侵食、主要な手掛かり、10 scenes、6 endingsを維持しながら、旧数値を単純置換せずOriginal Rule用に手動再設計した。

### v1との主な違い

| v1概念 | v2実装 |
|---|---|
| HP | 生命力（Vitality）と負傷status |
| SAN | 怪異ごとに再評価した侵食（Erosion） |
| MP | 集中力（Focus） |
| Idea／POW等 | 体躯・機敏・感覚・知性・意志・対人＋技能 |
| d100結果語彙 | 共鳴／接続／断絶／侵食 |
| 旧技能成長 | 実使用技能の記録＋growth points |
| `skill_any` | 候補からプレイヤーが1技能を選び、その技能だけを使用記録 |
| `e_linger` | 永続status `echo_of_empty_room`＋侵食 |
| HP-1 | 台所事故を生命力-1＋一時的軽傷へ再設計 |
| ending報酬 | growth points＋分類別page fragments |

### ending報酬

| Ending | 分類 | 頁片 |
|---|---|---:|
| `end_release` | 完全解決 | 4 |
| `end_partial` | 通常生還 | 2 |
| `end_survive` | 通常生還 | 2 |
| `end_flee` | 通常生還 | 2 |
| `end_linger` | 特殊 | 3 |
| `end_vanish` | ロスト | 1 |

全10 scenes到達、全6 endings到達、必須手掛かりの複数経路、侵食、生命力、status、growth、skill_any、ロスト、頁片hook、途中再開を固定RNGで検証した。

主なファイル:

- `data/scenarios_v2/SCN_001.json`
- `tests/scn001_v2_test_runner.gd`

## Checkpoint F: v2探索者作成UI

実装フロー:

1. 基本情報
2. 職業
3. 能力配分
4. 職業技能
5. 自由技能
6. 最終確認
7. 作成

能力は全6種を3から開始し、12点を配分して合計30、上限8。職業技能10点と自由技能5点を別管理し、全点消費まで確定できない。技能には関連能力を併記する。主人公名は事件を送り出す主体、探索者名は事件へ入る別人物としてUI・データ双方で分離した。

主なファイル:

- `scripts/ui/screens/original_investigator_creation_screen.gd`
- `tests/original_investigator_creation_ui_test_runner.gd`

## Checkpoint G: v2探索UI

- v2では生命力、集中力、侵食を表示する。
- 境界知識は必要な文脈だけで表示できる構造にした。
- v2シナリオ中にHP／SAN／MPは表示しない。
- v1シナリオの既存表示は維持する。
- 判定選択肢は詳細表示の成功率と、没入表示の言語評価を切替可能にした。
- SCN固有IDをUIへハードコードせず、presenterがscenario/runtimeデータから組み立てる。

主なファイル:

- `scripts/ui/presenters/original_investigation_presenter.gd`
- `scripts/ui/screens/nox_investigation_screen.gd`
- `scripts/ui/components/choice_list_panel.gd`
- `scripts/ui/components/nox_status_summary.gd`
- `tests/original_investigation_ui_test_runner.gd`

## Checkpoint H: 境界円環判定UI

判定ロジックと演出を分離した。演出はruntimeが確定済みの`random_value`と結果を受け取るだけで、RNGや成功可否を変更しない。

- 通常演出: 約0.58秒
- 臨界演出: 約0.68秒
- 共鳴: 約0.96秒
- 侵食: 約0.72秒
- presentation mode: `normal`／`fast`／`skip`
- threshold ±3では臨界停止を表示
- 結果表記: 共鳴／接続／断絶／侵食

主なファイル:

- `scripts/ui/components/boundary_ring_check_panel.gd`
- `tests/boundary_ring_presentation_test_runner.gd`

## Checkpoint I: 頁片／頁economy

- 主人公資産として`page_fragments`と`pages`を保持する。
- 10頁片を自動で1頁へ変換する。
- ending報酬は`ScenarioEndingRewardService`だけを通す。
- reward ledger keyは`v2:<scenario_id>:<ending_id>`。
- 同一endingの再適用、途中再開、終了直前reloadで二重付与しない。
- ロスト報酬も一度だけ付与する。
- v1シナリオへ遡及付与しない。

主なファイル:

- `scripts/save/v2/page_economy_service.gd`
- `scripts/scenario/scenario_ending_reward_service.gd`
- `scripts/scenario/original_scenario_runtime.gd`
- `tests/page_economy_test_runner.gd`

## Checkpoint J: 最小scenario draw

- 1頁を消費して1回抽選するdata-driven serviceを実装した。
- 仮率はN 50／R 25／SR 14／SSR 8／EX 3。
- 重複補償はN 2／R 3／SR 5／SSR 8／EX 12頁片。
- 率と補償値はrule configから変更できる。
- `DEV_TEST_V2`、未制作scenario、v1 scenarioは候補外。
- 候補なし、頁不足、正式候補不足を安全な失敗結果として返す。
- receipt IDにより同一抽選の重複処理を防ぐ。

現時点の正式候補は既に初期解放されるSCN_001だけなので、実プレイ上は候補不足表示になる。架空scenarioは追加していない。

主なファイル:

- `data/rules/original_rule_system_v1.json`
- `data/rules/v2/scenario_draw_pool.json`
- `scripts/scenario/scenario_draw_service.gd`
- `scripts/ui/components/scenario_draw_panel.gd`
- `tests/scenario_draw_test_runner.gd`

## Checkpoint K: 新ゲーム縦切り

`OriginalGameFlow`をv1フローと分離して追加し、タイトルの「はじめから」をOriginal Ruleへ接続した。主人公、探索者registry、プロローグ、正式v2一覧、runtime、ending、archive、拠点帰還をsave v2の同じ状態遷移として統合した。

- 生還: 同じ探索者をactiveのまま維持
- ロスト: snapshotをarchiveへ移し、active investigatorをnull化
- 完了session: active sessionを閉じ、scenario historyへ`v2:SCN_001`として記録
- 解決済みchoice/check: 再選択・再抽選不可
- 主人公と探索者: 名前・責務・保存場所を分離

主なファイル:

- `scripts/core/original_game_flow.gd`
- `scripts/core/app_state.gd`
- `scripts/ui/app_controller.gd`
- `scripts/ui/screens/nox_prologue_screen.gd`
- `tests/original_vertical_slice_test_runner.gd`
- `tests/original_vertical_slice_loss_test_runner.gd`

## Checkpoint L: 総合QA

確認項目:

- 新規v2 playthrough
- SCN_001全6 endings
- 生還／ロスト／archive
- growth／erosion／downed
- skill_anyと実使用技能記録
- 頁片付与／10頁片から1頁への変換
- scenario draw／重複補償／候補不足
- save／load／途中再開
- ending直前reload
- ending報酬の冪等性
- 新探索者作成
- PC UI／430×932 mobile UI
- 通常起動
- Windows Export／起動

終了直前QAでは`scene_climax`のACTIVE saveを新しいflowから読み直し、解決済みcheck/choice件数を保持したまま`end_release`へ到達した。4頁片付与後に再度ゲームを読み込み、同ending報酬を直接再適用しても残高4のままであることを確認した。

主なファイル:

- `tests/original_vertical_slice_final_qa_test_runner.gd`
- `tests/capture_original_rule_v2_vertical_slice.gd`

## テスト内訳

| Suite | Assertions |
|---|---:|
| rules v2 | 214 |
| investigator v2 | 734 |
| save v2 | 154 |
| scenario schema v2 | 42 |
| original runtime | 172 |
| v2 repository | 13 |
| SCN_001 v2 | 216 |
| v2 creation UI | 24 |
| v2 investigation UI | 24 |
| boundary ring | 32 |
| page economy | 52 |
| scenario draw | 39 |
| vertical slice survival | 41 |
| vertical slice loss | 6 |
| vertical slice final QA | 26 |
| legacy rule core | 135 |
| legacy investigator | 394 |
| general UI | 292 |
| SCN_001 v1 | 327 |
| SCN_002 v1 | 516 |
| SCN_003 v1 | 1,105 |
| **合計** | **4,558** |

Checkpoint開始時の4,085 assertionsをすべて維持し、473 assertionsを追加した。加えてPython importer 13 assertionsが成功した。

## v1 regression

| 対象 | SHA-256 |
|---|---|
| `data/config/scenario.schema.json` | `01A77EC749C817D2BC0D4089158DC1128D8B6B4E73572B17EBF280349F5900FD` |
| `data/scenarios/SCN_001.json` | `146EB4D5A67D8DD744CE9EA38D7AA33E0109BE95AE1F4D3B8443EB58C17C474C` |
| `data/scenarios/SCN_002.json` | `71CEFBDD026A95325D05F30A3C80EAF3246F9EC3CF7BC8B9B68070F56F7CA6BD` |
| `data/scenarios/SCN_003.json` | `975822D25EDB6254ABB6981554D6C9B712A50AB6817462B0BE399FF39A2AA86F` |

凍結済みcanonical schema v1の指定SHAは一致した。SCN_001〜003 v1もCheckpoint前に記録したSHAから変化していない。v1用repository、表示、判定、save、全3シナリオの回帰は成功した。

## PC / mobile screenshots

保存先: `docs/screenshots/original_rule_v2_vertical_slice/`

- `pc_investigator_creation_1600x900.png`
- `mobile_investigator_creation_430x932.png`
- `pc_nox_hub_1600x900.png`
- `mobile_nox_hub_430x932.png`
- `pc_investigation_1600x900.png`
- `mobile_investigation_430x932.png`
- `pc_boundary_ring_1600x900.png`
- `mobile_boundary_ring_430x932.png`

目視結果:

- PCでは背景を主役にし、罫線と文字を最小限に重ねる既存方針を維持した。
- mobileではステータス、本文、選択肢を縦へ再構成し、430×932で欠落なく操作可能。
- v2探索中に旧HP／SAN／MPは表示されない。
- 境界円環はPC・mobileとも中央で結果と観測値を読める。
- 管理画面風の大きなカードやダイスUIは追加していない。

## Windows development Export

- Godot: 4.6.3 stable
- Preset: `Windows Desktop`
- 出力: `builds/TRPG.exe`
- サイズ: 170,694,960 bytes
- SHA-256: `FD848ABF6F78E35BD3B7789EE37D328F314F82B05FE66B7E55ED67C55AD2B48F`
- Export: exit code 0
- 起動確認: 起動5秒後もプロセス稼働、確認後に検証プロセスを終了

## 未解決事項・今回意図的に行っていないこと

- canonical scenario schema 2.0はdraftのまま。freezeしていない。
- 正式v2はSCN_001のみ。SCN_002／003はv2化していない。
- scenario drawはserviceと最小UIまで。本格演出は未実装。
- 候補がSCN_001だけのため、初期解放後の実抽選は安全な候補不足になる。
- 100シナリオ量産、最終シナリオ、魔術・装備の大量追加、フル音声、最終背景、Steam統合は未着手。
- `return_to_hub()`は完了runtimeを終了画面receiptとしてメモリに残し、次のscenario開始またはreloadで置換する。保存上のACTIVE sessionは終了時点で空になるため、再開や二重報酬は発生しない。

## 次工程の推奨

1. この縦切りを手動で1周し、探索者作成の説明量、成功見込み表示、判定テンポをプレイヤー目線で調整する。
2. SCN_001 v2の本文・会話・演出密度をプレイテスト結果から調整する。ただしrule/schema変更とは分離する。
3. schema 2.0 freeze前に、SCN_002 v2の設計だけで既存effect/conditionの不足を洗い出す。
4. 最小drawの候補不足UXを確定してから、正式な次シナリオを追加する。

以上でCheckpoint D〜Lを完了し、指定どおりcommitせず停止する。

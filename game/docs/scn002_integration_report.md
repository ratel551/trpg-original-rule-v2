# SCN_002「蒐集家の家」統合報告

検証日: 2026-07-27  
Godot: 4.6.3 stable / Windows / OpenGL Compatibility

## 結果

`シナリオ/03_完成/SCN_002_蒐集家の家/`の正式原本14ファイルを変更せず、
frozen canonical schema v1 (`1.0`)へimportした。取込先は
`game/data/scenarios/SCN_002.json`。

- 原本`scenario.json` SHA-256:
  `2B69762EA0C01A38FB9414A9254421632653C6023421B95E948C30D29FB4C649`
- 取込後JSON SHA-256:
  `71CEFBDD026A95325D05F30A3C80EAF3246F9EC3CF7BC8B9B68070F56F7CA6BD`
- `02_制作中/SCN_002_蒐集家の家/`: 存在しない
- schema変更: なし
- save format／migration変更: なし
- SCN_001／DEV_TEST_001変更: なし

取込時の差は任意defaultの補完66件だけで、本文・ID・配列件数・既存値の変更や
削除はない。補完は`pre_check_ids: []` 49件と
`return_to_previous_scene: false` 17件。

## canonical照合

| 対象 | 件数 |
|---|---:|
| scene | 13 |
| authored choice | 49 |
| check | 21 |
| location | 9 |
| NPC | 4 |
| required clue | 5 |
| ending | 7 |
| status | 2 |
| Nox affinity変動箇所 | 3 |

21判定は技能系14、SAN 4、派生値3。全判定に
critical／special／success／failure／fumbleの固定D100結果枝がある。
SANと派生値は成長対象外。必須手掛かりの取得経路数は原本どおり
3／3／4／5／2で、複数失敗・低技能でも進行不能にならない。

## ランタイム評価

SCN_002固有ID、タイトル、NPC、item、endingをコードへ埋め込んでいない。
統合中に見つかった既存基盤の解釈差だけを汎用修正した。

- `revisit_policy: always`のsceneへ再訪しても、完了済みenter checkを再実行しない。
- 単一actionに複数候補がある`skill_any/player_select`では技能選択UIを表示し、
  選ばれた技能をランナーへ渡す。候補外技能は副作用前に拒否する。
- canonical仕様どおり候補ごとにactionがある場合は既存actionをそのまま使う。
- 任意退去は確認後だけ確定し、生成choiceの`enabled`省略を正常に扱う。
- location／NPCのraw IDではなく表示名を出す。
- Nox affinityの数値は通常UIへ直接表示しない。

## 全エンディング

全経路を原本`s_intro`から実ランナーで開始し、終了処理、アカウント記録、
挑戦済み処理まで実行した。

| ending_id | 分類 | 主な到達条件・取得物 | 結果／永続影響 | Nox |
|---|---|---|---|---:|
| `e_release` | 完全解決 | 5 clue／5 flag、`s_index_room_k2` | 生還、称号「家族を数える者」 | 0 |
| `e_seal` | 部分解決 | room rule＋classification key | 生還 | 0 |
| `e_escape` | 生還・退去 | foyer明示退去または共通任意退去 | 生還、シナリオCOMPLETED | 0 |
| `e_rescue` | 生還・救出 | guestroom check、assistant rescued | 生還、称号「同行者」 | +1 |
| `e_profit` | 失敗・利益 | 空目録を持ち帰る、item取得 | 生還、称号「空欄の値付け人」 | -1 |
| `e_curator` | 特殊 | classification key | 生還、`keeper_of_blank_index`とmetadata、称号 | 0 |
| `e_cataloged` | 収蔵・ロスト | 二段階警告後に自発確定 | LOST、historical investigator、称号「百二十八番」 | 0 |

全endingで`completed_scenarios`、`discovered_endings`、
`attempted_scenarios`を記録し、同じ探索者の再挑戦を禁止する。
一時データとLOST時の状態遷移も正常。

## Nox affinity

基準値7から次を実行した。

- 澪の記録復元: 8（+1）
- 瀬野救出優先: 8（+1）
- 空目録／報酬優先: 6（-1）

各変動は一度だけ適用され、中断再開やscene再表示で再加算されない。
理由文はchoice eventへ残り、ending前のautosaveにも`PlayerAccount`の累積値を保持する。
SCN_001由来の既存値を上書きしない。

## SAN・HP・MP・中断再開

- 慎重な完全解決相当の経路でSAN減少1〜4を確認。
- 追跡失敗を含む経路でも追加損失は原本の0／1D3範囲で、最大ケースは6。
- 同一SAN checkは中断再開・再訪後も再実行しない。
- HP／SAN／MP効果を二重適用しない。MP非消費経路では最大値を維持する。
- 調査初期、手掛かり取得後、終局直前の3点でsave／reloadし、scene、flag、
  clue、item、status、roll、choice、scene履歴、event log、各能力値、
  Nox affinity、revisionが完全一致した。

データ構造とsave envelopeは既存形式のままなので、新migrationは不要。

## 経路探索・テスト

| 検証 | 結果 |
|---|---|
| strict Draft 2020-12 schema（原本／取込後） | OK／OK |
| Python参照・enum検証（原本／取込後） | OK／OK |
| runtime repository validation | error 0 |
| 状態付き経路探索 | scene 13/13、ending 7/7 |
| unreachable／unreferenced／dead end | 0／0／0 |
| missing reference／validation error | 0／0 |
| 基盤test | 128 assertions、0 failures |
| SCN_001回帰 | 324 assertions、0 failures |
| SCN_002統合test | 516 assertions、0 failures |
| 合計 | **968 assertions、0 failures** |

状態探索は深さ24、250,000状態。scene loopの再訪状態が多いため状態上限には達したが、
深さ打切り0の時点で全scene／endingを検出した。加えて全7 endingを独立した
実ランナー経路で最後まで実行している。

## UI・実機確認

シナリオ一覧でSCN_001とSCN_002を同時表示し、
詳細、長文scroll、49 authored choices、無効理由、clue／item／NPC／location表示、
event log、二重click防止、任意退去確認、生還、LOSTを確認した。
480×800の狭幅ではvisual cardが縦並びになり、全体scrollで操作を継続できる。

証跡は`docs/screenshots/scn002/`に保存した。

| 画面 | ファイル |
|---|---|
| シナリオ一覧 | `scenario_list.png` |
| SCN_002詳細 | `scenario_detail.png` |
| 調査画面 | `investigation.png` |
| 480×800狭幅 | `narrow_investigation.png` |
| skill_any技能選択 | `skill_selection.png` |
| 判定結果 | `check_result.png` |
| 手掛かり／所持品 | `clues_and_items.png` |
| 任意退去確認 | `voluntary_exit_confirmation.png` |
| 生還ending | `survival_ending.png` |
| LOST ending | `lost_ending.png` |

## 実行・Export

Godot editor初期化、通常起動、SCN_002の生還・LOST・Nox ±1・中断再開を確認した。
Windows release exportと生成済み`TRPG.exe`のheadless起動はいずれもexit 0。

- EXE: `game/builds/TRPG.exe`
- size: 104,813,072 bytes
- SHA-256:
  `E2D1CBB59521D5CC28434C96F254C830577088542BEC26E32D01E657F33FE918`
- export日時: 2026-07-27 12:56 JST

## 実行コマンド

```powershell
python game/tools/import_scenarios.py `
  --source-root "シナリオ/03_完成" `
  --output-dir "game/data/scenarios" `
  --scenario-id SCN_002
python game/tools/validate_scenarios.py `
  "シナリオ/03_完成/SCN_002_蒐集家の家/scenario.json"
python game/tools/validate_scenarios.py game/data/scenarios/SCN_002.json
python game/tools/explore_scenario.py game/data/scenarios/SCN_002.json `
  --max-depth 24 --max-states 250000

Godot_v4.6.3-stable_win64_console.exe --headless --path game `
  --script res://tests/test_runner.gd
Godot_v4.6.3-stable_win64_console.exe --headless --path game `
  --script res://tests/scn001_test_runner.gd
Godot_v4.6.3-stable_win64_console.exe --headless --path game `
  --script res://tests/scn002_test_runner.gd
Godot_v4.6.3-stable_win64_console.exe --path game `
  --script res://tests/capture_scn002_ui.gd
Godot_v4.6.3-stable_win64_console.exe --headless --path game `
  --export-release "Windows Desktop" builds/TRPG.exe
game/builds/TRPG.exe --headless --quit-after 3
```

## 残課題

SCN_002統合に関する未解決事項はない。

# SCN_001「空室の灯」再統合報告

検証日: 2026-07-27

## 結果

`シナリオ/03_完成/SCN_001_空室の灯/`の原本v0.2を読取り専用で再importし、
frozen canonical schema v1 (`1.0`)へ正規化した。取込先は
`game/data/scenarios/SCN_001.json`。原本14ファイルのSHA-256を取込データへ保持する。

`integration_manifest.md` §19に11件の変更内容・理由・SCN-REQ対応、§20に
ID件数と参照検証結果が記載されていることを確認した。

## 原本差分

前回取込manifestから変更された原本:

- `scenario.json`
- `integration_manifest.md`
- `validation.md`
- `scenes.md`
- `endings.md`
- `items.md`
- `flavor_texts.md`

追加・削除ファイルはない。characters、clues、locations、overview、README、
source_notes、truthは変更なし。

## 原本照合

| 対象 | 原本／取込結果 |
|---|---:|
| scene | 10 |
| authored choice | 24 |
| check総数 | 21 |
| skill／skill_any | 14 |
| characteristic | 1 |
| action | 1 |
| hazard | 1 |
| SAN | 4 |
| ending | 6 |
| flag | 12 |
| clue | 4 |
| item | 6 |
| NPC | 4 |
| location | 5 |
| status | 2 |

全ID集合、scene／ending本文、master ID、参照先、flag参照をimport時に照合する。

## 確定仕様の反映

- hallway `0/1`、living `1/1D3`、climax `1/1D4`、vanish直前`1D3/1D6`。
- 台所hazardはHP-1固定、`wound_minor`付与、重傷化なし。
- 応急手当成功はHP+1、`wound_minor`解除、包帯消費。
- `e_linger`でSAN-1D3と永続`echo_of_empty_room`を探索者へ付与。
- 合鍵は説得／言いくるめの`skill_any`。鍵開け、立花協力も入室可能。
- OR技能はプレイヤーが選び、実際に振った技能だけ成長候補。
- SAN、IDEA、POW×5、action、hazardは成長対象外。
- 手帳取得時に連絡先を自動取得。
- 電話は`return_to_previous_scene`で正確な呼出元へ戻る。
- vanish直前SANはchoiceの`pre_check_ids`で一度だけ実行。
- 任意退去のcanonical fieldを実装。SCN_001は対象scene未確定という原本判断を維持。

## 経路検証

`explore_scenario.py`の状態付き探索で全10 scene、全6 endingへ到達した。
到達不能、未参照、dead end、missing referenceは0。必須手掛かりの経路数は
routine 4、promise 3、absence 3、closure 3。

通常状態では懐中電灯を開始所持するため台所hazardは表示されない。
統合テストでは懐中電灯なしの進行状態を作り、HP-1と治療を実ランナーで検証する。

## セーブ互換

save envelopeはversion 1を維持し、scenario snapshot migrationを追加した。
ACTIVEなSCN_001 v0.1セーブはv0.2定義へ更新するが、current scene、flags、
clues、一時items／statuses、roll／choice／scene履歴、event logを保持する。
訪問済みsceneのenter effect／SAN、済みcheck、済みchoiceを再実行しない。

旧単値check、旧`"prev"`、e_linger効果、3種の入室条件をmigration testで確認した。

## テスト

- 基盤: 128 assertions、0 failures
- SCN_001: 322 assertions、0 failures
- 合計: 450 assertions、0 failures

全6 endingは`ScenarioRunner`で開始から終了処理まで実到達し、`e_vanish`だけがLOST。
生還、永続記録、成長、再挑戦禁止、save再開も同じtest suiteで検証する。

## canonical v1凍結

`scenario.schema.json`をversion `1.0`、check／condition／effect／status enum、
ID pattern、必須構造、`additionalProperties`制約付きで凍結した。
Claude向け完全仕様は`claude_scenario_authoring_spec_v1.md`。

# integration_manifest — SCN_002 蒐集家の家

- 対象: `SCN_002`
- 版: v1.0
- schema: canonical 1.0
- 制作日: 2026-07-27
- 状態: 正式完成・v1.0凍結済み
- 正本: Markdown。JSONは完全写像。

## 1. 制作基準

以下を制作前に精読し、SCN_001の完成構造を生産基準にした。

- `game/docs/claude_scenario_authoring_spec_v1.md`
- `game/data/config/scenario.schema.json`
- `シナリオ/03_完成/SCN_001_空室の灯/` 全14ファイル
- `シナリオ/01_企画一覧/初期シナリオ10本.md`
- `シナリオ/00_共通仕様/` 全6ファイル

SCN_001との差別化は、賃貸室の「終わらない一日」から、旧洋館全体の「選ばれなかった家族の分類」へ恐怖の対象と空間規模を移した点にある。

## 2. IDレジストリ

- scenes（13）: `s_intro, s_foyer, s_gallery, s_study, s_dining, s_guestroom, s_west_archive, s_impossible_corridor, s_index_room, s_resolution, s_chase, s_lost_warning, s_lost_confirm`
- endings（7）: `e_release, e_seal, e_escape, e_rescue, e_profit, e_curator, e_cataloged`
- checks（21）: `s_foyer_k1, s_foyer_k2, s_gallery_san, s_gallery_k1, s_gallery_k2, s_study_k1, s_study_k2, s_dining_san, s_dining_k1, s_dining_k2, s_guestroom_k1, s_guestroom_k2, s_west_archive_k1, s_west_archive_k2, s_impossible_corridor_san, s_impossible_corridor_k1, s_impossible_corridor_k2, s_index_room_k1, s_index_room_k2, s_chase_san, s_chase_k1`
- choices（49）: 各scene内で一意。技能アクションは `action_<check_id>`、通常choiceは `<scene_id>_c<n>`。
- clues（5）: `clue_catalog_gap, clue_family_mismatch, clue_room_rule, clue_classification_key, clue_release_method`
- items（2）: `item_shelf_tag, item_blank_index`
- statuses（2）: `marked_for_catalog, keeper_of_blank_index`
- NPC（4）: `npc_seno, npc_kuze, npc_takamine, npc_mio`
- locations（9）: `loc_gate, loc_foyer, loc_gallery, loc_study, loc_dining, loc_guestroom, loc_west_archive, loc_impossible_corridor, loc_index_room`

全IDは小文字snake_case。`SCN_002`だけが大文字のシナリオID規則に従う。

## 3. 手掛かり取得経路

| clue | path count | checks |
|---|---:|---|
| clue_catalog_gap | 3 | s_foyer_k1 / s_west_archive_k1 / s_index_room_k2 |
| clue_family_mismatch | 3 | s_gallery_k1 / s_dining_k1 / s_index_room_k2 |
| clue_room_rule | 4 | s_gallery_k2 / s_impossible_corridor_k1 / s_impossible_corridor_k2 / s_index_room_k2 |
| clue_classification_key | 5 | s_study_k1 / s_study_k2 / s_west_archive_k1 / s_index_room_k1 / s_index_room_k2 |
| clue_release_method | 2 | s_dining_k2 / s_index_room_k2 |

`s_index_room_k2` は最終記録の参照頁を使う終盤救済であり、未調査の事実を新規説明するのではなく、館内に残された欠番・第五の家族・増室・人物索引・搬出指示を再構成する。失敗しても時間またはSANの代償で成立する。

## 4. Nox関係性と理由ログ

| choice_id | 変動 | 理由データ |
|---|---:|---|
| s_gallery_c1 | +1 | 家の分類より、消された個人の記録を優先 |
| s_guestroom_c1 | +1 | 調査成果より、同行者の救出を優先 |
| s_resolution_c3 | -1 | 人物の回復より、希少資料と報酬を優先 |

schemaのeffectは `reason` fieldを許可しないため、独自fieldを作らない。固有choice_id、選択ラベル、default branch `text`へ理由を保持し、ランタイムのchoiceイベント直後に `add_nox_affinity` effectイベントが記録されることで監査可能にした。

## 5. 成長・神話技能

- growth true: 登録技能を対象とするskill/skill_any 13件、skill_or_characteristic 1件。
- growth false: characteristic 3件、SAN 4件。
- skill_any: プレイヤーが選択した技能だけが成長候補。
- skill_or_characteristic: `s_chase_k1`で回避を選んだ場合だけ成長候補。POW×5は対象外。
- SAN判定は成長対象外。
- 神話技能上昇: 0。現象を名前のある体系へ結びつけていない。

## 6. 状態データ

| status_id | persistence / scope | 数値 | 消失 |
|---|---|---|---|
| marked_for_catalog | temporary / session | なし | シナリオ終了 |
| keeper_of_blank_index | persistent / investigator | なし | 探索者ロスト |

状態にシナリオ固有ランタイム処理を要求しない。後続シナリオはcanonical `has_status`で参照できる。

## 7. canonical表現の判断

- 前scene復帰が必要な一時画面を作らなかったため、`return_to_previous_scene`は全choiceでfalse。`"prev"`は不使用。
- 任意退去は `s_foyer.allow_voluntary_exit:true` と `exit_ending_id:e_escape`。
- ロストは警告sceneと最終確認sceneを分ける。
- optional chaseはcanonical skill_or_characteristicと通常effectのみ。
- custom effect / condition / schema field: 0。
- 未解決値、`open_questions`、draft schema: 0。
- schema不足: なし。`schema_change_request.md` 不要。

## 8. 検証結果

- strict schema: OK
- official validator/import: OK
- scenes: 13/13 reachable
- endings: 7/7 reachable
- ID/reference errors: 0
- dead ends / unavoidable loops: 0 / 0
- mandatory clue path counts: 3/3/4/5/2
- Markdown/JSON: body 13、choice 49、check 21、ending 7一致
- test play: 7/7 routes pass
- interrupted resume: state hash一致、確定済みcheck再実行0

詳細とコマンドは `validation.md`。

## 9. 凍結

完成フォルダ移動後、v1.0のMarkdown 13ファイルと`scenario.json`を一体で凍結する。本文、ID、分岐、判定値、エンディング条件の変更は、版を上げ、変更理由、移行影響、再検証結果を本manifestへ追記した場合だけ許可する。

## 10. ハッシュ

- `scenario.json` SHA-256: `2B69762EA0C01A38FB9414A9254421632653C6023421B95E948C30D29FB4C649`
- content bundle SHA-256（`integration_manifest.md`を除く13ファイルの、ファイル名＋各SHA-256を名前順にUTF-8結合）: `3C55A1F5264E6BB5FF325635BF09583FD76E1247A4D073B7F35DB2322D5B63B3`

manifest自身をbundle対象外にすることで、ハッシュ記載による循環を避ける。

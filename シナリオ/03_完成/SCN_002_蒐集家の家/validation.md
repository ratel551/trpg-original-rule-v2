# validation — SCN_002 蒐集家の家

- 検証日: 2026-07-27
- 対象版: v1.0 / canonical schema 1.0
- 総合判定: 合格
- 要修正: 0

## 1. 機械検証結果

| 検証 | 結果 |
|---|---|
| JSON構文 | OK |
| Draft 2020-12 strict schema | OK |
| 公式 `validate_scenarios.py` | OK |
| 公式インポート | OK、SCN_002.json生成 |
| ID一意性・参照 | エラー0 |
| シーン到達性 | 13/13 |
| エンディング到達性 | 7/7 |
| 孤立・未参照シーン | 0 |
| デッドエンド | 0 |
| 不可避ループ | 0 |
| never visible/enabled choice | 0 |
| effect/condition参照欠落 | 0 |
| 必須手掛かり経路数 | 3 / 3 / 4 / 5 / 2 |
| Markdown/JSON照合 | scene body 13、choice 49、check 21、ending 7すべて一致 |

公式探索条件: `--max-depth 24 --max-states 250000`。探索状態250,000。状態上限には達したが、全シーン・全エンディング到達、参照エラー0、デッドエンド0を満たして正常終了した。

## 2. 設計チェック

- 必須情報を単一判定へ賭けない: 合格。
- 技能失敗を進行停止にしない: 合格。劣化情報、時間、SAN、HP、NPC補助、アイテム取得へ変換。
- 特定技能なしの生還: 合格。玄関ホールで即退去可能。
- 完全解決なしの生還: 合格。退去、救出、封印、利益の各ルート。
- 戦闘必須なし: 合格。分類係は任意追跡のみ。
- 直接的な怪異遭遇必須なし: 合格。最短退去は画廊へ入らない。
- 神格の直接登場・名称開示: なし。
- 初見殺し: なし。ロスト前に警告と最終確認。
- SANチェック: 4、すべて文脈あり、成長対象外。
- 成長: 実際に振った登録技能のみ。IDEA、POW×5、SANは対象外。
- 神話技能: 0。名前のある体系へ接続する理解ではない。
- Nox伏線: `threshold`, `lost_future` の2個、薄。
- Nox関係性: 固有choice 3件だけ。理由をchoice labelとbranch textへ保存。
- 原典・権利: 引用・既存訳・既存シナリオ流用なし。

## 3. SAN総量

- 慎重な完全解決経路: 3チェック、成功時1、失敗最大6。
- 任意追跡: 追加0/1D3。
- 調査行動のfumble: 選択次第で各SAN-1。低技能多重失敗試験では合計SAN-8。
- 通常想定: 完全解決で約1〜4、追跡込み約1〜6。標準難易度の5〜20目安を大幅に超えない。

## 4. テストプレイルート

資源の試験初期値はHP10、SAN60。ダイス式の失敗損失は安全側の最大値で記録した。全ルート `dead_end:false`。

### Route 1 慎重な完全解決

- シーン: `s_intro → s_foyer → s_gallery → s_foyer → s_study → s_west_archive → s_study → s_foyer → s_dining → s_impossible_corridor → s_index_room → s_resolution`
- choices: `s_intro_c1, action_s_foyer_k1, action_s_foyer_k2, s_foyer_c1, action_s_gallery_k1, action_s_gallery_k2, s_gallery_c1, s_gallery_c3, s_foyer_c2, action_s_study_k1, action_s_study_k2, s_study_c1, action_s_west_archive_k1, action_s_west_archive_k2, s_west_archive_c2, s_study_c2, s_foyer_c3, action_s_dining_k1, action_s_dining_k2, s_dining_c1, action_s_impossible_corridor_k1, action_s_impossible_corridor_k2, s_impossible_corridor_c1, action_s_index_room_k1, action_s_index_room_k2, s_index_room_c1, s_resolution_c1`
- checks: 17件、すべてsuccess（SAN含む）。
- clues: 五つすべて。
- items: `item_shelf_tag`, `item_blank_index`
- flags: 五手掛かり、`f_mio_restored`, `f_reached_index`, `f_safe_route`ほか。
- 資源: HP10、SAN59、経過5分（成功分岐の追加時間なし）。
- Nox: +1。状態: なし。
- ending: `e_release`

### Route 2 低技能・多重失敗

- シーン: `s_intro → s_foyer → s_gallery → s_foyer → s_study → s_west_archive → s_impossible_corridor → s_index_room → s_resolution`
- choices: `s_intro_c1, action_s_foyer_k1, action_s_foyer_k2, s_foyer_c1, action_s_gallery_k1, action_s_gallery_k2, s_gallery_c3, s_foyer_c2, action_s_study_k1, action_s_study_k2, s_study_c1, action_s_west_archive_k1, action_s_west_archive_k2, s_west_archive_c1, action_s_impossible_corridor_k1, action_s_impossible_corridor_k2, s_impossible_corridor_c1, action_s_index_room_k1, action_s_index_room_k2, s_index_room_c1, s_resolution_c2`
- checks: fumble 7、failure 7（入場SAN含む）。
- clues: 五つすべてを劣化情報・NPC再計数・参照頁から取得。
- items: `item_shelf_tag`, `item_blank_index`
- flags: 五手掛かり、`f_reached_index`
- 資源: HP9、SAN52、追加時間90分（合計経過95分）。
- Nox: 0。状態: なし。
- ending: `e_seal`
- 確認: 多重失敗でも進行停止・強制ロストなし。

### Route 3 最短退去

- シーン: `s_intro → s_foyer`
- choices: `s_intro_c1, s_foyer_c5`
- checks/clues/items/flags: なし。
- 資源: HP10、SAN60、経過5分。
- Nox: 0。状態: なし。
- ending: `e_escape`
- 確認: canonical任意退去メタデータも同じendingを指す。

### Route 4 NPC救出優先

- シーン: `s_intro → s_foyer → s_guestroom`
- choices: `s_intro_c1, s_foyer_c4, action_s_guestroom_k1, action_s_guestroom_k2, s_guestroom_c1`
- checks: `s_guestroom_k1:failure`, `s_guestroom_k2:failure`
- clues/items: なし。
- flags: `f_assistant_contact`, `f_assistant_rescued`
- 資源: HP10、SAN60、経過15分。
- Nox: +1。状態: なし。
- ending: `e_rescue`
- 確認: 手当失敗でも瀬野救出は妨げない。

### Route 5 報酬・効率優先

- シーン: `s_intro → s_foyer → s_gallery → s_impossible_corridor → s_index_room → s_resolution`
- choices: `s_intro_c1, s_foyer_c1, s_gallery_c2, s_impossible_corridor_c1, s_index_room_c1, s_resolution_c3`
- checks: 入場SAN 2件のみsuccess。
- clues: なし。items: `item_blank_index`
- flags: `f_reached_index`
- 資源: HP10、SAN59、経過5分。
- Nox: -1。状態: なし。
- ending: `e_profit`
- 確認: 最短で利益を得られるが、館の分類を持ち帰る失敗結末。

### Route 6 無謀なロスト

- シーン: `s_intro → s_foyer → s_gallery → s_impossible_corridor → s_index_room → s_resolution → s_lost_warning → s_lost_confirm`
- choices: `s_intro_c1, s_foyer_c1, s_gallery_c2, s_impossible_corridor_c1, s_index_room_c1, s_resolution_c5, s_lost_warning_c2, s_lost_confirm_c2`
- checks: `s_gallery_san:failure`, `s_impossible_corridor_san:failure`
- clues/items: なし。flag: `f_reached_index`
- 資源: HP10、SAN56、経過5分。
- Nox: 0。状態: なし。
- ending: `e_cataloged`
- 確認: 警告と最終確認の二画面を通り、戻る選択肢を二度提示した後だけロスト。

### Route 7 中断再開整合性

- 中断位置: 食堂調査完了後、`s_dining_c2`で玄関へ戻った直後。
- 再開前choices: `s_intro_c1, s_foyer_c3, action_s_dining_k1, action_s_dining_k2, s_dining_c2`
- 再開後choices: `s_foyer_c1, s_gallery_c2, action_s_impossible_corridor_k1, s_impossible_corridor_c1, action_s_index_room_k2, s_index_room_c1, s_resolution_c1`
- checks: 食堂SAN、食堂2判定、画廊SAN、廊下SAN、廊下IDEA、目録室skill_any。
- clues: 五つすべて。items: なし。
- flags: 五手掛かり、`f_reached_index`
- 資源: HP10、SAN59、経過5分。
- Nox: 0。状態: なし。
- ending: `e_release`
- 整合性: セーブ状態SHA-256の複製一致、`resume_consistent:true`。再開前の確定済み判定件数・結果・資源を維持し、再実行なし。

## 5. 実行コマンド

```powershell
python -m json.tool シナリオ\03_完成\SCN_002_蒐集家の家\scenario.json
python -c "import json,pathlib,jsonschema,sys; d=json.loads(pathlib.Path(sys.argv[1]).read_text(encoding='utf-8')); s=json.loads(pathlib.Path(sys.argv[2]).read_text(encoding='utf-8')); jsonschema.Draft202012Validator(s).validate(d)" シナリオ\03_完成\SCN_002_蒐集家の家\scenario.json game\data\config\scenario.schema.json
python game\tools\validate_scenarios.py シナリオ\03_完成\SCN_002_蒐集家の家\scenario.json
python game\tools\import_scenarios.py --source-root シナリオ\03_完成 --output-dir <output-dir> --scenario-id SCN_002
python game\tools\explore_scenario.py シナリオ\03_完成\SCN_002_蒐集家の家\scenario.json --max-depth 24 --max-states 250000
```

## 6. 完成判定

全完了条件を満たす。canonical schemaに不足はなく、独自field/effect/conditionは追加していないため `schema_change_request.md` は不要。

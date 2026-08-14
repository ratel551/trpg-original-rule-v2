# SCN_003「凪の鐘」Godot統合報告

統合日: 2026-08-11

## 結果

SCN_003 v1.1をcanonical schema 1.0のまま正式インポートし、通常のシナリオ一覧・探索画面・保存再開・Windows Exportへ反映した。v1.1は実機プレイレビューを受けた会話・演出改訂であり、原本本文を更新したが、全ID、分岐、判定、effect、ending、schema、save versionは変更していない。

- 原本: `../シナリオ/03_完成/SCN_003_凪の鐘/scenario.json`
- 取込先: `data/scenarios/SCN_003.json`
- 原本SHA-256: `BCA8919757E5274C4726C09C2A7B8657E576213075CEF0AEBAD6B8CB6C656694`
- schema SHA-256: `01A77EC749C817D2BC0D4089158DC1128D8B6B4E73572B17EBF280349F5900FD`
- 正規化結果: 原本と取込JSONは意味的に完全一致
- schema拡張: なし
- セーブ形式変更: なし
- migration: 既存のscenario snapshot migrationでv1.0進行中セーブをv1.1本文へ更新。確定済み判定・選択は維持

## v1.1 プレイ体験改善

- 主要9場面へ片瀬、久世、海斗、牧原、湊、ノクスの会話を追加
- 長文を「状況説明→NPC会話→異変の反応」の段落送りにし、クリック／Enter／Spaceで進行
- 本文読了まで選択肢を隠し、読み飛ばしによる文脈喪失を防止
- 全17場面へ、内部IDを含まない具体的な「現在の目的」を表示
- 場面表示へ短いフェードを追加
- ダイスオーバーレイを最前面z=100、不透明度96%に変更。立ち絵が判定へ被らない
- 判定画面へ「現在の行動」「1D100」「目標値以下で成功」を日本語で明示
- 探索／終盤判断／静かな異常／戦闘の4音響状態を用意し、場面間をフェード遷移

## 実装規模

- 17 scenes
- 93 authored choices + 4 voluntary exits = 97 choices
- 27 checks（skill 4 / skill_any 10 / skill_or_characteristic 7 / SAN 6）
- 10 endings（生還8 / lost 2）
- 6 clues / 9 items / 5 NPCs / 9 locations / 2 statuses

戦闘は新しい戦闘schemaを追加せず、既存canonicalのchoice・condition・check・effect・endingで表現する。敵能力の自動スケーリングはない。`enemies`配列に戦闘ステータスを持つ方式ではなく、調査成果、固定条件、D100判定、NPC支援、逃走準備によるシナリオ戦闘である。

## Godot実行検証

SCN_003専用 `tests/scn003_test_runner.gd` は、JSONを直接なぞるだけでなく `ScenarioRunner` と `DiceService` で実際の選択を行う。

- 全17シーンを具体経路で到達
- 全10エンディングを具体経路で到達
- e_return / e_still_bell / e_seal / e_evacuate / e_sacrifice / e_widen / e_profit / e_into_calm / e_slay / e_slain
- 任意退去4地点すべてから e_evacuate
- 海斗との共闘による e_slay
- 牧原の逆位相支援と調査成果による e_seal
- 戦闘開始前の無判定離脱
- 回避による単独撃破と、`@STR*5`による単独撃破
- SAN判定と派生能力値は成長対象外
- 実際に使った回避だけが成長対象。未使用技能は非対象
- e_slainで探索者LOST・履歴化
- e_still_bellで `heard_the_still_bell` が永続化
- `return_to_previous_scene` で再生画面から船内へ戻り、SAN判定を再実行しない
- 戦闘phase 1で保存・再読込後、初撃を再実行せず決定打から継続

原本validation reportの要約にある戦闘死は、実データ条件上「初撃成功→決定打失敗→最後の一撃失敗」が成立経路である。初撃失敗時は `f_hit1` が立たず決定打が表示されない。原本JSONは変更せず、テストは実際の条件を正式な挙動として固定した。

## 表示・音響

- 9ロケーション背景
- 5主要NPC透明立ち絵
- 「渡り損ねたもの」専用ボス透明立ち絵
- 港探索／終盤判断／凪の海／戦闘の4音楽・環境音（32秒、44.1kHz stereo）
- 5人物の非言語ボイスキュー
- PCの人物・ボス表示を高さ440相当へ拡大。モバイルは従来サイズを維持

表示データは `data/ui/visual_mappings.json` に分離し、scenario schemaとsaveへ混入させていない。生成方法とプロンプトセットは [scn003_asset_generation.md](scn003_asset_generation.md) を参照。

レビュー画像は `docs/screenshots/scn003_integration/` に保存した。

## セーブ互換性

save versionは1のまま。SCN_001/002の進行中セッションへ影響しない。SCN_003 v1.0の進行中セッションは既存のversion migrationでv1.1本文を受け取り、scene ID、check完了flag、choice履歴、roll履歴を維持する。専用テストで判定・選択が再実行されないことを確認した。

実ユーザーセーブ `user://saves/save_v1.json` はユーザーのテストプレイ完了後の状態を保持し、最終キャプチャ・全回帰・Export前後で同一SHA-256であることを確認した。SCN_003の中断再開テストは `user://tests/scn003_combat_resume.json` を使用し、終了時に削除する。

## テスト・Export

全回帰テストは **2,718 assertions、失敗0**。

- core: 135 assertions
- UI: 241 assertions
- investigator: 394 assertions
- SCN_001: 327 assertions
- SCN_002: 516 assertions
- SCN_003: 1,105 assertions

Windows Debug Exportを `builds/TRPG.exe` へ生成し、headlessで3フレームの起動確認を行った。終了コードは0。

- EXEサイズ: 160,934,528 bytes
- EXE SHA-256: `E0BE1D4BE43149D7707BF6432DDC8C4024451A114099F55FF61A37BA84A2038D`
- 実ユーザーセーブ SHA-256（最終検証中同一）: `74D426EE795F0CD2FCA586B06D2EE18438528FCF253BCD6C8E3F0798944700D5`
- SCN_003テスト用セーブ残存数: 0

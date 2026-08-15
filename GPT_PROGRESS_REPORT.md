# GPT向け 継続作業報告書

最終更新: 2026-08-15 JST  
リポジトリ: <https://github.com/ratel551/trpg-original-rule-v2>  
既知の基準コミット: `04245edfd3f415aa7c3f3add396e46ef0e342d9b`

## この文書の目的

この文書は、ChatGPT、Codex、Claude Codeおよび共同作業者へ、現在の実装状態と以後の変更履歴を継続共有するための引き継ぎ台帳です。詳細なファイル配置は[DIRECTORY_GUIDE.md](DIRECTORY_GUIDE.md)を参照してください。

まとまった実装、仕様変更、アセット制作、シナリオ統合、テスト、Export、重要な不具合修正を行った場合は、同じ作業内で本書の「作業履歴」へ追記します。テストを実行していない場合は、未実行であることを明記します。

## 現在の状態

### Original Rule v3 Vertical Slice

- 戦闘主体・周回型TRPG/RPGの最初のvertical sliceを2026-08-15に実装済み。
- 主ループは`Noxの部屋 → 主人公作成 → 出発 → 先へ進む → 必ず1イベント → 解決`の一本道Journey。深度10固定Boss撃破後、深度11へ進行できる。
- v3は8能力、能力判定、速度順戦闘、Lv、死亡後の再構成、persistent/run分離を持つ独立game mode。
- `save_v3.json`、`game/data/v3/`、`game/scripts/v3/`を新設。canonical v1／Original Rule v2へ混在させていない。
- 仕様: `game/docs/original_rule_v3_game_design.md`
- 移行計画: `game/docs/original_rule_v2_to_v3_migration_plan.md`

### シナリオとschema

- canonical scenario schema 1.0は凍結済み。破壊的変更は禁止。
- canonical v1のSCN_001「空室の灯」、SCN_002「蒐集家の家」、SCN_003「凪の鐘」v1.1は`game/data/scenarios/`へ統合済み。
- Original Rule v2用`scenario_v2.schema.json`はdraft・未凍結。v1とは別系統で管理する。
- Original Rule v2版SCN_001・002は`game/data/scenarios_v2/`へ実装済み。
- SCN_003はcanonical v1では統合済みだが、Original Rule v2版への変換は未実施。

### Original Rule v2ゲームループ

実装済みの主要フロー:

`新規ゲーム → 主人公登録 → Noxプロローグ → 探索者作成 → 拠点 → SCN_001 → 帰還報酬／成長 → 頁片 → 頁完成 → 記録を開く → SCN_002解放 → 遺物獲得・装備 → save/load`

主要概念:

- 能力: 体躯、機敏、感覚、知性、意志、対人
- 資源: 生命力、集中力、侵食、境界知識
- 判定結果: 共鳴、接続、断絶、侵食
- 成長: 実際に使用した技能を記録し、growth pointsで成長
- 中期報酬: 頁片、完成頁、記録抽選、遺物

### UI

- 正式コンセプト: 「古い調査事務所と調査記録そのものがUIになっている、静かな宇宙的ホラーADV」
- 日本語: Noto Serif CJK JP、英字: EB Garamond
- Hub、Investigation、Investigator/Growth、Grimoire、Return Rewardを実装済み。
- PC 1600x900のHub、Investigator、Growth、Boundary、Return Rewardは2026-08-15に正式仕上げを実施済み。
- 最新画像: `game/docs/screenshots/pc_visual_finish_2026-08-15/after/`
- 最新PC仕上げではMobileを変更していない。Mobileは既存実装を維持しているが、次回の総合visual確認対象。

### アセットと音響

- 拠点、SCN_001〜003の背景、主要NPC・ノクス・敵の立ち絵をruntimeへ配置済み。
- 正式UI用の真鍮枠、古紙、円環、アイコン、背景assetを実装済み。
- 環境音・BGMと短い非言語ボイスキューを配置済み。
- 台詞全文の自然な日本語音声は未収録。現在のボイスは話者識別用の短いキュー。
- 正式アセットの割当は`game/data/assets/assets_manifest.json`と`game/data/ui/visual_mappings.json`で管理する。

## 直近の検証結果

| 日付 | 対象 | 結果 |
|---|---|---|
| 2026-08-15 | Original Rule v3 Vertical Slice＋全回帰 | v3 279 assertions / 失敗0、全33 suites 5,153 assertions / 失敗0、1600×900画像13枚 |
| 2026-08-15 | PC UI仕上げ対象回帰 | 825 assertions / 失敗0、1600x900画像5枚 |
| 2026-08-14 | Original Rule v2中期ループ総合 | Godot 25 suites・4,870 assertions / 失敗0、Python importer 13 assertions / 失敗0 |
| 2026-08-11 | canonical v1 SCN_003統合回帰 | 2,718 assertions / 失敗0、Windows Debug Export・起動成功 |

これらは各日付時点の記録です。後続変更後に全スイートを再実行したことを意味しません。正確な内訳は`game/docs/`内の対応レポートを参照してください。

## セーブ・互換性上の原則

- canonical schema v1、既存save、scenario本文をUI都合で変更しない。
- Original Rule v2とcanonical v1のscenario identityを混同しない。
- migration追加時は、確定済みの判定・選択・報酬を再実行しない。
- UIはruntime結果を表示するだけとし、判定、報酬、抽選、保存ロジックを複製しない。
- 互換性へ影響する作業では、旧save fixtureとdisk roundtripを必ず検証する。

## 現在認識している残課題

優先度は今後のユーザー判断で確定します。

1. v3の通常イベント、敵、装備、魔法、恒久成長を増やし、複数runでのビルド差を作る。
2. v3の最終Boss、複数地域、production背景・敵立ち絵・音響を制作する。
3. v3 vertical sliceを実機で手動プレイし、戦闘テンポ、回復量、敵強度、深度10までの所要時間を調整する。
4. SCN_003をOriginal Rule v2へ変換する場合は、v3と混在させずLegacy側の独立作業として扱う。
5. Mobile 430x932はv3では未対応。PC版完成後に別checkpointとして設計する。
6. 人間らしく自然な日本語の台詞音声は、権利処理済みの人間収録素材または専用話者制作方針を確定してから進める。
7. 正式リリース前に、全テスト、実機手動プレイ、Windows Release Export、権利・ライセンス一覧を再検証する。

## GitHub共有方針

GitHubには、ソース、正式アセット、仕様書、シナリオ原本、最新の代表スクリーンショットを置きます。次は容量・機密性・再生成可能性のため除外します。

- Windows Export、Godot cache、import sidecar
- 作業用一時ファイル、session log、Python cache
- 過去の大量スクリーンショットとZIP
- `.env`、token、秘密鍵などの資格情報

## 作業履歴

新しい記録をこの見出しの直下へ追加し、常に新しいものを上にします。

### 2026-08-15 — v3 review前の旧v2回帰フレーク切り分け

- `original_vertical_slice_test_runner.gd`が終盤の能力判定結果により非決定的に失敗する現象を調査。
- 現ブランチは修正前10回中8回失敗、main相当`4080189`は10回中9回失敗。v3導入前から存在するテストフレークと判定。
- save再開後にテスト用固定乱数が失われ、既定乱数へ戻っていたことが原因。再開直後に固定乱数を再注入する1行のみを追加。
- 期待値、canonical schema、scenario、v1/v2 runtime/save仕様は変更なし。
- 修正後: 問題の単体20回連続成功、v3専用279 assertions／失敗0、全33 suites 5,153 assertions／失敗0。
- commit／pushは禁止継続中のため未実施。

### 2026-08-15 — Original Rule v3正式仕様・移行設計

- 現行v2のrules、save、scenario、UI実装を確認し、戦闘主体・周回型v3のゲームデザインを文書化。
- 8能力、派生式、速度順戦闘、命中、damage、武器、防具、魔法、侵食、状態、Lv、死亡再構成、永続進行、node map、Boss、最終門、UIを定義。
- v2の各systemをA継続／B改修／C Legacy／D廃止候補／E新規に分類し、Phase 0〜12と最初のvertical sliceを設計。
- v3は独立save／runtime／content schemaを使用し、v1/v2をvertical slice完成まで保持する方針。
- 変更: `game/docs/original_rule_v3_game_design.md`、`game/docs/original_rule_v2_to_v3_migration_plan.md`、本報告書。
- runtime、schema、save、scenario、assetへの変更なし。設計文書のみのためテスト未実行。
- commit／push未実施。

### 2026-08-15 — GPT向け継続共有文書を整備

- `DIRECTORY_GUIDE.md`へ各ディレクトリの責務、正本、生成物の扱いを整理。
- 本書を継続作業報告の正本として作成し、現在状態、検証値、残課題、追記テンプレートを記録。
- `AGENTS.md`へ、まとまった作業後に本書を更新する永続的なリポジトリルールを追加。
- `README.md`から3文書へ直接移動できるようリンクを追加。
- runtime、schema、save、scenario、assetへの変更なし。文書のみのためゲームテストは未実行。

### 2026-08-15 — GPT共有用GitHubリポジトリ作成

- `projects/TRPG`を親の複合workspaceから独立したGitリポジトリとして初期化。
- GitHub `ratel551/trpg-original-rule-v2`をPublicで作成し、`main`へPush。
- 基準コミット: `04245edfd3f415aa7c3f3add396e46ef0e342d9b`
- 700 files、約241MB。秘密情報scan 0件、最大blob約11MB。
- EXE、cache、一時生成物、過去のスクリーンショット履歴を`.gitignore`で除外。
- runtime変更なし。テスト未実行。

### 2026-08-15 — PC 1600x900正式ビジュアル仕上げ

- Investigator/Growthの紙面可読性を改善。
- Return Rewardへ成長点、頁片、完成頁、遺物、特別報酬の固定台帳を追加。
- Boundary Checkの灰色矩形を撤去し、透過境界円環asset中心の演出へ統一。
- Hub左右枠の圧迫感を下げ、中央のNoxと背景を強調。
- schema、save、scenario本文、reward logic、Mobileは変更なし。
- 対象回帰: 825 assertions / 失敗0。1600x900画像5枚を生成。
- 詳細: `game/docs/original_rule_v2_pc_visual_finish_report.md`

### 2026-08-15 — Original Rule v3 Vertical Slice実装

- 正式仕様を旧エリア／ノード方式から「一本のJourney」へ更新。`先へ進む`たびに必ず1イベント、深度10固定Boss、撃破後の深度11を実装。
- v3専用の8能力、派生値、能力判定、再現可能D100、Event Director、effects、戦闘、XP/level、死亡／再構成、persistent/run境界を追加。
- 武器3種、魔法3種、敵3種＋Boss、battle/treasure/library/town/anomaly/bossの6カテゴリをdata-drivenで実装。
- `save_v3.json`を独立実装。atomic write、validation、3世代backup、Journey/battle/RNG snapshot、transaction二重適用防止を含む。v1/v2 migrationは行わない。
- Titleへ`ORIGINAL RULE v3 / 一本の旅`を追加。v3 UIは`V3GameScreen`へ分離し、Nox Introduction、能力配分、診断、Hub、Journey、通常Event、Ability Check、Battle、Treasure、Library、Town、Boss、Death/Reconstructionの13画面を実装。
- 1600×900 screenshot 13枚: `game/docs/screenshots/original_rule_v3_vertical_slice_2026-08-15/`。
- v3テスト: 279 assertions / 失敗0（rule 34、Journey 94、battle 17、save/flow 24、UI 44、完走66）。一本道完走runnerは深度1～10、Boss撃破、深度11を実証。
- v1/v2を含む全33 suites: 5,153 assertions / 失敗0。通常起動smokeも成功。
- 詳細: `game/docs/original_rule_v3_vertical_slice_report.md`
- canonical schema 1.0、SCN本文、v1/v2 runtime/save identityは変更なし。Mobile、最終Boss、全地域は未実装。
- commit/push未実施。

## 今後の追記テンプレート

```markdown
### YYYY-MM-DD — 作業名

- 目的:
- 実施内容:
- 主な変更ファイル:
- schemaへの影響: なし／あり（内容）
- save互換性への影響: なし／あり（migration）
- scenario本文への影響: なし／あり（対象）
- テスト: runner名、assertions、失敗数。未実行なら「未実行」
- 手動確認／スクリーンショット／Export:
- コミットまたはPR:
- 残課題:
```

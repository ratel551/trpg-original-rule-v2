# 検証報告

検証日: 2026-07-30
Godot: 4.6.3 stable
OS: Windows
GPU: NVIDIA GeForce RTX 3080 Ti / OpenGL Compatibility

## SCN_001確定仕様

| 対象 | 検証結果 |
|---|---|
| SAN | hallway 0/1、living 1/1D3、climax 1/1D4、vanish直前 1D3/1D6 |
| 台所 | 暗所hazardでHP-1固定、`wound_minor`、手当でHP+1・解除・包帯消費 |
| e_linger | SAN-1D3、永続`echo_of_empty_room`、後日の探索者LOST時に解除 |
| 合鍵 | 説得／言いくるめの選択技能をrollし、成功時にflagとitemを取得 |
| 代替入室 | 鍵開け、立花協力の両経路を実到達 |
| skill_any | 実際に選択した技能だけroll／成長mark |
| 派生判定 | IDEA、POW×5は成長対象外 |
| SAN成長 | 全4件で対象外 |
| 電話 | `return_to_previous_scene`で正確な呼出元へ復帰 |
| 任意退去 | canonical fieldと生成actionをfixtureで実行。SCN_001本体は原本のdeferred判断を維持 |
| 旧save | 進行・履歴を保持してv0.1 snapshotをv0.2へ移行、済み結果の再実行なし |

## 全エンディング

全経路を原本`s_intro`から`ScenarioRunner`で開始し、終了処理まで実行した。

| ending_id | 名称 | 結果 | 主な検証 |
|---|---|---|---|
| `e_release` | 見送り | 生還 | closureまたはroutine＋promise、称号 |
| `e_partial` | 立ち去る | 生還 | routineまたはpromise |
| `e_survive` | 片付けだけ | 生還 | cleanup action |
| `e_flee` | 逃亡 | 生還 | climaxから明示退去 |
| `e_linger` | 留まりかけ | 生還 | sync成功、SAN・永続状態 |
| `e_vanish` | 消失 | LOST | sync失敗、再警告、直前SAN、自発choice、成長なし |

生還時は一時itemを探索者inventoryへ移し、探索者をACTIVEへ戻す。
全endingで発見・踏破・挑戦済みを記録し、同じ探索者の再挑戦を禁止する。

## 自動検証結果

| 検証 | 結果 |
|---|---|
| Python再import | SCN_001／SCN_002 imported |
| Python参照整合性 | DEV_TEST_001／SCN_001／SCN_002すべてOK |
| JSON Schema Draft 2020-12 | schema自体とSCN_001／SCN_002 instance、error 0 |
| 基盤headless test | 135 assertions、0 failures |
| UI phase 1 test | 141 assertions、0 failures |
| 探索者作成・正式技能test | 394 assertions、0 failures |
| SCN_001統合test | 327 assertions、0 failures |
| SCN_002統合test | 516 assertions、0 failures |
| 合計 | **1513 assertions、0 failures** |
| 状態付き経路探索 | SCN_001 scene 10/10・ending 6/6、SCN_002 scene 13/13・ending 7/7 |
| 到達不能／未参照／dead end | 0 |
| missing reference／validation error | 0 |
| Godot editor初期化 | exit 0 |
| Godot通常起動 | exit 0、OpenGL Compatibility |
| Windows release export | exit 0 |
| Export済みEXE headless起動 | exit 0 |

経路探索は深さ48、100,000状態上限。上限到達前に全scene／endingを検出し、
深さによる打切りは0。開始準備で懐中電灯を外した状態も初期候補として探索し、
台所hazardを実際の選択可能経路として検証した。

## Windows build

- `game/builds/TRPG.exe`
- size: 118,062,400 bytes
- SHA-256: `49DFAA6DF34373D3B764440C053EE0DAE7D9C0CE98E3E77866EBFC9F227B8BC9`
- export日時: 2026-08-11 02:07 JST

## 実行コマンド

```powershell
python game/tools/import_scenarios.py `
  --source-root "シナリオ/03_完成" `
  --output-dir "game/data/scenarios" `
  --scenario-id SCN_001
python game/tools/validate_scenarios.py
python game/tools/explore_scenario.py game/data/scenarios/SCN_001.json `
  --json game/docs/scn001_path_report.json --max-states 100000

Godot_v4.6.3-stable_win64_console.exe --headless --path game `
  -s res://tests/test_runner.gd
Godot_v4.6.3-stable_win64_console.exe --headless --path game `
  -s res://tests/scn001_test_runner.gd
Godot_v4.6.3-stable_win64_console.exe --headless --path game `
  -s res://tests/scn002_test_runner.gd
Godot_v4.6.3-stable_win64_console.exe --headless --path game --editor --quit
Godot_v4.6.3-stable_win64_console.exe --path game --quit-after 2
Godot_v4.6.3-stable_win64_console.exe --headless --path game `
  --export-release "Windows Desktop" builds/TRPG.exe
game/builds/TRPG.exe --headless --quit-after 2
```

## canonical schema v1

`game/data/config/scenario.schema.json`は`1.0`として凍結済み。
Claude Code向けの必須／任意項目、default、enum、例、禁止形式、migration規則は
`game/docs/claude_scenario_authoring_spec_v1.md`に集約した。

## 探索者手動技能作成・技能判定 1.0

検証日: 2026-07-27

| 対象 | 結果 |
|---|---|
| 作成フロー | 基本情報→能力値→職業→職業技能選択→職業配分→興味配分→最終確認 |
| ポイント | EDU×20、INT×10。負値安全補正、EDU 21=420を確認 |
| データ | 独自職業11種、技能33種、カテゴリ9種 |
| 作成上限 | 通常80、技能データから例外設定可能 |
| 配分制限 | 職業技能、興味対象、残ポイント、上限、神話技能禁止を確認 |
| 操作 | ±1、±5、直接入力、最大、技能／段階／種別／全リセット、任意自動配分 |
| 判定 | 1、floor(技能/5)、通常成功、失敗、100、技能0/80/99を確認 |
| skill_any | 選択技能だけroll／growth。現在値と説明を表示 |
| SAN・派生値 | current SAN、INT×5、POW×5、EDU×5。通常成長なし |
| 成長 | 1/100、重複防止、生還+1D10、LOSTなし、定義による除外 |
| 神話技能 | 初期0、配分／通常成長不可、特殊加算後maxSAN再計算 |
| 旧探索者 | 実save＋3 backupは正常なv1。現在値を保持し、差をlegacy_allocated_pointsへ移行 |
| 作成途中 | 既存save v1のアカウント内draftへ段階と配分を保存・再開 |
| PC／mobile | 1600×900、1280×720、430×932で実描画 |
| D100演出 | visual-only 3D多面メッシュ、転がり・跳ね・減速・床影・最終値着地、スキップ対応 |
| ノクス立ち絵 | 通常／戦闘の透過PNGを分離し、台詞ウィンドウ上へ表示。探索sceneは予約IDで自動切替 |
| scenario/schema | SCN_001／002およびcanonical schema変更なし |

### 回帰結果

| suite | assertions | failures |
|---|---:|---:|
| 基盤 | 135 | 0 |
| UI phase 1 | 141 | 0 |
| 探索者作成・正式技能 | 394 | 0 |
| SCN_001 | 327 | 0 |
| SCN_002 | 516 | 0 |
| 合計 | **1513** | **0** |

追加テストは、ポイント計算、配分補正、職業の固定／選択／自由枠、職業変更リセット、全D100境界、skill_any、SAN、全派生値、成長対象、作成途中保存、新規確定構造、旧探索者migration、神話技能と最大SANを含みます。

レビュー画像は `docs/screenshots/investigator_creation_skills/` に27枚あります。9状態を3解像度で撮影し、背景画像とUIを分離したままNox Archiveテーマを適用しています。

3D D100の転がり途中／成功着地／失敗着地は `docs/screenshots/d100_3d_review/` で実描画確認しています。演出は確定済みの判定値を受け取るだけで、乱数・成長判定・save・canonical schemaを変更しません。

### ノクス立ち絵レビュー検証（2026-08-11）

- 通常／戦闘立ち絵を1600×900および430×932で実描画し、台詞ウィンドウの上段へ独立配置されることを確認。
- ノクス拠点、シナリオ一覧、探索sceneの通常／戦闘切替、他NPCの誤検出防止を自動テスト済み。
- Godot通常起動、Windows debug Export、Export済みEXEのheadless起動はいずれもexit 0。
- レビュー画像: `docs/screenshots/nox_portrait_review/`
- レビュー用EXE: `builds/TRPG_nox_portrait_review.exe`（112,898,880 bytes）
- SHA-256: `EB523F2AC69088CB6D36A54FC8DABBF54970EF9471E54439A69FFFD012B35AB4`

### 主な変更ファイル

- `data/skills/skills.json`
- `data/occupations/occupations.json`
- `scripts/services/skill_catalog.gd`
- `scripts/services/investigator_creation_service.gd`
- `scripts/services/investigator_service.gd`
- `scripts/services/dice_service.gd`
- `scripts/services/growth_service.gd`
- `scripts/models/model_factory.gd`
- `scripts/core/app_state.gd`
- `scripts/scenario/scenario_runner.gd`
- `scripts/ui/screens/investigator_creation_screen.gd`
- `scripts/ui/components/skill_allocation_editor.gd`
- `scripts/ui/app_controller.gd`
- `tests/investigator_creation_test_runner.gd`
- `tests/capture_investigator_creation_skills.gd`
- `tests/ui_test_runner.gd`
- `docs/investigator_creation_spec.md`
- `docs/skill_system_spec.md`
- `docs/save_format.md`
- `README.md`

## プレイヤー目線の再検証（2026-08-11）

SCN_001の暗い台所ハザードとSCN_002のロストルートを実際のゲーム画面で開始から結末まで進行し、プレイ中に見つかった行動ラベル、開始支給品選択、判定履歴、再開時pending roll、設定反映、背景重複、リソース解放を修正した。詳細とレビュー画像は [player_experience_review.md](player_experience_review.md) を参照。

最新回帰は基盤135、SCN_001 327、SCN_002 516、探索者作成394、UI 141、合計 **1,513 assertions / 0 failures**。UIテスト終了時のObjectDB／CanvasItemリークも0。状態探索はSCN_001 10/10 scenes・6/6 endings、SCN_002 13/13 scenes・7/7 endingsへ到達し、参照切れ・行き止まり・表示不能choiceは0。

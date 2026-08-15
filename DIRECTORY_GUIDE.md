# TRPG ディレクトリガイド

更新日: 2026-08-15  
対象リポジトリ: <https://github.com/ratel551/trpg-original-rule-v2>

この文書は、GPTや新しい共同作業者が「どこに何があり、どれを正として扱うか」を短時間で把握するための案内です。

## リポジトリ直下

| パス | 役割 | 取扱い |
|---|---|---|
| `README.md` | プロジェクト入口。概要と主要文書へのリンク | 最初に読む |
| `DIRECTORY_GUIDE.md` | 本文書。ディレクトリとデータ責務の説明 | 構成変更時に更新 |
| `GPT_PROGRESS_REPORT.md` | 現在状況、検証値、残課題、時系列の作業報告 | まとまった作業ごとに更新 |
| `AGENTS.md` | AIエージェントが守る継続運用ルール | 作業開始前に読む |
| `game/` | Godotゲーム本体 | 実行・実装の中心 |
| `シナリオ/` | シナリオ制作原本と共通制作資料 | 原本側。取込先と区別する |
| `session-logs/` | ローカル実行ログ | Git共有対象外 |

## `game/` — Godotゲーム本体

| パス | 役割 | 主な内容・注意 |
|---|---|---|
| `game/project.godot` | Godot 4プロジェクト定義 | Godotから開く入口 |
| `game/export_presets.cfg` | Export設定 | 実行ファイル自体はGitへ含めない |
| `game/scenes/` | Godotシーン | 現在の入口は `main.tscn` |
| `game/scripts/` | GDScript実装 | ロジックとUIを責務別に分離 |
| `game/data/` | schema、ルール、シナリオ取込データ、各種マスター | 原本ではなくゲーム実行用 |
| `game/assets/` | Godot実行時に読む正式アセット | 背景、人物、音声、フォント、UI素材 |
| `game/art_source/` | 画像の制作元、master、候補、プロンプト記録 | runtime用の最終配置先と混同しない |
| `game/ui/` | FontFile・Theme等のGodotリソース | 正式タイポグラフィとTheme |
| `game/tests/` | headlessテストとスクリーンショット撮影ハーネス | 変更に対応するrunnerを実行する |
| `game/tools/` | Python、PowerShell、Godotの制作・検証ツール | import、validate、画像・音声生成など |
| `game/docs/` | 詳細仕様、設計判断、統合・検証レポート | 実装判断の根拠を残す |
| `game/builds/` | Windows Export | ローカルのみ。Git共有対象外 |
| `game/.godot/` | Godot import cache | 自動生成。Git共有対象外 |
| `game/.codex_tmp/`, `game/tmp/` | 一時制作物 | 正式成果物へ採用した後は残さない |
| `game/session-logs/` | 実行・撮影ログ | Git共有対象外 |

## `game/scripts/` — 実装責務

| パス | 役割 |
|---|---|
| `game/scripts/core/` | アプリケーション全体の基盤・共有状態 |
| `game/scripts/models/` | プレイヤーや探索者などのデータモデル |
| `game/scripts/rules/` | Original Rule v2の判定、成長、頁経済、遺物等 |
| `game/scripts/save/` | セーブ、ロード、migration、互換性 |
| `game/scripts/scenario/` | scenario repository、runner、effect・condition処理 |
| `game/scripts/services/` | 抽選や音響など、複数画面から利用するサービス |
| `game/scripts/ui/` | 画面、共通UI部品、Theme補助、演出 |
| `game/scripts/v3/` | Original Rule v3専用。rule、model、Journey、戦闘、save、flow、UIをv1/v2から分離 |

重要原則は、UI側でゲームロジックを再実装しないことです。判定、報酬、保存、抽選の正は各runtime/service側に置きます。

## `game/data/` — 実行データ

| パス | 役割 |
|---|---|
| `game/data/config/scenario.schema.json` | 凍結済みcanonical scenario schema 1.0 |
| `game/data/config/scenario_v2.schema.json` | Original Rule v2用のdraft schema。未凍結 |
| `game/data/scenarios/` | canonical v1のゲーム取込済みSCN_001〜003 |
| `game/data/scenarios_v2/` | Original Rule v2用シナリオ。現在SCN_001・002と開発テスト |
| `game/data/rules/` | Original Ruleのルール・職業・技能・抽選pool |
| `game/data/assets/` | 正式アセットmanifestとschema |
| `game/data/ui/visual_mappings.json` | scenario IDと背景・立ち絵・音響の対応。scenario schemaへ表示都合を混入させないための層 |
| `game/data/occupations/`, `game/data/skills/` | 旧系統を含む職業・技能マスター |
| `game/data/v3/` | Original Rule v3専用のrules、equipment、spells、enemies、events |

`game/data/scenarios/`は取込生成物です。シナリオ本文を直す場合は、原則として先に`シナリオ/03_完成/`の正式原本を更新し、validator/importerを通します。

## `game/assets/` — 正式アセット

| パス | 役割 |
|---|---|
| `game/assets/audio/` | BGM・環境音・非言語ボイスキュー |
| `game/assets/backgrounds/` | 拠点・SCN固有背景の一部 |
| `game/assets/characters/` | ノクス、NPC、敵の透明立ち絵 |
| `game/assets/fonts/` | 同梱フォントとライセンス。日本語はNoto Serif、英字はEB Garamond |
| `game/assets/ui/` | 背景、真鍮枠、古紙、円環、アイコン等の正式UI素材 |
| `game/assets/endings/`, `evidence/`, `grimoire/`, `items/`, `lost/`, `magic/`, `pages/`, `scenario_thumbnails/`, `status/` | 今後の正式素材を役割別に置く予約先を含む |

正式アセットの管理情報は`game/data/assets/assets_manifest.json`を参照してください。文字や数値は画像へ焼き込まず、Godot Fontで表示します。

## `game/art_source/` — 制作元

- `backgrounds/`: 背景masterと採用候補
- `characters/`: ノクス等のmaster、reference、旧候補
- `ui/`: UIアイコン等の編集可能master
- `prompt_records/`: 生成時のプロンプト・モデル・反復記録
- その他: ending、evidence、item、page、thumbnail等の制作元配置先

ここにある画像は必ずしもruntime採用品ではありません。実ゲームで使うものは`game/assets/`へ配置し、manifestとvisual mappingを更新します。

## `game/docs/` — 仕様と報告

特に重要な文書:

- `claude_scenario_authoring_spec_v1.md`: canonical schema 1.0の正式シナリオ制作仕様
- `claude_scenario_authoring_spec_v2.md`: Original Rule v2用のdraft仕様
- `original_rule_system_v1.md`: Original Ruleの設計
- `save_system_v2_spec.md`: save v2仕様
- `original_rule_v2_midgame_loop_report.md`: 頁、記録抽選、SCN_002、遺物までの中期ループ
- `original_rule_v2_pc_visual_finish_report.md`: 最新PC UI仕上げと825 assertionsの検証記録
- `original_rule_v3_game_design.md`: 一本道Journeyを正とするOriginal Rule v3仕様
- `original_rule_v2_to_v3_migration_plan.md`: 独立game modeとしての共存・移行境界
- `original_rule_v3_vertical_slice_report.md`: v3実装内容、データ、画面、検証、未実装項目
- `scn001_integration_report.md`〜`scn003_integration_report.md`: canonical v1側の各統合結果
- `screenshots/pc_visual_finish_2026-08-15/after/`: Git共有している最新PC UI 5画面
- `screenshots/original_rule_v3_vertical_slice_2026-08-15/`: v3 PC 1600×900レビュー画像13枚（ローカル撮影成果物）

過去の大量スクリーンショットはローカルに残っていますが、共有リポジトリの容量を抑えるためGitでは除外しています。

## `シナリオ/` — 制作原本

| パス | 役割 |
|---|---|
| `シナリオ/00_共通仕様/` | 世界観、ゲームルール、制作・表記・権利・検証ガイド |
| `シナリオ/01_企画一覧/` | 初期企画、候補比較 |
| `シナリオ/02_制作中/` | 未完成シナリオの作業場所 |
| `シナリオ/03_完成/` | 正式完成原本。SCN_001「空室の灯」、SCN_002「蒐集家の家」、SCN_003「凪の鐘」 |
| `シナリオ/04_共通データ/` | アイテム、技能、状態、怪異出典、ノクス伏線の横断管理 |
| `シナリオ/templates/` | scene、ending、validation等の制作テンプレート |

## 生成物・共有対象外

次はローカルに存在してもGitHubへはPushしません。

- Windows EXE、`.tmp`、Export付随userdata
- `.godot/`、`.import`、`*.import`
- `.codex_tmp/`、session log、Python cache
- 過去のスクリーンショット一式とZIP
- `.env`、秘密鍵、資格情報

必要なWindows buildは、検証済みのソースからローカルで再Exportしてください。

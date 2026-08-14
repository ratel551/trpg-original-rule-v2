# TRPG

Godot 4系で動作する、テキスト中心の継続探索者型D100ホラーRPGです。現在はローカル・シングルプレイの縦切り版を対象にしています。

## 必要環境

- Godot Engine 4.6.x
- Python 3.10以降（シナリオ取込・検証ツールのみ）

## 起動

1. GodotのImportから、このフォルダの `project.godot` を選択します。
2. F6ではなくF5でプロジェクトを実行します。

コマンドラインでは次のように起動できます。

```powershell
Godot_v4.6.3-stable_win64.exe --path projects/TRPG/game --editor
```

テストは次のコマンドで実行します。

```powershell
Godot_v4.6.3-stable_win64_console.exe --headless --path projects/TRPG/game --script res://tests/test_runner.gd
Godot_v4.6.3-stable_win64_console.exe --headless --path projects/TRPG/game --script res://tests/ui_test_runner.gd
Godot_v4.6.3-stable_win64_console.exe --headless --path projects/TRPG/game --script res://tests/investigator_creation_test_runner.gd
Godot_v4.6.3-stable_win64_console.exe --headless --path projects/TRPG/game --script res://tests/scn001_test_runner.gd
Godot_v4.6.3-stable_win64_console.exe --headless --path projects/TRPG/game --script res://tests/scn002_test_runner.gd
Godot_v4.6.3-stable_win64_console.exe --headless --path projects/TRPG/game --script res://tests/scn003_test_runner.gd
python projects/TRPG/game/tools/validate_scenarios.py
python projects/TRPG/game/tools/explore_scenario.py projects/TRPG/game/data/scenarios/SCN_002.json
```

オリジナル環境音・キャラクターボイスキューの再生成:

```powershell
python projects/TRPG/game/tools/generate_audio_assets.py
```

制作仕上げの内容とレビュー画像は [docs/production_finish_report.md](docs/production_finish_report.md) を参照してください。

## 主人公とノクス

新規ゲームは、主人公名の登録、地図にない事務所でのノクスとの初対面、探索者記録の作成、調査を続ける動機の選択、最初の事件案内へ順に進みます。探索者作成は別人を作る画面ではなく、怪異による記憶・存在改変に備えて主人公自身をノクスの台帳へ固定する記録です。

導入の全体像とセーブ互換性は [docs/nox_prologue_flow.md](docs/nox_prologue_flow.md) を参照してください。

## 探索者作成と技能

新規探索者は、能力値決定後に職業技能ポイント `EDU×20` と興味ポイント `INT×10` を手動配分します。技能は33種、独自職業は11種です。作成時の通常上限は80で、おすすめ自動配分は任意の補助機能です。作成途中は自動保存されます。

正式仕様は [docs/investigator_creation_spec.md](docs/investigator_creation_spec.md) と [docs/skill_system_spec.md](docs/skill_system_spec.md) を参照してください。

Windowsデバッグビルドは、Export Templateを導入したGodotで次のように生成します。

```powershell
New-Item -ItemType Directory -Force projects/TRPG/game/builds
Godot_v4.6.3-stable_win64_console.exe --headless --path projects/TRPG/game --export-debug "Windows Desktop" builds/TRPG.exe
```

## シナリオ連携

シナリオ制作用の `../シナリオ/` は原本です。ゲームから直接変更しません。完成稿は `tools/import_scenarios.py` でMarkdown正本とJSONを照合し、canonical schema v1へ正規化して `data/scenarios/` へ取り込みます。詳細は [docs/scenario_integration.md](docs/scenario_integration.md) を参照してください。

正式シナリオ `SCN_001「空室の灯」`、`SCN_002「蒐集家の家」`、`SCN_003「凪の鐘」` をプレイできます。

SCN_003はv1.1へ更新済みです。主要NPC会話の段落送り、場面別の現在目的、探索・終盤・戦闘の音楽遷移、判定時の前面レイヤー修正を含みます。
統合結果は
[docs/scn001_integration_report.md](docs/scn001_integration_report.md)、
[docs/scn002_integration_report.md](docs/scn002_integration_report.md)、
[docs/scn003_integration_report.md](docs/scn003_integration_report.md)、
原本側への確定依頼は
[docs/scenario_change_requests.md](docs/scenario_change_requests.md)に記録しています。

正式シナリオ追加手順:

1. 完成フォルダを `../シナリオ/03_完成/` へ配置します。
2. `python tools/validate_scenarios.py <原本scenario.json>` で原本を検証します。
3. `python tools/import_scenarios.py` でMarkdown照合・正規化・生成を実行します。
4. `python tools/validate_scenarios.py` で生成済み全シナリオを検証します。
5. Godotヘッドレステストと経路探索を実行します。

## 現在の制限

- オンライン機能、外部認証、課金、実行時AI生成はありません。
- シナリオ開始時に開始支給品と探索者の所持品を個別選択できます。選ばなかった品はその調査へ持ち込まれません。
- SCN_001〜003のロケーション背景、主要NPC立ち絵、環境音、非言語ボイスキューを実装済みです。台詞の音声収録は今後の制作対象です。
- 原本の未確定数値・後遺は、正本にない値を補わず変更要求として管理します。
- 未使用作成ポイントを残した確定は初期設定で無効です。設定データで明示許可した場合だけ利用できます。

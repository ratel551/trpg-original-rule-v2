# TRPG Original Rule v2

Godotで制作中の、静かな宇宙的ホラーADV／TRPGプロジェクトです。

## 主要ディレクトリ

- `game/` — Godotプロジェクト、ゲームロジック、UI、正式アセット、テスト、仕様書
- `シナリオ/` — 共通仕様、企画、完成シナリオ原本
- `game/docs/claude_scenario_authoring_spec_v1.md` — canonical schema 1.0準拠のシナリオ制作仕様
- `game/data/assets/assets_manifest.json` — 正式アセット管理情報

## 現在の内容

- canonical schema 1.0
- Original Rule v2 runtime
- SCN_001「空室の灯」
- SCN_002「蒐集家の家」
- SCN_003「凪の鐘」
- 拠点、探索、探索者／成長、魔導書、帰還報酬のUI

Godotプロジェクトは `game/project.godot` から開けます。

## GPT・共同作業者向け

最初に次の2文書を確認してください。

- [DIRECTORY_GUIDE.md](DIRECTORY_GUIDE.md) — 各ディレクトリの役割と参照先
- [GPT_PROGRESS_REPORT.md](GPT_PROGRESS_REPORT.md) — 現在の実装状況、検証結果、残課題、継続作業ログ

このリポジトリで作業するAIエージェント向けの更新ルールは [AGENTS.md](AGENTS.md) に記載しています。

## 共有用スナップショットについて

このリポジトリにはソース、正式アセット、仕様書、シナリオ原本を含みます。容量の大きいWindows Export、Godotキャッシュ、一時作業データ、過去のスクリーンショット履歴は含めていません。直近のPC UI確認画像は `game/docs/screenshots/pc_visual_finish_2026-08-15/after/` に収録しています。

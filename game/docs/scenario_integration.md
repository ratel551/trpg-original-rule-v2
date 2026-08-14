# シナリオ連携

## 原本と取込先

- 原本: `projects/TRPG/シナリオ/03_完成/<scenario_folder>/scenario.json`
- 取込先: `projects/TRPG/game/data/scenarios/<scenario_id>.json`

原本はシナリオ制作担当の管理領域です。取込ツールは読取りだけを行い、原本へ書き戻しません。

## 手順

```powershell
python projects/TRPG/game/tools/import_scenarios.py `
  --source-root projects/TRPG/シナリオ/03_完成 `
  --output-dir projects/TRPG/game/data/scenarios
python projects/TRPG/game/tools/validate_scenarios.py
```

インポーターは候補をメモリ上でcanonical schema v1へ正規化し、構造と参照整合性を検証します。正常なデータだけを取込先へ生成し、結果を `import-log.json` に記録します。不正データは登録しません。

SCN_001のlegacy draft形式ではMarkdownを正本とし、JSONを索引・分岐データとして使用します。
README、シーン、結末、手掛かり、アイテム、NPC、場所、
`integration_manifest.md` の正式IDを相互照合します。原本ファイルのSHA-256は
生成データの `metadata.source_manifest` に保存します。

SCN_002以降は凍結済みcanonical schema `1.0`を直接制作します。仕様は
`docs/claude_scenario_authoring_spec_v1.md`を参照してください。

`DEV_TEST_001.json` は技術検証専用で、通常の正式シナリオ一覧には表示しません。
Debug画面からだけ明示的に起動できます。

状態付き経路探索は次のコマンドで実行します。

```powershell
python projects/TRPG/game/tools/explore_scenario.py `
  projects/TRPG/game/data/scenarios/SCN_001.json `
  --json projects/TRPG/game/docs/scn001_path_report.json
```

探索は条件、効果、全判定結果、戻り先、ループを状態として扱い、到達不能、
未参照、デッドエンド、未表示・未有効選択肢、重複効果を報告します。

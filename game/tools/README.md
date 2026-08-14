# シナリオツール

標準ライブラリだけで動作し、外部依存はありません。

- `import_scenarios.py`: `../../シナリオ/03_完成/*/scenario.json` を読取り、既定値補完と検証後に `../data/scenarios/` へ取込みます。原本は変更しません。
- `validate_scenarios.py`: 取込済みシナリオ、または引数で指定したJSONを検証します。
- `scenario_tools.py`: 共通の正規化・検証ロジックです。
- `explore_scenario.py`: 条件と状態を考慮して全シーン・結末の経路を上限付き探索します。

```powershell
python tools/import_scenarios.py
python tools/validate_scenarios.py
python tools/validate_scenarios.py path/to/scenario.json
python tools/explore_scenario.py data/scenarios/SCN_001.json
python tools/explore_scenario.py data/scenarios/SCN_001.json --json docs/scn001_path_report.json
```

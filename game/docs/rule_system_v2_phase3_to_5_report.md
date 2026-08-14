# Original Rule System Phase 3〜5 連続実装報告

日付: 2026-08-13  
状態: **Checkpoint A/B/C 全成功**

## 1. Checkpoint結果

| Checkpoint | 内容 | assertions | failures |
|---|---|---:|---:|
| A | Save v2 / Player / Investigator + Phase 1/2 + v1回帰 | 3,871 | 0 |
| B新規 | canonical scenario 2.0 / validator | 42 | 0 |
| C新規 | Original Scenario Runtime / DEV_TEST_V2 | 172 | 0 |
| 最終全11 suite | Phase 1〜5 + 全v1回帰 | **4,085** | **0** |

各checkpointはfailure 0を確認した後だけ次へ進んだ。

## 2. Save v2

rootは`save_version`、`saved_at`、`protagonist`、`investigators`、`active_session`、`scenario_history`、`migration_log`。

- protagonist: 主人公ID/名前、Nox affinity、active investigator ID、頁資産、解放、ending、図鑑、探索者archive、global progress
- investigators: ID keyの`legacy_v1`または`original_v2` recordと完全snapshot
- active session: schema majorと`v<major>:<scenario_id>` identity
- history: 同じscenario IDのv1/v2を別keyで保持
- legacy loader: 旧能力・技能・SAN・MP・確定rollを変換せず保持
- loss: 完全snapshot archive、active解除、growth points消去
- safe write: current + 3世代backup、temporary validation、backup fallback

詳細: `save_system_v2_spec.md`、`rule_system_v2_phase3_report.md`。

## 3. Schema v2

- 正本候補: `data/config/scenario_v2.schema.json`
- 状態: draft、未凍結
- v1正本とは別ファイル
- check: original / skill_any / automatic success / automatic failure
- result: resonance / connection / severance / erosion
- data-driven condition/effect、参照、重複、到達性validation
- Godot/Python validatorを分離実装
- repositoryはv1 legacy indexを維持しつつ複合identityを提供

詳細: `claude_scenario_authoring_spec_v2.md`、`rule_system_v2_phase4_report.md`。

## 4. Runtime dispatcher

```text
schema_major 1 -> Legacy runtime
schema_major 2 -> OriginalScenarioRuntime
```

v2ロジックを既存ScenarioRunnerへ混在させていない。v2はOriginalRuleRuntimeへ接続し、RNG、確率、結果をruntimeだけで決定する。

## 5. Original Scenario Runtime

- scene/choice/condition/navigation
- 4 outcome判定とeffect dispatch
- skill_any候補検証、master能力解決、選択技能だけの成長登録
- automatic checkのRNG非消費
- resource、status、inventory、magic、growth、Nox affinity
- erosion breakpointのscenario優先とcore fallback
- downed、明示回復、未回復loss
- ending/history/archive
- ACTIVE session save/resume
- 解決済みcheck再抽選禁止
- page fragment placeholder hook（実報酬なし）

詳細: `rule_system_v2_phase5_report.md`。

## 6. DEV_TEST_V2

`data/scenarios_v2/DEV_TEST_V2.json`は開発専用で、正式SCNではない。固定RNGでnormal 4結果、skill_any、自動判定、状態、資源、侵食限界、downed/recovery、growth、ending、loss、save/resumeを網羅する。

## 7. 最終検証

- Python v1 validator: DEV_TEST_001、SCN_001、SCN_002、SCN_003すべてOK
- Python v2 validator: DEV_TEST_V2 OK
- Godot editor filesystem/script scan: 成功
- Godot main scene headless smoke: 成功
- canonical schema v1 SHA-256: `01A77EC749C817D2BC0D4089158DC1128D8B6B4E73572B17EBF280349F5900FD`
- SCN_001/002/003の全integration test: 327 / 516 / 1,105 assertions、失敗0

SCNファイルには今回のPhase 3〜5作業による編集を加えていない。作業開始時点から存在したworktree差分は保持した。

## 8. 変更ファイル

Phase 3:

- `scripts/save/v2/save_v2_model.gd`
- `scripts/save/v2/save_v2_validator.gd`
- `scripts/save/v2/legacy_save_loader.gd`
- `scripts/save/v2/save_v2_loader.gd`
- `scripts/save/v2/save_dispatcher.gd`
- `scripts/save/v2/investigator_registry_service.gd`
- `scripts/save/v2/safe_save_v2_service.gd`
- `scripts/save/v2/save_v2_facade.gd`
- `tests/save_v2_test_runner.gd`
- `docs/save_system_v2_spec.md`
- `docs/rule_system_v2_phase3_report.md`

Phase 4:

- `data/config/scenario_v2.schema.json`
- `scripts/scenario/scenario_v2_validator.gd`
- `scripts/scenario/scenario_repository.gd`
- `tests/scenario_v2_validator_test_runner.gd`
- `tools/validate_scenarios_v2.py`
- `docs/claude_scenario_authoring_spec_v2.md`
- `docs/rule_system_v2_phase4_report.md`

Phase 5:

- `data/scenarios_v2/DEV_TEST_V2.json`
- `scripts/rules/v2/original_rule_runtime.gd`
- `scripts/scenario/original_scenario_session.gd`
- `scripts/scenario/scenario_v2_condition_evaluator.gd`
- `scripts/scenario/scenario_v2_effect_executor.gd`
- `scripts/scenario/original_scenario_runtime.gd`
- `scripts/scenario/scenario_runtime_dispatcher.gd`
- `tests/original_scenario_runtime_test_runner.gd`
- `docs/rule_system_v2_phase5_report.md`

## 9. 未解決・次へ進む前に必要な承認

- canonical schema 2.0 freeze
- v2 UI bridge / creation UI / check presentation
- 頁片economyとscenario draw
- 正式SCNの手動v2改訂
- v2 importer/normalizer
- Windows Export

UI大改修、判定演出、draw、SCN改訂、Export、commitは実施していない。

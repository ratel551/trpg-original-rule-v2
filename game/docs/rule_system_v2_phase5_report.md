# Original Rule System Phase 5 実装報告

日付: 2026-08-13  
対象: Original Scenario Runtime  
状態: **実装・固定RNG検証完了／UI未接続／正式SCN未移行**

## 結果

- schema major dispatcherを追加。v1はLegacy、v2はOriginalへ分離。
- scene navigation、choice、condition、Original Rule判定、4 outcome dispatch、effect、endingを実装。
- skill_anyは選択技能のmaster能力を使用し、選択技能だけを成長候補へ登録。
- 解決済みcheckをsessionへ保存し、save/resume後の再抽選を拒否。
- vitality/focus/erosion/boundary knowledge、downed、明示回復、侵食限界handler/fallback、状態、所持品、魔術、growth points、ロストarchiveを実装。
- 頁片はplaceholder hookだけを記録し、未実装報酬を付与しない。
- 開発専用`DEV_TEST_V2`を追加。SCN_001〜003は未変更。

## ランタイム構造

```text
ScenarioRuntimeDispatcher
├─ schema major 1 -> Legacy factory / ScenarioRunner
└─ schema major 2 -> OriginalScenarioRuntime
   ├─ OriginalRuleRuntime
   ├─ ScenarioV2ConditionEvaluator
   ├─ ScenarioV2EffectExecutor
   ├─ OriginalScenarioSession
   └─ InvestigatorRegistryService
```

UIは確定済みpayloadを表示するだけであり、判定・乱数・効果を所有しない。

## DEV_TEST_V2

固定RNGで次を検証した。

- normal checkと4結果
- structured skill levelによる成功率
- skill_anyと選択技能だけのused skill登録
- automatic success/failureのRNG非消費
- status、vitality、focus、erosion、boundary knowledge
- scenario erosion breakpointとcore fallback
- downed、回復、critical injury
- item、magic、Nox affinity、hook
- growth、persistent/temporary status、ending
- loss、完全snapshot archive、active解除
- ACTIVE session JSON round trip、scene/flags/resolved check/used skills復元
- 解決済みcheckの再抽選禁止

Phase 5: **172 assertions / 0 failures**。

全11 suite: **4,085 assertions / 0 failures**。

## 変更

- `data/scenarios_v2/DEV_TEST_V2.json`
- `scripts/rules/v2/original_rule_runtime.gd`
- `scripts/scenario/original_scenario_session.gd`
- `scripts/scenario/scenario_v2_condition_evaluator.gd`
- `scripts/scenario/scenario_v2_effect_executor.gd`
- `scripts/scenario/original_scenario_runtime.gd`
- `scripts/scenario/scenario_runtime_dispatcher.gd`
- `tests/original_scenario_runtime_test_runner.gd`

## 未実装

- v2 UI接続と判定演出
- 正式SCNのv2改訂
- 頁片実報酬とscenario draw
- v2 importer/normalizer
- Windows Export

禁止されたUI大改修、判定演出、draw、Export、commitには進んでいない。

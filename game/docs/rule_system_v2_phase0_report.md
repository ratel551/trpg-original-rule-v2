# 基幹ルール全面改修 Phase 0 調査・設計報告

> 2026-08-13追記: 本文はPhase 0完了時点の履歴である。技能配分、成長点持越し、downed、侵食100 fallbackを含むPhase 1確定内容と実装結果は`rule_system_v2_phase1_report.md`を正とする。

更新日: 2026-08-13  
対象: `projects/TRPG/game`  
状態: **調査完了・実装未着手**

## 1. 結論

canonical schema 1.0を変更せず、schema 2.0を別schema、別validator、別rulesetとして追加できる。ただし現行実装はschema versionによるruntime分離がなく、`ScenarioRunner`、`ModelFactory`、`AppState`、UIが旧ルール構造を直接参照している。最初にversion-awareな境界を作らず、既存クラスへv2分岐を足し続ける方法は危険である。

推奨構造:

```text
ScenarioRepository
  ├─ canonical 1.0 → LegacyScenarioValidator → LegacyRuleRuntime
  └─ canonical 2.0 → ScenarioV2Validator     → OriginalRuleRuntime

Rule runtime
  ├─ check resolution
  ├─ condition/effect adapter
  ├─ growth and ending resolution
  └─ UIへ確定済みpresentation modelを返す

UI
  └─ versionに依存しない表示modelだけを受け取る
```

Phase 0では既存コード、`scenario.schema.json`、SCN_001/002、save形式を変更していない。新規作成したのは設計文書だけである。

## 2. 調査対象

必読6文書に加え、次を確認した。

- `data/config/scenario.schema.json`
- `data/scenarios/DEV_TEST_001.json`, `SCN_001.json`, `SCN_002.json`, `SCN_003.json`
- `data/skills/skills.json`, `data/occupations/occupations.json`
- `scripts/core`, `models`, `save`, `scenario`, `services`
- `scripts/ui/app_controller.gd`
- 探索者作成、拠点、シナリオ一覧、探索、判定、状態、終了画面
- Python importer/validator
- core、探索者作成、UI、SCN_001～003のテスト

関連する既存設計として`architecture.md`、`save_format.md`、`data_schema.md`も確認した。

## 3. 現行アーキテクチャ

### schema／loader／validator

- v1 JSON Schemaの正本は`data/config/scenario.schema.json`。`schema_version`は`"1.0"`固定。
- Godotの`ScenarioRepository`は`data/scenarios`直下の全JSONを読み、`scenario_id`だけをkeyにする。v1/v2同一IDの共存はできない。
- Godotの`ScenarioValidator`は参照整合性を検査するが、JSON Schema本体を読まず、schema versionも検査しない。
- Pythonの`scenario_tools.py`は旧`"1"`を`"1.0"`へ正規化し、v1 effect/check/branchを前提とする。
- Python importer/validatorをv2へそのまま拡張すると、v1 normalizerの暗黙補完がv2へ混入するため、version dispatcherとv2専用moduleが必要。

### runtime

- `ScenarioRunner`がscene移動、check、growth mark、SAN損失、ending、ロスト、報酬移管を兼務する。
- `_perform_check()`は`DiceService.roll_d100()`とv1の5branchへ固定。
- `_resolve_target_option()`は日本語技能名、`@SAN`、`@IDEA`、`@LUCK`、`@KNOWLEDGE`、`@STAT*倍率`を直接解釈する。
- `EffectExecutor`はHP/SAN/MP、D100式amount、旧growth markを直接操作する。
- `ConditionEvaluator`は`attributes`、表示名keyの`skills`、`current_<resource>`を読む。
- `GrowthService`は出目1/100のmarkと、生還時1D10成長に固定。

### investigator／save

- `ModelFactory.new_investigator()`はSTR等8能力からHP、SAN、MP、Idea、Luck、Knowledgeを計算する。
- `investigator.skills`は日本語表示名key、`skill_breakdown`は技能ID key。
- `InvestigatorCreationService`はEDU×20、INT×10、技能値上限80のポイント配分。
- save envelopeはversion 1で、`player_account`、`investigator`、`scenario_session`の3層。
- 現行でも3層は分かれているが、プロローグ文言とUIは主人公と探索者を同一人物として扱う。
- `ScenarioMigration`はACTIVE snapshotだけを最新版へ更新できる。schema majorを判別せず、同じscenario IDなら置換するため、v2導入前にmajor guardが必須。
- migrationはresolved checkから`_check_completed_...`を復元し、再実行を防いでいる。この性質はv2でも維持すべき。

### UI

- `app_controller.gd`は探索者作成、能力表示、HP/SAN/MP差分、D100演出、結果名、成長候補を直接構築する。
- `DiceRollPanel`と`D100ThreeDView`は旧ルール専用。
- `InvestigatorStatusPanel`と`NoxStatusSummary`はHP/SAN/MPを直接参照。
- 設定は`dice_speed`だけで、v2が要求するnormal/fast/skip modeを持たない。
- Nox拠点、背景主導、レスポンシブ、立ち絵構造はルールから独立しており、そのまま再利用できる。

## 4. 現行基準テスト

2026-08-13に現行worktreeで再実行した。

| suite | assertions | failures |
|---|---:|---:|
| core | 135 | 0 |
| investigator creation / skills | 394 | 0 |
| UI | 292 | 0 |
| SCN_001 | 327 | 0 |
| SCN_002 | 516 | 0 |
| SCN_003 | 1,105 | 0 |
| 合計 | **2,769** | **0** |

`python game/tools/validate_scenarios.py`は4ファイルすべて成功。Phase 1以降もv1 regressionとしてこの全suiteを削除・弱体化せず維持する。

## 5. 旧概念の参照箇所

以下は実行時に影響する主な正本。歴史的reportやスクリーンショットは削除せず、旧仕様の記録として残す。

### STR / CON / POW / DEX / APP / SIZ / INT / EDU

- データ: `data/skills/skills.json`（DEX式）、`data/scenarios/SCN_001.json`～`SCN_003.json`
- model/service: `model_factory.gd`, `investigator_service.gd`, `investigator_creation_service.gd`, `skill_catalog.gd`
- UI: `app_controller.gd`, `investigator_creation_screen.gd`
- test: `test_runner.gd`, `investigator_creation_test_runner.gd`, `ui_test_runner.gd`, `scn001_test_runner.gd`, `scn002_test_runner.gd`, `scn003_test_runner.gd`、各capture script
- docs: v1 scenario/creation/skill仕様、既存integration/verification文書

### SAN

- schema/data: v1 schemaの`san` check、`damage_san`/`restore_san`、全正式シナリオのSAN check
- model/service: `model_factory.gd`, `investigator_service.gd`
- runtime: `scenario_runner.gd`, `effect_executor.gd`
- UI: `app_controller.gd`, `dice_roll_panel.gd`, `ending_summary_panel.gd`, `history_log_panel.gd`, `investigator_status_panel.gd`, `nox_status_summary.gd`, `nox_investigation_screen.gd`, `palette.gd`
- test: core、creation、UI、SCN_001～003、UI capture

### MP

- schema/data: v1 schema、DEV_TEST_001
- model/runtime: `model_factory.gd`, `effect_executor.gd`
- UI: status/summary/ending/history/investigation/creation、`app_controller.gd`, `palette.gd`
- test: core、UI、SCN_002/003

### Idea / Luck / Knowledge

- data: SCN_001～003の`@IDEA`等、技能masterの説明／式
- model/runtime: `model_factory.gd`, `scenario_runner.gd`
- UI: `app_controller.gd`, `investigator_creation_screen.gd`
- test: core、creation、UI

### Cthulhu Mythos skill

- data: `skills.json`の`cthulhu_mythos`、SCN_001の関連記述
- service: `investigator_service.gd`の特殊技能加算とmax SAN再計算
- UI: `app_controller.gd`, `investigator_creation_screen.gd`
- test: `investigator_creation_test_runner.gd`

### D100と旧結果

- rule: `dice_service.gd`, `scenario_runner.gd`, `growth_service.gd`
- UI: `dice_roll_panel.gd`, `d100_3d_view.gd`, `app_controller.gd`, `history_log_panel.gd`, `tutorial_overlay.gd`, UI sound hooks
- schema/data: v1 schema、全v1 scenarioの`critical/special/success/failure/fumble`
- tests: core、creation、UI、SCN_001～003、D100 capture
- docs: architecture、roadmap、v1 authoring/skill、integration/verification

### 旧技能成長

- schema: v1の`growth_eligible`と`mark_growth`
- session: `growth_marks`
- runtime: `scenario_runner.gd`, `growth_service.gd`, `effect_executor.gd`
- investigator: `skill_breakdown.growth_points`
- UI: `app_controller.gd`の成長候補・結果表示
- tests: core、creation、SCN_001～003

v1用の上記コードとtestは削除しない。v2側の同名概念と混線しないよう、Legacy runtime境界の内側へ隔離する。

## 6. 影響ファイル案

### 変更せず凍結維持

- `data/config/scenario.schema.json`
- `docs/claude_scenario_authoring_spec_v1.md`
- `data/scenarios/SCN_001.json`, `SCN_002.json`（Phase 10まで）
- v1 test runner一式
- 既存saveの確定履歴

### 新規追加予定

| ファイル／領域 | 役割 |
|---|---|
| `data/config/scenario_v2.schema.json` | canonical v2 JSON Schema |
| `data/rules/original_rule_system_v1.json` | 確率、難易度、成長、侵食、頁config |
| `data/skills/skills_v2.json` | 新技能と対応能力 |
| `data/occupations/occupations_v2.json` | 新職業仕様、未確定解消後 |
| `data/scenarios_v2/` | v2 scenarioをv1と分離 |
| `scripts/rules/v2/` | check、growth、combat、resource、reward |
| `scripts/scenario/scenario_v2_validator.gd` | v2 runtime validation |
| `scripts/save/save_migration_v1_to_v2.gd` | account安全移行とlegacy保持 |
| `scripts/ui/components/boundary_check_panel.gd` | v2境界円環演出 |
| `tests/rules_v2_test_runner.gd`等 | v2専用決定的test |
| `tools/scenario_v2_tools.py` | v2 import/validation |

### 後続Phaseで修正予定

| ファイル | 変更内容 |
|---|---|
| `scenario_repository.gd` | schema version-aware dispatch／複合key |
| `app_state.gd` | ruleset factory、cross-version開始guard |
| `model_factory.gd` | v1 factory温存、v2 factory分離 |
| `save_service.gd` | save v1/v2読み分けと非破壊upgrade |
| `scenario_migration.gd` | schema majorを越えたsnapshot置換禁止 |
| `scenario_runner.gd` | v1 runnerとして固定またはadapter化 |
| `condition_evaluator.gd`, `effect_executor.gd` | version別実装へ分離 |
| `investigator_service.gd` | legacyとv2 investigatorのdispatch |
| `investigator_creation_screen.gd` | v2能力・技能作成UI |
| `app_controller.gd` | presenter経由でv1/v2表示を切替 |
| status/summary/ending UI | vitality/focus/erosion/boundary knowledge対応 |
| settings UI | 判定演出normal/fast/skip |
| prologue docs/UI | 主人公と探索者の同一人物表現を修正 |

## 7. canonical schema 2.0設計案

詳細は`claude_scenario_authoring_spec_v2.md`。中核判断は次のとおり。

- v1 schemaを拡張せず、別ファイル`scenario_v2.schema.json`とする。
- `ruleset_id: original_rule_system_v1`を必須にする。
- v2 check resultは`resonance/connection/severance/erosion`の4branch。
- 技能は`skill_ids`、能力は`ability_id`で参照する。
- SAN checkと`@...` tokenを廃止する。
- `difficulty`と`scenario_modifier`をcheckへ明示する。
- 装備・状態補正はruntimeが所有データから集計し、内訳をresolutionへ保存する。
- `resolution_mode`でrandom／自動成功／自動失敗／強制結果を区別する。
- scene、choice、return、任意退去、立ち絵の安全な構造は維持する。
- v2 statusは構造化modifierを持てる。
- item、magic、enemy、reward、loss reason、侵食100処理をdata-drivenにする。

## 8. rule config案

正本候補は`data/rules/original_rule_system_v1.json`。含める項目:

- base rate、能力倍率、技能倍率、成功率clamp
- 共鳴／侵食sample範囲
- 臨界演出margin
- difficulty modifier
- 能力作成初期値、ポイント、上下限
- growth cost
- erosion threshold
- equipment slot
- 頁片→頁、頁→抽選の交換値
- 結果別の基本頁片報酬
- 将来、downed復帰規則とduplicate conversion

乱数serviceは`sample_1_to_100()`とRNG注入を持ち、UIへ公開しない。testは固定seedよりもforced sampleまたはinjectable RNGを優先する。

## 9. 新旧save構造案

### 方針

- 既存`save_version: 1`を読み続ける。
- v2書込み開始時は`save_version: 2`を新設し、v1 loaderを削除しない。
- 旧ファイルを上書きする前に世代バックアップを作る。
- STR等から新能力への数値変換は行わない。
- ACTIVEなv1 scenario sessionはv1 snapshotとv1 investigatorで最後まで継続する。

### save version 2候補

```json
{
  "save_version": 2,
  "saved_at": "ISO-8601",
  "player_account": {
    "account_data_version": 2,
    "player_id": "player_...",
    "display_name": "主人公名",
    "nox_affinity": 0,
    "scenario_unlocks": [],
    "page_fragments": 0,
    "pages": 0,
    "encyclopedia": [],
    "discovered_endings": [],
    "historical_investigators": [],
    "global_progress": {},
    "settings": {}
  },
  "investigator": {
    "investigator_data_version": 2,
    "ruleset_id": "original_rule_system_v1",
    "investigator_id": "investigator_...",
    "name": "探索者名",
    "occupation_id": "...",
    "abilities": {"body": 3, "agility": 3, "sense": 3, "intellect": 3, "will": 3, "social": 3},
    "skills": {"observation": 0},
    "resources": {"vitality": 16, "max_vitality": 16, "focus": 6, "max_focus": 6, "erosion": 0, "boundary_knowledge": 0},
    "equipment": {"weapon": "", "armor": "", "tools": [], "relic": ""},
    "inventory": [],
    "magic": [],
    "conditions": [],
    "relationships": {},
    "attempted_scenarios": [],
    "status": "ACTIVE"
  },
  "scenario_session": {
    "session_data_version": 2,
    "ruleset_id": "original_rule_system_v1",
    "scenario_schema_version": "2.0",
    "resolved_check_ids": [],
    "resolution_history": [],
    "used_skill_ids": [],
    "growth_points_awarded": 0,
    "growth_points_spent": 0,
    "reward_log": [],
    "migration_log": []
  },
  "legacy": {
    "source_save_version": 1,
    "archived_investigator": {},
    "migration_decision": "manual_recreation_required"
  }
}
```

既存3レイヤーを維持し、各レイヤーへdata versionとrulesetを加える。`legacy`は旧探索者をv2数値へ変換せず保存するための任意領域。

### 旧探索者の推奨扱い

1. ACTIVEなv1 sessionがある場合は一切変換せず、Legacy Runtimeで継続する。
2. session終了後またはsessionなしの場合、旧探索者を歴代記録へ完全snapshotとして保管する。
3. プレイヤーへ新ルール用探索者の手動作成を案内する。
4. 名前、年齢、職業表示名を入力補助としてコピーしてよいが、能力と技能値はコピーしない。
5. プレイヤーが確認して新探索者を確定するまで旧探索者を削除しない。

この方法は推測変換を避け、旧探索者の物語記録も保持できる。旧探索者でv2 scenario、新探索者でv1 scenarioを実行するcross-ruleset adapterは作らない。

### 主人公側で安全に移行可能な項目

- player ID、表示名、作成日時
- Nox affinity
- discovered endings、completed scenarios、titles、encyclopedia
- historical investigators
- global progressとsettings

頁片、頁、scenario unlockは新規0／初期解放configから開始し、過去の結果から遡及計算しない。遡及報酬を行う場合は別の明示方針が必要。

## 10. SCN_001のv2移行問題

現状: 10 scenes、21 checks、6 endings。check内訳はskill 9、skill_any 4、characteristic 1、skill_or_characteristic 1、SAN 4、action 1、hazard 1。

| 問題 | 理由 | 必要作業 |
|---|---|---|
| SAN check 4件 | v2にSAN判定がない | will／erosion eventとして各場面を再設計 |
| `@IDEA` | 新能力へ一意変換できない | 文脈ごとにintellect/sense/intuitionを選ぶ |
| `@POW*5` | 数式体系が廃止 | will能力判定として再調整 |
| 日本語技能名 | v2はID参照 | 文脈確認付きで新技能IDへ編集 |
| 5branch→4branch | 特別成功と失敗の意味が異なる | 各branch本文/effectを再編集 |
| HP damage/heal | vitalityの規模が異なる | 軽傷HP-1を含め再バランス |
| e_linger SAN/effect | erosionと永続状態へ分解が必要 | 数値・状態・lossとの関係を再設計 |
| ロスト`e_vanish` | loss reasonがない | `disappearance`を明示 |
| 旧成長mark | v2成長点方式と異なる | ending rewardとused skillsへ置換 |
| item category | `key_item`, `document`がv2 enum外 | `tool`＋tagへ編集 |

技能対応候補は移行の出発点にすぎない。

| v1 | v2候補 | 注意 |
|---|---|---|
| 目星 | observation | 比較的直接 |
| 聞き耳 | listening | 比較的直接 |
| 図書館 | investigation / academics | 資料探索か学術理解かで変わる |
| 心理学 | psychology | 比較的直接 |
| 説得 | persuasion | 比較的直接 |
| 言いくるめ | deception / persuasion | 嘘か即興説明かで変わる |
| 鍵開け | craft / technology | 手作業か機構理解かで変わる |
| 応急手当 | medicine | 難易度と効果の再調整が必要 |
| 回避 | evasion | 比較的直接 |

## 11. SCN_002のv2移行問題

現状: 13 scenes、21 checks、7 endings。check内訳はskill 5、skill_any 8、characteristic 3、skill_or_characteristic 1、SAN 4。

| 問題 | 必要作業 |
|---|---|
| SAN check 4件とdamage_san 8件 | 個々をerosion増加、will判定、永続状態へ再設計 |
| `@IDEA` 3件、`@POW*5` 1件 | 場面ごとに新能力と難易度を選定 |
| 空間異常の失敗branch | erosion outcomeが物語上何を起こすか再執筆 |
| marked/keeper statuses | v2 modifier有無を構造化して確定 |
| `e_cataloged` | `otherworld_remaining`または`scenario_specific`を選定 |
| document/key_item | tool＋tagへ変更 |
| 7 endingの報酬 | growth points、頁片、境界知識を明示 |
| 既存記録・家系理解 | boundary knowledge増加条件を体系的理解に限定 |

SCN_001/002とも、JSONの機械変換ではなく正式なシナリオ改訂として扱う。v1原本、v1 import済みJSON、v1到達性testを残し、v2版へ別validation reportを作る。

## 12. migration時の共通リスク

- 同じscenario IDをrepositoryが上書きする。
- `ScenarioMigration`がACTIVE v1 snapshotを同ID v2へ差し替える。
- ending IDの共有で図鑑上のv1/v2発見を区別できない。
- attempted scenarioが同IDのv2再挑戦を意図せず禁止する。
- 旧日本語技能名と新技能IDが履歴表示で混在する。
- v1ロスト記録にはloss reason enumがない。
- 旧condition/statusの説明文を自動数値補正として解釈すると意味が変わる。
- 過去クリアへ頁片を遡及付与すると、ロードだけで報酬が発生する。

対策として、session/account履歴へ`scenario_schema_version`と`ruleset_id`を追加し、複合identityを使用する。ただし表示上は同一事件としてまとめるかを別途決定する。

## 13. 推奨実装順序

### Phase 1: rule core

- rule config loader
- success rate計算、clamp、difficulty、modifier内訳
- injectable RNG、4 outcome、臨界演出flag
- erosion threshold、vitality、focus
- unit testのみ。既存runtimeへ接続しない

### Phase 2: investigator model

- 技能配分・職業の未確定事項を承認
- v2 skill/occupation master
- v2 investigator factoryとvalidation
- 主人公／探索者の語義をUI非依存で分離

### Phase 3: save/migration

- save v1 readerを温存
- save v2 envelopeとversion dispatcher
- legacy snapshot/archive、手動再作成フロー
- ACTIVE v1 session継続test、冪等test

### Phase 4: canonical schema v2

- `scenario_v2.schema.json`
- Godot/Python v2 validator
- 最小fixture、完全fixture、参照・到達性test
- この段階までschemaをFROZENにしない

### Phase 5: scenario runtime

- OriginalRuleRuntime
- v2 condition/effect/check/ending
- used skills、growth reward、downed、erosion limit
- v1 runner regressionを同時実行

### Phase 6: creation UI

- 6能力の3開始＋12配分
- v2技能、職業、派生値
- 主人公と探索者を別人物として説明
- PC/430px regression

### Phase 7: check presentation

- D100を使用しない境界円環
- normal/fast/skip
- critical presentation、共鳴／侵食演出
- UIは確定resolutionだけを受け取る

### Phase 8: progression/resources

- growth points配分
- boundary knowledge、magic、equipment
- loss reasonと歴代探索者snapshot
- 頁片→頁変換

### Phase 9: scenario draw

- unlock master、rarity pool、率config
- duplicate conversion
- 初期10本＋最終1本の解放
- リアルマネー導線なしをtest

### Phase 10: SCN migration

- SCN_001を手動改訂・全ending再検証
- SCN_002を手動改訂・全ending再検証
- v1版を削除せず、version-awareに共存
- SCN_003以降は別途承認後

### Phase 11: documentation/test/export

- v2 authoring spec凍結
- 全v1＋v2 regression
- save互換fixture
- PC/モバイルUI review
- Windows exportと実起動

## 14. Phaseごとの停止条件

- Phase 1: 数式、clamp、4結果、RNG決定性が合格。
- Phase 2: 技能作成と職業仕様の未確定が0。
- Phase 3: v1 saveを失わず、ACTIVE結果を再実行しない。
- Phase 4: schema v1 hash不変、v2 schema/validator一致。
- Phase 5: v1 2,769 assertions以上を維持し、v2 core test合格。
- Phase 6/7: 1600×900、1280×720、430×932で操作可能。
- Phase 8/9: 所有先と二重報酬がない。
- Phase 10: 全scene/ending到達とシナリオ監修完了。
- Phase 11: 通常起動、save継続、Windows EXE起動。

## 15. 未確定・承認が必要な事項

1. 新規探索者の技能レベル配分と職業効果。
2. 成長点を次シナリオへ持ち越せるか。
3. downedからの標準復帰条件。
4. 初期の武器・防具・敵ダメージ基準。
5. 侵食100時にscenario指定が欠けた場合のfallback。
6. scenario drawの正式名称、排出率、重複変換。
7. 初期10本と最終1本のscenario ID。
8. v1/v2同一事件のending図鑑を統合するか。
9. 旧クリア実績へ頁片を遡及付与するか。推奨は付与しない。
10. 旧探索者を歴代記録へ移して新規作成する提案の正式承認。

## 16. 今回の変更と禁止事項確認

新規文書:

- `docs/original_rule_system_v1.md`
- `docs/claude_scenario_authoring_spec_v2.md`
- `docs/rule_system_v2_phase0_report.md`

未実施:

- canonical schema 1.0変更
- schema 2.0 JSON Schema実装
- runtime/UI/save変更
- SCN_001/002変換
- 既存テスト削除
- 外部アセット／フォント追加
- commit

Phase 0はここで停止する。

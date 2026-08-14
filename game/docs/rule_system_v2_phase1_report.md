# Original Rule System Phase 1 実装報告

> 2026-08-13追記: 本文はPhase 1完了時点の履歴である。技能・職業master、v2探索者model、draft/finalize、snapshotの実装結果は`rule_system_v2_phase2_report.md`を正とする。

日付: 2026-08-13  
対象: Phase 1 Original Rule Core  
状態: **実装・単体検証完了／canonical schema 2.0未凍結**

## 1. 結論

従来D100/SAN系から独立したOriginal Rule Coreを、UIと既存`ScenarioRunner`へ接続しない純粋ロジック層として実装した。canonical schema 1.0、SCN_001/002/003、既存探索者の数値、既存セーブ形式は変更していない。

Phase 1追加testは214 assertions、失敗0。既存6 suiteは合計2,769 assertions、失敗0を維持した。v1 scenario validatorは4ファイルすべて成功し、凍結済み`scenario.schema.json`のSHA-256はPhase 0記録と同じ`01A77EC749C817D2BC0D4089158DC1128D8B6B4E73572B17EBF280349F5900FD`だった。

## 2. 変更ファイル

### 新規

- `game/data/rules/original_rule_system_v1.json`
- `game/scripts/rules/v2/original_rule_config.gd`
- `game/scripts/rules/v2/original_random_source.gd`
- `game/scripts/rules/v2/original_success_rate_calculator.gd`
- `game/scripts/rules/v2/original_result_resolver.gd`
- `game/scripts/rules/v2/original_rule_runtime.gd`
- `game/scripts/rules/v2/original_investigator_core.gd`
- `game/scripts/rules/v2/original_growth_core.gd`
- `game/scripts/rules/v2/original_skill_allocation_core.gd`
- `game/scripts/rules/v2/original_boundary_knowledge.gd`
- `game/scripts/rules/v2/original_loss_reason.gd`
- `game/scripts/scenario/scenario_identity.gd`
- `game/tests/rules_v2_test_runner.gd`
- `game/docs/rule_system_v2_phase1_report.md`

### 更新

- `game/scripts/models/model_factory.gd`: 新規scenario sessionへ`schema_major`を保存。
- `game/scripts/scenario/scenario_repository.gd`: 複合identity indexと検索APIを追加。既存`get_scenario(scenario_id)`は維持。
- `game/scripts/scenario/scenario_migration.gd`: 旧sessionのmajor=1補完とcross-major snapshot migration guardを追加。
- `game/docs/original_rule_system_v1.md`: Phase 1確定値、実装config、downed、erosion、成長持越しを反映。
- `game/docs/claude_scenario_authoring_spec_v2.md`: 実装済みcore contractとschema major境界を反映。ただしschemaは未凍結のまま。

上記3既存GDScriptには作業開始前から別作業の未コミット変更が含まれていた。Phase 1では該当箇所へ最小限の追記だけを行い、既存差分を取り消していない。

## 3. 実装構造

```text
original_rule_system_v1.json
        |
OriginalRuleConfig
        |
        +-- OriginalSuccessRateCalculator  純粋な成功率計算
        +-- OriginalResultResolver         注入RNGから4結果を確定
        +-- OriginalRuleRuntime            判定順序とpayloadを統括
        +-- OriginalInvestigatorCore       resource/downed/erosion遷移
        +-- OriginalGrowthCore             成長点とscenario単位使用技能
        +-- OriginalSkillAllocationCore    作成時10/5点配分
        +-- OriginalBoundaryKnowledge      特殊増加だけを許可
        +-- OriginalLossReason             共通ロスト理由

ScenarioIdentity
        +-- ScenarioRepository             v1:SCN_x / v2:SCN_x index
        +-- ModelFactory                   sessionへschema_major保存
        +-- ScenarioMigration              同一majorだけsnapshot更新
```

新runtimeからLegacyのD100、SAN、旧growth、hard/extreme/fumbleロジックは参照しない。既存`ScenarioRunner`にもversion分岐を追加していない。

## 4. Rule Config

数値正本は`game/data/rules/original_rule_system_v1.json`。主要値:

| 項目 | 値 |
|---|---:|
| base success rate | 30 |
| ability 1点 | +5 |
| skill Lv 1 | +8 |
| success rate clamp | 5～95 |
| easy / normal / hard / extreme / anomalous | 0 / 10 / 25 / 40 / 55 |
| resonance / erosion領域 | 各3 |
| critical margin | ±3 |
| 能力作成 | 全3＋12点、作成上限8、絶対上限10 |
| 技能 | Lv0～5、作成上限4 |
| 職業／自由技能ポイント | 10 / 5 |
| growth cost | 1 / 2 / 3 / 5 / 8 |
| vitality | 10 + body×2 |
| focus | 3 + will |
| downed復帰 | vitality 1 |
| erosion | 0～100 |
| boundary knowledge | 0～10 |
| 頁片→頁 | 10 |

loaderは必須数値、5難易度、5段階成長コスト、erosion threshold配列を検証する。

## 5. 判定コア

実装順序:

1. `automatic_success` / `automatic_failure`を評価。自動結果はRNGを消費せず、技能使用を記録しない。
2. raw success rateを計算。
3. 5～95へclamp。
4. 注入されたRNGから1～100を1回だけ取得。
5. resonance領域、erosion領域を先に評価。
6. 通常のconnection / severanceを評価。
7. 成功率境界±3の`is_critical_margin`を計算。結果自体は変更しない。

payloadは`schema_major`、check/ability/skill ID、raw/final rate、difficulty、random value、result、critical flag、modifier内訳、使用技能登録結果、自動結果フラグを返す。UIで成功率や結果を再計算する必要はない。

## 6. 探索者・成長コア

- 技能初期配分は職業10点、自由5点。職業枠は許可技能だけ、自由枠は通常技能だけ。
- 両枠合算の作成時技能Lvは4以下。Lv5は成長だけ。
- 最終確定時は10/5点を使い切っていることを検証。
- `boundary_knowledge`は初期技能点、growth points、used skillへ混在させない。
- growth pointsは探索者辞書へ保持し、未使用分を持越す。
- 成長候補は現在sessionの`used_skill_ids`だけ。別sessionの履歴は引き継がない。
- ロスト確定時はgrowth pointsを0にし、主人公側へ移さない。

## 7. downed・erosion・ロスト

- vitalityが0へ到達すると`downed`。負値へは保持せず、overkill即死はない。
- `downed`と`erosion_collapse`は通常行動不可。
- downed復帰は明示許可時のみ、標準vitality 1。任意で`critical_injury`を同時付与できる。
- 未復帰downedを終了解決すると`death`。
- erosion 99ではbreakpointなし。100到達時に`erosion_breakpoint`を一度発火。
- scenario handlerがある場合はそれを優先し、fallbackを重ねない。
- handlerなしでは`erosion_collapse`。明示許可がなければ解除不可。
- 終了時まで未解除なら`erosion_transformation`。
- 共通loss reason 6種をenum相当で管理する。

## 8. schema majorとmigration guard

- identityは`v<schema_major>:<scenario_id>`。例: `v1:SCN_001`, `v2:SCN_001`。
- repositoryは複合identity indexを持つ。既存scenario ID検索はそのまま残す。
- 新規sessionはsnapshot対象scenarioから`schema_major`を保存。
- 旧sessionに`schema_major`がなければ1を補完。このmigrationは冪等。
- snapshot自動更新はsessionと最新版scenarioが同一majorの場合だけ。
- v1 ACTIVE sessionをv2 snapshotへ更新しない。
- 旧探索者能力から新6能力への自動変換は実装していない。

## 9. テスト結果

### Phase 1追加

| suite | assertions | failures |
|---|---:|---:|
| Original Rule Core | **214** | **0** |

対象には数式、全難易度、clamp、全modifier、自動結果、RNG注入と1回制約、4結果、critical margin、vitality/focus、全侵食段階、99/100、scenario handler優先、collapse、downed復帰、critical injury、全loss reason、growth蓄積・持越し・全コスト、Lv4/5、scenario単位used skills、技能初期10/5点配分、境界知識、identity、旧save補完、cross-major blockを含む。

### 既存v1回帰

| suite | assertions | failures |
|---|---:|---:|
| core | 135 | 0 |
| investigator creation / skills | 394 | 0 |
| UI | 292 | 0 |
| SCN_001 | 327 | 0 |
| SCN_002 | 516 | 0 |
| SCN_003 | 1,105 | 0 |
| 合計 | **2,769** | **0** |

`python game/tools/validate_scenarios.py`:

- `DEV_TEST_001.json`: OK
- `SCN_001.json`: OK
- `SCN_002.json`: OK
- `SCN_003.json`: OK

## 10. 未実装事項

Phase 1の停止条件に従い、以下は実装していない。

- canonical schema 2.0 JSON Schema、normalizer、validator、importer
- SCN_001/002/003のv2化、新規v2 scenarioデータ
- Original Rule Runtimeとscene navigation/effect/endingの統合
- save version 2 envelope、legacy archive、runtime dispatcher
- v2探索者factory、技能／職業master、探索者作成UI
- v2 condition/effect/status/item/magic/enemy実処理
- 戦闘、判定円環、頁片、頁、シナリオ抽選のUI／runtime
- UI大改修、Windows Export

## 11. Phase 2で必要な作業

1. `skills_v2.json`を作成し、20通常技能と能力対応をmaster化する。
2. `occupations_v2.json`を作成し、各職業の許可技能IDを確定する。
3. v1 factoryを温存したままv2専用investigator factory/model validatorを追加する。
4. 能力3開始＋12点、作成上限8、技能10/5点、Lv4上限をmodel testへ接続する。
5. vitality/focus/erosion/boundary knowledge、growth points、状態、装備placeholderの所有先を固定する。
6. 主人公と探索者の別所有をUI非依存modelで明示する。
7. Phase 2後もPhase 1の214と既存2,769 assertionsを同時実行する。

## 12. 懸念点

- repositoryの既存`scenarios` mapはscenario ID単独のため、同ID v1/v2を実際に同じdirectoryへロードすると最後の1件がlegacy検索を上書きする。Phase 1では複合indexを先行追加しただけで、ロードdirectory分離とruntime dispatcherは後続Phaseで必要。
- 既存save envelope自体にはまだsave/data version 2を導入していない。今回の`schema_major`補完はscenario session境界だけ。
- scenario handlerがerosion breakpointを処理した後の成否、解除、endingはv2 effect/runtime未実装。Phase 4～5で契約testが必要。
- `forced_result`はv2仕様案に残るがPhase 1の正式判定順序には含まれない。schema凍結前に採否とautomatic resultとの優先順位を確定する。
- 職業ごとの許可技能リストは未作成。配分エンジンと10/5点ルールだけ実装済み。

## 13. 禁止事項確認

- canonical schema 1.0変更なし
- v1 scenario変更なし
- 既存test削除・弱体化なし
- SCN_001/002/003 v2化なし
- UI大改修なし
- commitなし

Phase 1はここで停止する。

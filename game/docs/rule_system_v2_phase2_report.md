# Original Rule System Phase 2 実装報告

> 2026-08-13追記: 本文はPhase 2完了時点の履歴である。save version 2、legacy共存、主人公／探索者統合、backupの実装結果は`rule_system_v2_phase3_report.md`を正とする。

日付: 2026-08-13  
対象: Investigator Model / Skill & Occupation Master  
状態: **実装・単体検証完了／UI未接続／canonical schema 2.0未凍結**

## 1. 結論

Original Rule用の技能master、職業master、能力・技能draft、探索者factory、完全validation、self-contained snapshot、skill-any準備modelを、既存v1系から独立して実装した。

Phase 2追加testは734 assertions、失敗0。Phase 1は214 assertions、失敗0を維持し、既存v1回帰6 suiteも合計2,769 assertions、失敗0を維持した。

UI、SCN_001/002/003、canonical schema 2.0、v1 save envelope、Exportには接続していない。commitも行っていない。

## 2. 変更ファイル

### 新規data

- `game/data/rules/v2/skills.json`
- `game/data/rules/v2/occupations.json`

### 新規model／service

- `game/scripts/rules/v2/original_skill_catalog.gd`
- `game/scripts/rules/v2/original_occupation_catalog.gd`
- `game/scripts/rules/v2/original_ability_allocation_core.gd`
- `game/scripts/rules/v2/original_investigator_validator.gd`
- `game/scripts/rules/v2/original_investigator_factory.gd`
- `game/scripts/rules/v2/original_investigator_draft.gd`
- `game/scripts/rules/v2/original_investigator_snapshot.gd`
- `game/scripts/rules/v2/original_skill_check_selection.gd`

### 新規test／docs

- `game/tests/investigator_v2_test_runner.gd`
- `game/docs/investigator_creation_spec_v2.md`
- `game/docs/rule_system_v2_phase2_report.md`

### 更新

- `game/data/rules/original_rule_system_v1.json`: 名前上限30、年齢18～90を追加。
- `game/scripts/rules/v2/original_rule_config.gd`: 上記3項目を必須config化。
- `game/scripts/rules/v2/original_growth_core.gd`: 構造化skills/progressionとPhase 1 fixtureの両方へ対応。
- `game/scripts/rules/v2/original_boundary_knowledge.gd`: v2 `derived`へ対応。
- `game/scripts/rules/v2/original_investigator_core.gd`: v2 `derived/statuses/loss`へ対応。
- `game/scripts/rules/v2/original_loss_reason.gd`: v2 loss snapshotとgrowth消滅へ対応。
- `game/docs/original_rule_system_v1.md`
- `game/docs/claude_scenario_authoring_spec_v2.md`
- `game/docs/rule_system_v2_phase1_report.md`: Phase 2正本への案内を追記。

既存worktreeには本作業前から多数の未コミット差分が存在する。それらを削除、reset、上書きしていない。

## 3. 技能master

正本: `data/rules/v2/skills.json`

| ability | skill ID |
|---|---|
| sense | observation, listening, tracking, intuition |
| intellect | investigation, medicine, technology, academics, occult, appraisal |
| agility | stealth, craft, shooting, evasion |
| body | melee, athletics, endurance |
| social | persuasion, deception, psychology, intimidation |

合計21技能。各entryはID、表示名、能力、category、Lv0～5、作成可否、成長可否、説明を持つ。`boundary_knowledge`は含めない。

catalog validatorは必須field、ID重複、能力/category enum、Lv範囲、bool型、説明、boundary knowledge混入を検証する。

## 4. 職業master

正本: `data/rules/v2/occupations.json`

| ID | 表示名 |
|---|---|
| journalist | 記者 |
| doctor | 医師 |
| private_investigator | 私立探偵 |
| academic | 研究者 |
| engineer | 技術者 |
| security | 警備員 |
| writer | 作家 |
| photographer | 写真家 |
| civil_servant | 公務員 |
| antique_dealer | 古物商 |
| unemployed | 無職 |
| freelance | フリーランス |

各職業は説明、職業点許可技能、推奨技能、optional group、free slotsをdataとして持つ。職業ごとのコード分岐はない。

catalog validatorはID重複、全技能参照、creation許可、推奨技能のallowed内包、optional group ID/count/参照、free slots非負を検証する。

## 5. Investigator model

主要構造:

```text
investigator
├─ investigator_data_version / ruleset_id / schema_major
├─ investigator_id / name / age
├─ occupation_id / occupation_display_name / occupation_snapshot
├─ abilities {body, agility, sense, intellect, will, social}
├─ skills
│  └─ <skill_id>
│     ├─ level
│     ├─ occupation_points
│     ├─ free_points
│     ├─ growth_levels
│     ├─ growth_points_spent
│     └─ master_snapshot
├─ derived
│  ├─ vitality_max / vitality_current
│  ├─ focus_max / focus_current
│  └─ erosion / boundary_knowledge
├─ progression
│  ├─ unspent_growth_points
│  └─ used_skills_current_scenario
├─ inventory {weapon, armor, tools, relic, consumables}
├─ magic {learned_magic_ids}
├─ statuses / scenario_history
├─ loss {is_lost, loss_reason, lost_at, lost_scenario_id}
└─ created_at / updated_at
```

全21技能を0含めてsnapshotへ保存し、技能Lvの由来と当時の表示metadataを保持する。

## 6. Draft／finalize API

`OriginalInvestigatorDraft`:

- `create`
- `set_name`
- `set_age`
- `set_occupation`
- `increase_ability` / `decrease_ability`
- `allocate_occupation_skill` / `deallocate_occupation_skill`
- `allocate_free_skill` / `deallocate_free_skill`
- `reset_abilities` / `reset_skills`
- `validate_draft`
- `can_finalize`
- `finalize`
- ability／occupation／free points remaining取得

draftでは名前、職業、能力、技能、未使用点の未確定を許す。`validate_draft`は構造エラーと未完成項目を分離する。finalizeは完全validationを通過しない限り探索者を生成しない。

能力は全3＋12点、作成上限8、合計30。技能は職業10＋自由5、1点1Lv、合算作成上限4。全15点を使い切る必要がある。

## 7. 派生値

factory finalize時:

- vitality max/current = `10 + body × 2`
- focus max/current = `3 + will`
- erosion = 0
- boundary knowledge = 0
- unspent growth points = 0
- current scenario used skills = 空
- loss = false

年齢による能力補正はない。

## 8. Snapshot／save構造

`OriginalInvestigatorSnapshot`はdeep snapshot、JSON serialize、deserialize、構造validationを提供する。

- `schema_major: 2`必須。
- JSON round trip後の数値を整数へ正規化。
- abilities、skill breakdown、occupation、derived、schema majorを保持。
- current master変更で能力や技能Lvを再計算しない。
- current masterから消えた技能もロード時に削除・変換しない。
- strict creation/current-master validationと、self-contained load validationを分離。

既存`SaveService`はsave version 1のまま変更していない。v2 envelopeへの格納はPhase 3で行う。

## 9. Phase 1 core接続

Phase 1 coreをPhase 2 modelへ接続した。

- growth pointsは`progression.unspent_growth_points`へ保存。
- 使用技能は`progression.used_skills_current_scenario`へ保存。
- 成長時にlevel、growth levels、累計消費growth pointsを同時更新。
- boundary knowledgeは`derived.boundary_knowledge`へ保存。
- vitality/downedは`derived.vitality_current`と`statuses`を使用。
- loss時は`loss`を更新し、未使用growth pointsを消去。

Phase 1の既存214 assertions用fixture互換も維持した。

## 10. skill_any準備

`OriginalSkillCheckSelection`は候補技能を重複排除し、技能ID、表示名、対応能力、能力値、技能Lv、raw/final success rate、選択技能をまとめたUI非依存データを作る。

scenario runtimeへの接続と選択UIは未実装。

## 11. Validation／テスト結果

### Phase 2

| suite | assertions | failures |
|---|---:|---:|
| Investigator Model / Masters | **734** | **0** |

検証対象:

- 全21技能の一意性、field、能力、Lv、作成／成長可否
- 全12職業の一意性、全技能参照、optional group
- 能力初期3、12点、上限8、合計30、reset、過不足拒否
- 名前30文字、年齢18～90
- draft未完成許可とfinalize拒否
- 職業10点、自由5点、Lv4上限、Lv5拒否
- 職業外、unknown、負数、boundary knowledge拒否
- derived、progression、inventory、magic、loss初期化
- skill breakdownとmaster snapshot
- JSON round tripとmaster非依存load
- protagonist資産非変更
- skill-any選択model
- Phase 1 growth/boundary/downed/lossの構造化model対応

### Phase 1

| suite | assertions | failures |
|---|---:|---:|
| Original Rule Core | **214** | **0** |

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

Phase 1＋2＋v1総計: **3,717 assertions、失敗0**。

## 12. 未実装事項

- 探索者作成UI
- 旧探索者変換UI／能力技能変換
- save version 2 envelopeとsave dispatcher
- 主人公`active_investigator_id`の永続化orchestration
- scenario runtime接続
- canonical schema 2.0／validator／importer
- SCN_001/002/003 v2化
- 判定円環、頁片、scenario draw
- 魔術／装備UI
- Export

## 13. Phase 3で必要な事項

1. v1 readerを残したsave version dispatcherを作る。
2. v2 player account／investigator／scenario sessionのenvelope versionを確定する。
3. v2 investigator snapshotを世代backup付きで保存・復元する。
4. 主人公へ`active_investigator_id`だけを安全に関連付ける。
5. v1 ACTIVE sessionをLegacy Runtimeで継続し、majorを越えて更新しない。
6. 旧探索者を自動変換せず、legacy snapshot／歴代記録として保持する。
7. migrationの冪等性、確定済み判定非再実行、破損backup復旧をfixtureで検証する。
8. save v1実ファイルを上書きする前の退避方針を確定する。

## 14. 懸念点

- `optional_skill_groups`と`free_slots`はPhase 2ではUI提示用metadataであり、職業技能点の可否は`allowed_occupation_skills`だけで決まる。UI設計時に選択枠として強制するかは別途確定が必要。
- self-contained snapshotはcurrent masterから削除された技能も保持する。作成時strict validationとロード時保存優先validationを混同しないこと。
- `master_version`間のmigration規則は未実装。意味を変えるmaster変更は新versionと明示migrationが必要。
- 既存SaveServiceはv1の`derived_stats`等を要求するため、v2探索者をそのまま渡してはならない。Phase 3のdispatcher完成前は永続化へ接続しない。
- occupation display nameはsnapshotで保持できるが、custom/legacy表示名を入力するUIは未実装。

## 15. 禁止事項確認

- canonical schema 1.0変更なし
- canonical schema 2.0凍結なし
- SCN_001/002/003変更なし
- v1探索者自動変換なし
- UI全面改修なし
- Exportなし
- commitなし

Phase 2はここで停止する。

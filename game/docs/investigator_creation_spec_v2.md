# Original Rule v2 探索者作成・データモデル仕様

Status: **PHASE 3 SAVE CONNECTED / UI NOT IMPLEMENTED**  
更新日: 2026-08-13  
Ruleset: `original_rule_system_v1`  
Investigator schema major: `2`

この文書はOriginal Ruleで新規作成するv2探索者のデータモデル、master、draft、finalize、validation、snapshot仕様を定める。既存`investigator_creation_spec.md`はv1専用として上書きしない。

## 1. バージョン境界

- v2探索者は`schema_major: 2`と`ruleset_id: original_rule_system_v1`を必須とする。
- v1探索者のSTR等8能力、日本語技能値、HP/SAN/MPを自動変換しない。
- v1探索者factory、UI、saveは変更しない。
- v2探索者は`OriginalInvestigatorFactory`から新規作成する。
- factoryは主人公データを受け取らず、Nox affinity、頁、頁片、解放、図鑑等を探索者へコピーしない。

## 2. 技能master

正本: `game/data/rules/v2/skills.json`

各技能の必須項目:

- `id`
- `display_name`
- `ability_id`
- `category`
- `min_level`
- `max_level`
- `creation_allowed`
- `growth_allowed`
- `description`

技能は21種:

| 系統／能力 | 技能 |
|---|---|
| `sense` | `observation`, `listening`, `tracking`, `intuition` |
| `intellect` | `investigation`, `medicine`, `technology`, `academics`, `occult`, `appraisal` |
| `agility` | `stealth`, `craft`, `shooting`, `evasion` |
| `body` | `melee`, `athletics`, `endurance` |
| `social` | `persuasion`, `deception`, `psychology`, `intimidation` |

全技能はLv0～5。現在の21技能は作成・成長とも許可する。`boundary_knowledge`は技能masterへ含めず、特殊進行resourceとして管理する。

## 3. 職業master

正本: `game/data/rules/v2/occupations.json`

各職業の必須項目:

- `id`
- `display_name`
- `description`
- `allowed_occupation_skills`
- `recommended_skills`
- `optional_skill_groups`
- `free_slots`

初期職業は12種:

| ID | 表示名 | 推奨技能 |
|---|---|---|
| `journalist` | 記者 | 調査、観察、説得 |
| `doctor` | 医師 | 医療、学術、心理 |
| `private_investigator` | 私立探偵 | 調査、観察、心理 |
| `academic` | 研究者 | 学術、調査、鑑定 |
| `engineer` | 技術者 | 技術、工作、調査 |
| `security` | 警備員 | 観察、回避、耐久 |
| `writer` | 作家 | 直感、心理、学術 |
| `photographer` | 写真家 | 観察、鑑定、技術 |
| `civil_servant` | 公務員 | 調査、学術、説得 |
| `antique_dealer` | 古物商 | 鑑定、学術、説得 |
| `unemployed` | 無職 | 直感、観察、運動 |
| `freelance` | フリーランス | 調査、技術、説得 |

職業ごとの処理分岐をコードへ書かない。職業技能点を置ける範囲は`allowed_occupation_skills`だけで決まり、`recommended_skills`、`optional_skill_groups`、`free_slots`は将来UIが柔軟なビルド候補を提示するためのmetadataである。

## 4. 能力作成

能力ID:

- `body`
- `agility`
- `sense`
- `intellect`
- `will`
- `social`

全能力3から開始し、12点を加算する。作成時は3未満へ下げられず、各能力上限8。finalize時は追加点をすべて使用し、能力合計30でなければならない。

draft中は未配分を許可する。`OriginalAbilityAllocationCore`は初期化、増減、残り点、final validationを担当する。数値は`original_rule_system_v1.json`から取得する。

## 5. 技能作成

- 職業技能ポイント: 10
- 自由技能ポイント: 5
- 1ポイント = 1技能Lv
- 同じ技能へ職業点と自由点を重ねてよい
- 作成時の合算上限はLv4
- Lv5は成長だけ
- 職業点は選択職業の`allowed_occupation_skills`だけ
- 自由点は`creation_allowed: true`の通常技能だけ
- `boundary_knowledge`へは配分不可
- draft中は未使用点を許可する
- finalize時は10点と5点を完全使用する

技能entryは由来を保持する:

```json
{
  "level": 4,
  "occupation_points": 3,
  "free_points": 1,
  "growth_levels": 0,
  "growth_points_spent": 0,
  "master_snapshot": {
    "display_name": "調査",
    "ability_id": "intellect",
    "category": "intellect",
    "min_level": 0,
    "max_level": 5,
    "creation_allowed": true,
    "growth_allowed": true
  }
}
```

成長コストは非線形なので、成長で得たレベル数`growth_levels`と消費した点`growth_points_spent`を別々に保存する。常に`level = occupation_points + free_points + growth_levels`とする。

## 6. Draft API

実装: `OriginalInvestigatorDraft`

| API | 動作 |
|---|---|
| `create()` | 空のv2 draftを作る |
| `set_name()` | 30文字以内の名前を設定。空白はdraft中許可 |
| `set_age()` | 18～90の年齢を設定 |
| `set_occupation()` | master IDを設定。変更時は技能配分をreset |
| `increase_ability()` | 残り点と上限内で能力+1 |
| `decrease_ability()` | 初期値3を下回らない範囲で能力-1 |
| `reset_abilities()` | 全能力を3へ戻す |
| `allocate_occupation_skill()` | 職業技能点を加算 |
| `deallocate_occupation_skill()` | 職業技能点を減算 |
| `allocate_free_skill()` | 自由技能点を加算 |
| `deallocate_free_skill()` | 自由技能点を減算 |
| `reset_skills()` | 技能配分を全消去 |
| `validate_draft()` | 構造エラーと未完了項目を分けて返す |
| `can_finalize()` | 完全validationの可否 |
| `finalize()` | validation後にself-contained探索者を生成 |

`validate_draft()`の`valid`は操作可能な構造であること、`complete`はfinalize可能であることを示す。名前、職業、能力点、技能点が未確定でもdraft自体は有効である。

## 7. Final investigator model

```json
{
  "investigator_data_version": 2,
  "ruleset_id": "original_rule_system_v1",
  "schema_major": 2,
  "investigator_id": "investigator_v2_...",
  "name": "雨宮 澪",
  "age": 28,
  "occupation_id": "journalist",
  "occupation_display_name": "記者",
  "occupation_snapshot": {},
  "abilities": {
    "body": 8,
    "agility": 3,
    "sense": 5,
    "intellect": 3,
    "will": 8,
    "social": 3
  },
  "skills": {},
  "derived": {
    "vitality_max": 26,
    "vitality_current": 26,
    "focus_max": 11,
    "focus_current": 11,
    "erosion": 0,
    "boundary_knowledge": 0
  },
  "progression": {
    "unspent_growth_points": 0,
    "used_skills_current_scenario": []
  },
  "inventory": {
    "weapon": "",
    "armor": "",
    "tools": [],
    "relic": "",
    "consumables": []
  },
  "magic": {"learned_magic_ids": []},
  "statuses": [],
  "scenario_history": [],
  "loss": {
    "is_lost": false,
    "loss_reason": "",
    "lost_at": "",
    "lost_scenario_id": ""
  },
  "created_at": "ISO-8601",
  "updated_at": "ISO-8601"
}
```

## 8. 派生値初期化

finalize時:

```text
vitality_max = 10 + body × 2
vitality_current = vitality_max
focus_max = 3 + will
focus_current = focus_max
erosion = 0
boundary_knowledge = 0
unspent_growth_points = 0
loss.is_lost = false
```

Phase 1のgrowth、boundary knowledge、downed、loss coreは、この構造化モデルとPhase 1の平坦なtest fixtureの両方を扱う。

## 9. Validation

final draftでは以下を拒否する:

- 空白だけの名前、30文字超過
- 18歳未満、90歳超過
- 未知の職業ID
- 能力不足、超過、未知能力、合計30以外
- 未知技能、負数、`creation_allowed: false`
- 職業外技能への職業点
- 通常技能以外への自由点
- `boundary_knowledge`への配分
- 作成Lv5以上
- 職業点10／自由点5の未使用または超過

final investigatorではschema major、ruleset、ID、能力、技能内訳、派生値、container型、ロスト理由、timestampを検証する。

## 10. Snapshot

実装: `OriginalInvestigatorSnapshot`

- `make_snapshot()`はdeep copyを返す。
- `serialize()`はself-contained JSONを生成する。
- `deserialize()`はJSONを解析し、数値型を正規化して構造validationを行う。
- `schema_major: 2`がないsnapshotは拒否する。
- ability、技能Lv、技能内訳、職業、派生値はsnapshot内の値を保持する。
- 技能／職業の表示metadataもsnapshotするため、master表示名が後から変わっても既存探索者の本質値は変化しない。
- 現在masterから削除された旧技能がsnapshotに残っていても、ロード時の構造validationはそれを勝手に削除・変換しない。

Phase 3でsave version 2 envelope、ID-keyed investigator record、dispatcher、3世代backupへ接続した。既存v1 `SaveService`は置換せず維持する。詳細は`save_system_v2_spec.md`を参照する。

## 11. skill_any準備モデル

`OriginalSkillCheckSelection.build()`は候補skill IDを重複排除し、現在の探索者snapshotから次を構築する:

- 候補技能IDと表示情報
- 各技能の対応能力
- 現在技能Lv
- raw success rate
- final success rate
- 選択技能と選択能力

未知技能と候補外選択は採用しない。Phase 2ではscenario runtimeや技能選択UIへ接続しない。

## 12. 主人公との分離

探索者factoryは主人公辞書を引数に取らない。主人公側が保持するNox affinity、頁片、頁、scenario unlock、ending archive、encyclopedia等は探索者snapshotに存在しない。

将来、主人公へ保存するのは`active_investigator_id`等の参照だけとする。参照を設定するorchestrationはPhase 3以降で実装する。

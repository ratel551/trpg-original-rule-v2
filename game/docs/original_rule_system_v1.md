# TRPG独自基幹ルール仕様 Original Rule System 1.0

Status: **PHASE 3 SAVE INTEGRATION IMPLEMENTED / SCHEMA 2.0 NOT FROZEN**  
Rule system ID: **`original_rule_system_v1`**  
対応予定canonical schema: **`2.0`**  
更新日: 2026-08-13

この文書は、従来のD100ルールから独立した本作固有ルールの設計基準である。Phase 1ではUI非依存のルールコアとschema major境界、Phase 2ではv2技能・職業masterと探索者model、Phase 3ではsave version 2、legacy共存、主人公／探索者参照、archive、safe backupを実装した。canonical schema 1.0、旧シナリオ、旧探索者、旧セーブの意味は変更しない。canonical schema 2.0自体は未実装・未凍結であり、SCN原本のv2化はまだ行わない。

## 1. 設計原則

- ゲーム中ではダイス、出目、ロールという用語と表示を使用しない。
- 内部では再現可能な1～100の乱数値を使用できる。
- ルール判定、乱数生成、演出、UI、永続化を分離する。
- 数値は共通rule configへ置き、シナリオやUIへ散在させない。
- 主人公と探索者を別のデータ所有者として扱う。
- 探索者ロストは不可逆だが、主人公側の記録と進行は失われない。
- schema 1.0のデータを暗黙にschema 2.0として解釈しない。

## 2. 基本能力

| ID | 表示名 | 範囲 | 主な役割 |
|---|---|---:|---|
| `body` | 体躯 | 1～10 | 生命力、格闘、運動、耐久 |
| `agility` | 機敏 | 1～10 | 隠密、工作、射撃、回避 |
| `sense` | 感覚 | 1～10 | 観察、聴取、追跡、直感 |
| `intellect` | 知性 | 1～10 | 調査、医療、技術、学術、オカルト、鑑定 |
| `will` | 意志 | 1～10 | 集中力、意志抵抗、魔術制御 |
| `social` | 対人 | 1～10 | 説得、欺瞞、心理、威圧 |

新規探索者は全能力3から開始し、追加12ポイントを自由配分する。作成時上限は8。通常のシナリオクリアでは能力を成長させない。将来の特殊イベントによる能力変化は、通常成長とは別の履歴付きeffectとして扱う。

作成時の合計値は30、各能力は3～8でなければならない。

## 3. 派生ステータス

| ID | 表示名 | 初期値／最大値 | 範囲 |
|---|---|---|---:|
| `vitality` | 生命力 | `10 + body × 2` | 0～最大値 |
| `focus` | 集中力 | `3 + will` | 0～最大値 |
| `erosion` | 侵食度 | 0 | 0～100 |
| `boundary_knowledge` | 境界知識 | 0 | 基本0～10 |

生命力が0になっても直ちにロストにはしない。探索者を`downed`へ移し、通常行動を禁止する。救助、応急処置、退避、魔術、NPC介入、シナリオ固有effectなど、シナリオが明示的に許可した場合だけ復帰でき、標準復帰値は`vitality = 1`とする。必要なら同時に`critical_injury`を付与できる。復帰不能または救助失敗が確定した場合は`death`ロストとする。overkillによる即死規則はPhase 1では実装しない。

### 侵食段階

| 範囲 | 段階ID | 表示名 |
|---:|---|---|
| 0～24 | `stable` | 安定 |
| 25～49 | `unease` | 違和感 |
| 50～74 | `eroding` | 侵食 |
| 75～99 | `near_collapse` | 崩壊寸前 |
| 100 | `limit` | 限界 |

侵食が100へ到達した時点で共通イベント`erosion_breakpoint`を一度だけ発火する。シナリオ固有handlerがあればそれを優先し、なければ`erosion_collapse`を付与する。`erosion_collapse`中は通常行動不可で、明示的に許可された治療・脱出・特殊イベント・魔術・NPC介入等でのみ解除できる。終了時まで未解除なら`loss_reason = erosion_transformation`としてロストさせる。確定済み結果はセーブへ保存し、ロード時に再判定しない。

## 4. 技能

技能レベルは0～5。技能定義は表示名ではなく不変IDで参照する。

| 系統 | 対応能力 | 技能 |
|---|---|---|
| 感覚 | `sense` | `observation` 観察、`listening` 聴取、`tracking` 追跡、`intuition` 直感 |
| 知性 | `intellect` | `investigation` 調査、`medicine` 医療、`technology` 技術、`academics` 学術、`occult` オカルト、`appraisal` 鑑定 |
| 機敏 | `agility` | `stealth` 隠密、`craft` 工作、`shooting` 射撃、`evasion` 回避 |
| 体躯 | `body` | `melee` 格闘、`athletics` 運動、`endurance` 耐久 |
| 対人 | `social` | `persuasion` 説得、`deception` 欺瞞、`psychology` 心理、`intimidation` 威圧 |

`boundary_knowledge`は技能ではない。作成ポイント、通常成長、使用技能履歴へ混在させない。

技能マスターは少なくとも`skill_id`、`display_name`、`category`、`default_ability_id`、`level_min`、`level_max`を持つ。シナリオが対応能力を変更する場合は明示的な`ability_id`と理由を必要とし、UIにも組合せを表示する。

探索者作成時は職業技能ポイント10と自由技能ポイント5を配分する。職業技能ポイントは選択職業で許可された技能だけ、自由技能ポイントは任意の通常技能へ使用できる。両枠の合算レベルは技能ごとに4以下とし、Lv5はシナリオ後成長だけで到達できる。`boundary_knowledge`へ両ポイントを配分してはならない。Phase 1の`OriginalSkillAllocationCore`は配分中の原子的な更新と、10/5点を使い切った最終状態の検証を提供する。

技能masterは`data/rules/v2/skills.json`、職業masterは`data/rules/v2/occupations.json`を正本とする。初期技能21種、初期職業12種をPhase 2で実装済み。職業ごとの許可技能、推奨技能、選択group、自由枠はdata-drivenとし、職業ID分岐をコードへ埋め込まない。探索者作成とsnapshotの完全仕様は`investigator_creation_spec_v2.md`を参照する。

## 5. 基本判定

```text
success_rate =
  30
  + 対応能力 × 5
  + 技能Lv × 8
  + equipment_modifier
  + status_modifier
  + scenario_modifier
  - difficulty_modifier
```

通常判定の最終成功率は5～95%へクランプする。明示的な自動成功、自動失敗、強制結果はクランプより先に処理し、乱数を消費しない。

| 難易度ID | 表示名 | 補正 |
|---|---|---:|
| `easy` | 容易 | 0 |
| `normal` | 通常 | 10 |
| `hard` | 困難 | 25 |
| `extreme` | 極限 | 40 |
| `anomalous` | 異常 | 55 |

例: 感覚5、観察Lv2、通常、その他補正なしの場合は`30 + 25 + 16 - 10 = 61%`。

装備、状態、シナリオ補正は内訳を結果へ保存する。UIは成功率と補正理由を表示できるが、内部乱数値の表示は必須ではない。

## 6. 判定結果

内部値を`sample`、確定結果を`outcome`と呼ぶ。

判定順序は次のとおり。

1. `automatic_success`なら`connection`。
2. `automatic_failure`なら`severance`。
3. raw success rateを計算する。
4. 5～95へclampする。
5. RNGからsampleを1回だけ取得する。
6. sample 1～3なら`resonance`、98～100なら`erosion`。
7. それ以外でsampleが成功率以下なら`connection`、上なら`severance`。
8. 最後に成功率境界との差から`is_critical_margin`を計算する。

| outcome | 表示名 | 意味 |
|---|---|---|
| `resonance` | 共鳴 | 特別な成功。追加情報・追加効果を許可 |
| `connection` | 接続 | 通常成功 |
| `severance` | 断絶 | 通常失敗 |
| `erosion` | 侵食 | 致命的失敗、怪異側の干渉 |

共鳴域と侵食域はrule configで変更可能にする。初期値は各3%。判定値が成功率境界の±3以内なら`is_critical_margin: true`を返す。このフラグは演出専用であり、outcomeやeffectを変更しない。自動結果ではfalseとする。

## 7. 判定演出

通常演出は0.4～0.7秒を基準とする。

1. 行動を選ぶ。
2. 成功率または成功見込みを示す。
3. 境界円環を高速展開する。
4. 光点が成功領域／失敗領域へ移動する。
5. 共鳴、接続、断絶、侵食のいずれかを表示する。

`is_critical_margin`では短い溜めを追加する。共鳴・侵食は通常より強いが、派手なソーシャルゲーム演出にはしない。設定値は`normal`、`fast`、`skip`の3モードを予定する。演出は確定済みのresolutionを受け取るだけで、乱数を生成しない。

## 8. 成長

シナリオ終了時に`growth_points`を付与する。通常クリアは2～3を基本とし、特殊エンディングや完全解決は追加点を付与できる。

成長可能なのは、そのシナリオで実際に使用された技能だけ。成功・失敗・共鳴・侵食の別を問わず、解決済み判定の`skill_id`を`used_skill_ids`へ一度だけ記録する。能力判定、境界知識、自動結果、使用していない`skill_any`候補は記録しない。

| 上昇 | 必要growth points |
|---|---:|
| Lv0 → 1 | 1 |
| Lv1 → 2 | 2 |
| Lv2 → 3 | 3 |
| Lv3 → 4 | 5 |
| Lv4 → 5 | 8 |

未使用技能へは配分できない。未使用growth pointsは探索者単位で次シナリオへ持ち越す。探索者ロスト時には未使用点も0となり、主人公／アカウントへ継承しない。`used_skill_ids`は各シナリオsessionごとに新しく管理し、過去の使用履歴を現在の成長候補へ流用しない。

## 9. 境界知識

`boundary_knowledge`は通常成長点で上げられない。禁書、体系的な真相理解、特殊エンディング、高レアシナリオ、特殊イベント、魔術習得など、明示されたeffectだけで増加する。

高い境界知識は特殊選択肢、怪異理解、魔術、遺物、最終シナリオの経路を解放できる。同時に侵食イベントの条件にも使用できる。怪異を目撃しただけでは増加させない。

## 10. 魔術

魔術はデータ定義として保持し、シナリオ固有コードへ埋め込まない。

定義項目:

- `magic_id`、表示名、説明
- 習得条件
- `focus`、`erosion`、`vitality`、永続状態のコスト
- 対象、持続、適用effect
- 使用可能な場面またはタグ

例「境界視」はfocus 2を消費し、対象となる観察系判定へ+20し、使用後にerosionを3増加させる。コスト不足時は使用できない。

## 11. 戦闘

戦闘も基本判定を使用する。

```text
attack_rate = basic_success_rate + weapon_modifier - enemy_defense_modifier
```

敵の強度は自動スケーリングしない。武器、敵、防具、攻撃のダメージはデータ定義する。生命力0で`downed`となり、救助・治療・シナリオ条件による復帰を許可する。復帰不能時だけ死亡等のロストへ遷移する。

Phase 0では複雑な行動順、部位、距離、属性相性は導入しない。必要になった場合も、基礎判定とデータ駆動effectを維持する。

## 12. 装備と所持品

カテゴリ:

- `weapon`
- `armor`
- `tool`
- `relic`
- `consumable`

基本装備枠:

| slot | 数 |
|---|---:|
| weapon | 1 |
| armor | 1 |
| tool | 2 |
| relic | 1 |

consumableは装備枠外のinventoryに置く。装備補正は対象技能、能力、判定タグ、ダメージ、被ダメージなどの条件付きmodifierとして定義する。鍵や文書など装備しない重要品は`tool`に統合し、`tags`で`key_item`や`document`を表す案とする。

## 13. ロスト

共通ロスト理由:

- `death`
- `mental_collapse`
- `erosion_transformation`
- `disappearance`
- `otherworld_remaining`
- `scenario_specific`

ロストした探索者は永久復帰不可。能力、技能、生命力、集中力、侵食、境界知識、装備、魔術、状態、人間関係は現役データとして失われる。一方、主人公側の図鑑、解放、頁、頁片、過去探索者記録、エンディング記録、Nox affinityは保持する。

## 14. 頁片と頁

- `page_fragment`（頁片）10個を自動的に`page`（頁）1枚へ変換する。
- `page`1枚でシナリオ抽選を1回行う。
- 端数の頁片は主人公側へ保持する。

初期報酬案:

| 結果 | 頁片 |
|---|---:|
| ロスト | 1 |
| 通常クリア | 2 |
| 特殊エンディング | 3 |
| 完全解決 | 4 |

値はrule configへ置く。「死ぬとガチャ石を得る」とは表現せず、ノクスが終了した物語や失われた探索者の記録から頁片を回収する演出にする。

## 15. シナリオ抽選

抽選対象はキャラクターではなく未解放シナリオ。内部名は`scenario_draw`とする。レア度`N`、`R`、`SR`、`SSR`、`EX`は品質ではなく危険度、希少性、報酬価値を表す。

抽選率、pool、重複時の頁片変換量はデータ駆動にする。リアルマネー課金は想定しない。ゲーム内で「ガチャ」と呼ぶか、具体的な排出率、重複変換値は未確定。

新規ゲームでは初期シナリオ10本と最終シナリオ1本を解放する。最終シナリオは最初から挑戦可能であり、攻略順を強制しない。失敗時は現在の探索者をロストさせ、主人公進行を保持して新探索者で再挑戦できる。

## 16. 主人公と探索者の所有範囲

| 主人公／アカウント | 探索者 |
|---|---|
| 名前 | 探索者名、年齢、職業 |
| Nox affinity | 基本能力 |
| シナリオ解放 | 技能レベル |
| 頁片、頁 | vitality、focus、erosion、boundary knowledge |
| 図鑑 | 装備、inventory |
| 過去探索者記録 | 魔術、状態、人間関係 |
| エンディング記録 | シナリオ参加履歴、使用技能履歴 |
| ゲーム全体進行 | ACTIVE／IN_SCENARIO／DOWNED／LOST状態 |

主人公名と探索者名が同一でも、同じデータ実体とはみなさない。プロローグでは主人公がノクスと契約し、その後に現場へ送り出す探索者を登録する物語へ改訂する。

Phase 3以降のsaveでは主人公が`active_investigator_id`だけを保持し、探索者本体はID-keyed collectionへ保存する。旧探索者は`legacy_v1`、新探索者は`original_v2` recordとして同居し、旧能力・技能・SAN・MPを自動変換しない。詳細は`save_system_v2_spec.md`を参照する。

## 17. 共通rule config

実装ファイルは`res://data/rules/original_rule_system_v1.json`。Phase 1で使用する数値はこのconfigへ集約し、シナリオ、runtime、UIへ重複定義しない。実装構造:

```json
{
  "rule_system_id": "original_rule_system_v1",
  "rule_system_version": "1.0",
  "schema_major": 2,
  "base_success_rate": 30,
  "ability_modifier_per_point": 5,
  "skill_modifier_per_level": 8,
  "min_success_rate": 5,
  "max_success_rate": 95,
  "difficulty_modifiers": {
    "easy": 0,
    "normal": 10,
    "hard": 25,
    "extreme": 40,
    "anomalous": 55
  },
  "resonance_rate": 3,
  "erosion_rate": 3,
  "critical_margin": 3,
  "ability_min": 1,
  "ability_max": 10,
  "creation_ability_base": 3,
  "creation_bonus_points": 12,
  "creation_ability_cap": 8,
  "skill_min": 0,
  "skill_max": 5,
  "creation_skill_cap": 4,
  "occupation_skill_points": 10,
  "free_skill_points": 5,
  "investigator_name_max_length": 30,
  "investigator_age_min": 18,
  "investigator_age_max": 90,
  "growth_cost": {"0_to_1": 1, "1_to_2": 2, "2_to_3": 3, "3_to_4": 5, "4_to_5": 8},
  "vitality_base": 10,
  "vitality_per_body": 2,
  "focus_base": 3,
  "focus_per_will": 1,
  "downed_recovery_vitality": 1,
  "erosion_min": 0,
  "erosion_max": 100,
  "boundary_knowledge_min": 0,
  "boundary_knowledge_max": 10,
  "page_fragments_per_page": 10
}
```

## 18. 未確定事項

Phase 2以降で設計承認が必要な項目:

- 武器、防具、敵の初期ダメージ基準
- 抽選率と重複変換値
- UI上のシナリオ抽選の正式名称
- 初期10本、最終1本の正式ID
- v1/v2で同一ending IDを共有した場合の図鑑表示
- 旧クリア実績へ頁片を遡及付与するか

技能配分、成長点持越し、downed復帰標準値、侵食100 fallbackはPhase 1で確定済み。残項目はcanonical schema 2.0のJSON Schemaを凍結する前に決定する。

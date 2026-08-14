# Claude向け canonical scenario 2.0 制作仕様

Status: **PHASE 4/5 IMPLEMENTED — DRAFT, NOT FROZEN**  
Schema: `data/config/scenario_v2.schema.json`  
Ruleset: `original_rule_system_v1`  
Runtime: `OriginalScenarioRuntime`

この文書は実装済みcanonical scenario 2.0 draftの制作仕様である。SCN_001〜003の正本は引き続きcanonical schema 1.0であり、承認された正式移行作業までv2へ変換しない。`scenario.schema.json`と`claude_scenario_authoring_spec_v1.md`は変更禁止のv1正本である。

## 1. バージョン境界

- `schema_major: 1` → Legacy `ScenarioRunner`
- `schema_major: 2` → `OriginalScenarioRuntime`
- identityは`v<major>:<scenario_id>`。`v1:SCN_001`と`v2:SCN_001`は共存できる。
- `ScenarioRepository.scenarios`は互換性のためv1専用。全versionは`scenarios_by_identity`／`get_scenario_by_identity()`で取得する。
- ACTIVE v1 sessionをv2 snapshotへ自動移行しない。
- v1のSAN、MP、能力値、技能値、判定branch、effectをv2として解釈しない。

## 2. root

必須:

| field | 型 | 規則 |
|---|---|---|
| `schema_version` | string | `"2.0"`固定 |
| `schema_major` | integer | `2`固定 |
| `ruleset_id` | string | `"original_rule_system_v1"`固定 |
| `scenario_id` | ID | versionを除く不変ID |
| `scenario_version` | string | シナリオ自身の版 |
| `title`, `summary` | string | 表示文 |
| `initial_scene_id` | ID | 宣言済みscene |
| `scenes` | array | 1件以上 |
| `checks` | array | 0件以上 |
| `endings` | array | 1件以上 |

任意: `development_only`（既定false）、`statuses`、`items`、`magic`（各既定空配列）、`erosion_breakpoint`、`metadata`。

## 3. ID

ASCII英字で開始し、英数字・`_`・`:`・`-`を使う。公開後に別の意味へ再利用しない。

| 対象 | 推奨 | 例 |
|---|---|---|
| scenario | `SCN_<番号または意味>` | `SCN_101` |
| scene | `scene_<意味>` | `scene_archive` |
| choice | `choice_<意味>` | `choice_read_seal` |
| check | `chk_<意味>` | `chk_read_seal` |
| ending | `end_<意味>` | `end_return` |
| flag | `flag_<意味>` | `flag_seal_read` |
| status | `status_<意味>` | `status_boundary_burn` |
| item | `item_<意味>` | `item_boundary_lamp` |
| magic | `magic_<意味>` | `magic_boundary_sight` |
| hook | `hook_<意味>` | `hook_page_reward` |

scene/check/ending/status/item/magic IDとchoice IDは各シナリオ内で重複禁止。choice IDは全sceneを通じて一意にする。

## 4. scene / choice

```json
{
  "scene_id": "scene_archive",
  "title": "閉鎖資料室",
  "text": "境界灯だけが脈打っている。",
  "conditions": [],
  "enter_effects": [],
  "choices": [
    {
      "choice_id": "choice_observe_lamp",
      "text": "灯りの構造を観察する",
      "conditions": [],
      "effects": [],
      "check_id": "chk_observe_lamp"
    }
  ],
  "metadata": {}
}
```

choiceは`check_id`、`next_scene_id`、`ending_id`、`return_to_previous_scene: true`のいずれかを持つ。check outcomeに遷移先がない場合だけchoice側遷移をfallbackとして使う。複数の直接遷移先を同時指定しない。

scene条件不成立時は進入不可。choice条件不成立時は実行不可。scene `enter_effects`は実際の進入時に実行し、save再開時には再実行しない。

## 5. check

結果は常に`resonance`、`connection`、`severance`、`erosion`の4つ。各outcomeは`text`必須、`effects`と遷移先は任意。

### 通常判定

```json
{
  "check_id": "chk_observe_lamp",
  "type": "original_check",
  "ability_id": "sense",
  "skill_id": "observation",
  "difficulty": "normal",
  "scenario_modifier": 0,
  "modifiers": [],
  "records_skill_use": true,
  "critical_margin_presentation": {"show_margin": true},
  "outcomes": {
    "resonance": {"text": "構造の意図まで理解した。", "effects": [], "next_scene_id": "scene_truth"},
    "connection": {"text": "継ぎ目を発見した。", "effects": [], "next_scene_id": "scene_truth"},
    "severance": {"text": "表面しか分からない。", "effects": [], "next_scene_id": "scene_retry"},
    "erosion": {"text": "継ぎ目から見返された。", "effects": [{"type": "modify_erosion", "amount": 5}], "next_scene_id": "scene_retry"}
  }
}
```

能力enum: `body`, `agility`, `sense`, `intellect`, `will`, `social`。

技能IDは`data/rules/v2/skills.json`の21技能だけを使う。日本語技能名やv1技能IDは禁止。

difficulty: `easy`, `normal`, `hard`, `extreme`, `anomalous`。

modifier source: `equipment`, `status`, `scenario`。`amount`は整数。`scenario_modifier`とsource `scenario`は加算される。

### skill_any

```json
{
  "check_id": "chk_repair",
  "type": "skill_any",
  "skill_ids": ["technology", "craft"],
  "difficulty": "hard",
  "scenario_modifier": 0,
  "modifiers": [],
  "records_skill_use": true,
  "outcomes": {
    "resonance": {"text": "完全に修復した。"},
    "connection": {"text": "動作を戻した。"},
    "severance": {"text": "直せない。"},
    "erosion": {"text": "装置が意識へ逆流した。"}
  }
}
```

プレイヤーは候補から1技能を明示選択する。runtimeはskill masterから対応能力を取得する。実際に選択し、乱数判定した技能だけがsessionと探索者の使用技能へ登録される。候補の未選択技能は成長対象外。

### 自動結果

`type: "automatic_success"`は`connection`、`type: "automatic_failure"`は`severance`。技能・能力を持たず、RNGを消費せず、使用技能を登録しない。4outcome自体は必須。

## 6. condition

| type | 必須field |
|---|---|
| `all`, `any` | `conditions` |
| `not` | `condition` |
| `flag_equals` | `flag_id`, `value` |
| `resource_compare` | `resource`, `operator`, `value` |
| `status_present` | `status_id` |
| `item_present` | `item_id` |
| `used_skill` | `skill_id` |
| `investigator_active` | なし |

resource: `vitality`, `focus`, `erosion`, `boundary_knowledge`, `growth_points`。operator: `eq`, `ne`, `gt`, `gte`, `lt`, `lte`。

## 7. effect

| type | field | 処理 |
|---|---|---|
| `modify_vitality` | `amount` | 0でdowned |
| `modify_focus` | `amount` | 0〜最大へclamp |
| `modify_erosion` | `amount` | 0〜100へclamp、限界処理 |
| `modify_boundary_knowledge` | `amount`, 任意`reason` | 特殊sourceとして増減 |
| `add_status`, `remove_status` | `status_id` | 宣言済みstatus |
| `add_item`, `remove_item` | `item_id`, 任意`inventory_slot` | scenarioまたは探索者inventory |
| `learn_magic` | `magic_id` | 宣言済みmagic |
| `add_growth_points` | `amount` | 探索者へ加算、負数は無効 |
| `set_flag` | `flag_id`, 任意`value` | 既定true |
| `unset_flag` | `flag_id` | flag削除 |
| `set_scenario_state` | `state` | session状態文字列 |
| `apply_loss` | `loss_reason` | endingでarchiveするpending loss |
| `recover_downed` | 任意`add_critical_injury` | 明示的復帰 |
| `page_fragment_hook` | `hook_id` | hook記録のみ。報酬未実装 |
| `modify_nox_affinity` | `amount` | 主人公資産。本文へ数値表示禁止 |
| `ending_archive_hook` | `hook_id` | 後続拡張hook |

item slot: `weapon`, `tools`, `consumables`, `scenario`。`scenario`はactive sessionに保存される。

loss reason: `death`, `mental_collapse`, `erosion_transformation`, `disappearance`, `otherworld_remaining`, `scenario_specific`。

シナリオ固有スクリプトへ効果をhardcodeしない。新effectが必要ならschemaと両validator、runtime、fixture、回帰テストを同時改訂し、schema凍結承認を取り直す。

## 8. status / item / magic

```json
"statuses": [
  {"status_id": "status_boundary_burn", "name": "境界灼け", "persistence": "persistent", "description": "境界に触れた痕。"}
],
"items": [
  {"item_id": "item_boundary_lamp", "name": "境界灯", "description": "古い灯り。"}
],
"magic": [
  {"magic_id": "magic_boundary_sight", "name": "境界視", "description": "境を短時間見る。"}
]
```

status persistenceは`temporary`または`persistent`。temporaryはending時に解除し、persistentは探索者snapshotへ残す。

## 9. 侵食限界・downed・ロスト

scenario handler例:

```json
"erosion_breakpoint": {
  "effects": [
    {"type": "add_status", "status_id": "status_boundary_burn"},
    {"type": "set_flag", "flag_id": "flag_erosion_limit", "value": true}
  ]
}
```

erosionが初めて100へ到達した時だけ実行する。handlerがあればscenario側を優先し、なければcoreが`erosion_collapse`を付与する。vitality 0は`downed`であり即死ではない。`recover_downed`がないままendingへ入ると`death`、未回復の`erosion_collapse`は`erosion_transformation`としてロスト処理される。

## 10. ending

```json
{
  "ending_id": "end_return",
  "title": "帰還",
  "text": "探索者は記録を持ち帰った。",
  "lost": false,
  "conditions": [],
  "effects": [
    {"type": "add_growth_points", "amount": 3},
    {"type": "ending_archive_hook", "hook_id": "hook_return_reward"}
  ]
}
```

ロストendingは`lost: true`と`loss_reason`必須。ending到達時はending archive、save scenario history、探索者scenario history、effect、temporary status整理を行う。生還時はactive sessionを解除し探索者はactiveのまま。ロスト時は完全snapshotを歴代探索者archiveへ保存し、active investigatorとactive sessionを解除し、未使用growth pointsを消去する。

頁片はhookだけ実装済みで、実資産付与は未実装。シナリオJSONから直接付与しない。

## 11. save / resume contract

ACTIVE v2 sessionはscene、history、flags、scenario state、resolved choices/checks、session inventory、resource/inventory/status/progression snapshot、used skills、hooks、scenario snapshotを保存する。

- RNGはruntimeだけが所有する。
- 解決済みcheck payloadを保存し、別choiceから同じcheckを要求しても再抽選しない。
- 不正なskill_any選択はRNGもchoice effectも消費しない。
- scene再開時にenter effectを再実行しない。
- sessionは`v2:<scenario_id>` identityとv2探索者recordを必須とする。

## 12. 最小シナリオ

```json
{
  "schema_version": "2.0",
  "schema_major": 2,
  "ruleset_id": "original_rule_system_v1",
  "scenario_id": "SCN_MINIMAL_V2",
  "scenario_version": "0.1.0",
  "title": "最小例",
  "summary": "判定なしで帰還する。",
  "development_only": true,
  "initial_scene_id": "scene_start",
  "scenes": [{
    "scene_id": "scene_start",
    "title": "開始",
    "text": "扉の前にいる。",
    "choices": [{"choice_id": "choice_return", "text": "帰還する", "ending_id": "end_return"}]
  }],
  "checks": [],
  "endings": [{"ending_id": "end_return", "title": "帰還", "text": "帰還した。", "lost": false}]
}
```

完全な実行可能例は`data/scenarios_v2/DEV_TEST_V2.json`。これは開発fixtureであり製品シナリオではない。

## 13. 禁止事項

- v1 schema・v1仕様書・SCN_001〜003を機械変換または上書きする。
- `SAN`、`MP`、`@POW*5`、`@IDEA`、日本語技能名をv2ロジックへ使う。
- v1の`success/failure/critical/fumble` branchを使う。
- `1D100`等のdice expressionをシナリオへ書く。
- UI側で成功率・結果・乱数を再計算する。
- `skill_any`の全候補または未選択技能を成長対象へ入れる。
- 解決済みcheckをロード後に再抽選する。
- Nox affinityの数値を本文・UIへ表示する。
- 頁片hookを実報酬と見なす。
- schema 2.0を承認前にFROZENと表記する。

## 14. validation

PowerShell（project root）:

```powershell
python game/tools/validate_scenarios_v2.py
& $godot --headless --path game --script res://tests/scenario_v2_validator_test_runner.gd
& $godot --headless --path game --script res://tests/original_scenario_runtime_test_runner.gd
```

個別JSON:

```powershell
python game/tools/validate_scenarios_v2.py game/data/scenarios_v2/SCN_EXAMPLE.json
```

v2のimport commandは未実装。現段階ではvalidated JSONを`data/scenarios_v2/`へ置き、repositoryが読込む。SCN正式改訂とimport pipelineは次phase以降の明示承認が必要。

## 15. 現在の未解決事項

- schema 2.0の正式freeze承認
- 正式SCNの手動v2改訂
- v2 UI bridge、判定演出、作成UI
- 頁片報酬economyとscenario draw
- 装備／状態modifierを所有データから自動集計するservice
- 戦闘専用data model
- import/normalization command
- v1/v2同一事件のending図鑑統合表示

これらは本仕様の実装済み範囲へ含めない。

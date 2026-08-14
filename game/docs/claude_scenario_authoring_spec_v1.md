# Claude向けシナリオJSON制作仕様 canonical schema v1

Status: **FROZEN**

Canonical schema version: **`1.0`**
Schema file: `game/data/config/scenario.schema.json`

この文書は、Claude Codeが`SCN_002`以降の正式シナリオを制作する際の入力仕様である。新規シナリオはcanonical JSON v1を直接作成すること。SCN_001の`0.2-draft`形式はmigration adapterでのみ対応する旧制作形式であり、新規制作では使用しない。

## 1. 基本方針

- JSONはUTF-8、BOMなし、トップレベルはobjectとする。
- `schema_version`は文字列`"1.0"`固定。数値`1`や`"v1"`は禁止。
- シナリオ本文、選択肢、判定、エンディング、状態定義を1つのJSON内で自己完結させる。
- IDは制作時に確定し、importerに自動採番させない。
- 全参照先IDは同じJSON内で宣言する。
- 実行時データである判定結果、乱数結果、現在HP、既訪問状態を原本へ書かない。
- 既存IDの意味を別物へ変更しない。修正時も、既存セーブが保持する履歴IDを尊重する。

## 2. 完全なcanonical JSON例

次の例は、canonical v1の主要構造をすべて含む。配列内のマスターデータにはプロジェクト固有の補足フィールドを置けるが、scene、choice、check、condition、effect、status、endingはschemaに定義されたフィールドだけを使う。

```json
{
  "scenario_id": "SCN_EXAMPLE_001",
  "schema_version": "1.0",
  "source_schema_version": "",
  "source_parent_schema_version": "",
  "scenario_version": "v1.0",
  "title": "例示シナリオ",
  "title_kana": "れいじしなりお",
  "summary": "canonical v1の完全例。",
  "difficulty": "初級",
  "danger_level": "★★☆☆☆",
  "estimated_minutes": 30,
  "estimated_minutes_min": 20,
  "estimated_minutes_max": 30,
  "initial_scene_id": "s_intro",
  "development_only": false,
  "ending_visibility": "discovered_only",
  "recommended_skills": ["目星", "説得", "言いくるめ"],
  "recommended_items": ["item_flashlight"],
  "attempt_rules": {
    "once_per_investigator": true
  },
  "scenes": [
    {
      "scene_id": "s_intro",
      "body": "探索者は暗い玄関に立っている。",
      "background_id": "loc_entrance",
      "character_portrait_id": "",
      "visible_conditions": [],
      "enter_effects": [],
      "enter_check_id": "s_intro_san",
      "choices": [
        {
          "choice_id": "action_s_intro_k1_o1",
          "label": "説得で事情を聞く",
          "visible_conditions": [],
          "enabled_conditions": [],
          "disabled_reason": "",
          "required_check": "s_intro_k1",
          "pre_check_ids": [],
          "check_skill_option": "説得",
          "return_to_previous_scene": false,
          "immediate_effects": [],
          "result_branches": {}
        },
        {
          "choice_id": "action_s_intro_k1_o2",
          "label": "言いくるめで事情を聞く",
          "visible_conditions": [],
          "enabled_conditions": [],
          "disabled_reason": "",
          "required_check": "s_intro_k1",
          "pre_check_ids": [],
          "check_skill_option": "言いくるめ",
          "return_to_previous_scene": false,
          "immediate_effects": [],
          "result_branches": {}
        },
        {
          "choice_id": "s_intro_c1",
          "label": "奥へ進む",
          "visible_conditions": [],
          "enabled_conditions": [
            {
              "type": "flag",
              "key": "f_door_open",
              "operator": "eq",
              "value": true
            }
          ],
          "safe_entry_conditions": [
            {
              "type": "has_item",
              "item_id": "item_flashlight"
            }
          ],
          "disabled_reason": "扉を開ける方法がない。",
          "required_check": "",
          "pre_check_ids": [],
          "return_to_previous_scene": false,
          "immediate_effects": [],
          "result_branches": {
            "default": {
              "text": "扉が開く。",
              "effects": [],
              "next_scene_id": "s_inner"
            }
          }
        }
      ],
      "terminal_ending_id": "",
      "revisit_policy": "once",
      "allow_voluntary_exit": true,
      "exit_ending_id": "e_exit",
      "voluntary_exit_label": "調査をやめて帰る"
    },
    {
      "scene_id": "s_inner",
      "body": "空室の奥で灯りが点いた。",
      "background_id": "loc_inner",
      "character_portrait_id": "",
      "visible_conditions": [],
      "enter_effects": [],
      "enter_check_id": "",
      "choices": [
        {
          "choice_id": "s_inner_c1",
          "label": "灯りを消す",
          "visible_conditions": [],
          "enabled_conditions": [],
          "disabled_reason": "",
          "required_check": "",
          "pre_check_ids": [],
          "return_to_previous_scene": false,
          "immediate_effects": [],
          "result_branches": {
            "default": {
              "text": "灯りは消えた。",
              "effects": [],
              "ending_id": "e_release"
            }
          }
        }
      ],
      "terminal_ending_id": "",
      "revisit_policy": "once",
      "allow_voluntary_exit": false,
      "exit_ending_id": ""
    }
  ],
  "choices": [],
  "checks": [
    {
      "check_id": "s_intro_k1",
      "type": "skill_any",
      "target_skill": ["説得", "言いくるめ"],
      "selection_mode": "player_select",
      "growth_eligible": true,
      "result_branches": {
        "critical": {
          "text": "事情を完全に聞き出した。",
          "effects": [
            {"type": "set_flag", "key": "f_door_open", "value": true}
          ]
        },
        "special": {
          "text": "事情を聞き出した。",
          "effects": [
            {"type": "set_flag", "key": "f_door_open", "value": true}
          ]
        },
        "success": {
          "text": "事情を聞き出した。",
          "effects": [
            {"type": "set_flag", "key": "f_door_open", "value": true}
          ]
        },
        "failure": {
          "text": "口を閉ざされた。",
          "effects": []
        },
        "fumble": {
          "text": "強く警戒された。",
          "effects": []
        }
      }
    },
    {
      "check_id": "s_intro_san",
      "type": "san",
      "target_skill": ["@SAN"],
      "selection_mode": "automatic",
      "growth_eligible": false,
      "success_loss": 0,
      "failure_loss": "1D3",
      "result_branches": {
        "critical": {"text": "平静を保つ。", "effects": []},
        "special": {"text": "平静を保つ。", "effects": []},
        "success": {"text": "平静を保つ。", "effects": []},
        "failure": {"text": "動揺する。", "effects": []},
        "fumble": {"text": "激しく動揺する。", "effects": []}
      }
    }
  ],
  "conditions": [],
  "effects": [],
  "statuses": [
    {
      "status_id": "echo_example",
      "display_name": "例示の残響",
      "persistence": "persistent",
      "scope": "investigator",
      "numeric_penalty": false,
      "lost_on_investigator_lost": true,
      "usage": "後続シナリオの特殊テキスト条件に利用する。"
    }
  ],
  "flags": [
    {"flag_id": "f_door_open", "description": "奥への扉を開けた。"}
  ],
  "clues": [],
  "items": [
    {
      "item_id": "item_flashlight",
      "name": "懐中電灯",
      "category": "tool",
      "start_owned": true
    }
  ],
  "npcs": [],
  "locations": [
    {"location_id": "loc_entrance", "name": "玄関", "scene_ids": ["s_intro"]},
    {"location_id": "loc_inner", "name": "空室", "scene_ids": ["s_inner"]}
  ],
  "enemies": [],
  "endings": [
    {
      "ending_id": "e_release",
      "name": "解放",
      "classification": "完全解決",
      "body": "探索者は灯りを消した。",
      "lost": false,
      "priority": 1,
      "titles": ["灯を消す者"],
      "requirements": [],
      "via_choice_id": "s_inner_c1",
      "on_reach_effects": [
        {"type": "damage_san", "amount_expression": "1D3"},
        {
          "type": "add_status",
          "status_id": "echo_example",
          "scope": "investigator"
        }
      ],
      "rewards": []
    },
    {
      "ending_id": "e_exit",
      "name": "退去",
      "classification": "撤退",
      "body": "探索者は調査を打ち切った。",
      "lost": false,
      "priority": 2,
      "titles": [],
      "requirements": [],
      "via_choice_id": "",
      "on_reach_effects": [],
      "rewards": []
    }
  ],
  "flavor_texts": [],
  "source_notes": [],
  "metadata": {}
}
```

## 3. 最小シナリオ例

判定や状態がない場合も`checks`と`statuses`は空配列で明示する。

```json
{
  "scenario_id": "SCN_MIN_001",
  "schema_version": "1.0",
  "scenario_version": "v1.0",
  "title": "最小例",
  "summary": "開始して終了するだけの最小シナリオ。",
  "difficulty": "初級",
  "danger_level": "☆☆☆☆☆",
  "estimated_minutes": 5,
  "initial_scene_id": "s_intro",
  "scenes": [
    {
      "scene_id": "s_intro",
      "body": "短い導入。",
      "background_id": "",
      "character_portrait_id": "",
      "visible_conditions": [],
      "enter_effects": [],
      "enter_check_id": "",
      "choices": [
        {
          "choice_id": "s_intro_c1",
          "label": "終える",
          "visible_conditions": [],
          "enabled_conditions": [],
          "disabled_reason": "",
          "required_check": "",
          "pre_check_ids": [],
          "return_to_previous_scene": false,
          "immediate_effects": [],
          "result_branches": {
            "default": {
              "text": "終了した。",
              "effects": [],
              "ending_id": "e_end"
            }
          }
        }
      ],
      "terminal_ending_id": "",
      "revisit_policy": "once",
      "allow_voluntary_exit": false,
      "exit_ending_id": ""
    }
  ],
  "checks": [],
  "statuses": [],
  "endings": [
    {
      "ending_id": "e_end",
      "name": "終了",
      "classification": "生還",
      "body": "シナリオ終了。",
      "lost": false,
      "priority": 1,
      "titles": [],
      "requirements": [],
      "via_choice_id": "s_intro_c1",
      "on_reach_effects": [],
      "rewards": []
    }
  ]
}
```

省略したroot配列はimport時に`[]`、`attempt_rules`は`{"once_per_investigator": true}`、`development_only`は`false`へ補完される。ただし正式原本では、差分を読みやすくするため完全例のroot項目を明示することを推奨する。

## 4. root、必須項目、任意項目

| 区分 | 項目 | 必須 | デフォルト／制約 |
|---|---|---:|---|
| 識別 | `scenario_id` | 必須 | `SCN_...`、全体で一意 |
| schema | `schema_version` | 必須 | `"1.0"`固定 |
| 版 | `scenario_version` | 必須 | `vMAJOR.MINOR` |
| 表示 | `title`, `summary`, `difficulty`, `danger_level` | 必須 | 文字列 |
| 時間 | `estimated_minutes` | 必須 | 1以上 |
| 開始 | `initial_scene_id` | 必須 | 宣言済みscene ID |
| 本体 | `scenes`, `checks`, `statuses`, `endings` | 必須 | sceneとendingは1件以上 |
| 出典 | `source_schema_version`, `source_parent_schema_version` | 任意 | `""` |
| 表示補助 | `title_kana`, `estimated_minutes_min/max` | 任意 | 未設定可 |
| 公開 | `development_only` | 任意 | `false` |
| ending表示 | `ending_visibility` | 任意 | `discovered_only` |
| 推奨 | `recommended_skills/items` | 任意 | `[]` |
| 挑戦 | `attempt_rules` | 任意 | 1探索者1回 |
| master | `flags`, `clues`, `items`, `npcs`, `locations`, `enemies` | 任意 | `[]` |
| 補足 | `flavor_texts`, `source_notes`, `metadata` | 任意 | 空 |
| 予約 | rootの`choices`, `conditions`, `effects` | 任意 | 現在は`[]`のみ |

## 5. ID命名規則

IDはASCII小文字snake_caseを基本とし、表示名をIDへ含めない。

| 対象 | 形式 | 例 |
|---|---|---|
| scenario | `SCN_<連番または識別子>` | `SCN_002` |
| scene | `s_<意味名>` | `s_room_living` |
| authored choice | `<scene_id>_c<1始まり連番>` | `s_intro_c1` |
| check | `<scene_id>_k<1始まり連番>` | `s_manager_k1` |
| SAN check | `<scene_id>_san` | `s_climax_san` |
| check action | `action_<check_id>` | `action_s_room_k1` |
| check option | `action_<check_id>_o<連番>` | `action_s_manager_k1_o2` |
| ending | `e_<意味名>` | `e_release` |
| flag | `f_<意味名>` | `f_has_key` |
| clue | `clue_<意味名>` | `clue_promise` |
| item | `item_<意味名>` | `item_key` |
| NPC | `npc_<意味名>` | `npc_manager` |
| location | `loc_<意味名>` | `loc_hallway_3f` |
| status | 小文字snake_case | `echo_of_empty_room` |

一度公開したIDは削除・再利用しない。意味を変える必要がある場合は新IDを追加し、旧IDからのmigrationを書く。choice/checkの並び替えだけを理由に採番し直してはならない。

## 6. condition形式

全conditionは`type`必須。複数conditionを置いた配列はANDとして評価される。

| `type` | 必須フィールド | 意味 |
|---|---|---|
| `all` | `conditions` | 全子条件が真 |
| `any` | `conditions` | いずれかが真 |
| `not` | `condition` | 子条件の否定 |
| `flag` | `key`, `operator`, `value` | session flag比較 |
| `has_clue` | `clue_id` | session clue所持 |
| `has_item` | `item_id` | session一時品または探索者所持品 |
| `has_status` | `status_id`, `scope` | 状態所持 |
| `skill` | `key`, `operator`, `value` | 技能値比較 |
| `stat` | `key`, `operator`, `value` | 能力値比較 |
| `resource` | `key`, `operator`, `value` | HP/SAN/MP比較 |
| `elapsed_time` | `operator`, `value` | 経過時間比較 |
| `previous_choice` | `operator`, `value` | 直前choice ID比較 |
| `attempt_state` | `operator`, `value` | 挑戦済み状態比較 |

比較operator enumは`eq`, `ne`, `gt`, `gte`, `lt`, `lte`。`has_status.scope` enumは`session`, `investigator`。

```json
{
  "type": "any",
  "conditions": [
    {"type": "flag", "key": "f_has_key", "operator": "eq", "value": true},
    {"type": "flag", "key": "f_lock_picked", "operator": "eq", "value": true},
    {"type": "flag", "key": "f_neighbor_help", "operator": "eq", "value": true}
  ]
}
```

## 7. effect一覧

| `type` | 主な引数 | 効果 |
|---|---|---|
| `set_flag` | `key`, `value` | flag設定 |
| `clear_flag` | `key` | flag削除 |
| `increment_flag` | `key`, `amount` | 数値flag加算 |
| `add_clue`, `remove_clue` | `clue_id` | clue追加／削除 |
| `add_item`, `remove_item` | `item_id` | item追加／消費 |
| `damage_hp`, `heal_hp` | `amount` | HP増減 |
| `damage_san`, `restore_san` | `amount`または`amount_expression` | SAN増減 |
| `spend_mp`, `restore_mp` | `amount` | MP増減 |
| `advance_time` | `amount` | session時間加算 |
| `move_scene` | `scene_id` | scene移動 |
| `trigger_ending` | `ending_id` | ending設定 |
| `mark_growth` | `skill` | 明示的成長mark |
| `add_nox_affinity` | `amount` | account値加算 |
| `add_status`, `remove_status` | `status_id`, `scope` | 状態追加／解除 |

`amount_expression`は非負整数または`NDM`, `NDM+K`, `NDM-K`形式。例: `"1D3"`。各effectには任意の`conditions`配列を置ける。

## 8. check形式

必須項目は`check_id`, `type`, `target_skill`, `selection_mode`, `growth_eligible`, `result_branches`。`result_branches`は`critical`, `special`, `success`, `failure`, `fumble`の5分岐を必ず持つ。

check type enum:

- `skill`: 単一技能。
- `skill_any`: OR技能。候補からプレイヤーが1つ選ぶ。
- `characteristic`: 能力値または派生値。成長対象外。
- `skill_or_characteristic`: 技能または能力値を選択。技能を実際に振った場合だけ成長候補。
- `san`: `@SAN`判定。`success_loss`と`failure_loss`を持ち、成長対象外。
- `action`: 無判定action。成功分岐を適用。
- `hazard`: 所持品・flag条件で発生する無判定hazard。成長対象外。

target token:

- 技能はゲーム内表示名。例: `"回避"`。
- SANは`"@SAN"`。
- アイデアは`"@IDEA"`。
- 能力値倍率は`"@POW*5"`。

### skill_any例

```json
{
  "check_id": "s_manager_k1",
  "type": "skill_any",
  "target_skill": ["説得", "言いくるめ"],
  "selection_mode": "player_select",
  "growth_eligible": true,
  "result_branches": {
    "critical": {"text": "合鍵を借りた。", "effects": [{"type": "add_item", "item_id": "item_key"}]},
    "special": {"text": "合鍵を借りた。", "effects": [{"type": "add_item", "item_id": "item_key"}]},
    "success": {"text": "合鍵を借りた。", "effects": [{"type": "add_item", "item_id": "item_key"}]},
    "failure": {"text": "断られた。別経路を探せる。", "effects": []},
    "fumble": {"text": "断られた。別経路を探せる。", "effects": []}
  }
}
```

対応するchoiceを候補ごとに作り、`check_skill_option`へ実際に振る技能を明記する。ランタイムが最高技能を自動選択する表現は、`selection_mode: "player_select"`では禁止。

### SANチェック例

scene進入時ならsceneの`enter_check_id`から参照する。

```json
{
  "check_id": "s_room_living_san",
  "type": "san",
  "target_skill": ["@SAN"],
  "selection_mode": "automatic",
  "growth_eligible": false,
  "success_loss": 1,
  "failure_loss": "1D3",
  "result_branches": {
    "critical": {"text": "異常を目撃した。", "effects": []},
    "special": {"text": "異常を目撃した。", "effects": []},
    "success": {"text": "異常を目撃した。", "effects": []},
    "failure": {"text": "現実感が揺らぐ。", "effects": []},
    "fumble": {"text": "現実感が揺らぐ。", "effects": []}
  }
}
```

特定choiceの直前に実行する場合は、そのchoiceの`pre_check_ids`へSAN check IDを置く。一度完了したpre-checkは`_check_completed_<check_id>`により再実行されない。

## 9. scene形式

必須項目:

- `scene_id`, `body`
- `visible_conditions`, `enter_effects`, `enter_check_id`
- `choices`, `terminal_ending_id`, `revisit_policy`
- `allow_voluntary_exit`, `exit_ending_id`

任意項目は`background_id`, `character_portrait_id`, `voluntary_exit_label`。`revisit_policy` enumは`once`, `always`。通常は`once`。

`enter_effects`と`enter_check_id`は、`revisit_policy: "once"`なら初回進入時だけ適用される。既訪問flagを削除して再実行させてはならない。

### ノクス立ち絵の予約ID

`character_portrait_id`はcanonical schema 1.0の任意文字列をそのまま使用する。ノクスが発話するsceneでは次を指定する。

| 値 | 用途 |
|---|---|
| `npc_nox` | 通常会話 |
| `npc_nox_combat` | 戦闘中または明示的な戦闘態勢での会話 |

対応するNPC定義の`npc_id`と`name`は、それぞれ同じIDと`ノクス`にする。ノクスへの言及だけの地の文、ログ、他NPCの会話へ予約IDを付けてはならない。立ち絵は画面中央・台詞ウィンドウ上へ表示し、複数キャラクターを扱う画面では`npc_nox|npc_seno`のようにIDを`|`で連結して、列全体を中央基準の横並びにする。表示状態をflag、status、inventory、save metadataへ保存してはならず、再開時は現在sceneから再構築する。この運用は既存の任意文字列を用いる表示規約であり、schema拡張ではない。

### allow_voluntary_exit例

```json
{
  "allow_voluntary_exit": true,
  "exit_ending_id": "e_flee",
  "voluntary_exit_label": "調査を打ち切って退去する"
}
```

`true`の場合、ランタイムは`<scene_id>_exit` actionを生成する。`exit_ending_id`は宣言済みending必須。`false`の場合は`exit_ending_id: ""`とする。

SCN_001原本の任意退去要求は対象sceneと到達endingが確定していないため、metadataに要求を保存し、全sceneを`false`のまま維持している。フィールドの動作自体は統合テストで検証済み。

## 10. choice形式

必須項目:

- `choice_id`, `label`
- `visible_conditions`, `enabled_conditions`
- `disabled_reason`
- `required_check`
- `immediate_effects`
- `result_branches`

任意項目:

- `pre_check_ids`: 選択確定直前に一度だけ行うcheck。
- `check_skill_option`: OR判定で実際に使用するtarget token。
- `return_to_previous_scene`: 呼び出し元sceneへ戻る。
- `safe_entry_conditions`: 安全な入場経路を示す表示用条件。

`required_check`が空なら`result_branches.default`必須。判定choiceはcheck側のrank分岐を使うため`result_branches`を空objectにできる。

### return_to_previous_scene例

```json
{
  "choice_id": "s_phone_sister_c1",
  "label": "戻る",
  "visible_conditions": [],
  "enabled_conditions": [],
  "disabled_reason": "",
  "required_check": "",
  "pre_check_ids": [],
  "return_to_previous_scene": true,
  "immediate_effects": [],
  "result_branches": {
    "default": {"text": "通話を終えた。", "effects": []}
  }
}
```

これはscene stackから呼び出し元へ戻るだけで、履歴、獲得物、effectを巻き戻さない。

## 11. ending形式

必須項目:

- `ending_id`, `name`, `classification`, `body`
- `lost`, `priority`
- `titles`, `requirements`
- `via_choice_id`
- `on_reach_effects`, `rewards`

`requirements`は到達可能性の宣言であり、実際のchoice側にも同等の`enabled_conditions`を置く。`via_choice_id`は通常、到達させるauthored choice ID。

### 永続状態付与例

statusをrootで宣言し、ending effectから参照する。

```json
{
  "status_id": "echo_of_empty_room",
  "display_name": "空室の残響",
  "persistence": "persistent",
  "scope": "investigator",
  "numeric_penalty": false,
  "lost_on_investigator_lost": true,
  "usage": "夜・空室・無人住居に関する後続シナリオ条件。"
}
```

```json
"on_reach_effects": [
  {"type": "damage_san", "amount_expression": "1D3"},
  {
    "type": "add_status",
    "status_id": "echo_of_empty_room",
    "scope": "investigator"
  }
]
```

### ロストエンディング例

```json
{
  "ending_id": "e_vanish",
  "name": "消失",
  "classification": "ロスト",
  "body": "探索者は今日の中へ消えた。",
  "lost": true,
  "priority": 6,
  "titles": [],
  "requirements": [],
  "via_choice_id": "s_sync_check_c2",
  "on_reach_effects": [],
  "rewards": []
}
```

`lost: true`では探索者を`LOST`にし、成長を適用せず、`lost_on_investigator_lost: true`の探索者状態を削除する。ロストは十分な警告後の明示choiceからだけ到達させる。

## 12. 状態異常形式と永続／一時データ区分

status persistence enumは`temporary`, `persistent`。scope enumは`session`, `investigator`。

| 用途 | persistence | scope | 保存場所 |
|---|---|---|---|
| シナリオ中だけの負傷等 | `temporary` | `session` | `scenario_session.temporary_statuses` |
| 後続シナリオで参照する後遺症 | `persistent` | `investigator` | `investigator.conditions` |

`numeric_penalty: false`は自動数値補正がないことを意味する。補正文を`usage`へ書いてもランタイムは自動計算しない。数値補正が必要になった場合はschema v2要求とする。

その他のデータ区分:

- 永続: accountの発見ending・称号、探索者の所持品・状態・挑戦済みscenario、完了／ロスト記録。
- 進行中セーブ: current scene、flags、clues、一時item、一時status、判定／選択／scene履歴、scenario snapshot。
- 一時表示: pending rolls。消費後もroll historyは保持する。
- 生還時: scenario一時itemを探索者inventoryへ移す。
- ロスト時: 成長と一時item移管を行わない。

## 13. 成長対象判定

成長markは実際のrollから決める。

```text
check.growth_eligible
AND roll.skill が investigator.skills に存在
AND rank が critical または fumble
=> 実際に振った技能だけをgrowth_marksへ追加
```

- `skill_any`: `check_skill_option`で選んだ1技能だけ。
- `skill_or_characteristic`: 技能optionを振った場合だけ。`@POW*5`等は対象外。
- `characteristic`: 対象外。
- `san`: 常に対象外。`growth_eligible`は必ず`false`。
- `action`, `hazard`: 無判定なので対象外。
- 同一技能は1session内で1回だけ成長処理する。
- ロスト探索者には成長を適用しない。

## 14. enum一覧

| 項目 | 値 |
|---|---|
| `schema_version` | `"1.0"` |
| `ending_visibility` | `discovered_only`, `all` |
| `revisit_policy` | `once`, `always` |
| check `type` | `skill`, `skill_any`, `characteristic`, `skill_or_characteristic`, `san`, `action`, `hazard` |
| `selection_mode` | `automatic`, `player_select` |
| condition `operator` | `eq`, `ne`, `gt`, `gte`, `lt`, `lte` |
| status `persistence` | `temporary`, `persistent` |
| status/effect `scope` | `session`, `investigator` |
| effect `type` | §7の20種 |
| d100 rank | `critical`, `special`, `success`, `failure`, `fumble` |

## 15. 禁止される書き方

次は禁止。

```json
{"schema_version": 1}
```

```json
{"to": "prev"}
```

```json
{"next_scene_id": "prev"}
```

```json
{"skill": "persuade|fasttalk"}
```

```json
{"type": "skill", "target_skill": "説得"}
```

```json
{"type": "san", "growth_eligible": true}
```

```json
{"add_status": "echo_of_empty_room"}
```

禁止理由:

- schema versionは`"1.0"`固定。
- 戻り先は文字列sentinelでなく`return_to_previous_scene: true`。
- OR技能は`skill_any`＋`target_skill`配列＋option choice。
- `target_skill`は単一技能でも配列。
- SAN、能力値、hazardを技能成長へ混ぜない。
- effectは必ずcanonical `{"type": ...}`形式。
- 宣言していないflag、item、clue、status、scene、check、endingを参照しない。
- IDの自動生成を期待しない。
- `selection_mode: "player_select"`で最高値技能を暗黙選択しない。
- choice本文へ「成功ならe_x」のような機械条件だけを書き、構造化分岐を省略しない。
- JSONコメント、末尾comma、`NaN`, `Infinity`を使わない。
- 乱数ダメージを確定固定値へ勝手に変更しない。その逆も禁止。

## 16. バリデーション、インポート、到達性確認

プロジェクトroot `projects/TRPG`から実行する。

原本1件のvalidation:

```powershell
python game/tools/validate_scenarios.py "シナリオ/03_完成/SCN_002_タイトル/scenario.json"
```

全import済みscenarioのvalidation:

```powershell
python game/tools/validate_scenarios.py
```

SCN_002だけをimport:

```powershell
python game/tools/import_scenarios.py `
  --source-root "シナリオ/03_完成" `
  --output-dir "game/data/scenarios" `
  --scenario-id "SCN_002"
```

到達性report:

```powershell
python game/tools/explore_scenario.py `
  "game/data/scenarios/SCN_002.json" `
  --json "game/docs/scn002_path_report.json"
```

Godot基盤test:

```powershell
godot --headless --path game -s res://tests/test_runner.gd
```

SCN_001回帰test:

```powershell
godot --headless --path game -s res://tests/scn001_test_runner.gd
```

import後は必ず、validation error 0、unreachable scene 0、unreachable ending 0、missing reference 0を確認する。

## 17. バージョン移行ルール

### scenario_version

- 文言訂正だけで参照・効果が変わらない: PATCH相当をmetadataへ記録してよいが、canonical表記は現在`vMAJOR.MINOR`。
- choice、check、effect、条件の追加・意味変更: MINORを上げる。
- 既存IDの意味や保存構造を互換にできない変更: schema major変更要求を出し、v1原本を直接破壊しない。

### schema_version

- v1内の互換補完はimporter defaultまたはmigrationで行う。
- enum追加、effect意味変更、状態へ自動数値補正追加はschema変更要求が必要。
- schema major変更では`scenario.schema.json`を上書きせず、新schemaと明示migrationを追加する。
- migrationは冪等にし、同じsaveを複数回loadしてもeffectやrollを重複させない。

### 既存進行中save

- sessionのcurrent scene、flags、clues、items、statuses、全履歴を保持する。
- `_visited_<scene_id>`を保持し、進入SANやenter effectを再実行しない。
- roll historyに`check_id`があれば`_check_completed_<check_id>`を復元する。
- choice history、roll historyから結果を再計算しない。
- ACTIVE sessionだけ最新scenario snapshotへ安全に更新する。
- 完了済み／ロスト済みsessionへ新しいランダムeffectを遡及適用しない。
- migration実行内容は`scenario_session.migration_log`へ記録する。

SCN_001では次を実装済み:

- 旧checkの単値`target_skill`を配列化し、`id`を`check_id`へ移行。
- schema `"1"`を`"1.0"`へ移行。
- `"prev"` branchを削除し、`return_to_previous_scene`へ移行。
- ACTIVE v0.1 snapshotをv0.2へ更新してe_linger後遺症を追加。
- 合鍵、鍵開け、隣人協力の3条件treeを最新snapshotへ反映。
- 済み判定・済みchoice・scene訪問状態は再実行しない。

## 18. SCN_001で発生した不一致と再発防止策

| 不一致 | 原因 | 再発防止 |
|---|---|---|
| choice/check IDが原本に未埋め込み | importer自動採番依存 | 制作時に全IDを確定しmanifestと照合 |
| SAN値が未確定 | proseと機械値が分離 | SAN checkへ成功／失敗lossを明記 |
| SANが通常技能成長へ流入し得た | check typeの区別不足 | `type: san`, `growth_eligible: false`固定 |
| 台所負傷が曖昧 | hazard effect未定義 | `hazard`＋`damage_hp: 1`＋一時status |
| e_linger後遺症が文字列だけ | status master/effect不足 | root status宣言＋ending `add_status` |
| 合鍵失敗で進行不能になり得た | 入室条件が単一flag | key／locksmith／neighborの`any` tree |
| OR技能が自動成功扱い | `skill|auto`旧表現 | `skill_any`＋player option choice |
| 実際に使わない技能も成長候補 | OR判定の選択情報不足 | `check_skill_option`をrollへ記録 |
| アイデア・POW×5が成長候補 | 派生値と技能を同一視 | `@` tokenはskills masterにないため除外 |
| 電話の戻り先が`"prev"` | sentinel依存 | `return_to_previous_scene`＋scene stack |
| 手帳から連絡先を得られない | item間grant未構造化 | item acquisition時に`also_grants`を適用 |
| 任意退去fieldがなかった | canonical v1未定義 | sceneにallow/ending/labelを正式追加 |
| 旧saveへ新定義が反映されない | snapshot完全凍結 | ACTIVE snapshot migration＋進行状態保持 |

## 19. 制作完了チェックリスト

- `schema_version`が文字列`"1.0"`。
- 全IDが命名規則どおりで一意。
- 全ID参照が宣言済み。
- 全scene本文が空でない。
- 全ending本文が空でない。
- 全checkにd100の5分岐がある。
- `skill_any`の全option choiceに`check_skill_option`がある。
- SANは`growth_eligible: false`。
- 能力値optionは`@` token。
- 状態はroot宣言済みでscope/persistenceが一致。
- `return_to_previous_scene`を使い、`"prev"`がない。
- voluntary exitを許可するsceneは有効なendingを宣言。
- ロストendingは明示choiceと十分な警告を持つ。
- importer、validator、到達性確認が成功。
- 既存save migrationが冪等で、済み結果を再実行しない。

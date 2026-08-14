# シナリオデータ仕様

スキーマv1の機械可読定義は `data/config/scenario.schema.json` にあります。

## 条件

文字列evalは使用しません。条件は `type` と許可済みフィールドを持つ辞書です。

- 論理: `all`, `any`, `not`
- 比較: `flag`, `skill`, `stat`, `resource`, `elapsed_time`, `previous_choice`, `attempt_state`
- 所有: `has_clue`, `has_item`, `has_status`

比較演算子は `eq`, `ne`, `gt`, `gte`, `lt`, `lte` のみです。

## 効果

`type` により `set_flag`, `clear_flag`, `increment_flag`, `add_clue`, `remove_clue`, `add_item`, `remove_item`, `damage_hp`, `heal_hp`, `damage_san`, `restore_san`, `spend_mp`, `restore_mp`, `advance_time`, `move_scene`, `trigger_ending`, `mark_growth`, `add_nox_affinity`, `add_status`, `remove_status` を指定します。

## 互換性

取込時、任意配列は空配列、`attempt_rules` は `{ "once_per_investigator": true }` を既定値として補います。本文や選択肢ラベルは創作・補完しません。必須本文が不足するデータは拒否します。

SCN_001の`0.1-draft`／`0.2-draft`原本は取込時だけv1へ変換します。原本JSONは書き換えません。
本文はMarkdownの引用本文、選択肢・判定IDは `integration_manifest.md` を正とし、
両者の集合が一致しない場合は取込を拒否します。

複数技能の `target_skill` は配列で保持し、UIで選択した1技能だけを振ります。
SAN、無判定アクション、ハザード、能力値倍数判定は成長対象外です。
効果単位の `conditions` により、前提成立時だけ合成手掛かりを付与できます。

canonical schema v1は`1.0`として凍結済みです。SCN_002以降の完全な制作仕様は
`docs/claude_scenario_authoring_spec_v1.md`を参照してください。

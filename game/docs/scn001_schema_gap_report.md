# SCN_001 スキーマ差分報告

比較対象:

- 正本: `シナリオ/03_完成/SCN_001_空室の灯/`
- 原本JSON schema: `0.2-draft`（親版`0.1-draft`）
- Godot取込schema: frozen canonical `1.0`

原本は変更せず、汎用インポーターでcanonical v1へ正規化する。

| 原本0.2 | canonical 1.0 | 最終仕様 |
|---|---|---|
| root `id` | `scenario_id` | IDを無改変で移送 |
| scene `id` | `scene_id` | 全10件をMarkdown本文と集合照合 |
| `choice_id` | `choice_id` | 原本埋め込み済み24件を採用 |
| `check_id` | `check_id` | 原本埋め込み済み21件を採用 |
| `skill` | `type: skill`, `target_skill[]` | aliasをゲーム内技能名へ変換 |
| `skills[]` | `type: skill_any` | player_select、選択技能だけroll／成長 |
| `roll`, `characteristic_roll` | `@IDEA`, `@POW*5` | 派生値は成長対象外 |
| `san_check` | `type: san` | 4件、成長対象外 |
| `enabled_conditions` | canonical condition tree | `all/any/not/flag/has_item`へ変換 |
| `return_to_previous_scene` | 同名boolean | `"prev"` sentinelを使用しない |
| hazard `effect` | `damage_hp`＋`add_status` | HP-1固定、`wound_minor`一時状態 |
| first aid success object | `heal_hp`＋`remove_status`＋`remove_item` | HP+1、状態解除、包帯消費 |
| ending `on_reach_effects` | canonical effects | SAN-1D3と永続状態付与 |
| status属性 | root `statuses[]` | scope／persistenceを明示 |
| item `also_grants` | 追加`add_item` effect | 手帳取得時に連絡先を自動取得 |
| `voluntary_exit`要求 | metadata＋scene正式field | 対象scene未確定のためSCN_001ではfalse |
| Markdown引用本文 | scene／ending `body` | 創作・補完せず使用 |

## 解消した旧不一致

- 合鍵失敗時の代替条件を`f_lock_picked`／`f_neighbor_help`へ正式flag化。
- I-noteを`closure OR (routine AND promise)`の条件treeへ構造化。
- OR技能を自動成功扱いせず、候補ごとの操作を生成。
- SAN、IDEA、POW×5、action、hazardを技能成長から除外。
- `e_linger`の後遺症を表示文だけでなく保存可能なstatusへ変更。
- 電話画面の戻り先をscene stackで処理。

## 互換adapter

ACTIVEな旧SCN_001セーブは最新snapshotへ移行する。current scene、flag、clue、
一時item、roll／choice／scene履歴、訪問済み状態は保持し、確定済み結果を再実行しない。
完了済み／ロスト済みセーブへ新しいランダムeffectを遡及適用しない。

SCN_002以降はdraft adapterを使わず、`claude_scenario_authoring_spec_v1.md`に従って
canonical `1.0`を直接制作する。

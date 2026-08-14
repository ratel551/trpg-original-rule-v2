# 技能システム仕様

版: 1.0  
更新日: 2026-07-27

## 技能定義

技能の正本は [skills.json](../data/skills/skills.json) です。現在33技能を、調査、対人、知識、行動、医療、技術、戦闘、言語、特殊へ分類しています。

主要フィールド:

- `skill_id`: 保存・職業参照用の不変ID
- `display_name`: scenario互換の公開技能名
- `category`: 一覧カテゴリ
- `base_value_type`: `fixed` または `formula`
- `base_value`: 固定初期値
- `formula`: 安全に解釈する能力値式。現在は `DEX*2`
- `creation_cap`: 作成時上限。通常80
- `absolute_cap`: 成長を含む絶対上限。通常99
- `allocation_allowed`
- `occupation_allowed`
- `interest_allowed`
- `growth_allowed`

## D100判定

技能現在値を目標値に1D100を振り、次の順序で判定します。

1. 出目1: critical
2. 出目100: fumble
3. 出目が `floor(技能値 / 5)` 以下: special
4. 出目が技能値以下: success
5. その他: failure

技能値0でも1はcritical、100は技能値に関係なくfumbleです。作成後の成長は80を超えられますが、通常の絶対上限は99です。

## skill_any

`type=skill_any`、`selection_mode=player_select` では、候補技能名、現在値、技能定義の短い説明を表示します。プレイヤーが選んだ1技能だけを判定し、ロール履歴と成長候補にもその技能だけを記録します。候補を最高値で自動置換しません。

シナリオ側の形式は凍結済みcanonical schema 1.0を維持します。

## 派生値

- Idea: `INT × 5`
- Luck: `POW × 5`
- Knowledge: `EDU × 5`

判定ターゲットは `@IDEA`、`@LUCK`、`@KNOWLEDGE` です。既存の能力値倍率形式も維持します。派生値は技能一覧、作成ポイント、通常成長の対象ではありません。

## SAN判定

SAN判定は判定時の `current_san` を目標値にします。通常技能ではなく、作成ポイントと成長候補の対象外です。成功／失敗後のSAN減少はcanonical checkの損失式を使います。

## 成長

既存ルールを維持します。

- シナリオ中の出目1または100で候補
- 同じ技能は1シナリオ1回
- 生還時だけ各候補へ1D10
- ロスト時は成長なし
- 作成時上限80は成長へ適用しない
- `absolute_cap` は適用

成長入口と終了処理の双方で技能定義の `growth_allowed` を検証します。SAN、Idea、Luck、Knowledge、クトゥルフ神話、不明なシナリオ固有技能は対象外です。成長時は従来の `skills` 現在値と、内訳の `growth_points`／`current_value` を同時更新します。

## クトゥルフ神話

初期値0、作成配分不可、通常成長不可です。体系的理解、魔導書、特殊イベント、特殊エンディングからゲームロジックが `InvestigatorService.add_special_skill_points()` を呼ぶ場合だけ増加します。

増加量は内訳の `special_points` に記録し、増加後は次を再計算します。

```text
max_san = 99 - クトゥルフ神話
current_san = min(current_san, max_san)
```

canonical schemaのeffect一覧を拡張していないため、将来scenario効果として公開する場合はschema 1.xではなく正式な次版手続きを必要とします。

## 整合性

シナリオは従来どおり日本語 `display_name` で技能を参照します。職業と保存内訳は `skill_id` を使用します。これによりSCN_001／002を変更せず、将来の表示・履歴・再配分へ必要な内訳を保持します。

禁止:

- SAN判定を通常技能として扱う
- 派生値を技能辞書へ混在させる
- 選ばれなかったskill_any候補を判定・成長させる
- `growth_allowed=false` を成長させる
- 初期値や上限をシーンスクリプトへ直書きする
- canonical scenario schemaや既存scenario JSONを本機能のために変更する

## 検証コマンド

```powershell
Godot_v4.6.3-stable_win64_console.exe --headless --path . `
  -s res://tests/investigator_creation_test_runner.gd
Godot_v4.6.3-stable_win64_console.exe --headless --path . `
  -s res://tests/test_runner.gd
Godot_v4.6.3-stable_win64_console.exe --headless --path . `
  -s res://tests/ui_test_runner.gd
Godot_v4.6.3-stable_win64_console.exe --headless --path . `
  -s res://tests/scn001_test_runner.gd
Godot_v4.6.3-stable_win64_console.exe --headless --path . `
  -s res://tests/scn002_test_runner.gd
python tools/validate_scenarios.py
```

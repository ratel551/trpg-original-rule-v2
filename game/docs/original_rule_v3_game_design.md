# Original Rule v3 正式ゲームデザイン

Status: **IMPLEMENTED VERTICAL SLICE**
Ruleset: `original_rule_v3` / Save: `save_v3.json` / Target: PC 1600×900
更新日: 2026-08-15

## 1. コンセプトと主ループ

Original Rule v3は戦闘主体・周回型TRPG/RPGである。主ループは次の一本だけとする。

`Noxの部屋 → 主人公作成 → 出発 → 先へ進む → 必ず1イベント → 解決 → 先へ進む`

エリア選択、シナリオ選択、ノードマップはv3の主ループに置かない。進む操作で何も起きない状態も作らない。

主人公は開始時点ですでに死亡している。Noxは残された記録から身体を再構成し、怪異の源を倒す旅へ送り出す。表向きは復活だが、保存情報から別の身体を作り直している可能性を台詞、再構成番号、古い記録で示す。Noxは案内、保存、再構成を行うが戦闘には参加しない。

## 2. 主人公作成

職業はない。能力IDは次の8つで固定する。

| ID | 表示名 |
|---|---|
| `strength` | 筋力 |
| `constitution` | 体力 |
| `willpower` | 精神力 |
| `agility` | 敏捷性 |
| `appearance` | 外見 |
| `size` | 体格 |
| `intelligence` | 知性 |
| `knowledge` | 知識 |

全能力3、追加12点、範囲3～8、合計36。通常のレベルアップで基礎8能力は変化しない。配分後、Noxは最高能力を中心に傾向を診断するが、職業や装備制限は付与しない。

## 3. 派生値

Lv1の基礎式:

```text
HP = 20 + constitution * 4 + size * 2
MP = 10 + willpower * 3 + intelligence * 2
物理防御 = 防具防御 + size
魔法防御 = 防具魔防 + willpower
速度 = agility * 10 + 装備速度補正
回避率 = min(35, 5 + agility * 2)
```

Lv2以降はレベルによりHP、MP、基礎性能へ補正を加える。UIは式を再実装せず、`V3PlayerModel.derived_stats()`の結果だけを表示する。

## 4. Journey Runtime

最低保持状態は`current_depth`, `current_event`, `recent_event_history`, `current_run_seed`, `current_player`, `active_battle`, `run_inventory`, `run_flags`。

`先へ進む`は未解決イベントや戦闘中には無効。実行すると深度を1増やし、Event Directorが必ず1イベントを生成する。深度1～9は通常イベント、深度10は固定Boss。Boss撃破後は深度11へ進行できる。最終Bossは今回のvertical sliceに含めない。

正式カテゴリは`battle`, `treasure`, `library`, `town`, `npc`, `shrine`, `rest`, `trap`, `anomaly`, `elite`, `boss`。vertical sliceで実プレイ可能なのは`battle`, `treasure`, `library`, `town`, `anomaly`, `boss`。

Event Director規則:

- battleが2回続いたらbattle重みを下げる
- 同一カテゴリ3連続を禁止
- town/restが長く出ない場合は重みを上げる
- 低HPではtown/restを上げる
- Boss直前はtown/rest/treasureを少し上げる
- プレイヤーからは完全ランダムに見せる

Townは回復、購入、NPCへの外見判定を持つ。Libraryは知識判定、精神力判定、魔法解放、侵食リスクを持つ。

## 5. 能力判定

```text
成功率 = clamp(25 + ability * 8 + modifier - difficulty, 5, 95)
easy=0 / normal=10 / hard=20 / extreme=30
```

UIは選択前に成功率を常時表示する。D100はrule/runtimeが一度だけ生成し、UIはreceiptを表示する。`minimum_ability`を満たさない特別選択肢は非表示。

判定選択肢は`success_effects`と`failure_effects`の両方を必須とし、失敗を無効果にしない。選択結果はtransaction IDで一度だけ適用する。

## 6. 戦闘

主人公単独、Nox不参加。vertical sliceは敵1～2体、将来1～4体。速度順で行動し、同速なら主人公を優先する。

コマンドは攻撃、魔法、アイテム、防御、逃走。

```text
action_speed = agility * 10 + equipment_speed + action_modifier
命中率 = clamp(90 + weapon_accuracy_modifier - target_evasion, 5, 95)
基本critical率 = 5%
critical倍率 = 1.5
防御速度補正 = +30
防御中の被ダメージ = 50%
```

Bossの強行動は一つ前の行動で予兆する。実装武器は剣、短剣、杖。将来カテゴリはsword/greatsword/spear/dagger/bow/gun/staff/grimoire。装備枠は武器、防具、遺物。

実装魔法:

- `spell_ember_lance`: 知性参照の攻撃魔法
- `spell_mending_word`: 精神力参照の回復魔法
- `spell_black_page`: 知性・精神力参照、MPと侵食を消費する禁忌魔法

## 7. レベル、死亡、永続境界

run開始時はLv1。戦闘経験値でレベルアップし、HP、MP、基礎性能が上昇する。基礎8能力は変わらない。

HP0でrun終了。Noxの部屋へ戻り、再構成後の新runはLv1、HP/MP全快、深度0。通常のrun装備、所持品、銀片、buff/debuff、侵食、イベント履歴は失う。

Persistent:

- 初期8能力
- 解放済み魔法
- 永続遺物
- 図鑑、境界知識、永続通貨
- Hub/Noxフラグ
- 最高深度、Boss撃破記録、再構成回数

Run:

- Lv/XP、HP/MP、深度
- 通常装備と所持品、銀片
- buff/debuff、侵食、イベント履歴

特別イベントやBoss報酬だけを将来persistentへ移す余地を残す。通常装備の複雑な回収は今回作らない。

## 8. Save v3

保存先は`user://saves/save_v3.json`。v1/v2からmigrationせず、`save_v1.json`と`save_v2.json`を読み書きしない。atomic temporary write、validation、3世代backup、transaction ledgerを独立実装する。

active runにはJourney、未解決イベント、戦闘snapshot、乱数stateを保存し、確定済み行動をload時に再実行しない。

## 9. UI

PC 1600×900のみ。古い調査事務所、木材、真鍮、古紙、境界紫、Noto Serif CJK JP、EB Garamondを継承する。背景を主役にし、巨大な不透明パネルやWeb dashboard表現を避ける。

実装画面はNox Introduction、Ability Allocation、Nox Diagnosis、v3 Hub、Journey、Normal Event、Ability Check、Battle、Treasure、Library、Town、Boss、Death/Reconstructionの13画面。UIはrule、乱数、damage、reward、saveを再実装しない。

## 10. 実装配置

- `game/data/v3/`: rules/equipment/spells/enemies/events
- `game/scripts/v3/rules/`: 能力、判定、乱数、config
- `game/scripts/v3/models/`: 主人公/run model
- `game/scripts/v3/journey/`: Event Director/effects/Journey Runtime
- `game/scripts/v3/battle/`: Battle Runtime
- `game/scripts/v3/save/`: model/validator/atomic service
- `game/scripts/v3/core/`: game flow
- `game/scripts/v3/ui/`: v3 screen coordinator
- `game/tests/v3_*`: unit/integration/vertical slice/UI tests

## 11. 互換性

canonical scenario schema 1.0は凍結を維持する。SCN_001/002/003本文、v1/v2 runtime、v1/v2 save identityは変更しない。v3は同じGodot projectとTheme/assetだけを共有し、ゲームロジックは独立する。

## 12. Vertical Slice到達点

New GameからNoxとの出会い、死亡説明、8能力配分、診断、初期武器、Journey、6カテゴリ、能力判定、1～2体戦、Boss、深度11、死亡、再構成、永続保持、save/loadまで実装済み。検証値は`GPT_PROGRESS_REPORT.md`を参照する。

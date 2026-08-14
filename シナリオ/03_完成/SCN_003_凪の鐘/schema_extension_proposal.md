# schema_extension_proposal — SCN_003 凪の鐘

> 結論: **v1.0の実装に canonical schema 1.0 の拡張は不要**。SCN_003 は既存機能のみで完成済み（schema本体は変更していない）。
> 本書は、将来のより豊かな戦闘・神話表現のための **任意の** 最小提案と、その際のセーブ互換性影響を記録する（今回は採用しない）。

## 0. 今回の実装方針（拡張なしで達成した事項）

- 終盤戦闘は、敵HPを数値追跡せず、段階フラグ（`f_combat_phase`）＋条件付き選択肢＋判定rankで表現。
- 弱点・NPC共闘・装備・逃走・危険行動は既存 condition/effect/check で表現。
- 戦闘成長は `skill_or_characteristic[回避,@STR*5]` の技能optionのみ（既存の成長規則）。
- 一時状態（`battered_by_the_crossing`）と永続状態（`heard_the_still_bell`）を既存 status 機能で分離。

## 1. 任意提案A: 固定スキル加算 effect `modify_skill`（神話技能+N用）

- 現状の不足: 「体系的理解で神話技能を +0〜+2」を機械的に適用する effect が canonical に無い（`mark_growth` は 1D10 成長で、固定+Nではない）。
- v1.0での代替: 神話技能は **原則0** とし、体系的理解を `f_mythos_understood` フラグ＋`damage_san 1D3` で表現（機械的加算はしない）。ゲーム性に支障なし。
- 任意提案（将来）: `{"type":"modify_skill","skill":"クトゥルフ神話","amount":1}`。
- セーブ互換性影響: 新 effect type の追加は **schema minor 変更**。旧 importer は未知 effect を拒否し得るため、schema版更新と migration が必要。既存セーブへは遡及適用しない（冪等 migration）。
- 判断: v1.0では **不要**。原則0の設計で足りる。

## 2. 任意提案B: 敵ステートブロック／HP戦闘モデル

- 現状の不足: 敵個体のHP・ダメージ・イニシアチブを数値で回す本格戦闘は canonical に無い（`enemies` 配列はマスタ保持のみ）。
- v1.0での代替: 段階（`f_combat_phase`）＋条件分岐で「前・中・後」を表現し、繰り返し判定を避けた。ゲーム性は満たす。
- 任意提案（将来）: `enemies[].stats`（fixed HP/atk/dodge/armor/weakness）と、`check`/`effect` からの `damage_enemy`/`enemy_hp` 参照。
- セーブ互換性影響: 新フィールド・新 effect の追加＝schema minor〜major。進行中セッションへは中立更新（ACTIVE snapshotのみ）で対応し、完了/ロスト済みへは遡及しない。
- 判断: v1.0では **不要**。本作の戦闘思想（HP削り合いにしない）とむしろ整合。

## 3. 提案しない事項

- 独自フィールドのシナリオ原本への無断追加は行っていない（schema準拠を厳守）。
- リアルタイム音響入力・動的海図・同時操作など、企画上不要な機能は提案しない。

## 4. まとめ

| 提案 | v1.0で必要か | 影響 |
|---|---|---|
| modify_skill（神話+N） | 不要（原則0で代替） | 採用時 schema minor＋migration |
| 敵HP戦闘モデル | 不要（段階制で代替） | 採用時 schema minor/major |

**SCN_003 v1.0 は schema 無変更で完成。上記は将来の任意拡張メモであり、本納品では採用しない。**

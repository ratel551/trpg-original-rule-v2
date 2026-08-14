# validation_report — SCN_003 凪の鐘

- 検証日: 2026-07-27
- 対象: `scenario.json`（canonical schema 1.0）
- 判定: **PASS**（要修正0）

## 1. 自動検証（ゲーム側ツール）

| 検証 | コマンド | 結果 |
|---|---|---|
| strict schema validation | `python game/tools/validate_scenarios.py "シナリオ/02_制作中/SCN_003_凪の鐘/scenario.json"` | **OK** |
| JSON構文 | 同上（json.load） | OK |
| canonical import test | `python game/tools/import_scenarios.py --source-root ... --scenario-id SCN_003` | OK（※検証後、生成物 game/data/scenarios/SCN_003.json は削除しゲーム側を無改変に復元） |

## 2. 追加検証（自作 goal-directed 検証器）

> 理由: ゲーム同梱の `explore_scenario.py` は全状態を網羅探索するため、本作規模（6手掛かり＋9アイテム＋開放ハブ＝2^N超の状態）では `--max-states` 上限で打ち切られ、到達性を判定できない（tool限界。§6 Codex注意）。
> そこで、実エンジン意味論（condition/effect/enter/check）を忠実に再現した目的志向シミュレータで、静的整合＋楽観的到達性＋10プレイスルーを検証した。

- **ID重複**: scene/check/ending/clue/item/status/flag/choice すべて一意（重複0）。
- **参照整合**: 全 next_scene_id / ending_id / required_check / has_clue / has_item / enabled・visible条件のflag / add_*・via_choice_id が宣言済みIDを指す（不存在参照0）。
- **未定義 effect/condition**: なし（schema enum内）。
- **SAN**: 全SANチェック（6件）`growth_eligible:false`。
- **skill_any/skill_or_characteristic**: 全 option choice に `check_skill_option` あり。成長は実際に振った技能のみ（`@IDEA`/`@STR*5`/`@POW*5` は派生値で対象外）。
- **全シーン到達可能**: 17/17。
- **全エンディング到達可能（楽観）**: 10/10。
- **デッドエンド**: なし。**不可避ループ**: なし。
- **必須手掛かり複数経路**: 各2〜3（clue_stopped_clocks 2 / silent_recording 2 / logbook_gap 3 / bell_design 3 / reef_structure 3 / time_layers 4）。

## 3. 10プレイスルー（全10エンディング＝具体経路で到達実証）

| # | 想定プレイ | 到達ED | HP | SAN(減) | Nox | 永続/一時状態 |
|---|---|---|---|---|---|---|
| T1 | 慎重調査・完全解決 | e_return | 12 | 50(−5) | +1 | — |
| T2 | 低技能・複数判定失敗→封鎖生還 | e_seal | 11 | 52(−3) | 0 | — |
| T3 | 最短退去 | e_evacuate | 12 | 55(−0) | 0 | — |
| T4 | 乗員救助優先→後遺生還 | e_still_bell | 12 | 48(−7) | +1 | heard_the_still_bell(永続) |
| T5 | 湊の意思尊重→犠牲救済 | e_sacrifice | 12 | 53(−2) | +1 | — |
| T6 | 利益・記録売却 | e_profit | 12 | 53(−2) | −1 | — |
| T7 | 不完全操作→接続拡大 | e_widen | 12 | 52(−3) | −1 | — |
| T8 | 警告無視・消失ロスト | e_into_calm | 12 | 49(−6) | 0 | — |
| T9 | 育成済み正面撃破 | e_slay | 12 | 52(−3) | 0 | — |
| T10 | 新人戦闘死（警告後） | e_slain | 11 | 50(−5) | 0 | battered_by_the_crossing(一時) |

- 各トレースは選択choice_id列を保持し、各段階で選択肢が visible かつ enabled であることを検証済み（不可視/無効の選択を踏んでいない＝進行不能なし）。
- 想定SAN減少: 通常生還 2〜6（成功前提）。救助後遺(T4)=7、消失(T8)=6、戦闘(T9=3/T10=5)。基準（通常2〜6、高危険+1D3〜1D6）に整合。

### 完了条件の対応

- 新人生還可能: T3/T2/T10経路（逃走・封鎖・NPC）で確認。低技能でも詰まない（`s_harbor_k1`失敗でも無線入手 等）。
- 育成済み撃破可能: T9（銛＋回避/STR＋有効打→決定打）で e_slay。
- 敵の自動レベルスケーリング: なし（敵の強さ固定。難度は探索者側変数）。
- 戦闘以外の攻略: e_return/e_seal/e_evacuate/e_sacrifice。
- 調査成果が戦闘へ反映: reef＋bell→弱点、consent→海斗共闘・銛。
- NPC救援が前半行動で成立: consent→f_kaito_fights、makihara→弱点露出。
- NPCを探索者が守る展開: 熟練撃破(T9)で二人生還。NPC強制犠牲なし。
- SAN非成長／実使用技能のみ成長: 確認（回避のみ成長対象、@派生除外）。
- ロスト事前警告: e_slain（f_warn_combat＋phase2明示＋逃走常時）、e_into_calm（f_warn1/f_warn2）。
- SCN_001/002と恐怖の中心非重複: 不在/記録でなく「音・時間・記憶の食い違い・戦える器」。
- schema変更なし（[[schema_extension_proposal.md]]）。Godot側無改変。

## 4. 中断再開の二重処理検証（データ構造上）

- 判定結果・SAN減少・訪問時effect・アイテム取得・Nox変動・NPC状態変更は、`_check_completed_<id>` / `_visited_<scene>` ガードにより一度だけ適用（enter_effectsは revisit once で再発火しない。ハブ s_harbor は always だが enter_effects/enter_check を持たない）。
- Nox変動（4箇所）は各 `f_nox_*` ガード＋一度きりの選択で二重加算しない。
- 検証ポイント（漂着船調査中／手掛かり取得後／時間・潮進行後／Nox変動後／鐘操作直前／SANチェック後）で再適用が起きない構造を確認。

## 5. Nox affinity 変動（本文非表示・理由ログはbranch text）

| 箇所 | 変動 | 理由（default branch text） |
|---|---|---|
| s_breakwater_c1 | +1 | 帰れぬ者（湊）の声を、在ったものとして記録に残す |
| s_bell_platform_c3 (e_sacrifice) | +1 | 効率でなく当事者（湊）の意思を尊重 |
| s_bell_platform_c5 (e_profit) | −1 | 帰らぬ者・村より、記録の売却益を優先 |
| s_bell_platform_c4 (e_widen) | −1 | 警告を道具の不具合と決めつけ現象を広げる |

## 6. Codexへの注意事項（ゲーム側は無改変・要検討）

1. **explore_scenario.py の状態爆発**: 全状態網羅探索のため、必須手掛かり5〜7規模＋開放ハブのシナリオでは `--max-states`（既定10万）を超えて打ち切られ、`reachable_endings` が偽陰性になる。SCN_003 も既定/200万で打ち切り。→ 目的志向到達性モード、または clue/item/visited を state hash から除外する到達性近似の追加を推奨（本納品では自作検証器で代替実証）。
2. **神話技能 +N**: canonical に固定スキル加算 effect が無く、v1.0は原則0＋フラグ＋SANで代替。将来 `modify_skill` を検討（[[schema_extension_proposal.md]]）。
3. **import生成物**: 検証のため一時 import した `game/data/scenarios/SCN_003.json` は削除済み（ゲーム側無改変）。正式取込は別途Godot統合フェーズで。

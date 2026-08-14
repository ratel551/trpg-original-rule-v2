# integration_manifest — SCN_003 凪の鐘

> canonical schema 1.0 準拠の完成シナリオ。正本は `scenario.json`。本書は全ID・遷移・システムの引き渡し仕様。
> 状態: **完成・v1.1**。canonical schema 1.0とv1.0の全ID・分岐仕様を維持し、Godotプレイレビューを受けて主要NPC会話のみ増補した。

## 1. 基本情報

| 項目 | 値 |
|---|---|
| scenario_id | SCN_003 |
| title / kana | 凪の鐘 / なぎのかね |
| scenario_version | v1.1 |
| schema_version | 1.0（development_only:false） |
| difficulty / danger_level | 標準 / ★★★☆☆ |
| estimated_minutes | 150（min120 / max180） |
| initial_scene_id | s_intro |
| ending_visibility | discovered_only |

### v1.1変更理由

実機テストでNPCとの対話量が不足し、調査の動機と人物関係が伝わりにくかったため、s_intro / s_harbor / s_miwa_house / s_hall / s_belfry / s_lighthouse / s_breakwater / s_prepare / s_combat_prepの本文へ会話を追加した。scene ID、choice ID、check ID、条件、effect、到達先、エンディング、SAN/HP値は変更していない。進行中セーブは同一scene IDの新本文へ安全に更新でき、確定済み判定・選択を再実行しない。

## 2. 規模

- シーン **17** / 選択肢 **97**（authored 93 ＋ 任意退去 4）/ 判定 **27**（skill_any 10・skill 4・skill_or_characteristic 7・san 6）
- エンディング **10**（うちロスト2: e_into_calm, e_slain）/ NPC **5** / ロケーション **9** / アイテム **9** / 必須手掛かり **6**（各2〜3経路）/ 永続状態 **1**＋一時状態 **1**
- Nox affinity 変動 **4** / 任意退去シーン **4**

## 3. 全ID

- **scenes(17)**: s_intro, s_ship, s_playback, s_harbor, s_miwa_house, s_hall, s_belfry, s_lighthouse, s_cave, s_breakwater, s_prepare, s_bell_platform, s_ring_bell, s_break_plate, s_combat_prep, s_combat, s_into_calm
- **endings(10)**: e_return, e_still_bell, e_slay, e_seal, e_evacuate, e_sacrifice, e_widen, e_profit, e_into_calm, e_slain
- **clues(6)**: clue_stopped_clocks, clue_silent_recording, clue_logbook_gap, clue_bell_design, clue_reef_structure, clue_time_layers
- **items(9)**: item_flashlight, item_bandage, item_recorder, item_logbook, item_bell_score, item_resonance_plate, item_tide_table, item_radio, item_harpoon
- **npcs(5)**: npc_makihara, npc_miwa, npc_katase, npc_kuze, npc_minato
- **locations(9)**: loc_ship, loc_harbor, loc_miwa_house, loc_hall, loc_belfry, loc_lighthouse, loc_cave, loc_breakwater, loc_offing
- **statuses(2)**: heard_the_still_bell（persistent/investigator）, battered_by_the_crossing（temporary/session）
- **checks(27)**: 各 scene の `s_<scene>_k<n>` / SAN `s_<scene>_san`（skill 4・skill_any 10・skill_or_characteristic 7・san 6）
- **choices(97)**: `s_<scene>_c<n>` / `action_s_<scene>_k<n>_o<m>` / `s_<scene>_exit`（choiceId命名規則準拠）
- **flags(21)**: 手掛かりは has_clue で判定（clue独立）。進行/戦闘フラグは §5。

## 4. シーン遷移（概略）

```
s_intro → s_ship | s_harbor
s_ship  → s_playback[要recorder] | s_harbor      (+ k1/k2 調査)
s_playback → (return_to_previous_scene) s_ship
s_harbor(ハブ/always/任意退去→e_evacuate) → s_ship | s_miwa_house | s_hall | s_belfry
        | s_lighthouse | s_cave | s_breakwater | s_prepare[f_calm>=3]
各調査ロケ → s_harbor へ復帰
s_prepare(任意退去→e_evacuate) → s_bell_platform | s_harbor
s_bell_platform(任意退去→e_evacuate) →
   c1 正しい周期[全要件] → s_ring_bell → e_return / e_still_bell (最終判定失敗→ s_break_plate)
   c2 共鳴板を砕く[要plate] → s_break_plate → e_seal
   c3 湊に委ねる[f_contact_minato] → e_sacrifice(+Nox)
   c4 力任せ → e_widen(−Nox)
   c5 記録売却 → e_profit(−Nox)
   c6 偽の水平線 → s_into_calm → e_into_calm(ロスト・多重警告)
   c7 影を引きずり出す[要plate] → s_combat_prep(任意退去→e_evacuate) → s_combat
s_combat → e_slay / e_seal / e_evacuate / e_widen / e_slain(ロスト・phase2警告後)
```

- ハブ s_harbor は `revisit_policy: always`、enter_effects/enter_check 無し（再訪で副作用が起きない）。調査ロケは `once`。

## 5. フラグ（進行・戦闘・凪・Nox）

- 進行: f_kaito_consent, f_contact_minato, f_makihara_helps, f_mythos_understood, f_warn1, f_warn2
- 打鐘: f_bell_step(0→3), f_bell_wrong, f_rite_ok
- 凪/潮: **f_calm**（0〜5・increment_flag・UI表示。s_prepare解放は f_calm>=3）
- 戦闘: f_warn_combat, f_weakness_known, f_kaito_fights, f_escape_ready, f_combat_phase(0→2), f_hit1, f_weak_exposed
- Nox一回性ガード: f_nox_voice, f_nox_will, f_nox_sold, f_nox_widen

## 6. 時間・潮システム（UI提示データ）

- `elapsed_time`（advance_time: s_intro +10, s_prepare +60）＝午後→夜のクロック。分岐は elapsed_time を直接ゲートしない（状態爆発回避）。
- `f_calm`（0〜5）＝凪の深さゲージ。s_intro+1、s_lighthouse/s_cave/s_breakwater 各+1。終盤(s_prepare)は f_calm>=3 で解放。
- 不可視の即死タイマーにしない。時間不足でも任意退去（e_evacuate）へ常時到達可能。UIは elapsed_time と f_calm を提示。

## 7. 必須手掛かりの取得経路（各2〜3・[[手掛かり一覧.md]]）

clue_stopped_clocks(2) / clue_silent_recording(2) / clue_logbook_gap(3) / clue_bell_design(3) / clue_reef_structure(3) / clue_time_layers(4)。判定失敗は劣化情報・別経路・時間・SANへ変換（単一失敗で進行不能なし）。

## 8. エンディング到達条件（要点・詳細は [[分岐・エンディング設計.md]]）

- e_return: has_clue(bell,reef,layers) ∧ has_item(plate,bell_score) ∧ f_makihara_helps ∧ f_rite_ok（打鐘周期＋最終判定）→ s_ring_bell_c4
- e_still_bell: 上記過程＋ s_ring_bell_c5（on_reach: damage_san 1D3 ＋ add_status heard_the_still_bell）
- e_slay: 戦闘（銛＋有効打/弱点→決定打 or 海斗共撃）→ 撃破
- e_seal: 共鳴板破壊（s_break_plate）or 戦闘で弱点露出→共鳴板撃退
- e_evacuate: 任意退去（4シーン）or 戦闘離脱
- e_sacrifice: f_contact_minato → s_bell_platform_c3
- e_widen: 力任せ or 戦闘で逃げ切れず個体流出
- e_profit: 記録売却（−Nox）
- e_into_calm(ロスト): f_warn1∧f_warn2 → s_into_calm_c2
- e_slain(ロスト): 戦闘phase2 last-stand（s_combat_k3）失敗のみ

## 9. 成長対象判定（実使用技能のみ・SAN非対象）

- growth_eligible:true は技能判定のみ（21）。SAN 6件は false。
- skill_any / skill_or_characteristic は `check_skill_option` で実際に振った技能だけ成長（`@IDEA`/`@STR*5`/`@POW*5` は派生値＝対象外）。
- 戦闘の `s_combat_k1/k2/k3` は [回避, @STR*5]。回避を振れば成長対象、STR×5は対象外。

## 10. 永続化・状態区分

- 永続(investigator): heard_the_still_bell（e_still_bell時。数値ペナルティなし。夜・鐘・音の消失・時間異常の後続シナリオ条件用）。
- 一時(session): battered_by_the_crossing（戦闘接触時）。ロスト/生還時の扱いは canonical 規定に従う。
- ロスト（e_into_calm/e_slain・lost:true）: 探索者LOST、成長・一時item移管なし。

## 11. Nox伏線・メタプロット（本文で真相非開示）

- モチーフ: ended_story（帰り鐘の欠けた最後の一打）／threshold（重なる海の境界）。
- ノクスは「終わった海」を回収する者として複数時間層の鐘を聞き分ける。万能解説役にしない（湊の行き先・最後の一打の正体は不明のまま伏せる）。戦闘介入は警告台詞のみ（活躍を奪わない）。

## 12. Codexへの注意事項

1. explore_scenario.py は本作規模で状態爆発（§validation_report §6）。到達性は自作 goal-directed 検証で実証済み。
2. 神話技能+Nは canonical に effect が無く原則0で実装（schema_extension_proposal.md）。
3. import生成物は削除済み。正式Godot取込は別フェーズ。
4. choice_id/check_id は本JSONに正式埋め込み済み。並び替え目的の再採番禁止。

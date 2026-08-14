# integration_manifest — SCN_001 空室の灯

> Codexによるゲーム統合作業のための基準仕様書（制作基準版 v0.1）。
> 本ファイルは [[scenes.md]]（正本）と [[scenario.json]] から機械的に抽出・照合したもの。
> 統合中、SCN_001の構造・IDは凍結。変更が要る場合はCodexからスキーマ修正要求を出すこと。

- 生成日: 2026-07-27（v0.1）／改訂: 2026-07-27（v0.2・Codex統合確定反映）
- 対象: SCN_001「空室の灯」
- 状態: **統合確定版 v0.2（反映後に再凍結）**。以降の変更はスキーマ修正要求ベースでのみ行う。
- 正本: Markdown。JSONは写像。矛盾時はMarkdown優先。
- **v0.2の変更範囲**: Codex統合で必要になった未確定事項の確定のみ（本文・構造・既存ID・真相・分岐・エンディング内容は不変）。詳細は §19。

---

## 0. 本統合作業で行った確認・修正

- ファイル間の矛盾を最終確認（下記 §16 に結果）。
- 全ID一覧を作成し、名前空間ごとの重複が無いことを確認（§2）。
- scenario.json と Markdown（scenes/clues/endings/items）の主要内容を照合（§16）。
- **最小修正1件**: `s_entrance` の第3選択肢「郵便受けをもう一度調べる」がMarkdown正本にありJSONに欠落 → JSONへ追加（MD=正本との写像整合のため）。構造・IDは不変。
- **新規付番（追加のみ・構造不変）**: `choice_id` / `check_id` が既存ファイルに未定義だったため、本マニフェストで正準IDを付番（§7, §9）。scenes.md / scenario.json への埋め込みは、Codexがスキーマ確定後に実施（凍結中は本マニフェストを正準レジストリとする）。

---

## 1. シナリオ基本情報

| 項目 | 値 |
|---|---|
| id | SCN_001 |
| title | 空室の灯（うつろのあかり） |
| category | 初心者向け現代怪事件 |
| 舞台 | 現代日本・地方都市の賃貸マンション「陽和荘」三〇五号室 |
| 年代 / 期間 | 2020s / 一夜が中心 |
| format | location_investigation（ロケーション探索型・怪物戦なし） |
| 想定時間 | 60〜90分 |
| 難易度 | 入門 |
| ロスト危険度 | ★1（e_vanish のみ・予告後の自発選択） |
| 怪物戦 | なし |
| 完全解決不要で生還 | 可 |

---

## 2. 全ID一覧（名前空間別・重複なし）

- **scene_id（10）**: s_intro, s_entrance, s_manager, s_hallway_3f, s_neighbor, s_room_living, s_room_kitchen, s_phone_sister, s_climax, s_sync_check
- **ending_id（6）**: e_release, e_partial, e_survive, e_flee, e_linger, e_vanish
- **flag_id（12）**: f_has_key, **f_lock_picked**, **f_neighbor_help**, f_clue_routine, f_clue_promise, f_clue_absence, f_clue_closure, f_saw_light, f_saw_pawprints, f_cleanup_done, f_sync_once, f_night_deep
  - ※ v0.2で `f_lock_picked` / `f_neighbor_help` を追加（既存の入室分岐『鍵開け成功／立花協力』を機械可読フラグへ正式化。既存フラグは不変）。
- **clue_id（4）**: clue_routine, clue_promise, clue_absence, clue_closure
- **item_id（6）**: item_flashlight, item_bandage, item_key, item_techou, item_notebook_household, item_phone_number
- **npc_id（4）**: npc_mori, npc_tachibana, npc_fukase, npc_chizuru
- **loc_id（5）**: loc_entrance, loc_manager, loc_hallway_3f, loc_room_living, loc_room_kitchen
- **choice_id（24）**: §7 参照（v0.2でJSONへ正式埋め込み済み。内訳: s_intro2/s_entrance3/s_manager2/s_hallway_3f3/s_neighbor2/s_room_living3/s_room_kitchen1/s_phone_sister1/s_climax5/s_sync_check2）
- **check_id（21 = 判定17 ＋ SAN4）**: §9 参照（v0.2でJSONへ正式埋め込み済み。判定17の内訳: skill/skill_any 14 ＋ characteristic(idea)1 ＋ action1 ＋ hazard1。skillに `s_hallway_3f_k3` 追加、SANに `s_sync_check_san` 追加）
- **status_id（1・SCN固有永続）**: echo_of_empty_room（e_linger後遺・[[../../04_共通データ/状態異常候補.md]]）
- **motif_id（2）**: paw_prints, lost_future

### 重複チェック結果
- 各名前空間内で重複なし。プレフィックス（s_/e_/f_/clue_/item_/npc_/loc_）が異なるため名前空間跨ぎの衝突もなし。
- clue_id `clue_*` と flag_id `f_clue_*` は1:1対応（別名前空間・混同注意）。対応表は §8。

---

## 3. 初期シーン

- **エントリポイント**: `s_intro`（type: linear, entry: "start"）。
- 開始時所持: item_flashlight, item_bandage（start:true）。
- 開幕でプレイヤーに見えている演出: 三〇五号室の窓に灯り（現象の伏線・この時点で説明しない）。

---

## 4. 全シーン遷移（有向グラフ）

```
[start] → s_intro
s_intro       → s_entrance | s_manager
s_entrance    → s_manager | s_hallway_3f | (self: 再調査)
s_manager     → s_entrance | s_hallway_3f
s_hallway_3f  → s_neighbor | s_room_living[gate] | s_entrance
s_neighbor    → s_hallway_3f | s_phone_sister[gate]
s_room_living → s_room_kitchen | s_hallway_3f | s_climax[gate,sets f_night_deep]
s_room_kitchen→ s_room_living
s_phone_sister→ (prev: 呼び出し元へ復帰 = s_neighbor または s_room_living)
s_climax      → e_release | e_partial | e_survive | e_flee | s_sync_check
s_sync_check  → e_linger(成功/再挑戦成功) | e_vanish(座り続ける)
```

- gate（前提）:
  - `s_room_living` 入室: `f_has_key` または 鍵開け成功 または 立花の協力（`requires_any`）。
  - `s_phone_sister`: `item_phone_number` 所持。
  - `s_climax`: `f_night_deep`（s_room_living の選択で成立）。
- ハブ: s_entrance, s_hallway_3f（往復自由）。孤立シーンなし。全シーンに入口あり。

---

## 5. 全フラグ

| flag_id | 意味 | 主な立つ場所 | 参照先 |
|---|---|---|---|
| f_has_key | 合鍵所持＝安全な玄関入室 | s_manager（s_manager_k1） | s_hallway_3f/s_room_living 入室gate |
| f_lock_picked | 鍵開けで入室手段（合鍵なし） | s_hallway_3f（s_hallway_3f_k3） | 入室gate（any条件） |
| f_neighbor_help | 立花協力で入室手段（合鍵なし） | s_neighbor（s_neighbor_k1） | 入室gate（any条件） |
| f_clue_routine | 生活リズム把握 | 複数（§8） | f_clue_closure前提, e_release/e_partial |
| f_clue_promise | 果たされなかった約束把握 | 複数（§8） | f_clue_closure前提, e_release/e_partial |
| f_clue_absence | 不在の証拠把握 | 複数（§8） | 真相補強（ending直接条件ではない） |
| f_clue_closure | 終わらせ方把握 | 複数（前提: routine＋promise） | e_release |
| f_saw_light | 灯り点灯を目撃 | s_room_living（san_check） | s_room_living_c3 前提 |
| f_saw_pawprints | 廊下の足跡を目撃（伏線） | s_hallway_3f | 進行影響なし（伏線のみ） |
| f_cleanup_done | 片付け完了 | s_room_living | e_survive 条件 |
| f_sync_once | 灯りに一度同調 | s_climax（座る選択） | s_sync_check/e_linger 条件 |
| f_night_deep | 夜が深まった | s_room_living（見つめる選択） | s_climax 解放条件 |

- v0.2で「鍵開け成功」→`f_lock_picked`、「立花の協力」→`f_neighbor_help` を正式フラグ化（旧擬似トークン locksmith_success / tachibana_help は廃止）。
- 残る非フラグ条件: 「I-note救済」（closure未フラグでも routine∧promise で見送り可。e_release の requires を `any[flag f_clue_closure, all[f_clue_routine, f_clue_promise]]` として構造化済み）。

---

## 6. 全手掛かり（clue）と対応フラグ

| clue_id | 対応フラグ | 必須 | motif | 概要 |
|---|---|---|---|---|
| clue_routine | f_clue_routine | 必須 | — | 灯り・生活音・支度の同時刻反復 |
| clue_promise | f_clue_promise | 必須 | lost_future | 姉との「みどり橋 十時」の約束（未達） |
| clue_absence | f_clue_absence | 必須 | — | 生活しているのに実体がない証拠 |
| clue_closure | f_clue_closure | 必須 | — | 一日を終わらせる方法（前提: routine＋promise） |

- 依存: clue_closure は clue_routine ∧ clue_promise を前提（両者は各々複数経路で独立取得）。clue_absence は独立。→ **循環参照なし**。

---

## 7. 全選択肢（choice_id 正準レジストリ・新規付番）

| choice_id | scene | 選択肢テキスト | 前提 | 効果/遷移 |
|---|---|---|---|---|
| s_intro_c1 | s_intro | 郵便受けと外観を確かめる | — | → s_entrance |
| s_intro_c2 | s_intro | すぐ管理人を訪ねる | — | → s_manager |
| s_entrance_c1 | s_entrance | 管理人室へ | — | → s_manager |
| s_entrance_c2 | s_entrance | 階段で三階へ | — | → s_hallway_3f |
| s_entrance_c3 | s_entrance | 郵便受けをもう一度調べる | 未取得時 | s_entrance_k1 再判定（別経路案内） |
| s_manager_c1 | s_manager | エントランスへ | — | → s_entrance |
| s_manager_c2 | s_manager | 三階へ | — | → s_hallway_3f |
| s_hallway_3f_c1 | s_hallway_3f | 三〇四号室を訪ねる | — | → s_neighbor |
| s_hallway_3f_c2 | s_hallway_3f | 三〇五号室に入る | any[f_has_key, f_lock_picked, f_neighbor_help]（f_has_key時のみ安全入室） | → s_room_living |
| s_hallway_3f_c3 | s_hallway_3f | 一階へ戻る | — | → s_entrance |
| s_neighbor_c1 | s_neighbor | 廊下へ戻る | — | → s_hallway_3f |
| s_neighbor_c2 | s_neighbor | 姉に電話する | item_phone_number | → s_phone_sister |
| s_room_living_c1 | s_room_living | 台所・浴室を見る | — | → s_room_kitchen |
| s_room_living_c2 | s_room_living | 廊下へ出る | — | → s_hallway_3f |
| s_room_living_c3 | s_room_living | 灯りをじっと見つめる | f_saw_light | sets f_night_deep → s_climax |
| s_room_kitchen_c1 | s_room_kitchen | 居室へ戻る | — | → s_room_living |
| s_phone_sister_c1 | s_phone_sister | 戻る | — | return_to_previous_scene（呼び出し元へ復帰） |
| s_climax_c1 | s_climax | 支度を終える／灯りを消す（見送る） | f_clue_closure（∨ I-note） | → e_release |
| s_climax_c2 | s_climax | そっと立ち去る | f_clue_routine ∨ f_clue_promise | → e_partial |
| s_climax_c3 | s_climax | 片付けだけ済ませ出る | f_cleanup_done | → e_survive |
| s_climax_c4 | s_climax | 怖くなって逃げ出す | — | → e_flee |
| s_climax_c5 | s_climax | 譲られた場所に座ってみる | — | sets f_sync_once → s_sync_check |
| s_sync_check_c1 | s_sync_check | もう一度立ち上がる | 判定失敗後 | 回避再判定・成功→ e_linger |
| s_sync_check_c2 | s_sync_check | このまま座っている | 判定失敗後 | → e_vanish（ロスト） |

- 注: `choice_id` はマニフェスト新規付番（§0）。scenes.md/JSONの選択肢と1:1対応。

---

## 8. 必須手掛かりの取得経路（各2経路以上・詰み防止）

### clue_routine（f_clue_routine）— 4経路
1. s_room_living_k1（spot: 家計簿・カレンダー）
2. s_neighbor_k1（persuade/psychology: 生活音の時刻証言）
3. s_manager_k2（library: 検針記録=夜間だけ電気）
4. s_hallway_3f_k1（listen: 扉越しの生活音）

### clue_promise（f_clue_promise）— 3経路
1. s_room_living_k1（spot: item_techou 最終ページ／断片）
2. s_phone_sister_k1（persuade/psychology: 約束の確証）
3. s_entrance_k1（spot: 未使用の切符・宛名だけの葉書）

### clue_absence（f_clue_absence）— 3経路
1. s_entrance_k1（spot: 郵便受けが満杯にならない）
2. s_room_kitchen_k1（spot: 冷蔵庫の食品が腐らない）
3. s_manager_k2（library: 水道メーター不動＝電気と矛盾）

### clue_closure（f_clue_closure）— 3経路＋救済（前提: routine∧promise）
1. s_room_kitchen_k1（spot＋idea: 止まった薬缶＝中断点）
2. s_phone_sister_k1（psychology: 「終えれば進む子」）
3. s_room_living_k2（idea＋item_techou: 支度の手前で停止）
- 救済: s_climax I-note（判定でなく決断で成立。技能不足でも詰まない）

---

## 9. 全判定（check_id 正準レジストリ・新規付番）

### 技能判定（16）※ type: skill / skill_any / characteristic / action / hazard

| check_id | scene | type・技能/派生 | 目的 | 成功 | 失敗 | growth |
|---|---|---|---|---|---|---|
| s_entrance_k1 | s_entrance | skill: spot | 不在/約束 | f_clue_absence, f_clue_promise(断片) | 印象のみ(別経路) | true |
| s_manager_k1 | s_manager | **skill_any [persuade, fasttalk]** player_select | 合鍵入手(正当理由の説明) | f_has_key | 貸与されず→代替(鍵開け/立花)。単一失敗で永久不能にしない | true |
| s_manager_k2 | s_manager | skill: library | リズム/不在 | f_clue_routine, f_clue_absence | 読み解けず(別経路) | true |
| s_manager_k3 | s_manager | skill: psychology | 噂の裏 | 本心を引き出す | 情報減(遮断せず) | true |
| s_hallway_3f_k1 | s_hallway_3f | skill: listen | リズム | f_clue_routine | 断片(別経路) | true |
| s_hallway_3f_k2 | s_hallway_3f | skill: spot | 伏線 | f_saw_pawprints | 見落とす(影響なし) | true |
| **s_hallway_3f_k3** | s_hallway_3f | **skill: locksmith** | 合鍵なし入室(鍵開け) | **f_lock_picked** | 開かない→立花/合鍵で入室可(詰まない) | true |
| s_neighbor_k1 | s_neighbor | **skill_any [persuade, psychology]** player_select | 情報全般/入室協力 | f_clue_routine, item_phone_number, **f_neighbor_help**, unlock s_phone_sister | 断片(別経路) | true |
| s_neighbor_k2 | s_neighbor | **skill_any [listen, psychology]** player_select | 伏線 | paw_prints補強 | 気のせい扱い | true |
| s_room_living_k1 | s_room_living | skill: spot | 約束/リズム | item_techou, item_notebook_household, f_clue_promise(断片), f_clue_routine | 一方のみ(別経路) | true |
| s_room_living_k2 | s_room_living | **characteristic: idea(派生)** | 終わらせ方 | f_clue_closure（前提時） | 感触のみ | **false**（派生値ロールは成長対象外） |
| s_room_living_k3 | s_room_living | action（無判定） | 生還ルート | f_cleanup_done | — | **false** |
| s_room_kitchen_k1 | s_room_kitchen | skill: spot（要光源） | 不在/終わらせ方 | f_clue_absence, f_clue_closure(前提時) | 見落とす(再挑戦可) | true |
| s_room_kitchen_k3 | s_room_kitchen | skill: first_aid | 負傷手当 | HP+1・wound_minor解除・item_bandage消費 | 手当できず(軽微・非致死・重傷化なし) | true |
| s_phone_sister_k1 | s_phone_sister | **skill_any [persuade, psychology]** player_select | 約束/終わらせ方 | f_clue_promise, f_clue_closure(前提時) | 約束の存在まで | true |
| s_sync_check_k1 | s_sync_check | **skill_or_characteristic: dodge / POW×5** player_select | 踏みとどまる | e_linger | 再警告→再選択 | true（成長はdodgeを振った時のみ。POW×5は対象外） |

- 非判定ハザード: `s_room_kitchen_k2`（懐中電灯なしで暗所前進→**HP-1固定**・`wound_minor`付与・重傷化しない。技能判定でなくフラグ/所持依存イベント。growth対象外）。
- skill_any（4件）: s_manager_k1, s_neighbor_k1, s_neighbor_k2, s_phone_sister_k1。selection_mode=player_select、growth_eligible=true、成長は実際に振った技能のみ。
- OR形式でも派生値を含む s_sync_check_k1 は skill_any でなく skill_or_characteristic（POW×5は成長対象外）。SAN判定は skill_any 対象外。

### SANチェック（4・growth対象外・v0.2で値確定）

| check_id | scene | 契機 | 分類 | 成功 | 失敗 | 備考 |
|---|---|---|---|---|---|---|
| s_hallway_3f_san | s_hallway_3f | 光と足跡 | 小さな異常 | 0 | 1 | 狂気なし |
| s_room_living_san | s_room_living | 無人で点灯 | 明確な超常現象 | 1 | 1D3 | sets f_saw_light |
| s_climax_san | s_climax | 残影を直視 | 自己存在が揺らぐ | 1 | 1D4 | 5以上喪失でpanic |
| **s_sync_check_san** | s_sync_check | 留まる決断の直前 | e_vanish直前の決定的認識 | 1D3 | 1D6 | s_sync_check_c2 選択直前に適用 |

- 通常生還時の合計SAN減少目安: 概ね2〜5（成功時 0+1+1=2、一部失敗で最大 約5）。e_vanish 経路のみ s_sync_check_san が加算（ロスト確定経路）。

---

## 10. 全エンディング

| ending_id | 名称 | 分類 | ロスト | 優先度 | 到達条件（§11 詳細） |
|---|---|---|---|---|---|
| e_release | 見送り | 完全解決 | なし | 1 | routine∧promise∧(closure∨I-note)＋見送る |
| e_partial | 立ち去る | 部分解決 | なし | 2 | routine∨promise を1つ以上＋立ち去る |
| e_survive | 片付けだけ | 生還 | なし | 3 | f_cleanup_done＋深入り前に退去 |
| e_flee | 逃亡 | 逃亡 | なし | 4 | 逃げ出す選択 |
| e_linger | 留まりかけ | 特殊 | なし | 5 | f_sync_once＋回避成功で踏みとどまる |
| e_vanish | 消失 | 消失 | **あり** | 6 | 予告後も座り続ける |

- 競合時は優先度（小さいほど優先）。
- デフォルト受け皿: 条件未達で退去＝e_survive、立ち去り＝e_partial（詰みなし）。

---

## 11. エンディング到達条件（詳細）

- **e_release**: `f_clue_routine` ∧ `f_clue_promise` ∧（`f_clue_closure` または I-note救済）→ s_climax_c1。
- **e_partial**: (`f_clue_routine` ∨ `f_clue_promise`) ∧ closure未達／見送らず → s_climax_c2。
- **e_survive**: `f_cleanup_done` ∧ 現象深入り前（f_night_deep成立前の退去、または s_climax_c3）→ e_survive。
- **e_flee**: 任意時点で「逃げ出す」（実装上は s_climax_c4 に集約。§17 Codex注意）。
- **e_linger**: `f_sync_once` → s_sync_check_k1 成功、または失敗後 s_sync_check_c1 再挑戦成功。
- **e_vanish**: `f_sync_once` → s_sync_check_k1 失敗 → 再警告 → s_sync_check_c2「座り続ける」。

---

## 12. ロスト条件

- **唯一のロスト**: `e_vanish`（消失）。
- 発生経路: s_climax_c5（座る・f_sync_once）→ s_sync_check_k1 失敗 →**再警告の後**→ s_sync_check_c2「このまま座っている」を自発選択。
- 安全設計: 回避の連続失敗だけでは即ロストにしない（必ず再選択を挟む）。本文で十分に予告。初見殺しなし。
- 他の全エンディングは非ロスト（生還）。

---

## 13. 成長対象判定（出目1/100で成長・1シナリオ1技能1回）

- **成長対象（growth:true・14技能判定）**: s_entrance_k1, s_manager_k1, s_manager_k2, s_manager_k3, s_hallway_3f_k1, s_hallway_3f_k2, **s_hallway_3f_k3**, s_neighbor_k1, s_neighbor_k2, s_room_living_k1, s_room_kitchen_k1, s_room_kitchen_k3, s_phone_sister_k1, s_sync_check_k1（dodgeを振った場合のみ）
- **成長対象外（growth:false）**: **s_room_living_k2（idea＝派生値ロール）**, s_room_living_k3（片付け・無判定行動）
- **成長対象外（判定でない）**: s_room_kitchen_k2（ハザード）, SANチェック4種
- v0.2の変更: idea判定(s_room_living_k2)を派生値ロールとして growth:false に是正（canonical「skill判定のみ成長」に整合）。s_hallway_3f_k3(locksmith) を成長対象に追加。s_sync_check_k1 はdodgeを振った時のみ成長（POW×5は対象外）。
- ルール: 出目1（クリティカル）または100を出した技能のみ、終了時に1D10上昇。同一技能はシナリオ内1回まで。詳細は [[../../00_共通仕様/ゲームルール.md]] §3。

---

## 14. 永続化する結果（境界／プレイヤーアカウント側）

探索者ロスト時も残る（[[../../00_共通仕様/世界観.md]] §2）:

- **踏破記録**: SCN_001 到達（到達したending_id）。
- **発見エンディング**: 到達した e_* を記録（未発見の名称・条件はUIで隠せる）。
- **称号**: e_release→「灯を消す者」／ e_linger→「名残」。他は称号なし（またはe_partial「立会人」候補・未確定）。
- **怪異図鑑**: 「留（とどまり）」を状態別に登録 — 見送った(e_release)／未了(e_partial)／触れた(e_linger)／なった(e_vanish)／未登録(e_survive,e_flee)。
- **歴代探索者の記録**: 当該探索者の顛末（生還／消失など）。
- **ノクス関係性**: 本シナリオでは原則変動なし（§15。好感度加点は原則メタプロット側）。

探索者に紐づく（境界に残らず、ロスト時に失われる）追加結果:
- **e_linger 後遺**: 永続状態 `echo_of_empty_room`（「空室の残響」）。数値ペナルティなし。探索者に紐づき、探索者ロストで失われる。後続シナリオ（夜・空室・無人の住居）で条件参照可能。

探索者ロストで**失われる**（境界に残らない）: 能力値・技能・アイテム（item_*全て）・負傷・狂気・成長・`echo_of_empty_room`。

---

## 15. ノクス伏線（薄・2個）

| motif_id | 配置 | 濃度 | 真相非開示 |
|---|---|---|---|
| paw_prints | s_hallway_3f（濡れた小さな足跡・扉前で消える）／s_neighbor（証言）／e_linger（余韻） | 薄 | ノクスの正体に触れない |
| lost_future | clue_promise「みどり橋 十時」（果たされなかった約束） | 薄 | ヨグ＝ソトースに触れない |

- 個別シナリオでノクス／ヨグ＝ソトース／回収構造を直接説明しない（[[../../04_共通データ/ノクス伏線管理.md]] 準拠）。

---

## 16. ファイル間整合の最終確認結果

| 照合対象 | 結果 |
|---|---|
| flag（MD表 vs JSON flags） | 一致（10個） |
| scene（MD見出し vs JSON scenes） | 一致（10個） |
| clue（clues.md vs JSON clues・経路含む） | 一致（4個・経路数一致） |
| item（items.md vs JSON items） | 一致（6個） |
| ending（endings.md vs JSON endings・優先度/分類/ロスト） | 一致（6個） |
| npc / location | 一致（4 / 5） |
| 選択肢（scenes.md vs JSON choices） | s_entrance 第3選択肢の欠落を修正済み（§0）。修正後は一致 |
| ID重複 | 名前空間内・跨ぎともに重複なし |
| JSON構文 | 検証OK |
| clue_id ↔ f_clue_* 対応 | 1:1で整合 |

- 残る「設計上の含み」（矛盾ではないが実装判断を要する）は §17 へ。

---

## 17. Codexへ伝える注意事項

> **v0.2対応状況**: 1(埋め込み済)/2(voluntary_exit=deferred)/3(f_lock_picked・f_neighbor_help へフラグ化、I-noteは構造化)/4(e_release requires を条件tree化)/5(return_to_previous_scene化)/6(skill_any片方成功)/7(SAN非成長維持)/8(SAN・軽傷・後遺=確定)/9(切り捨て維持)/10(反映後に再凍結)。詳細は §19。

1. ~~choice_id / check_id は本マニフェストが正準・未埋め込み~~ → **v0.2でscenario.jsonへ正式埋め込み済み**。マニフェスト付番を使用し勝手に振り直さない。
2. **e_flee / e_survive の到達導線**: 現状シーングラフでは s_climax の選択肢に集約されている。「任意時点で逃走／夜半前に退去」を実現するには、ハブ（s_entrance/s_hallway_3f 等）に汎用の「建物を出る」導線が要る。**新IDの追加が必要なら凍結解除＝スキーマ修正要求として出すこと**（本統合作業では追加しない）。
3. **非フラグ条件の実装**: 「鍵開け成功(locksmith_success)」「立花の協力(tachibana_help)」「I-note救済」はフラグ化されていない。判定結果／分岐フラグとして実装するか、フラグを新設するかは要決定（新設ならスキーマ修正要求）。
4. **e_release の requires 表記**: JSONは便宜上 `f_clue_closure_or_inote` という擬似トークンを使用。実装では「f_clue_closure が真、または(routine∧promise)が真」と展開すること。
5. **s_phone_sister の "prev" 復帰**: 呼び出し元（s_neighbor / s_room_living）へ戻る。呼び出し元スタックの保持が必要。
6. **多技能OR判定**（例 persuade/psychology, dodge/POW×5）: どちらか片方の成功で成功扱い。成長は実際に振った技能に付与。
7. **SANチェックは成長対象外**（技能判定ではない）。growthフラグはSANに付けない。
8. **数値の未確定**（open_questions）: SAN減少・軽傷ダメージの最終値、e_linger後遺の持ち越し、合鍵入手の無判定範囲。ゲームルールの暫定値（[[../../00_共通仕様/ゲームルール.md]]）を初期値として実装し、確定はプレイテスト後。
9. **スペシャル境界は「技能値÷5・切り捨て」**（既存game実装に合わせ済み）。
10. **凍結**: 本作業完了後、SCN_001は凍結。構造・ID・本文の変更はCodexからのスキーマ修正要求を受けてのみ実施する。

---

## 18. SCN_002以降へ流用する制作ルール（本作で確立）

1. **ID名前空間**: s_/e_/f_/clue_/item_/npc_/loc_ のプレフィックス制。choice_idは `<scene>_c<n>`、check_idは技能 `<scene>_k<n>`／SAN `<scene>_san`。
2. **正本はMarkdown、JSONは写像**。完成時にJSON構文検証＋MD/JSON照合を必須化。
3. **必須手掛かりは2経路以上**、うち種類（探索/会話/書類/別ルート）を分散。closure系は判定に加え「決断で成立する救済(I-note)」を用意。
4. **循環参照禁止**、依存は一方向（synthesis系フラグは前提フラグに依存するが逆は不可）。
5. **失敗＝停止にしない**（劣化情報・時間・状態・別ルートへ変換）。
6. **ロストは予告後の自発選択のみ**（入門〜標準）。回避連続失敗だけで即ロストにしない。
7. **SANチェックは文脈必須・growth対象外**。減少は難易度指針の範囲。
8. **成長対象は技能判定のみ**。無判定行動・SANは growth:false／対象外を明記。
9. **メタ伏線は1〜2個・薄**。ノクス/ヨグ＝ソトースの真相を個別シナリオで説明しない。伏線台帳へ登録。
10. **完成フォルダは13ファイル構成＋本マニフェスト**。統合前に integration_manifest.md を生成し、全ID一覧・遷移・条件をCodexへ引き渡す。
11. **原典要素を使う回は出典登録必須**（怪異出典管理）。SCN_001は原典固有名ゼロ。

---

## 19. v0.2 変更ログ（Codex統合の確定事項のみ）

> 本文・構造・既存ID（scene/ending/既存flag/clue/item）・真相・分岐・エンディング内容は不変。
> 確定した未確定事項と、対応するCodex変更要求（SCN-REQ）を明記。

| # | 内容 | 対応要求 | 変更ファイル | 理由 |
|---|---|---|---|---|
| 1 | SANチェック値を確定（`s_hallway_3f_san` 0/1、`s_room_living_san` 1/1D3、`s_climax_san` 1/1D4、新規 `s_sync_check_san` 1D3/1D6） | SCN-REQ-001 | scenario.json, scenes.md, manifest | 入門の通常生還時合計2〜5に整合。e_vanish直前の決定的認識を基準通り追加 |
| 2 | 台所の軽傷を **HP-1固定**（非ランダム・非重傷化）。first_aidでHP+1・`wound_minor`解除・`item_bandage`消費 | SCN-REQ-002 | scenario.json, scenes.md, items.md | 数値effectを機械可読化。本文（出血→手当）と非矛盾 |
| 3 | e_linger後遺を確定: **SAN-1D3** ＋ 永続状態 **`echo_of_empty_room`（空室の残響）**・数値ペナルティなし・探索者紐付き・ロストで消失・後続参照可 | SCN-REQ-003 | scenario.json, endings.md, flavor_texts.md, 状態異常候補.md, manifest | mania仮置きを正式後遺へ確定 |
| 4 | 合鍵を正式化。`s_manager_k1` を **skill_any[persuade,fasttalk]**、失敗非終端、代替入室を `f_lock_picked`/`f_neighbor_help` へフラグ化。合鍵時のみ安全入室 | SCN-REQ-004 | scenario.json, scenes.md, items.md, manifest | 未定義トークン(locksmith_success/tachibana_help)を廃し機械可読条件へ。既存分岐(3経路入室)は不変 |
| 5 | 任意退去(allow_voluntary_exit/exit_ending_id)は **deferred**。既存エンディング構造を維持 | SCN-REQ-005 | scenario.json(voluntary_exit), manifest | canonical schemaに正式フィールド未定義。独自表現を増やさない方針 |
| 6 | `item_phone_number` の手帳経路を確定（`item_techou` 入手時に自動取得。`s_neighbor_k1` とのOR2経路） | SCN-REQ-006 | scenario.json, items.md | 手帳からの取得interactionを定義（詰み防止の2経路維持） |
| 7 | choice_id(24)/check_id(21) を **JSONへ正式埋め込み**。Markdown対応表は本manifest §7/§9 | ID埋め込み | scenario.json, scenes.md(表), manifest | 既存scene/ending/flag/clue/item IDは不変。ID重複なし |
| 8 | OR技能判定を **skill_any/selection_mode:player_select/growth=使用技能のみ** で正式化（4件）。SANは対象外 | OR技能判定 | scenario.json, scenes.md, manifest | 混在型 `s_sync_check_k1`(dodge/POW×5)は skill_or_characteristic とし派生値は非成長 |
| 9 | `s_phone_sister_c1` を **return_to_previous_scene** 化（`"prev"`文字列依存を除去） | 前画面復帰 | scenario.json, scenes.md, manifest | 履歴巻き戻し・効果取消ではない旨を明記 |
| 10 | idea判定(`s_room_living_k2`)を **growth:false** に是正（派生値ロールは非成長） | 統合整合 | scenario.json, scenes.md, manifest | canonical「skill判定のみ成長」に整合 |
| 11 | schema_version を `0.2-draft` へ、`source_schema_version:0.1-draft` 併記 | 後方互換 | scenario.json | 新effect(damage_hp等)追加のためsource版を更新 |

### 新規追加ID（v0.2）
- flag: `f_lock_picked`, `f_neighbor_help`（既存の入室分岐を正式化。既存フラグは不変）
- check: `s_hallway_3f_k3`（locksmith→f_lock_picked）, `s_sync_check_san`（SAN）
- status: `echo_of_empty_room`（e_linger後遺）

### 変更していないもの（保証）
- 本文（scenes.md/endings.md の `>` 引用ブロック）・真相(truth.md)・主要分岐・6エンディングの到達条件の意味・既存ID。
- 本文変更対象外ファイル7件のSHA-256を維持（§20）。

---

## 20. v0.2 検証結果（2026-07-27）

- **JSON構文**: OK（`python json.load`）。
- **ID重複検査**: 名前空間内・跨ぎとも重複なし。scene10 / ending6 / flag12 / clue4 / item6 / npc4 / loc5 / choice24 / check21。
- **参照先検査**（自動スクリプト）: choice.to/on_success/reroll/recheck、enabled_conditions(flag/has_item)、sets、clue.paths(scene/check)、clue.requires、ending.requires/via_choice、lost=e_vanishのみ — **全て実在IDを参照。エラー0**。
- **必須手掛かりの複数経路**: clue_routine 4 / clue_promise 3 / clue_absence 3 / clue_closure 3（＋I-note救済）＝全て2経路以上を維持。
- **6エンディング条件維持**: e_release/e_partial/e_survive/e_flee/e_linger/e_vanish の分類・ロスト・優先度・到達条件の意味は不変（requiresを条件tree化したのみ）。
- **MD/JSON主要項目照合**: flag(12)/scene(10)/clue(4)/item(6)/ending(6)/npc(4)/loc(5)/choice(24)/check(21) 一致。SAN値・軽傷HP・後遺・合鍵条件が scenes.md/items.md/endings.md とJSONで一致。
- **成長対象**: growth true 14技能 / false 3（idea, 片付け, ハザード）/ SAN4は対象外。「実際に振った技能のみ」を明記。
- **本文SHA-256維持（変更対象外7ファイル）**: characters.md `0bc6b8…` / clues.md `e76448…` / locations.md `2dc336…` / overview.md `de8333…` / README.md `4610894…` / source_notes.md `e8822c…` / truth.md `c09b82…` ＝ いずれもv0.2改訂前後で不変を確認。
- **意図的変更ファイル**: scenario.json / scenes.md（データ表のみ・本文引用は不変）/ items.md / endings.md（e_linger事後処理）/ flavor_texts.md（後遺追加）/ integration_manifest.md / validation.md / 04_共通データ/状態異常候補.md。

**総合**: v0.2 は Codex統合で必要になった確定事項のみを反映。詰み・初見殺し・真相非開示・複数経路・6エンディングを維持。反映後に SCN_001 を再凍結。

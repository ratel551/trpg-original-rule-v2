# overview — SCN_003 凪の鐘（なぎのかね）

> **v1.0 更新（戦闘クライマックス追加）**: 本 overview は調査中核の初期設計。完成版では終盤に **任意の戦闘クライマックス**（渡り損ねたもの＝不完全な顕現との対峙）を追加した。
> 最新の確定数値・全ID・遷移は [[integration_manifest.md]] を正とする（シーン17／エンディング10／判定27／アイテム9／永続1＋一時1）。
> 戦闘設計は [[戦闘・敵設計.md]]、異常原理の明文化は [[GM向け真相・時系列.md]] §1、分岐は [[分岐・エンディング設計.md]]。以下は初期設計の記録として保持する。

## 基本情報

| 項目 | 値 |
|---|---|
| scenario_id | SCN_003 |
| 正式タイトル | 凪の鐘 |
| title_kana | なぎのかね |
| scenario_version | v1.1（v1.0の分岐仕様を維持し、NPC会話を増補） |
| schema_version | 1.0（canonical） |
| development_only | false |
| 舞台 | 現代日本。架空の小規模漁村「潮伏（しおぶせ）」と港・防波堤・沖。晩夏、台風接近前。午後〜夜 |
| 想定時間 | 120〜180分（estimated_minutes 150 / min120 / max180） |
| 難易度 | 標準（2〜3／5） danger_level ★★★☆☆ |
| ロスト危険度 | 3／5（e_into_calm のみ・多重警告後の自発選択） |
| 神格本人 | 登場なし。神話生物必須なし（別時間層の影を正体不明の小型異形として限定描写） |
| 神話技能 | 目撃のみでは上昇0。特殊条件で +1 候補（§神話要素） |

## 概要（探索者に見える表面）

依頼は、潮伏港に **無傷で漂着した無人漁船「凪丸（なぎまる）」** の調査。乗員は行方不明。船内には濡れていない鐘の音の記録、停止した時計、欠落した航海日誌が残る。だが沖からは断片的な無線で「港が見えるのに着けない」という乗員の声が届く。村周辺だけ数日、異常な凪が続き、夜には沖から——数十年前に撤去されたはずの——鐘の音を聞いたという証言がある。一部の村人は、行方不明者が最初からいなかったように振る舞う。

## 真相（→ [[truth.md]]）

海底の人間以前の構造（共鳴礁）が、音を媒介に現在と別の時間層を重ねる。喪失した父を取り戻そうと沈んだ鐘の一部を叩いた若者・湊が部分起動させ、船だけが先に戻り乗員は別時間に取り残された。鐘を正しい周期で鳴らせば乗員を戻せるが、別の何かを招く危険がある。ヨグ＝ソトース／門は本文で名指ししない。

## 恐怖の中心（安易な「海＝深きもの」にしない）

音が失われた海／波のない凪／鳴っていないはずの鐘／海へ出た者と陸に残った者の記憶の食い違い／聞こえない音に合わせて動く村人／海に奪われた時間／人ではなく船だけが戻った違和感／鐘を鳴らすことが救済か呼びかけか判別できない状況。

---

## ID レジストリ（全ID先付番・凍結対象）

### scenes（14）
s_intro / s_ship / s_harbor / s_miwa_house / s_hall / s_belfry / s_lighthouse / s_cave / s_breakwater / s_prepare / s_bell_platform / s_ring_bell / s_break_plate / s_into_calm

### locations（9）
loc_ship(s_ship) / loc_harbor(s_intro,s_harbor,s_prepare) / loc_miwa_house(s_miwa_house) / loc_hall(s_hall) / loc_belfry(s_belfry) / loc_lighthouse(s_lighthouse) / loc_cave(s_cave) / loc_breakwater(s_breakwater) / loc_offing(s_bell_platform,s_ring_bell,s_break_plate,s_into_calm)

### npcs（5）
npc_makihara（牧原イト・引退鐘守）/ npc_miwa（三輪海斗・弟）/ npc_katase（片瀬澄・漁協）/ npc_kuze（久世遥・記者）/ npc_minato（三輪湊・沖に取り残された兄・無線のみ）

### items（8）
item_flashlight（開始）/ item_bandage（開始）/ item_recorder（録音機）/ item_logbook（航海日誌）/ item_bell_score（打鐘手順の写し）/ item_resonance_plate（共鳴板）/ item_tide_table（潮汐表）/ item_radio（携帯無線）

### clues（6・必須）
clue_stopped_clocks（f_clue_clocks）/ clue_silent_recording（f_clue_recording）/ clue_logbook_gap（f_clue_logbook）/ clue_bell_design（f_clue_bell）/ clue_reef_structure（f_clue_reef）/ clue_time_layers（f_clue_layers）

### statuses（1）
heard_the_still_bell（「凪の鐘を聞いた者」・persistent/investigator・numeric_penalty:false）

### endings（8）
e_return（完全解決・乗員帰還）/ e_still_bell（特殊・後遺を伴う生還）/ e_seal（部分解決・現象封鎖／乗員犠牲）/ e_evacuate（生還・退去避難）/ e_sacrifice（特殊・湊の犠牲による救済）/ e_widen（失敗・接続拡大）/ e_profit（利益／願望優先）/ e_into_calm（ロスト・消失）

### flags（主要）
- 手掛かり: f_clue_clocks / f_clue_recording / f_clue_logbook / f_clue_bell / f_clue_reef / f_clue_layers
- 進行: f_has_radio / f_contact_minato / f_makihara_helps / f_katase_evac / f_kaito_consent / f_mythos_understood / f_ready_finale
- 打鐘手順: f_bell_step（数値 0→3） / f_bell_wrong
- 警告: f_warn1 / f_warn2
- 凪（潮）: f_calm（数値・increment_flag・0→5・UI表示用）
- Nox一回性ガード: f_nox_voice / f_nox_will / f_nox_sold / f_nox_widen

### checks（22 = 判定17 ＋ SAN5）
- s_ship_k1, s_ship_k2 / s_harbor_k1 / s_miwa_house_k1, s_miwa_house_k2 / s_hall_k1, s_hall_k2 / s_belfry_k1, s_belfry_k2 / s_lighthouse_k1, s_lighthouse_k2 / s_cave_k1 / s_breakwater_k1, s_breakwater_k2 / s_prepare_k1 / s_ring_bell_k1 / s_break_plate_k1
- SAN: s_ship_san / s_cave_san / s_breakwater_san / s_bell_platform_san / s_into_calm_san

---

## 時間・潮システム（→ [[time_tide.md]]）

- `elapsed_time`（advance_time）を主時計とする。主要な調査・移動で加算（昼→夕→夜）。
- `f_calm`（increment_flag・0〜5）を凪の深さとしてUIへ提示。凪が深まる観測・沖アクションで加算。
- 終盤（沖の鐘操作 s_bell_platform）は「夜（elapsed_time 到達）かつ準備完了」で解放。時間不足でも避難・退去エンディングへ到達可能。
- 不可視の即死タイマーにしない。凪・高潮は警告付きで進み、生還ルートは常に残す。

## 規模（目安と実数）

シーン14／エンディング8／NPC5／ロケ9／必須手掛かり6（各2〜3経路）／SANチェック5／判定17／アイテム8／永続状態1。任意の時間制限イベント＝高潮までの段階1系統。戦闘は必須にしない。

## メタプロット・伏線（薄・1〜2）

`ended_story`（帰り鐘の旋律で欠けた最後の一打）＋ `threshold`（重なる海の境界）。ノクスは「終わった海」を回収する者として複数時間層の鐘を聞き分ける。真相は本文で明かさない。

## 原典・権利（→ [[source_notes.md]]）

固有神格・固有種族を使用しない独自怪異。既存作（『インスマスの影』等）の血統・種族・海底都市・因習村・生贄・全村共犯を禁止要素として排除。訳文転載なし。

## 差別化

SCN_001（集合住宅・不在）/ SCN_002（洋館・記録と家系）に対し、屋外の港・海・気象・救難、現在交信できる遭難者、共同体の避難、時間層の記憶食い違いを中心にする。

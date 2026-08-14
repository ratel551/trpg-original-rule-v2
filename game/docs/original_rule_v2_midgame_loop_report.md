# Original Rule v2 中期ゲームループ実装報告

実施日: 2026-08-14  
対象: Checkpoint M〜S  
状態: 実装・自動回帰・Windows development版確認完了。commit未実施。canonical schema v2は未凍結。

## Checkpoint M〜S

- M: 頁1枚を消費してノクスの魔導書から記録を開く正式UIを接続した。演出は約2.07秒、スキップ可能。古書の開閉、頁線、円環、光粒子をGodot描画で構成した。
- N: `data/scenarios_v2/SCN_002.json` に「蒐集家の家」を意味的に再設計した。13 scene、7 ending、5 mandatory clue、13 check。v1は上書きしていない。
- O: draw poolはSCN_002（R）のみ。SCN_001は初期解放、SCN_002はdraw解放。DEV_TEST_V2は除外される。
- P: シナリオ一覧へ解放、未解放、発見可能、最終シナリオ、希少度、危険度、推奨傾向、全体クリア、探索者挑戦済みを表示する。
- Q: SCN_002 v2は選択、`skill_any`、侵食、生命力、状態、成長、Nox affinity、save/resume、ロスト、帰還を実装し、全7 endingを固定RNGで到達確認した。
- R: 遺物1枠、獲得、装備、解除、保存、成功率modifier pipelineを実装した。実機で見つけた装備永続化バグも修正しdisk roundtripテストを追加した。
- S: Windows development版で頁→draw→SCN_002解放→一覧→出発→遺物表示→装備→終了→再読込をマウス操作で確認した。

## SCN_002 v2

主題は「蒐集・記録・失われたもの」。遺品整理を依頼された高峰邸で、部屋数、家族の人数、目録番号が一致しない。未選択の人生を保存する目録室と、それに取り込まれた高峰澪を巡って、復元・封印・救助・利益・管理・逃走・ロストへ分岐する。

### Ending

| ID | 名称 | 種別 | 成長点 | 頁片 | 遺物 |
|---|---|---:|---:|---:|---|
| end_release | 五人目の帰還 | 生還 | 5 | 6 | 欠番の索引片 |
| end_seal | 閉じた目録室 | 生還 | 4 | 4 | 欠番の索引片 |
| end_escape | 門外の不在着信 | 生還 | 2 | 2 | — |
| end_rescue | 一人を空席にしない | 生還 | 4 | 4 | 欠番の索引片 |
| end_profit | 持ち帰った分類 | 生還 | 3 | 5 | — |
| end_curator | 欠番の管理者 | 生還 | 5 | 5 | 欠番の索引片 |
| end_cataloged | 百二十八番 | ロスト | 0 | 1 | — |

## Scenario draw

- 呼称は「記録を開く」。ゲームUIで「ガチャ」は使用しない。
- 実行条件はpages >= 1。serviceだけが抽選を決め、UIは乱数を持たない。
- 結果に希少度、危険度、推奨傾向、主な報酬を併記し、希少度を面白さの序列に見せない。
- 重複は「既知の記録だった。頁は崩れ、頁片へ戻る」と表示する。Rの現在補償値は頁片3で、config driven。
- 開発補助はdebug buildかつ `--midgame-review` 指定時だけ表示する。release buildと通常起動では使用不能・非表示。

## 遺物

`relic_missing_index` / 欠番の索引片 / R。調査・鑑定の成功率へ+5%。探索者に `id`, `display_name`, `description`, `rarity`, `effect`, `source_scenario`, `acquired_at` を保存し、装備は1枠。成功率詳細には「遺物（欠番の索引片） +5%」としてruntime由来で表示される。

## Windows手動テスト

確認済み:

1. タイトルから新規ゲームへマウス遷移
2. 探索者作成の基本情報・職業選択を実機確認。おすすめ配分そのものはUI専用テストと生成ハーネスで確認
3. SCN_001の報酬4片相当と許可されたdevelopment補助6片を正式economyへ通し、10片→頁1を確認
4. 頁1→記録を開く→頁0、魔導書演出、SCN_002解放を確認
5. 一覧へSCN_001/002、状態・危険度・推奨傾向を表示
6. SCN_002へ出発し、実画面でskill_any候補と成功率を確認
7. 正規runtime固定経路でend_release、成長5、頁片6、欠番の索引片を保存
8. Windows UIで遺物を装備
9. 終了後のsave JSONに `relic_missing_index` が残ることを確認

SCN_001/002の全経路・全endingはruntimeテストで具体到達させ、Windowsでは中期ループの入力・表示・保存境界を重点確認した。

## 5段階評価

| 項目 | 評価 | 所見 |
|---|---:|---|
| SCN_001後に次を遊びたくなるか | 4 | 頁片が次の目的を明示する。1回のSCN_001だけでは頁が完成しない点は長期pool前提で再調整余地あり。 |
| 頁を完成させた時の嬉しさ | 4 | 10片の収束と頁表示が分かりやすい。専用SE/頁復元アニメをさらに強くできる。 |
| scenario drawの期待感 | 4 | 2秒の静かな魔導書演出は世界観に合う。現在候補が1本なので抽選の驚きは限定的。 |
| SCN_002を引いた時の嬉しさ | 4 | タイトル、R、危険度、傾向、報酬が同時に出て価値が理解しやすい。 |
| SCN_002へ出発したくなるか | 4 | 一覧の概要と推奨傾向が準備の意味を作る。固有報酬の事前シルエットがあるとさらに良い。 |
| relic獲得の嬉しさ | 4 | ending後の固有名と恒久+5%が明確。獲得専用演出は今後必要。 |
| 探索者が強くなった実感 | 4 | 成功率の根拠に+5%が見えるため実感できる。次シナリオでの体感確認はpool拡張後。 |
| Noxの魔導書が中心装置として成立するか | 4 | 頁経済、解放、一覧を接続する中心になった。Noxの短い反応台詞をdraw前後へ加える余地がある。 |

平均4.0/5。「次も遊びたい」は3未満ではない。ただし、候補数1による期待感の上限と、遺物獲得専用演出不足を先に認識した上でSCN_003へ進むべきである。

## QA

- Godot: 25 suite、4,870 assertions、失敗0
- Python v2 importer: 13 assertions、失敗0
- Checkpoint専用: draw 43、midgame/identity 16、SCN_002 121、relic 19
- v1 SHA-256維持:
  - schema: `01A77EC749C817D2BC0D4089158DC1128D8B6B4E73572B17EBF280349F5900FD`
  - SCN_001: `146EB4D5A67D8DD744CE9EA38D7AA33E0109BE95AE1F4D3B8443EB58C17C474C`
  - SCN_002: `71CEFBDD026A95325D05F30A3C80EAF3246F9EC3CF7BC8B9B68070F56F7CA6BD`
  - SCN_003: `975822D25EDB6254ABB6981554D6C9B712A50AB6817462B0BE399FF39A2AA86F`

## 成果物

- Windows development build: `builds/TRPG_OriginalRuleV2_Midgame_Development.exe`
- Screenshots: `docs/screenshots/original_rule_v2_midgame/`
- canonical schema v1、SCN_001〜003 v1は未変更。v2 schemaはdraftのまま。commitなし。

## 残課題と判断

- draw前後のNox反応台詞と専用SEを追加すると中心装置としての感情的な強度が増す。
- 遺物獲得専用の短い演出、次判定での+5%初回強調が欲しい。
- 正式poolが1本のため重複・希少度分布の面白さはまだ長期評価できない。
- 同じ探索者の同一scenario再挑戦禁止は実装済み。新探索者なら再挑戦可能。v1/v2 identityは独立。

結論: SCN_003 v2化へ進んでよい。中期ループの核は成立しており平均4.0/5。ただしSCN_003着手時に、魔導書のNox反応と遺物初回強調を並行するのが望ましい。

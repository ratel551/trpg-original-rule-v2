# clues — SCN_002 蒐集家の家

> 必須手掛かり5個。各2経路以上。各判定の失敗も、劣化情報と時間・SAN・HPなどの代償へ変換されるため、単一失敗で失われない。

## 依存関係

```text
clue_catalog_gap ─────┐
clue_family_mismatch ─┼→ clue_release_method → e_release
clue_room_rule ───────┤
clue_classification_key┘
```

手掛かりの取得自体に循環依存はない。完全解決時だけ五つを統合する。

## clue_catalog_gap 欠番の目録

- 意味: 札は127枚だが収蔵印は128番まであり、最後の一点が可変の空欄。
- フラグ: `f_clue_catalog_gap`
- 経路A: `s_foyer_k1` — 目星または鍵開けで目録箱・錠を調べる。
- 経路B: `s_west_archive_k1` — 図書館または目星で四番欠番と索引を照合する。
- 経路C: `s_index_room_k2` — 最終記録の参照番号から再構成する。
- 失敗変換: 瀬野の数え直し、散乱した札、時間+10〜20、棚崩れHP-1。

## clue_family_mismatch 家族人数の不一致

- 意味: 高峰家は記録上三〜四人だが、古い肖像・録音・食器は五人を保持する。
- フラグ: `f_clue_family_mismatch`
- 経路A: `s_gallery_k1` — 目星または心理学で肖像の減少順を読む。
- 経路B: `s_dining_k1` — 聞き耳または心理学で第五の呼名「澪」を得る。
- 経路C: `s_index_room_k2` — 最終記録の家族参照から再構成する。
- 失敗変換: 額裏メモや録音書き起こしで劣化取得、時間+10、SAN-1。

## clue_room_rule 選択と増室の規則

- 意味: 重大な選択を観察するたび、選ばれなかった側が一室として固定される。
- フラグ: `f_clue_room_rule`
- 経路A: `s_gallery_k2` — 額裏の年記と増築年を図書館で照合。
- 経路B: `s_impossible_corridor_k1` — IDEAで扉の増加を構造化。
- 経路C: `s_impossible_corridor_k2` — 聞き耳または目星で反復しない道を追う。
- 経路D: `s_index_room_k2` — 最終記録の増室参照から再構成する。
- 失敗変換: 施工票、番号付け、壁印で取得。時間+10〜20またはSAN-1。

## clue_classification_key 人物優先の分類規則

- 意味: 人物は出来事・品物より上位。人物名を戻すと下位の記録関係を反転できる。
- フラグ: `f_clue_classification_key`
- 経路A: `s_study_k1` — 図書館で蒐集日誌を読む。
- 経路B: `s_study_k2` — 心理学または目星で宗一郎の分類癖を読む。
- 経路C: `s_west_archive_k1` — 棚札と分類規則を照合。
- 経路D: `s_index_room_k1` — 図書館で可変人物索引を読む。
- 経路E: `s_index_room_k2` — 最終記録の人物参照から再構成する。
- 失敗変換: 索引転記、瀬野との分担、全頁撮影。時間、HP、SANの代償。

## clue_release_method 館を閉じる手順

- 意味: 澪の人物名を戻し、百二十八番の空欄を敷居の外へ運ぶ。
- フラグ: `f_clue_release_method`
- 経路A: `s_dining_k2` — IDEAで空席と最後の皿を関連づける。
- 経路B: `s_index_room_k2` — 説得または言いくるめで館の分類語から終了文を作る。
- 失敗変換: 録音末尾や定型句を時間をかけて再構成。時間+10〜15またはSAN-1。

## 詰み防止

- 全手掛かり2〜4経路。
- 手掛かりゼロでも `e_escape` で生還。
- `clue_room_rule` と `clue_classification_key` だけで `e_seal`。
- 瀬野救出後は完全解決せず `e_rescue`。
- 技能不足、判定失敗、任意追跡不参加のいずれも終盤到達を妨げない。

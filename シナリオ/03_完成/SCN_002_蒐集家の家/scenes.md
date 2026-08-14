# scenes — SCN_002 蒐集家の家（正本）

> 本文・choice_id・check_id・条件・効果・遷移の正本。`scenario.json` はcanonical schema 1.0の写像。判定結果は五段階。技能判定だけが成長対象で、`skill_any` と `skill_or_characteristic` は実際に選んだ技能だけを成長候補にする。

## s_intro 導入

> 遺品整理会社の助手・瀬野梓と、郊外の高峰邸を訪れた。依頼は収蔵品の目録作成。相続人の久世は電話で「家族の物だけは捨てないで」と繰り返す。門柱の表札は四人分の跡があるのに、残る名は三つ。玄関が閉じる前から、食堂では五人分の食器が触れ合っていた。

| choice_id | ラベル | 結果 |
|---|---|---|
| s_intro_c1 | 玄関ホールへ入る | 時間+5、`s_foyer` |

## s_foyer 八角形の玄関ホール

> 玄関ホールは八角形だ。瀬野が平面図を広げる。紙では四角い。傘立て脇の目録箱には札が百二十七枚あり、収蔵印は百二十八番まで押されている。正面階段の家族写真には、両親と二人の子。その端に、切り取られた肩だけが残る。

| ID | 内容 | 成功 | 失敗変換 |
|---|---|---|---|
| s_foyer_k1 | skill_any［目星, 鍵開け］ | 欠番 `clue_catalog_gap` | 瀬野の再計数、時間+10〜15で同手掛かり |
| s_foyer_k2 | IDEA | 図面と空間の不一致 | 違和感または時間+5。成長対象外 |

| choice_id | ラベル | 結果 |
|---|---|---|
| action_s_foyer_k1 | 目録箱と玄関錠を調べる | s_foyer_k1 |
| action_s_foyer_k2 | 平面図と実際の角を比べる | s_foyer_k2 |
| s_foyer_c1 | 肖像画廊へ | s_gallery |
| s_foyer_c2 | 書斎へ | s_study |
| s_foyer_c3 | 食堂へ | s_dining |
| s_foyer_c4 | 瀬野の呼ぶ客間へ | s_guestroom |
| s_foyer_c5 | 今すぐ館を出る | e_escape |

canonical任意退去: `allow_voluntary_exit:true`、`exit_ending_id:e_escape`、ラベル「調査を切り上げて館を出る」。

## s_gallery 肖像画廊

> 年代順の肖像が十二枚並ぶ。古い絵では五人家族、次は四人、その次は三人。消えた人物の位置だけ、背景の椅子や窓枠が不自然につながる。最後の写真では、瀬野が立つ場所に見知らぬ少女が写り、瞬きをすると少女の輪郭が薄くなった。

- 入場SAN `s_gallery_san`: 0/1。人物を記憶できない前提のずれ。
- `s_gallery_k1`: skill_any［目星, 心理学］。`clue_family_mismatch`。失敗は時間+10、fumbleはSAN-1で同手掛かり。
- `s_gallery_k2`: 図書館。`clue_room_rule`。失敗は施工票と時間+10〜15で同手掛かり。

| choice_id | ラベル | 条件・結果 |
|---|---|---|
| action_s_gallery_k1 | 肖像の人数と修正跡を調べる | s_gallery_k1 |
| action_s_gallery_k2 | 額裏の年記を照合する | s_gallery_k2 |
| s_gallery_c1 | 消された少女「澪」の名を調査記録へ書き戻す | 未実行時のみ。`f_mio_restored`、Nox+1。理由: 家の分類より消された個人の記録を優先 |
| s_gallery_c2 | 増えた廊下を追う | s_impossible_corridor |
| s_gallery_c3 | 玄関ホールへ戻る | s_foyer |

## s_study 宗一郎の書斎

> 書斎の机には、高峰宗一郎の蒐集日誌と家系図が重なっている。日誌は品物ではなく「長男が画家になった午後」「妻が家を出なかった冬」と出来事を分類していた。家系図の枝は削られているのに、紙の厚みだけが削る前の形を覚えている。

- `s_study_k1`: 図書館。人物優先の `clue_classification_key`。失敗は索引転記、時間+15〜20。
- `s_study_k2`: skill_any［心理学, 目星］。同手掛かりと宗一郎の動機。失敗も鍵語を取得、fumbleはSAN-1。

| choice_id | ラベル | 結果 |
|---|---|---|
| action_s_study_k1 | 蒐集日誌を読み解く | s_study_k1 |
| action_s_study_k2 | 宗一郎の分類癖を推測する | s_study_k2 |
| s_study_c1 | 西収蔵庫へ | s_west_archive |
| s_study_c2 | 玄関ホールへ戻る | s_foyer |

## s_dining 五人分の食堂

> 長卓には五人分の夕食が湯気を立てる。宗一郎の録音が流れ、「澪は遅いな」と空席へ皿を寄せる。電話の久世は、叔母は一人もいないと言った。空席のスープだけが少しずつ減り、同じ食器音が十二分ごとに最初へ戻る。

- 入場SAN `s_dining_san`: 0/1D2。存在しない家族の食事が消費される。
- `s_dining_k1`: skill_any［聞き耳, 心理学］。`clue_family_mismatch`。失敗は時間+10、fumbleはSAN-1。
- `s_dining_k2`: IDEA。`clue_release_method`。失敗も録音末尾から操作を得て時間+10〜15。成長対象外。

| choice_id | ラベル | 結果 |
|---|---|---|
| action_s_dining_k1 | 録音と食器音を聞き比べる | s_dining_k1 |
| action_s_dining_k2 | 食事が繰り返す意味を考える | s_dining_k2 |
| s_dining_c1 | 食器音の先の廊下へ | s_impossible_corridor |
| s_dining_c2 | 玄関ホールへ戻る | s_foyer |

## s_guestroom 記憶を保存する客間

> 客間の扉は内側から家具で塞がれている。瀬野の声がする。「先に入った覚えがないのに、ここで一晩待ってた気がする」。腕には棚で擦った傷。壁の写真では、彼女の顔が高峰家の助手だった別人へ半分だけ置き換わっている。

- `s_guestroom_k1`: skill_any［説得, 心理学］。瀬野を現在へ戻し `f_assistant_contact`。失敗は時間+10、fumbleはSAN-1でも進行。
- `s_guestroom_k2`: 応急手当。成功で `f_assistant_treated`。失敗しても瀬野は行動可能。

| choice_id | ラベル | 条件・結果 |
|---|---|---|
| action_s_guestroom_k1 | 瀬野を現在の記憶へ引き戻す | s_guestroom_k1 |
| action_s_guestroom_k2 | 瀬野の腕を手当てする | s_guestroom_k2 |
| s_guestroom_c1 | 目録より瀬野の救出を優先し、そのまま館外へ出る | contact済・未救出。`f_assistant_rescued`、Nox+1、e_rescue。理由: 調査成果より同行者を優先 |
| s_guestroom_c2 | 玄関ホールへ戻る | s_foyer |

## s_west_archive 西収蔵庫

> 西収蔵庫の棚札は、一、二、三、五と続く。四番の隙間には埃がない。扉の鍵穴へ光を当てると、向こう側に廊下ではなく夕暮れの庭が見え、幼い少女が家へ入らない選択を何度も繰り返している。棚の奥には「人物は出来事より上位」と記された分類規則がある。

- `s_west_archive_k1`: skill_any［図書館, 目星］。`clue_catalog_gap` と `clue_classification_key`。失敗は時間+20、fumbleはHP-1でも取得。
- `s_west_archive_k2`: 鍵開け。`item_shelf_tag`。失敗は時間+15、fumbleはHP-1でも取得。

| choice_id | ラベル | 結果 |
|---|---|---|
| action_s_west_archive_k1 | 棚番号と分類規則を照合する | s_west_archive_k1 |
| action_s_west_archive_k2 | 四番棚の錠を外す | s_west_archive_k2 |
| s_west_archive_c1 | 棚の裏の廊下へ | s_impossible_corridor |
| s_west_archive_c2 | 書斎へ戻る | s_study |

## s_impossible_corridor 増え続ける廊下

> 廊下には扉が七つある。振り返るたび一つ増え、増えた扉の先では高峰家の別の選択が同時に続いている。結婚しなかった母、帰宅した長男、庭から戻らなかった澪。どの部屋にも同じ食卓があり、空席の位置だけが違う。突き当たりに「未選択目録室」の札が下がる。

- 入場SAN `s_impossible_corridor_san`: 1/1D3。選ばれなかった時間が同時に実在する認識。
- `s_impossible_corridor_k1`: IDEA。`clue_room_rule`。失敗は時間+20、fumbleはSAN-1でも取得。成長対象外。
- `s_impossible_corridor_k2`: skill_any［聞き耳, 目星］。同手掛かりと安全路。失敗は時間+15、fumbleはSAN-1でも取得。

| choice_id | ラベル | 結果 |
|---|---|---|
| action_s_impossible_corridor_k1 | 部屋が増える規則を見抜く | s_impossible_corridor_k1 |
| action_s_impossible_corridor_k2 | 本物の食器音を追う | s_impossible_corridor_k2 |
| s_impossible_corridor_c1 | 未選択目録室へ | s_index_room |
| s_impossible_corridor_c2 | 印を付けた道で玄関へ戻る | s_foyer |

## s_index_room 未選択目録室

> 目録室の中央に、百二十八番の空欄が開かれている。周囲の引き出しには、家族が選ばなかった人生が人名順に収められていた。宗一郎の最終記録は「最後の一点は、目録を読む者自身」と結ぶ。館は品物を集めたのではない。家族であり得た人と時間を、欠番へ保存してきた。

- 入場: `f_reached_index`。
- `s_index_room_k1`: 図書館。`clue_classification_key` と `item_blank_index`。失敗は時間+20、fumbleはSAN-1でも取得。
- `s_index_room_k2`: skill_any［説得, 言いくるめ］。最終記録の参照頁から五手掛かりを統合する終盤救済。失敗は時間+15、fumbleはSAN-1でも取得。

| choice_id | ラベル | 結果 |
|---|---|---|
| action_s_index_room_k1 | 空欄と分類規則を読み切る | s_index_room_k1 |
| action_s_index_room_k2 | 館を終わらせる操作を組み立てる | s_index_room_k2 |
| s_index_room_c1 | 結末を選ぶ | s_resolution |
| s_index_room_c2 | 分類札を引き剥がし、追跡者から逃げる | f_chase_started、s_chase |
| s_index_room_c3 | 廊下へ戻る | s_impossible_corridor |

## s_resolution 結末の選択

> 空欄の紙面が、呼吸のようにわずかに上下する。名前を書く、欠番を棚から外す、扉を閉じる、自分を収める。どの操作も館には正しい。違うのは、誰の人生を現実へ残し、誰の記憶をここへ置いていくかだけだ。

| choice_id | ラベル | 条件・結果 |
|---|---|---|
| s_resolution_c1 | 澪の名を戻し、百二十八番を館外へ持ち出す | 五手掛かり、e_release |
| s_resolution_c2 | 未選択目録室だけを封じる | room_rule＋classification_key、e_seal |
| s_resolution_c3 | 空目録を報酬として持ち帰り、依頼を完了扱いにする | item_blank_index、Nox-1、e_profit。理由: 人物回復より資料と報酬を優先 |
| s_resolution_c4 | 空欄の管理者となり、館を監視する | classification_key、e_curator |
| s_resolution_c5 | 自分を最後の収蔵品として空欄へ記す | s_lost_warning |

## s_chase 任意追跡

> 札を剥がすと、廊下の全扉が開いた。顔のない分類係が、真鍮札を鳴らしながら歩いてくる。捕まれば死ぬのではない。高峰家の記録に、最初からいた人物として収められる。床の食器音と平面図の折り目だけが、玄関までの順路を示す。

- 入場SAN `s_chase_san`: 0/1D3。自分の過去へ分類札が付く恐怖。
- `s_chase_k1`: skill_or_characteristic［回避, POW×5］。全結果で `f_chase_done`。失敗/fumbleはHP-1、fumbleは一時状態 `marked_for_catalog`。回避を選んだ場合だけ成長候補。

| choice_id | ラベル | 条件・結果 |
|---|---|---|
| action_s_chase_k1 | 分類係をかわして玄関へ走る | s_chase_k1 |
| s_chase_c1 | 館外へ逃れる | done、e_escape |

## s_lost_warning 警告

> 【警告】空欄へ名前を書けば、探索者は高峰家の「選ばれなかった一員」として館に固定される。これは探索者ロストに直結する。館外の記録から名前が薄れ、調査を続ける機会も失う。それでも、自分を収蔵品にする意思があるか。

| choice_id | ラベル | 結果 |
|---|---|---|
| s_lost_warning_c1 | 思い直して目録室へ戻る | s_resolution |
| s_lost_warning_c2 | 危険を理解し、記名の準備をする | s_lost_confirm |

## s_lost_confirm 最終確認

> 【最終確認】ペン先が空欄へ触れている。ここから先は取り消せない。瀬野の声も、玄関の位置も遠ざかり、紙面には探索者の幼少期から現在までの索引が現れ始めた。ロストを確定せず戻るなら、今が最後だ。

| choice_id | ラベル | 結果 |
|---|---|---|
| s_lost_confirm_c1 | ペンを置き、目録室へ戻る | s_resolution |
| s_lost_confirm_c2 | ロストを承知で自分の名を書き切る | e_cataloged |

## 成長対象

- 成長対象: skill / skill_anyの13件と、`s_chase_k1`で実際に回避を選んだ場合。
- 成長対象外: IDEA 3件、SAN 4件、POW×5を選んだ追跡。
- `mark_growth`をシナリオ側で一律付与しない。ランタイムが実際に振った技能と出目だけを記録する。

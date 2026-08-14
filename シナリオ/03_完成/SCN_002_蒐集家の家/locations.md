# locations — SCN_002 蒐集家の家

| location_id | 名称 | 対応シーン | 主な機能 |
|---|---|---|---|
| loc_gate | 高峰邸の門前 | s_intro | 四人分の表札跡、敷居の伏線 |
| loc_foyer | 八角形の玄関ホール | s_foyer | ハブ、欠番、任意退去 |
| loc_gallery | 肖像画廊 | s_gallery | 人数不一致、増室年、澪の名 |
| loc_study | 宗一郎の書斎 | s_study | 分類規則、蒐集動機 |
| loc_dining | 五人分の食堂 | s_dining | 第五の家族、反復終了操作 |
| loc_guestroom | 記憶を保存する客間 | s_guestroom | 瀬野救出、NPC優先ルート |
| loc_west_archive | 西収蔵庫 | s_west_archive | 欠番、分類規則、四番札 |
| loc_impossible_corridor | 増え続ける廊下 | s_impossible_corridor / s_chase | 増室規則、任意追跡 |
| loc_index_room | 未選択目録室 | s_index_room / s_resolution / s_lost_* | 真相統合、全終盤分岐 |

## 接続

```text
s_intro → s_foyer
s_foyer ─┬→ s_gallery ──────────┐
         ├→ s_study → s_west_archive ─┤
         ├→ s_dining ───────────┤→ s_impossible_corridor
         ├→ s_guestroom ─→ s_foyer    │
         └→ e_escape                  └→ s_index_room → s_resolution
                                                ├→ endings
                                                ├→ s_chase → e_escape
                                                └→ s_lost_warning → s_lost_confirm
```

全ロケーションに入口と帰路がある。玄関ホールの任意退去はcanonical `allow_voluntary_exit` と `exit_ending_id` で表現する。

# Original Rule v2 Visual / Presentation Polish

更新日: 2026-08-15

## 変更対象

visual / presentationのみを対象とした。canonical schema、save format、scenario本文、reward logic、判定確率、page economy、legacy v1 runtimeは変更していない。

## Typography

- 日本語タイトル: Noto Serif CJK JP SemiBold
- 日本語本文: Noto Serif CJK JP Regular
- 英字タイトル: EB Garamond SemiBold
- 英字本文: EB Garamond Regular
- pure whiteを避け、既存Themeのwarm off-whiteを維持
- 画像内文字は正式UI textとして使用しない

フォントファイルとTheme割り当ては既に正式方針どおりだったため、フォント本体の差し替えは行っていない。

## Text Safe Area

Vector4の順序は left / top / right / bottom。サイズはPC / mobile / minimum。

| 対象 | Safe Area | Size | 最大行 | Overflow |
|---|---:|---:|---:|---|
| Navigation | 28 / 13 / 24 / 13 | 21 / 20 / 18 | 1 | shrink、下限後ellipsis |
| Choice | 34 / 12 / 28 / 12 | 22 / 20 / 19 | 2 | wrap、末尾ellipsis |
| Archive row | 28 / 12 / 24 / 12 | 20 / 19 / 18 | 2 | wrap、末尾ellipsis |
| Story body | 30 / 20 / 30 / 20 | 23 / 20 / 19 | 可変 | wrap、可変高 |
| Stat row | 4 / 3 / 4 / 3 | 18 / 16 / 15 | 1 | ellipsis |
| Skill row | 4 / 4 / 4 / 4 | 20 / 19 / 18 | 2 | wrap |
| Grimoire action | 34 / 12 / 28 / 12 | 22 / 20 / 19 | 2 | wrap |
| Scenario title | 4 / 4 / 4 / 4 | 30 / 28 / 24 | 2 | wrap |
| Item / Relic name | 4 / 4 / 4 / 4 | 22 / 20 / 18 | 2 | wrap |
| Status label | 4 / 3 / 4 / 3 | 18 / 16 / 15 | 1 | ellipsis |
| Resource label | 4 / 3 / 4 / 3 | 19 / 17 / 15 | 1 | ellipsis |

ルールは `FormalTypography.TEXT_RULES` に集約し、responsive rebuild時にもcomponent固有ルールを維持する。

## Investigator / Growth

- PCの黒い3枚パネルを撤去
- 正式背景の左紙面、中央罫線紙、右革装丁へ3列を対応
- 左・中央は濃い紙面インク色、右は既存の淡色文字
- 能力、技能、成長、装備の列間は細い真鍮線だけで区切る
- 1600幅と1280幅で列幅を切り替える
- mobileは中央紙面へ縦積みし、紙面インク色で統一
- 技能、成長説明、遺物名へ2行overflow規則を適用

## Investigation

- scenario backgroundの全画面scrimを0.24から0.14へ軽減
- 本文枠を四辺装飾から、薄いink washと左accentだけへ変更
- choiceは通常時の面塗りと長い金線を弱め、hover / focus時だけ左線を強める
- PCで背景を見せる中央余白を拡大
- statusは1行ellipsis、本文は可変高、choiceは最大2行

## Grimoire

- 正式背景に描かれた大型魔導書と境界円環を主役化
- 背景の本へ別のopen-ledger画像を重ねていた二重表示を撤去
- 右側を「ノクスの魔導書 / 頁 / 頁片 / 未読記録 / 記録を開く」へ整理
- 資源表示をHFlow化しmobile overflowを回避
- 抽選可能時のみ「記録を開く」へ弱い紫pulse

## Visual Asset Coverage

`assets_manifest.json` 155件を実ファイル込みで再集計した。

| 種別 | 正式runtime | candidateのみ | 完全missing |
|---|---:|---:|---:|
| 全体 | 24 | 19 | 112 |
| background | 2 | 13 | 5 |
| portrait | 2 | 6 | 49 |
| ui_icon | 20 | 0 | 0 |
| grimoire | 0 | 0 | 7 |
| page | 0 | 0 | 5 |
| evidence | 0 | 0 | 15 |
| status_icon | 0 | 0 | 10 |
| overlay | 0 | 0 | 3 |
| lost_stamp | 0 | 0 | 5 |
| item_icon | 0 | 0 | 5 |
| thumbnail | 0 | 0 | 2 |
| ending_illustration | 0 | 0 | 6 |

大量placeholder生成は行っていない。resolverの formal runtime → candidate → legacy → hidden 順も変更していない。

## 次に制作すべき正式asset 上位10件

1. `nox_serious`
2. `nox_warning`
3. `nox_smile`
4. `nox_soft`
5. `bg_scn001_room_abnormal`
6. `bg_scn001_stairwell`
7. `bg_scn001_room_304`
8. `bg_scn001_night_exit`
9. `grimoire_open_blank`
10. `thumb_scn001_empty_room_light`

優先理由は、常駐案内役の感情差分、SCN_001完走時の背景重複解消、魔導書演出、シナリオ選択時の識別性の順。

## Validation

- Visual asset manifest: OK（155件）
- SCN_001 v2 / SCN_002 v2 schema validation: OK
- v2 importer: 13 assertions / 0 failures
- Visual asset catalog: 58 assertions / 0 failures
- UI Polish 2: 43 assertions / 0 failures
- UI phase 1 regression: 292 assertions / 0 failures
- Original Investigation UI: 24 assertions / 0 failures
- SCN_001 v2: 234 assertions / 0 failures
- SCN_002 v2: 121 assertions / 0 failures
- 今回再実行したGodotテスト合計: 772 assertions / 0 failures
- 新規スクリーンショット: 28 / 28生成成功
- 解像度: PC 14枚 1600x900 / Mobile 14枚 430x932

自動撮影スクリプトは `tests/capture_current_ui_catalog.gd`、出力先は `docs/screenshots/ui_asset_implementation_review_2026-08-15/`。

撮影は `RenderingServer.frame_post_draw`を使用するため、headlessではなく実ウィンドウ描画で実行する。抽選結果は演出途中ではなく、結果タイトルとmetadataが確定した時点で撮影する。

## Screenshot Review Result

撮影と機能回帰は合格。正式ビジュアルとしては要修正。

優先度が高い課題:

1. Investigator / Relicの紙面文字コントラストとMobile縦overflow
2. Return Rewardで成長・頁片・獲得資源が表示されない問題
3. Boundary中央の灰色矩形によるprototype感
4. Mobile Scenario Archiveの横切れと詳細導線
5. Mobile Investigator Creation / Settingsのoverflowとscroll affordance

全28枚へのリンクと画面別評価は `docs/screenshots/ui_asset_implementation_review_2026-08-15/README.md` にまとめた。

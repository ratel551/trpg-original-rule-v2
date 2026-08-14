# 正式UIアセット統合レビュー

更新日: 2026-08-14

## 統合結果

添付された正式ビジュアルを背景一枚として貼らず、背景、9-slice相当の装丁枠、選択肢、ナビゲーション、境界環、アイコンへ分解してGodotの実UIへ統合した。

- Hub: 暗い調査事務所を主役とし、中央にノクス、左右に革装丁のナビゲーションと探索者記録を配置。
- Scenario Archive: 開いた記録帳の専用背景と、索引・事件詳細の二分割レイアウト。
- Investigation: シナリオ固有背景を維持し、本文枠と選択肢だけを真鍮／革装丁へ統一。
- Investigator / Growth: 古い調査記録簿を背景に、能力・技能／成長・装備を三分割。
- Grimoire: 大型の魔導書と円環を背景へ置き、操作と資源情報を右側へ限定。
- skill_any: 技能選択オーバーレイへ装丁パネルと共通選択肢を適用。
- Boundary: 既存の判定演出を維持し、生成した境界環を下地として追加。
- Return Reward: 共通本文／選択枠を通じて同じ記録意匠を継承。

## Design system

`FormalUIAssets` が専用背景、アイコン、スライス済みPNG、StyleBoxTexture生成を一元管理する。既存のTheme色・フォント定義を維持し、画面スクリプトへの色の直書きを増やしていない。

主な共通部品:

- NoxMenuButton: nav_normal / hover / selected
- TextChoice: choice_normal / hover / selected
- ArchiveListRow: 装丁された索引行
- StoryTextPanel: panel_dialogue
- OriginalSkillSelectionOverlay: panel_archive
- BoundaryRingCheckPanel: panel_wide + boundary_ring

## レスポンシブ

PCは1600x900基準。430x932ではルートのcontent scaleを実ウィンドウ寸法へ切り替え、PC画面の縮小ではなく既存のモバイル専用再配置を実行する。Hubは縦方向にタイトル、ノクス、状態、メニューを並べる。

## スクリーンショット

レビュー用実画面は次へ保存した。

`docs/screenshots/original_rule_v2_asset_integration/quick/`

- hub_live_window.png
- scenario_live_window.png
- grimoire_live_1600x900.png
- investigator_live_1600x900.png
- investigation_live_1600x900.png
- hub_live_430x932.png

## 非変更範囲

Original Rule Runtime、canonical schema、scenario JSON、セーブ形式、成長処理、頁経済、抽選ロジックは変更していない。

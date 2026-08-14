# ノクスUI ビジュアル方向性レビュー

## 判断基準

> 古い調査事務所の暗がりに、最低限のUIだけが静かに浮かんでいる

正式コンセプトは「ノクスの古い調査事務所を拠点とする、静かな宇宙的ホラーADV」。
従来の「調査端末」「ダッシュボード」という見せ方は使用しない。

本成果物はデザインレビュー用であり、UI全体の完成版ではない。対象は次の3画面だけ。

- ノクスの拠点
- シナリオ一覧
- 探索画面

判定、エンディング、ロスト画面の最終化とWindows最終Exportは、レビュー後の工程とする。

## 参照画像から採用した要素

- 室内背景を画面全体へ表示し、UIを独立レイヤーで重ねる
- 黒、焦げ茶、暗い緑、暗い青緑を中心とした低彩度
- 古い階段、木部、展示棚、薬瓶、暖色の小さな照明による拠点の固有感
- 左の縦書類メニュー、中央の大きな余白、右の簡易状態、下の会話領域
- ほぼ透明なメニューと、選択時だけ現れる薄い帯・細い左罫線
- 古い真鍮を思わせる細い罫線と、小さな円環記号
- 純白を避けた灰白色の本文と、広めの行間
- 情報量を抑えた「最近の記録」

## 採用しなかった要素

- 参照画像の固定配置や寸法の直接模写
- 背景に焼き込まれた文字、ゲージ、クリック対象
- 大きな不透明パネル
- 大きな角丸ボタン、ECサイト風カード、業務用ダッシュボード
- 装飾だけを目的とした大量の星図・目・門
- 色だけで状態を伝えるゲージ
- Nox affinityの数値
- SCN固有IDを画面クラスへ直接記述する実装

## 色

色は `UIPalette` と `trpg_theme.tres` に集中させる。
画面クラスへカラーコードは記述しない。

| 用途 | 方向性 |
|---|---|
| 背景・インク | 黒、黒に近い焦げ茶 |
| 奥行き | 暗い青緑、暗い緑 |
| 本文 | 少し黄みを含む灰白 |
| 補助文字 | 古紙に近い低彩度グレー |
| 強調・罫線 | くすんだ金、古い真鍮 |
| HP | 低彩度の暗赤 |
| SAN | 低彩度の灰紫 |
| MP | 暗い青緑 |
| 危険選択肢 | 彩度を落とした暗赤 |

ゲージにはラベルと現在値／最大値を併記し、色だけへ依存しない。

## 文字

- 日本語本文はOSの安全なフォールバックを使用し、外部フォントは追加していない
- 本文は20px前後、メニューは18px、補助文字は15pxを下限目安とする
- タイトルは細めのセリフ系を将来検討するが、権利と日本語収録範囲を確認するまで追加しない
- ロケーション名は真鍮色と余白で見出し化する
- 数値は折り返さず、短いラベルと並べて明瞭に表示する

## 罫線と装飾

- 原則1px、重要な本文領域の左端だけ2px
- 角丸は0～2px程度
- ホバーとキーボードフォーカス時だけ真鍮色を少し明るくする
- 円環記号はメニュー下の短文やノクスの反応など、意味のある場所へ限定する
- モバイルのスクロールバーも真鍮色へ統一する

## 背景処理

背景は `TextureRect` の `KEEP_ASPECT_COVERED` で全画面表示し、その上へ薄い黒のscrim、
さらに独立したUIを重ねる。UIを含まない不透明PNGなので、文字や操作領域はGodot側だけに存在する。

レビュー用背景:

- `assets/ui/backgrounds/nox_office_review_usable_v1.png`
- `assets/ui/backgrounds/apartment_corridor_review_v1.png`
- `assets/ui/backgrounds/mansion_hall_review_v1.png`

背景は組み込み画像生成で作成した暫定アート。生成候補は実ファイルとGodot表示で検品し、
中央が黒く潰れた候補は不採用とした。採用版にもUI文字、人物、内部IDは含まれない。

## PCレイアウト

### ノクスの拠点

- 左: 行動メニュー
- 中央: 室内を遮らない大きな余白
- 右: 探索者状態と最近の記録
- 下: ノクスの短い台詞と拠点説明

1600×900ではHP／SAN／MPを細いゲージ、永続状態、現在のシナリオまで表示する。
1280×720では状態欄を横一段へ圧縮し、本文領域を画面内へ残す。

### シナリオ一覧

背景を暗くし、事件記録を横長の罫線付きリストとして表示する。
タイトル、導入、難易度、想定時間、発見済みエンディング数を一続きの記録として読む。
画像付きカードを格子状には並べない。

### 探索画面

背景を全画面表示し、上部にロケーションと最小限の探索者情報、
中央下部に本文、その下へ縦方向の選択肢を置く。
手掛かりと記録はオーバーレイ遷移とし、常時サイドバーは使用しない。

## モバイルレイアウト

430×932ではPC配置を縮小せず、次の構成へ切り替える。

- 右ステータスを上部の横長簡易状態へ変更
- HP／SAN／MPは3列の細いゲージと数値へ圧縮
- 室内または探索背景を中央に大きく残す
- ノクス本文を画面幅いっぱいの下部領域へ変更
- 拠点メニューを2列へ変更
- 最近の記録は常設せず、「記録を見る」から開く
- シナリオ記録と探索本文は縦スクロール可能

## ノクス拠点の役割

シナリオ間の恒常的な帰還地点であり、単なるメニュー画面ではない。
探索者がノクスの部屋に実際に戻った感覚を優先する。

遷移:

- 探索を続ける（進行中シナリオがある場合だけ有効）
- シナリオを選ぶ
- 記録を見る
- 手掛かり
- 所持品
- 探索者
- 設定
- セーブ
- タイトルへ戻る

Nox affinityは既存ロジック内に保持するが、画面には文章反応だけを出し、数値は出さない。

## 背景画像の差し替え方法

拠点背景は `app_controller.gd` の `NOX_OFFICE_BACKGROUND` が参照するUI専用アセットを差し替える。

探索背景はcanonical `scenario.json`を変更せず、
`data/ui/visual_mappings.json` のシナリオ別 `_default.background_image` または
シーン別 `background_image` で指定する。シーン指定は `_default` を上書きする。

```json
{
  "SCN_EXAMPLE": {
    "_default": {
      "background_image": "res://assets/ui/backgrounds/example_default.png"
    },
    "s_example_room": {
      "background_image": "res://assets/ui/backgrounds/example_room.png"
    }
  }
}
```

画像は16:9を基準とし、重要な被写体を中央70%へ残す。背景へ文字と操作対象を焼き込まない。

## UIコンポーネント

| コンポーネント | 役割 |
|---|---|
| `NoxHubScreen` | 拠点のPC／モバイル構成 |
| `NoxScenarioListScreen` | シネマティックな事件記録一覧 |
| `NoxInvestigationScreen` | 背景主導の探索本文と選択肢 |
| `NoxMenuButton` | 透明地に細い左罫線を持つメニュー |
| `NoxStatusSummary` | 探索者の通常／簡易状態 |
| `NoxMeter` | ラベル・数値付きの細いリソースゲージ |
| `NoxRecentLog` | 最大5件の最近の記録 |
| `NoxScenarioRow` | カードではない横長シナリオ記録 |
| `StoryTextPanel` | 既存本文部品のシネマティックTheme対応 |
| `ChoiceListPanel` | 既存入力ロック・数字キー対応を維持した選択肢 |
| `VisualAssetResolver` | canonical外の背景差し替えマッピング |
| `NoxPortrait` | 通常／戦闘立ち絵の選択、レスポンシブ寸法、フェード |
| `NoxDialoguePanel` | 台詞ウィンドウの上へ独立したノクス立ち絵を配置 |
| `CharacterPortraitStage` | 単独キャラクターを中央配置し、複数時は足元揃えで横並び |

画面遷移とゲーム状態の取得だけを既存コントローラに残し、描画構築は画面／部品へ分離した。

ノクスの立ち絵は台詞ウィンドウ内や本文横には入れない。PC／モバイルとも画面中央を基準にウィンドウの上へ浮かせ、下端だけを罫線へわずかに重ねる。複数キャラクターは列全体を中央に置き、足元を揃えて横並びにする。通常会話は通常時画像、戦闘状態の発話は戦闘時画像へ切り替える。詳細は`nox_character_presentation.md`を参照する。

## スクリーンショット

### ノクスの拠点

- [1600×900](screenshots/ui_nox_reference_review/nox_hub_1600x900.png)
- [1280×720](screenshots/ui_nox_reference_review/nox_hub_1280x720.png)
- [430×932](screenshots/ui_nox_reference_review/nox_hub_430x932.png)

### シナリオ一覧

- [1600×900](screenshots/ui_nox_reference_review/scenario_list_1600x900.png)
- [1280×720](screenshots/ui_nox_reference_review/scenario_list_1280x720.png)
- [430×932](screenshots/ui_nox_reference_review/scenario_list_430x932.png)

### 探索画面

- [1600×900](screenshots/ui_nox_reference_review/investigation_1600x900.png)
- [1280×720](screenshots/ui_nox_reference_review/investigation_1280x720.png)
- [430×932](screenshots/ui_nox_reference_review/investigation_430x932.png)

## 旧UIとの差分

| 旧UI | レビュー版 |
|---|---|
| 濃紺の面と不透明パネルが主役 | 室内／ロケーション背景が主役 |
| 調査端末・管理画面風の見出し | 古い私設調査事務所の記録 |
| 大きな角丸ボタン | 透明地、細い左罫線、薄い選択帯 |
| シナリオをカード表示 | 横長の事件記録として縦に読む |
| 探索中に左右サイドバーを常設 | 本文と選択肢だけを中央下へ表示 |
| 情報を同時に多く見せる | 詳細はオーバーレイへ退避 |
| 青緑の明るいアクセント | くすんだ真鍮と低彩度の状態色 |

## 今後の判定・エンディング画面への展開

レビュー承認後、同じ背景scrim、真鍮罫線、灰白文字を判定オーバーレイへ展開する。
判定は中央へ数字と結果だけを短時間表示し、派手な発光は避ける。
エンディング／ロストは背景を残しつつ暗度を上げ、本文と結果サマリーを古い記録票として表示する。
本レビュー段階では、これらの画面を最終化しない。

## 変更ファイル

今回のノクス方向性に直接関係する主なファイル:

- `assets/ui/backgrounds/*.png`
- `data/ui/visual_mappings.json`
- `scripts/ui/app_controller.gd`
- `scripts/ui/components/nox_*.gd`
- `scripts/ui/components/choice_list_panel.gd`
- `scripts/ui/components/story_text_panel.gd`
- `scripts/ui/presenters/visual_asset_resolver.gd`
- `scripts/ui/screens/nox_*.gd`
- `scripts/ui/theme/palette.gd`
- `ui/theme/trpg_theme.tres`
- `tests/capture_ui_nox_reference_review.gd`
- `docs/screenshots/ui_nox_reference_review/*.png`
- `docs/ui_nox_visual_direction.md`

ワークツリーには、本レビュー着手前のUI Phase 1作業ファイルも未コミットで存在する。
本レビューではそれらを削除せず、最終Exportや全画面最終化にも進めていない。

## 検証結果

- レビュー用GUIキャプチャ: 9枚、失敗0
- 基盤テスト: 128 assertions、失敗0
- SCN_001統合テスト: 324 assertions、失敗0
- SCN_002統合テスト: 516 assertions、失敗0
- UIテスト: 93 assertions、失敗0
- 合計: 1061 assertions、失敗0
- SCN_001／SCN_002 canonical validation: OK
- Windows最終Export: 本レビュー範囲外のため未実施

## 完了前チェック

- [x] 背景画像が主役に見える
- [x] 管理画面に見えない
- [x] 大きな角丸カードが並んでいない
- [x] サイドバーが情報過多ではない
- [x] 本文が読みやすい
- [x] 選択肢がゲームらしく見える
- [x] HP／SAN／MPが簡潔で、ラベルと数値を併記している
- [x] Nox affinity数値を表示していない
- [x] 内部IDを表示していない
- [x] 1600×900で背景・余白・UIが両立する
- [x] 1280×720で本文と主要操作が画面内に収まる
- [x] 430×932で再配置され、縦スクロール操作が可能
- [x] SCN_003を編集していない
- [x] canonical schemaを変更していない
- [x] セーブのenvelope／version／データ構造を変更していない

## 全仮画面への展開

レビュー版の方向性をタイトルと旧UI画面にも展開した。

| 画面 | 背景 |
|---|---|
| タイトル | `nox_title_office_v1.png` |
| ロード、プレイヤー／探索者作成、記録、設定 | `nox_archive_desk_v1.png` |
| 探索者状態 | 調査中は現在シーン、拠点では調査机 |
| シナリオ詳細 | シナリオごとの既定背景 |
| 手掛かり、所持品、履歴ログ、判定、生還 | 現在シーン背景 |
| 探索者ロスト | `nox_lost_archive_v1.png` |

共通Themeの既存Panel、MajorPanel、Button、BackButton、LineEdit、
ItemList、スクロールバーもNox用の書体・灰白色・低透明度パネル・
1px罫線へ統一した。これにより、旧画面だけ濃紺の端末UIへ戻る状態を
解消している。

背景生成プロンプトは `docs/ui_background_generation_prompts.md` に記録した。
画像内にUI文字やクリック対象は含めず、Godot側で差し替え可能な構造を維持する。

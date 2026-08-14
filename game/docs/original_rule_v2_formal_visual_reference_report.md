# Original Rule v2 正式Visual Reference 実装報告

実施日: 2026-08-14  
参照画像: `C:\Users\qcraz\Downloads\ChatGPT Image 2026年8月14日 02_02_49.png`  
スクリーンショット: `docs/screenshots/original_rule_v2_formal_visual/`

## 正式コンセプト

「古い調査事務所と調査記録そのものがUIになっている、静かな宇宙的ホラーADV」

参照画像を背景として貼るのではなく、暗い部屋、古紙、細い真鍮線、余白、低い文字輝度、非対称な情報配置という構成原理へ分解し、Godot ControlとThemeで再構築した。背景画像、キャラクター立ち絵、本文、選択肢、状態表示は独立したレイヤーである。

## 参照画像から抽出した規則

- design system: 焦茶に近い黒、灰白、鈍い真鍮、境界現象だけに灰紫を使う。
- layout: Hub、Investigation、Investigator/Growth、Grimoireを別visual modeとして設計する。
- typography: 小さな英字・和文caption、読みやすい本文、抑えた大見出しの3階層。
- spacing: 箱の外形ではなく、広い余白と1px相当の罫線で情報群を分ける。
- hierarchy: 背景または魔導書を最大の主役とし、UIは画面周辺と下部へ退く。
- panel treatment: 黒い不透明カードを避け、必要箇所だけ半透明の墨色を敷く。
- selection treatment: 短い真鍮left line、文字輝度上昇、細い下罫線。巨大buttonは使わない。

参照画像の小さすぎる本文、旧STR/CON/POW表記、画像内に描き込まれたUI、固定された多段レイアウトは採用していない。

## 画面別実装

### Hub

- PCは左navigation、中央のノクスと事務所、右のactive investigator・頁資源・next objective。
- navigationはbox化せず、選択中だけ短い真鍮線を表示する。
- mobileは人物、頁資源、正式状態値、navigationの順へ再配置する。
- 表示値は生命力、集中力、侵食のみ。Nox affinityと内部IDは表示しない。

### Investigation

- 背景を全面表示し、上部にscenario/locationと生命力・集中力・侵食を置く。
- 本文は左下から中央に限定し、選択肢は`TextChoice`の文字列と細い区切り線で表示する。
- mobileは本文、選択肢、状態の順へ再配置し、PCレイアウトを縮小していない。
- `skill_any`は灰色modalを廃止し、現在場面を透かして残す調査記録風overlayに変更した。
- Boundaryは境界紫の円環を主役とし、背後の場面は暗く残す。

### Investigator / Growth

- PCは左profile/ability、中央skills/growth、右equipment/relic/magic/persistent status。
- mobileは同じ情報を縦の記録簿へ組み替え、成長操作も縦積みする。
- 能力は体躯、機敏、感覚、知性、意志、対人のみ。
- 派生値は生命力、集中力、侵食、境界知識のみ。
- 既存のgrowth APIと装備APIを呼び、画面側にルールを複製していない。

### Grimoire

- 通常Hub要素を外し、中央に大きな魔導書、円環、復元頁、頁片、未読記録、「記録を開く」を配置した。
- 抽選は既存scenario drawをそのまま使い、抽選中の全画面演出では不要操作を表示しない。
- mobileは本を縮小するだけではなく、資源と操作を初期表示内へ再配置した。

### Return reward

- 帰還結果、成長点、頁片、復元頁、遺物を調査記録の段階表示として統一した。
- 報酬・成長・page economyの処理は変更していない。

## Themeと共通部品

色、font size、line height、真鍮、古紙、境界紫、border/panel opacity、spacingは`UIPalette`と`trpg_theme.tres`へ集約した。

- `BrassDivider`
- `BrassSelectionLine`
- `SectionHeading`
- `ArchiveListRow`
- `TextChoice`
- `StatusInline`
- `ResourceCounter`
- `ParchmentPanel`
- `ArchiveTooltip`
- `NotificationToast`

## Checkpoint証跡

- Checkpoint 1 Theme + common components: `checkpoint_01/`
- Checkpoint 2 Hub: `checkpoint_02/`
- Checkpoint 3 Investigation / skill_any / Boundary: `checkpoint_03/`
- Checkpoint 4 Investigator / Growth: `checkpoint_04/`
- Checkpoint 5 Grimoire: `checkpoint_05/`
- Checkpoint 6 PC/mobile polishと最終9画面: `checkpoint_06/`

最終対象はHub、Scenario list、Investigation、skill_any、Boundary、Investigator、Growth、Return reward、Grimoire。1600x900、1280x720、430x932を保存した。

## 参照画像とのvisual differences

| 項目 | 参照画像 | 実装 |
|---|---|---|
| Hub中央 | 背景と小さな主役 | 既存の正式ノクス立ち絵を大きく中央表示 |
| 文字 | 一部が非常に小さい | 日本語可読性を優先し本文20px基準 |
| 能力値 | 旧ルールplaceholder | Original Rule v2正式10項目のみ |
| Investigation | 複数の細い窓構成 | 背景を広く残し、本文・選択肢を下部に集約 |
| Investigator | 紙面と暗色欄の混在 | 暗い記録簿を基本に、背景机面を余白として活用 |
| Grimoire | 華美な実物本 | 現行アセットに依存しないGodot描画の本と円環 |
| mobile | 参照なし | 430x932専用の縦構成を追加 |

完全な模写ではなく、現在の正式キャラクター、正式データ、背景差し替え、レスポンシブ操作を維持したうえで同じvisual grammarを成立させた。

## 非変更範囲

Original Rule Runtime、save形式、canonical schema、scenario、growth rule、page economy、scenario draw logicは変更していない。SCN_001〜003のデータも編集していない。

## 検証

- 撮影ランナー: 54 files、成功
- UI Polish 2: 17 assertions、失敗0
- Investigation UI: 24 assertions、失敗0
- Vertical Slice final QA: 26 assertions、失敗0
- Save v2: 154 assertions、失敗0
- Scenario v2 repository: 13 assertions、失敗0
- 共通headless回帰: 135 assertions、失敗0
- Original Rule Core: 214 assertions、失敗0
- Scenario draw: 43 assertions、失敗0
- Midgame loop: 16 assertions、失敗0
- SCN_001 v2: 234 assertions、失敗0
- SCN_002 v2: 121 assertions、失敗0
- 合計: 997 assertions、失敗0

commitは作成していない。

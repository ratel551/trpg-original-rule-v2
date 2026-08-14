# アーキテクチャ

## 方針

UI、ゲームルール、シナリオデータ、永続化を分離します。画面は入力と表示を担当し、判定や状態変更はサービスへ委譲します。

## レイヤー

- `scripts/core/`: アプリケーション状態と画面遷移の調整
- `scripts/models/`: PlayerAccount、Investigator、ScenarioSessionの生成
- `scripts/services/`: 乱数、探索者、成長、セーブなどの汎用処理
- `scripts/scenario/`: 検証、条件評価、効果適用、シナリオ進行
- `scripts/ui/`: レスポンシブ画面の表示
- `data/`: 実行時に読む固定データ
- `tools/`: シナリオ原本を変更しない取込・検証処理

`AppState` のみAutoloadとし、アプリ全体で共有するアカウント、探索者、セッションとサービスを保持します。`ScenarioRunner` はUIノードに依存しないため、ヘッドレステストから実行できます。

## 将来のオンライン化

判定結果には一意の `roll_id`、セッションには `revision` を持たせます。UIから乱数を直接生成せず、`DiceService` を交換可能な境界とします。セーブ層も辞書形式のモデルを受け取るため、将来リモートリポジトリへ置換できます。

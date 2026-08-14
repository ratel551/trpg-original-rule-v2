# Repository instructions for AI agents

このリポジトリで作業するAIエージェントは、作業開始前に次を確認してください。

1. `README.md`
2. `DIRECTORY_GUIDE.md`
3. `GPT_PROGRESS_REPORT.md`
4. 作業対象に対応する`game/docs/`内の仕様書・直近レポート

## 継続報告

実装、仕様変更、シナリオ統合、アセット制作、重要な不具合修正、テスト、Exportなどのまとまった作業を完了した場合、同じ作業内で`GPT_PROGRESS_REPORT.md`を更新してください。

- 「最終更新」を更新する。
- 「現在の状態」「残課題」が変わった場合は同期する。
- 「作業履歴」の先頭へ日付、目的、実施内容、主なファイル、互換性、正確なテスト結果、コミット／PR、残課題を追加する。
- 実行していないテストを成功と記載しない。過去の検証値は日付時点の結果として扱う。
- ディレクトリ構成や正本の置き場所を変更した場合は`DIRECTORY_GUIDE.md`も更新する。

文章だけの軽微な誤字修正では、作業履歴の追記は必須ではありません。

## 守るべき境界

- `game/data/config/scenario.schema.json`のcanonical schema 1.0は凍結済み。破壊的変更禁止。
- v1とOriginal Rule v2のschema、scenario、save identityを混同しない。
- シナリオ本文は原則`シナリオ/03_完成/`を正本とし、`game/data/scenarios/`を直接だけ変更しない。
- UI側へ判定、報酬、抽選、save処理を再実装しない。
- 既存saveの確定済み判定、選択、報酬をmigrationで再実行しない。
- `game/builds/`、`.godot/`、一時生成物、資格情報をGitへ追加しない。
- ユーザーが明示しない限り、commitやPushを行わない。

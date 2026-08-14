# セーブ形式

`user://saves/save_v1.json` に次の3レイヤーを保存します。

- `player_account`
- `investigator`
- `scenario_session`

ルートに `save_version: 1` と保存日時を持ちます。書込みは一時ファイルを閉じてから既存ファイルを世代バックアップへ回し、最後に置換します。内部バックアップは `.bak1` から `.bak3` までです。

ロード時は現行のsave version 1だけを受け付け、未知の新しい版は拒否します。
save envelopeは変更せず、scenario snapshotの互換migrationをロード時に適用します。

- 旧canonical `"1"` を `"1.0"`へ正規化
- 旧check ID／単値targetを`check_id`／配列へ正規化
- `"prev"`を`return_to_previous_scene`へ変換
- ACTIVEなSCN_001 v0.1 snapshotをv0.2へ更新
- current scene、訪問済みflag、取得済み結果、全履歴を保持
- 済み判定・choiceを再実行しない
- 旧saveの`pending_rolls`へ不足している`check_id`、技能、目標値、SAN減少量を`roll_history`から補完する
- `roll_history`から独立した`roll`イベントを生成し、再ロード時にダイスやeffectを再実行しない
- ACTIVEな旧saveに`carried_items`がない場合だけ、探索者所持品から初回補完する
- 実行記録を`scenario_session.migration_log`へ保存

探索者作成途中は `player_account.investigator_creation_draft` に保存します。段階、
能力値候補、職業技能選択、職業／興味ポイント配分を保持し、正式確定時に削除します。

新規主人公のノクス初対面導線は `player_account.global_progress` の
`prologue_completed`、`prologue_stage`、`investigator_motive`、
`investigator_motive_label` に保存します。`prologue_stage` は `meeting`、`creation`、
`registered`、`complete` のいずれかです。これらはsave version 1内の任意追加フィールドです。
旧セーブに `prologue_completed` が存在しない場合は完了済みとみなし、初対面を割り込ませず、
進行中シナリオ、確定済み判定、選択結果をそのまま継続します。

新規探索者は、表示名キーの最終値 `investigator.skills` と技能IDキーの内訳
`investigator.skill_breakdown` を併存保存します。旧探索者に内訳がない場合は、
技能現在値を変えず、現在の基本値との差を `legacy_allocated_points` に移します。
職業ポイントと興味ポイントへの推測分割は行いません。この追加はsave version 1内の
後方互換フィールドとして扱い、ルートversionは上げません。

シナリオ中の一時状態は`temporary_statuses`、後続シナリオへ持ち越す状態は
`investigator.conditions`へ保存します。

`scenario_session.carried_items`は、その調査へ実際に持ち込んだ探索者所持品IDです。
開始支給品は選択されたものだけをセッション内itemへ追加します。持ち込んだ永続itemを
消費した場合は`carried_items`と`investigator.inventory`の両方から削除します。
この区分はsave version 1の後方互換フィールドであり、既存save envelopeは変更しません。

`roll_history`は確定済み判定の正本、`pending_rolls`は画面へまだ提示していない判定の一時キューです。
提示後は`pending_rolls`だけを消費し、`roll_history`と`event_log`は保持します。SAN判定の
`resource_loss`も確定rollへ保存するため、再開時の表示だけでSAN減少を再適用しません。

探索者の `LOST` は不可逆です。セッション終了後も歴代探索者の要約をPlayerAccountへ残します。

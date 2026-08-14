# Original Rule System Phase 3 実装報告

日付: 2026-08-13  
対象: Save / Player / Investigator Integration  
状態: **実装・service検証完了／既存UI未切替／canonical schema 2.0未凍結**

## 1. 結論

save version 2、version dispatcher、主人公model、探索者record collection、legacy normalizer、ACTIVE session runtime選択、複合scenario history、ロストarchive、3世代safe backupを、既存v1 SaveServiceを置換せず追加した。

Phase 3新規testは154 assertions、失敗0。Phase 1の214、Phase 2の734、既存v1の2,769 assertionsも全回帰で維持した。総計3,871 assertions、失敗0。

## 2. 変更ファイル

### 新規実装

- `scripts/save/v2/save_v2_model.gd`
- `scripts/save/v2/save_v2_validator.gd`
- `scripts/save/v2/legacy_save_loader.gd`
- `scripts/save/v2/save_v2_loader.gd`
- `scripts/save/v2/save_dispatcher.gd`
- `scripts/save/v2/investigator_registry_service.gd`
- `scripts/save/v2/safe_save_v2_service.gd`
- `scripts/save/v2/save_v2_facade.gd`
- `tests/save_v2_test_runner.gd`
- `docs/save_system_v2_spec.md`
- `docs/rule_system_v2_phase3_report.md`

### 更新文書

- `docs/original_rule_system_v1.md`
- `docs/investigator_creation_spec_v2.md`
- `docs/rule_system_v2_phase2_report.md`

既存`save_service.gd`、AppState、v1 UI、v1 ScenarioRunnerは変更していない。既存worktreeの未コミット差分も保持した。

## 3. Save v2構造

- root: save version、saved time、protagonist、investigators、active session、scenario history、migration log
- protagonist: ID、名前、Nox affinity、active investigator ID、頁資産、解放、ending、図鑑、archive、global progress
- investigators: ID keyのrecord collection
- record type: `original_v2`または`legacy_v1`
- active investigatorはID参照だけ
- active sessionとhistoryは`v<major>:<scenario_id>`を使用

完全構造は`save_system_v2_spec.md`を正本とする。

## 4. Dispatcher構造

```text
SaveV2Facade
├─ SafeSaveV2Service
│  └─ SaveDispatcher
│     ├─ LegacySaveLoader
│     └─ SaveV2Loader
├─ SaveV2Validator
└─ InvestigatorRegistryService
```

- versionなし／1: legacy normalizer
- version 2: v2 loader
- 未知version: reject
- load入口で正規化し、下流へversion分岐を散らさない

## 5. Migration内容

- 旧player account資産をprotagonistへ保持
- 元accountも完全snapshotとして保持
- 旧探索者を`legacy_v1`へ完全保存
- 旧STR、旧技能、SAN、MPを変換しない
- scenario/session major欠落を1として補完
- ACTIVE sessionだけをactiveへ設定
- 完了sessionもlegacy snapshotとして保持
- completion historyを`v1:<ID>`へ正規化
- resolved flags／roll historyを保持し、結果非再実行
- page fragments/pagesは0。遡及付与なし
- migration logへ変換なしを記録

loadだけでは元legacy fileを書き換えない。

## 6. Backup方式

- current、`.bak1`、`.bak2`、`.bak3`
- memory validation
- temporary write／flush／close
- temporary再読込validation
- 成功後だけbackup rotation
- temporaryをcurrentへrename
- rename失敗時はbackup復元を試行
- validation失敗ではcurrent／backupを一切変更しない
- loadはcurrentから3世代を順に検証
- backup復旧sourceを結果とmessageへ明記
- 全破損時だけfatal recovery状態

## 7. v1 ACTIVE session継続

Legacy normalizerは旧探索者とscenario snapshotをそのまま保存し、sessionに`schema_major: 1`と`scenario_key`を補う。runtime selectorはmajor 1を`legacy`、major 2を`original`として返す。

validatorはmajor 1 sessionに`legacy_v1` record、major 2 sessionに`original_v2` recordを要求する。このためv1 sessionがv2探索者／runtimeへ誤接続される状態を拒否する。

Phase 1のmigration guardにより、同一scenario IDでもv1 snapshotからv2 snapshotへの自動差替えは行わない。

## 8. Investigator archive

ロスト時にloss reason、lost time、last scenario、完全snapshotをarchiveへ保存し、active IDとactive sessionを解除する。record本体は永久ロスト状態でcollectionへ残り、再activationを拒否する。

主人公のNox affinity、頁資産、解放、ending、図鑑は変更しない。頁片付与は未実装だが、将来serviceを呼べるhookを用意した。

## 9. Phase 3 test

| suite | assertions | failures |
|---|---:|---:|
| Save / Player / Investigator | **154** | **0** |

検証範囲:

- no-version／v1／v2 dispatcher
- protagonist初期化、null／valid active reference
- v2 investigator完全round trip
- legacy STR／技能／SAN／MPの完全保持
- 自動能力変換なし
- v1 ACTIVE session／確定結果保持
- v1/v2同ID history共存
- cross-major blockとruntime mismatch reject
- loss、active解除、完全archive、復帰不可
- malformed save、invalid active、lost active reject
- temporary write、3世代backup、validation失敗時無変更
- current破損時backup fallback
- 全世代破損時fatal recovery result

### 全回帰

| suite | assertions | failures |
|---|---:|---:|
| Phase 1 Original Rule Core | 214 | 0 |
| Phase 2 Investigator Model | 734 | 0 |
| Phase 3 Save Integration | 154 | 0 |
| v1 core | 135 | 0 |
| v1 investigator creation / skills | 394 | 0 |
| v1 UI | 292 | 0 |
| SCN_001 | 327 | 0 |
| SCN_002 | 516 | 0 |
| SCN_003 | 1,105 | 0 |
| 総計 | **3,871** | **0** |

追加確認:

- `validate_scenarios.py`: DEV_TEST_001、SCN_001、SCN_002、SCN_003すべてOK
- Godot editor script scan: 成功
- main scene headless smoke: 成功
- canonical schema v1 SHA-256: `01A77EC749C817D2BC0D4089158DC1128D8B6B4E73572B17EBF280349F5900FD`（Phase 0～2基準値と一致）

## 10. 未実装

- AppStateと既存UIのSave v2切替
- v2探索者作成UI
- save migration確認UI／recovery UI
- Original Rule scenario runtime接続
- canonical schema 2.0／validator／importer
- SCN v2化
- 頁片報酬、scenario draw
- Export

## 11. Phase 4へ進む際の懸念点

- canonical scenario schema 2.0を設計する際、active sessionの必須fieldをSave v2 contractと一致させる必要がある。
- ending archiveは旧saveの文字列を完全保持している。v1/v2同ending IDの表示統合方針はschema凍結前に必要。
- legacy normalized payloadをいつSave v2として書き戻すかは、将来のmigration確認／recovery UIと合わせて決める必要がある。自動上書きは避ける。
- 既存AppStateは単一`investigator`を直接持つ。UI接続時はFacade経由でactive recordを解決し、v1 flowを一括置換しないadapterが必要。
- ACTIVE v1 session終了後にv2探索者作成へ移る導線はまだない。
- backup renameは同一filesystem内のGodot renameを使用する。プラットフォーム別の電源断耐性は将来実機testが必要。

## 12. 禁止事項確認

- canonical schema 1.0変更なし
- canonical schema 2.0凍結なし
- SCN_001/002/003 v2化なし
- v1探索者自動変換なし
- 探索者作成UI本実装なし
- Exportなし
- commitなし

Phase 3はここで停止する。

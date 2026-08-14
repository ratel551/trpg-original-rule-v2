# Save System v2 仕様

Status: **PHASE 3 IMPLEMENTED / UI NOT CONNECTED**  
更新日: 2026-08-13  
Save format version: `2`

この文書はOriginal Rule導入後も既存v1探索者・v1 ACTIVE sessionを破壊せず、新しいv2探索者を保存するためのsave envelope、dispatcher、migration、backup、archive契約を定める。

## 1. versionの分離

- `save_version`はゲーム全体の保存形式。
- `schema_major`は探索者またはscenarioのルール／schema世代。
- `save_version: 2`内に`schema_major: 1`のACTIVE scenarioを保存してよい。
- save_versionの欠落または1はLegacy loader、2はSave v2 loaderへ渡す。
- 未知のsave versionは拒否する。

## 2. Save v2構造

```json
{
  "save_version": 2,
  "saved_at": "ISO-8601",
  "protagonist": {
    "protagonist_id": "protagonist_...",
    "name": "主人公名",
    "nox_affinity": 0,
    "active_investigator_id": null,
    "page_fragments": 0,
    "pages": 0,
    "unlocked_scenarios": [],
    "ending_archive": [],
    "encyclopedia": [],
    "investigator_archive": [],
    "global_progress": {},
    "settings": {},
    "created_at": "ISO-8601",
    "updated_at": "ISO-8601"
  },
  "investigators": {
    "investigator_v2_...": {
      "record_type": "original_v2",
      "schema_major": 2,
      "snapshot": {}
    },
    "investigator_legacy_...": {
      "record_type": "legacy_v1",
      "schema_major": 1,
      "snapshot": {}
    }
  },
  "active_session": {},
  "scenario_history": {},
  "migration_log": []
}
```

## 3. 主人公と探索者

主人公はNox affinity、頁片、頁、scenario解放、ending記録、図鑑、探索者archive、global progressを所有する。探索者へこれらをコピーしない。

`active_investigator_id`は`investigators` collectionのkeyを参照する。探索者本体を主人公へ埋め込まない。次の状態ではnullを許可する。

- 新規ゲーム直後
- 探索者ロスト直後
- 新探索者登録前

参照IDが存在しない場合、またはロストrecordを指す場合、save validationは失敗する。

## 4. investigator record

### Original v2

```json
{
  "record_type": "original_v2",
  "schema_major": 2,
  "snapshot": {"schema_major": 2}
}
```

Phase 2のself-contained snapshotをそのまま保存する。能力、技能内訳、職業、派生値、growth points、inventory、magic、statuses、scenario history、loss、timestampをround tripする。masterから値を再計算しない。

### Legacy v1

```json
{
  "record_type": "legacy_v1",
  "schema_major": 1,
  "snapshot": {
    "attributes": {"STR": 10},
    "skills": {"目星": 60},
    "current_san": 50,
    "current_mp": 10
  }
}
```

旧探索者snapshotは完全複製し、`schema_major: 1`だけを補う。STR等を6能力へ、旧技能をv2技能へ、SAN/MPをerosion/focusへ変換しない。

## 5. dispatcher

```text
file JSON
   |
SaveDispatcher
   +-- save_versionなし / 1 -> LegacySaveLoader -> normalized Save v2
   +-- save_version 2       -> SaveV2Loader     -> normalized Save v2
   +-- その他               -> reject
```

画面やruntimeはsave version分岐を持たず、dispatcher後の正規化dataを扱う。

`SaveV2Facade`は新規game、load、save、探索者登録、activation、loss archiveをまとめた段階移行用入口である。既存v1 `SaveService`は置換せず、従来UIとLegacy runtimeのために維持する。

## 6. legacy migration

Legacy loaderは次を行う。

- save version欠落／1を受理。
- `player_account`からprotagonistを作り、元accountも`legacy_account_snapshot`へ保持。
- Nox affinity、ending、encyclopedia、global progress、settings、既存archiveを保持。
- page fragments/pagesは0。過去clearへ遡及付与しない。
- 旧探索者を`legacy_v1` recordへ完全保存。
- scenario/sessionのmajor欠落を1として補完。
- ACTIVE sessionだけを`active_session`へ置く。
- 完了済みsessionも`legacy_session_snapshot`へ完全保持。
- 完了scenario履歴を`v1:<scenario_id>`へ正規化。
- 確定flag、roll history、event historyを保持し、結果を再実行しない。
- migration logへ変換なし・遡及報酬なしを記録。

migrationは旧探索者の意味を変えない。正規化したpayloadを保存するかどうかは呼出側が明示的に決める。loadだけで旧ファイルを上書きしない。

## 7. ACTIVE sessionとruntime

`active_session`は次を必須とする。

- `schema_major`
- `scenario_id`
- `scenario_key = v<major>:<scenario_id>`
- `investigator_id`

runtime selector:

| schema major | investigator record | runtime |
|---:|---|---|
| 1 | `legacy_v1` | Legacy Runtime |
| 2 | `original_v2` | Original Rule Runtime |

v1 ACTIVE sessionは旧探索者と旧scenario snapshotのまま継続する。v2探索者作成を要求しない。同IDの最新版があってもcross-major snapshot migrationを禁止する。

## 8. scenario history

historyはscenario ID単独ではなく複合keyを使う。

```json
{
  "v1:SCN_001": {
    "schema_major": 1,
    "scenario_id": "SCN_001",
    "scenario_key": "v1:SCN_001"
  },
  "v2:SCN_001": {
    "schema_major": 2,
    "scenario_id": "SCN_001",
    "scenario_key": "v2:SCN_001"
  }
}
```

これにより同一saveでv1/v2の同IDを別履歴として保持できる。

## 9. 探索者registry API

`InvestigatorRegistryService`:

- `register_investigator(save, investigator, activate)`
- `activate_investigator(save, investigator_id)`
- `archive_lost_investigator(save, investigator_id, reason, lost_at, scenario_id)`

登録時はPhase 2 snapshotをvalidationし、重複IDと既にロストした探索者を拒否する。別探索者のACTIVE session中にactivationを切り替えない。

ロスト処理:

1. `loss.is_lost = true`
2. reason、lost_at、lost scenarioを保存
3. 未使用growth pointsを消去
4. `active_investigator_id = null`
5. ACTIVE sessionを外す
6. protagonistの`investigator_archive`へ完全snapshot付きsummaryを追加
7. protagonist資産は保持

ロストrecordはcollectionへ残るが再activationできない。任意の`loss_reward_hook`を設定できるが、Phase 3では頁片報酬を実装しない。

## 10. archive構造

```json
{
  "investigator_id": "investigator_v2_...",
  "name": "探索者名",
  "occupation": "記者",
  "schema_major": 2,
  "created_at": "ISO-8601",
  "lost_at": "ISO-8601",
  "loss_reason": "erosion_transformation",
  "last_scenario": "SCN_...",
  "summary_snapshot": {}
}
```

将来の歴代探索者UIはsummary fieldを使用でき、詳細表示では完全snapshotを参照できる。

## 11. safe writeとbackup

`SafeSaveV2Service`は`.bak1`～`.bak3`の3世代を使用する。

保存順序:

1. memory上のcandidateをSave v2 validation。
2. `<save>.tmp`へ全JSONを書込み、flush、close。
3. temporaryを再読込しdispatcher/validatorで検証。
4. 検証成功後だけbackupをローテーション。
5. currentを`.bak1`へ移動。
6. temporaryをcurrentへrename。
7. 最終rename失敗時は`.bak1`からcurrent復元を試みる。

validation失敗時はcurrentと全backupを変更せず、temporaryも残さない。

load順序:

1. current
2. `.bak1`
3. `.bak2`
4. `.bak3`

復旧時は`source`、`recovered: true`、service messageを返す。全世代が破損した場合だけ`fatal_recovery_required: true`を返す。ファイルが一つもない新規状態はfatal corruptionとは扱わない。

## 12. Save v2 validation

最低限を検証する。

- save version 2
- protagonist必須fieldとcontainer型
- investigators record型とsnapshot
- active investigator参照整合
- ロスト探索者のactive指定禁止
- active sessionのmajor、scenario ID、scenario key、investigator ID
- major 1とlegacy record、major 2とoriginal recordの組合せ
- composite scenario history key
- migration log型

旧saveのmajor欠落はLegacy loaderで1へ正規化してからvalidationする。すでにSave v2として書かれたACTIVE sessionでmajorが欠落している場合は破損として拒否する。

## 13. 未接続範囲

- 既存AppState/UIをSave v2へ切替えていない。
- v2探索者作成UIを実装していない。
- Original Rule scenario runtimeを接続していない。
- schema 2.0を凍結していない。
- 頁片報酬、scenario draw、Exportを実装していない。

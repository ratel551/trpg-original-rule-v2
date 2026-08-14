# シナリオ側への変更・確定依頼

Godot統合側からシナリオ正本へ直接変更は行わない。

## SCN_001

2026-07-27の原本v0.2更新で、従来の`SCN-REQ-001`〜`SCN-REQ-006`はすべて回答済み。

| ID | 確定内容 | 統合結果 |
|---|---|---|
| SCN-REQ-001 | SAN 4件の成功／失敗値 | canonical checkへ反映 |
| SCN-REQ-002 | 台所HP-1、`wound_minor`、HP+1、包帯消費 | hazard／first aid effectへ反映 |
| SCN-REQ-003 | e_linger SAN-1D3、`echo_of_empty_room` | ending effect／永続statusへ反映 |
| SCN-REQ-004 | 合鍵は説得／言いくるめ、代替は鍵開け／立花協力 | `skill_any`と3経路条件treeへ反映 |
| SCN-REQ-005 | 任意退去は対象scene未確定、現行ending構造を維持 | 要求metadataを保持、sceneは未有効化 |
| SCN-REQ-006 | 立花または手帳から連絡先取得 | item grantへ反映 |

現在残る原本上のopen questionは、`echo_of_empty_room`を後続シナリオで実際に使う条件だけである。
SCN_001自身の統合を妨げる未確定事項はない。

今後の変更時は`scenario.json`、該当Markdown、`validation.md`、
`integration_manifest.md`を同時更新し、既存IDを採番し直さないこと。

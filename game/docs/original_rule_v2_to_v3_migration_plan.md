# Original Rule v2 → v3 移行設計

Status: **VERTICAL SLICE IMPLEMENTED**
更新日: 2026-08-15

## 1. 移行方針

v3はv2の破壊的アップグレードではなく、独立game modeとして追加する。共存期間中はタイトルからv3とLegacyを選べる。v3が新メインループだが、v1/v2の削除、変換、save migrationは行わない。

## 2. 変更禁止

- canonical scenario schema 1.0
- `game/data/scenarios/`のcanonical scenario
- Original Rule v2 schema/runtime/save
- `save_v1.json`と`save_v2.json`
- 確定済み判定、選択、報酬の再実行防止
- 既存Theme/assetのライセンス情報

## 3. v3独立境界

| 対象 | v3 |
|---|---|
| ruleset | `original_rule_v3` |
| save | `user://saves/save_v3.json` |
| data | `game/data/v3/` |
| runtime | `game/scripts/v3/` |
| tests | `game/tests/v3_*` |
| entry | Title → `ORIGINAL RULE v3 / 一本の旅` |

共有するのはGodot project、フォント、Theme、背景、Nox立ち絵、汎用UI枠だけ。v2 Dictionaryやscenario runnerをv3 UIへ渡さない。

## 4. 旧設計からの正式変更

廃止:

- エリア選択、ノードマップ
- scenario選択中心の進行
- 出撃ごとのLv1 reset
- 地域Boss9体固定
- 通常run装備もすべて永続

正式仕様:

- 一本道Journey
- `先へ進む`ごとに必ず1イベント
- 未解決イベント中は再度進めない
- 深度10で固定Boss、撃破後は深度11
- Lv1 resetは死亡・再構成時のみ
- 通常装備と所持品はrun限定
- 魔法、永続遺物、知識、最高深度、Boss記録はpersistent

## 5. 実装チェックポイント

### Checkpoint 1: Rule/Data

8能力、配分、派生値、成功率、D100、data validator。

### Checkpoint 2: Journey

Journey state、Event Director、選択条件、success/failure effects、transaction idempotency、深度10 Bossと深度11。

### Checkpoint 3: Battle

速度順、同速player優先、攻撃、魔法、item、防御、逃走、命中、critical、1～2体、Boss予兆、XP/level。

### Checkpoint 4: Save/Death

save v3 envelope/validator、atomic write/3 backup、Journey/battle/RNG snapshot、death/reconstruction、persistent/run境界、v1/v2非干渉。

### Checkpoint 5: UI

v3専用screen coordinator、13画面、既存Theme/asset再利用、PC 1600×900 screenshot。AppControllerは入口と背景shellだけを担当。

### Checkpoint 6: Regression

v3全suite、vertical slice完走、v1/v2代表suite、通常起動smoke。

## 6. Save移行

v1/v2 → v3 migrationは行わない。v3は新規主人公を作る。旧saveの能力、技能、装備、頁、scenario進行をv3へ暗黙変換しない。

```json
{
  "save_version": 3,
  "ruleset_id": "original_rule_v3",
  "profile": {},
  "active_run": {},
  "reward_ledger": [],
  "metadata": {}
}
```

`profile`がpersistent、`active_run`がrun限定。死亡確定後は`active_run`を消去し、再出発時にLv1の新runを作る。

## 7. AppController移行

既存`app_controller.gd`へv3ロジックを追加しない。Title menu、背景切替、終了signalだけ接続し、画面遷移は`V3GameScreen`、ゲーム処理は`V3GameFlow`へ隔離する。Legacyの`AppState`、scenario session、original flowはv3の状態保持に使わない。

## 8. Asset移行

再利用:

- Nox office/background
- Nox normal portrait
- archive/dialogue/sidebar/choice frames
- Noto Serif CJK JP / EB Garamond
- brass/parchment/boundary colors

v3 UI文字、HP、MP、侵食、能力、成功率はGodot Fontで描画する。画像へ焼き込まない。NoxをBattle participantとして表示しない。

## 9. Test gate

- 8能力ID、範囲、合計
- 派生式
- 成功率clampと再現可能D100
- event生成保証、同カテゴリ3連続禁止
- depth10 Boss/depth11
- speed/defend/hit/critical/magic
- death/Lv1 reconstruction
- persistent保持/run消去
- save v3 roundtripとbackup
- v1/v2 save path非干渉
- Titleからv3起動
- 13画面描画
- v1/v2 regression

## 10. ロールバック

v3は新規ディレクトリとTitle entryに分離される。重大障害時はTitleのv3 entryを非表示にし、Legacyをそのまま起動できる。v1/v2 data/saveを変更しないことがロールバック条件である。

## 11. 次段階

1. 戦闘演出、敵立ち絵、SE/BGM
2. event/enemy/item/spell content追加
3. Boss報酬のpersistent選別
4. 状態異常と武器固有技
5. より深いdepth帯と追加Boss
6. balance playtest

最終Boss、全地域、Mobile、Legacy削除は別承認とする。

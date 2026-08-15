# Original Rule v3 Vertical Slice 実装報告

更新日: 2026-08-15
状態: 実装・自動テスト・PC 1600×900撮影完了
対象ruleset: `original_rule_v3`

## 完成したゲームループ

`Noxの部屋 → 死亡した主人公の再構成 → 8能力へ12点配分 → Nox診断 → 出発 → 先へ進む → 必ず1イベント → 判定／戦闘／報酬 → 深度10 Boss → 撃破 → 深度11`

途中で死亡した場合はNoxの部屋へ戻り、Lv1・run初期状態から再出発する。魔法、遺物、境界知識、最高深度、Boss撃破記録は保持する。

## 実装領域

- 8能力: `strength`, `constitution`, `willpower`, `agility`, `appearance`, `size`, `intelligence`, `knowledge`
- 初期値3、追加12点、範囲3～8、合計36
- HP、MP、物理／魔法防御、速度、回避の派生値
- 成功率事前表示、再現可能D100、能力条件による選択肢非表示
- success／failure effectsとtransaction単位の二重適用防止
- 重み付きEvent Director、戦闘連続抑制、同カテゴリ3連続禁止、低HP・Boss前補正
- 1～2体の速度順戦闘、攻撃、魔法、道具、防御、逃走、critical、Boss予兆
- XPとrun中のlevel up
- death／reconstruction、persistent/run境界
- 独立`save_v3.json`、validation、atomic write、3世代backup、RNG・Journey・battle snapshot
- v3専用PC UI 13画面とタイトル入口

## 実装データ

イベント:

- 道を塞ぐ影（battle）
- 二つの足音（battle・2体戦）
- 鍵のない小箱（treasure）
- 終わりのない図書館（library）
- 最後の灯の町（town）
- 逆さに降る雨（anomaly）
- 第一境界・門守（depth 10 boss）

敵:

- 境界を嗅ぐ獣
- 頁を失った学徒
- 灯喰らい
- 第一境界の番人

装備・道具:

- 境界鋼の剣、薄明の短剣、綴じ木の杖
- 旅人の外套
- 空白の額縁（persistent relic）
- 赤い薬液、青い薬液

魔法:

- 熾火の槍
- 縫合の言葉
- 黒頁の開示（禁呪・侵食あり）

## 画面

Nox Introduction、Ability Allocation、Nox Diagnosis、Hub、Journey、Normal Event、Ability Check、Battle、Treasure、Library、Town、Boss、Death / Reconstructionを実装した。UIは既存Theme、正式フォント、真鍮枠、背景、Nox立ち絵を再利用し、ruleやsave処理は持たない。

PC 1600×900レビュー画像13枚:

`game/docs/screenshots/original_rule_v3_vertical_slice_2026-08-15/`

## Saveと互換性

- v3: `user://saves/save_v3.json`
- v1/v2からのmigration: なし
- v1/v2 saveへの書込み: なし
- canonical scenario schema 1.0、既存scenario本文: 変更なし
- v1/v2はタイトルから引き続き開始可能

## 検証結果

v3専用:

| runner | assertions | failures |
|---|---:|---:|
| `v3_rule_test_runner.gd` | 34 | 0 |
| `v3_journey_test_runner.gd` | 94 | 0 |
| `v3_battle_test_runner.gd` | 17 | 0 |
| `v3_save_flow_test_runner.gd` | 24 | 0 |
| `v3_ui_test_runner.gd` | 44 | 0 |
| `v3_vertical_slice_test_runner.gd` | 66 | 0 |
| 合計 | 279 | 0 |

全回帰はv1/v2/v3の33 suites、5,153 assertions、失敗0。vertical slice runnerで深度1～10、Boss撃破、深度11解放を実証した。通常起動smokeも成功。

## 未実装

- 最終Bossとエンディング
- 複数地域、長期run向けイベント量、敵・装備・魔法の十分なバリエーション
- 恒久成長の最終経済とメタ進行UI
- production品質のv3固有背景、敵立ち絵、VFX、BGM、SE、音声
- PC実機での長時間バランス・操作テスト
- Mobile UI
- Windows Release Export

## 次の推奨作業

まずPC実機で深度1～11を複数ビルドで手動プレイし、戦闘テンポ、回復／MP経済、イベント反復感、Boss難度を計測する。その結果を基にイベント・敵・報酬を増やし、恒久成長と次のBoss帯を実装する。

この作業ではcommit／pushを行っていない。

## 旧v2回帰テストのフレーク調査

2026-08-15、`original_vertical_slice_test_runner.gd`の再現性を調査した。

- 修正前・現ブランチ: 10回中2回成功、8回失敗
- 修正前・main相当`4080189`: 10回中1回成功、9回失敗
- 失敗結果: `choice_climax_release`が`{"success":false,"error":"choice_conditions_not_met"}`を返し、その後の`ending.lost`参照で停止
- 原因: scenario開始時の`FixedRandom`はsave再開後に引き継がれず、`load_game()`が既定の`OriginalRandomSource.new()`を生成して`randomize()`するため、終盤の探索・理解判定が実乱数になっていた
- 切り分け: suiteごとに独立したAPPDATAを使用してsave残骸と共有状態を除外。main worktreeでも同じ現象を確認。v3コードから対象v2 runtimeへの依存はない
- 修正: save再開直後にテスト用`FixedRandom.new([1, 1])`を再注入。期待値、scenario、v1/v2 runtime仕様は変更していない
- 修正後単体: 20回中20回成功、失敗0
- 修正後v3専用: 279 assertions、失敗0
- 修正後全回帰: 33 suites、5,153 assertions、失敗0

調査・修正後もcommit／pushは行っていない。

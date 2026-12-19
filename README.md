# all-about-skill-tree

スキルツリーとビルドに特化した、Brotato 風のアクションゲーム（Godot 4.7）。

Brotato ではショップの武器・アイテムとキャラクターの初期性能でビルドが変わる。本作ではそれを、Diablo や Path of Exile 2 のような **スキルツリー** と（今後入れる）**装備のドロップ** に置き換える。スキルツリーはシードから毎回ランダムに生成される。

## 遊び方

- ツリー画面: 左にステータス、中央にスキルツリー、右に装備とインベントリが並ぶ。ノードにカーソルを合わせると効果が出る。緑のノードをクリックで取得。マウスホイールで拡縮、ドラッグで移動
- ウェーブ: WASD／矢印キーで移動、攻撃は自動。制限時間まで生き延びればクリア
- 途中経過はウェーブの合間に自動で保存され、次に起動したときに「続きから」を選べる。ウェーブの途中で閉じると、そのウェーブの始めに戻る
- 敵を倒すと、ときどき武器・防具・指輪が落ちる。近づくと拾い、ツリー画面のインベントリでドラッグ＆ドロップかクリックで装備する
- 同じ種類・同じレアリティのアイテムは、重ねて放すか右クリックで合成でき、1つ上のレアリティになる。レベルが高いほど、高いレアリティが落ちやすい
- ランは簡素な初期装備（コモンの短弓と革の鎧）を着けて始まる
- 左のステータス一覧の行にカーソルを合わせると、何に効くか・基礎値からの変化・その値の内訳（基礎値・スキルツリー・ノータブル・装備ごとの効果）が出る
- 敵を倒してレベルを上げるとスキルポイントがもらえる。10ウェーブで1回のランが完走
- Esc で一時停止

## 開発

テスト駆動開発（GUT）で進めている。Godot の実行ファイルは `tools/find_godot.sh` が探す。

```bash
tools/run_tests.sh                          # 全テスト（ヘッドレス）
tools/run_tests.sh -gselect=test_stage.gd   # ファイルを指定
tools/dump_tree.sh --depth=4                # シーンツリーをテキストで出力
tools/screenshot.sh "--do=wait:10;shot:<絶対パス>.png" --depth=0   # 見えないデスクトップでスクショ
```

詳しい使い方は `.claude/skills/godot-run/SKILL.md`。

## ドキュメント

- [todo.md](todo.md): ステップごとのテストリストと今後のアイデア
- [docs/vocabulary.md](docs/vocabulary.md): PoE2・Brotato などの効果の語彙と、本作での扱いの対応表

## 構成

| パス | 内容 |
|---|---|
| `src/stats.gd` | ステータスの定義と計算（flat / increased / more / override / convert） |
| `src/skill_tree_generator.gd` | シードからスキルツリーを生成する |
| `src/item.gd` / `src/item_generator.gd` | アイテムと、その生成（種類とレアリティで性能が決まる） |
| `src/run_save.gd` | ランの途中経過の自動保存（`user://run.json`） |
| `src/node_tooltip.gd` / `src/stat_info.gd` | 説明のカードと、ステータス・武器の性能の説明文 |
| `src/inventory.gd` / `src/equipment.gd` / `src/item_merge.gd` | マス目のインベントリ、装備欄、合成 |
| `src/stage.gd` | ウェーブ（戦闘）のロジック。描画から切り離してテストする |
| `src/stage_view.gd` / `src/skill_tree_view.gd` / `src/inventory_view.gd` | 戦闘画面・ツリー画面・インベントリの描画 |
| `src/main.gd` | 画面の組み立てと進行 |
| `test/unit/` | GUT のテスト |
| `tools/` | テスト実行・シーンツリーの出力・スクショのスクリプト |

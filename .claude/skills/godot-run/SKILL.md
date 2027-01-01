---
name: godot-run
description: all-about-skill-tree の Godot をヘッドレスで動かす手順。GUT テストの実行（全体・ファイル指定・テスト名指定）、シーンを起動して入力（キー・マウス・メソッド呼び出し）を流したあとのシーンツリーをテキストで取得する動作確認、見えないデスクトップでのスクリーンショット撮影に使う。テストを回すとき、実装後に実際のゲームで動くか確かめたいとき、見た目を確認したいときに使う。
---

# godot-run

Godot は原則 **ヘッドレス** で実行する（ウィンドウを開かない）。描画の見た目の確認が必要なときだけ `tools/screenshot.sh` で撮影する。
スクリーンショットは必ず `tools/screenshot.sh` でとること。ゲームを普通に起動して撮ってはならない（ウィンドウが前面に出て、ユーザーの作業の邪魔になる）。
スクリプトはどれも Bash で、プロジェクトルートを自動で解決するのでどこから実行してもよい。

## Godot の場所

`tools/find_godot.sh` が以下の順で探す。パスを直書きしないこと。

1. 環境変数 `GODOT`
2. PATH 上の `godot` / `godot4`
3. よくある設置場所（`C:\Tools\Godot*` など。Windows ではコンソール版 `*_console.exe` を優先）

Linux（クラウドの環境）で見つからない場合は `tools/install_godot_linux.sh` で入れる。
それ以外で見つからない場合は推測で探し回らず、ユーザーに `GODOT` の設定を依頼する。

## テスト実行

```bash
tools/run_tests.sh                          # test/ 以下の全テスト
tools/run_tests.sh -gselect=test_stage.gd   # ファイル指定
tools/run_tests.sh -gunit_test_name=move    # テスト名の部分一致
```

- 事前に `--import` を実行するので、新規 `class_name` を追加した直後でも正しく解決される。
- 出力の末尾の Totals（Tests / Passing Tests）を確認する。`| tail -20` で要約、失敗時は `| grep -B2 -A10 "\[Failed\]"` で詳細。
- Red の確認では「失敗したこと」だけでなく **失敗理由のメッセージ** が意図どおりかを確認する。

## 動作確認（シーンツリーの取得）

```bash
tools/dump_tree.sh [options]
```

| option | 意味 |
|---|---|
| `--scene=res://...` | 起動するシーン（既定: `project.godot` の main_scene = `res://main.tscn`） |
| `--do=<steps>` | `;` 区切りの入力シナリオ（下表） |
| `--root=<NodePath>` | 出力するサブツリーの起点（シーンルートからの相対） |
| `--depth=<n>` | 出力する最大深さ |
| `--props=a,b` | 追加で出すプロパティ（持っているノードのみ表示） |
| `--frames=<n>` | シナリオ開始前に待つフレーム数（既定 2） |

| step | 動作 |
|---|---|
| `key:SPACE` | キーを押して離す（`W`, `ESCAPE` など） |
| `action:ui_accept` | InputMap のアクションを押して離す |
| `move:400,300` / `click:400,300` / `rclick:400,300` | ビューポート座標でマウス操作 |
| `moveto:<NodePath>` / `clickon:<NodePath>` | ノードの画面位置へマウス移動 / 左クリック（カメラ変換込み） |
| `mdrag:400,300,500,250` | 中ボタンを押したまま 1点目→2点目へドラッグ |
| `wait:10` | フレーム待機 |
| `call:_start_stage` / `call:Path/method` | メソッドを呼んで戻り値を表示（引数なしのみ。パスを省くとシーンルート） |
| `script:res://tools/scenarios/x.gd` | シナリオの `run(scene)` を実行（await 可）。キーの押しっぱなしや複数フレームの観察など、ステップで書けない操作に使う |
| `shot:<絶対パス.png>` | 画面を PNG に保存（screenshot.sh で起動したときのみ） |

各ノードは `名前 (class_name:組み込みクラス)` と、既定値から変わったものだけ
（`pos` / `rot` / `scale` / `rect` / `text` / `HIDDEN` / `modulate` / `z` / `color`）を表示する。

```bash
tools/dump_tree.sh --depth=4                          # ツリー画面の構成
tools/dump_tree.sh "--do=call:_start_stage;wait:60" --depth=1   # ウェーブを始めて1秒後
tools/dump_tree.sh "--do=call:_start_stage;key:ESCAPE" --depth=4  # 一時停止メニュー
```

### このプロジェクトでよく使う操作

- ウェーブを始める: `call:_start_stage`（ツリー画面の「ウェーブ N へ」ボタンと同じ）
- 一時停止メニュー: `key:ESCAPE`
- ウェーブ中のデバッグ表示（湧き方のグラフと敵の内訳）: `key:F3`
- UI はコードで組み立てているので、ノード名は `@Button@327` のような自動名になる（下の注意を参照）

### シナリオ
`tools/scenarios/` に `extends RefCounted` で `func run(scene: Node) -> void` を持つスクリプトを置く。
`scene` は起動したシーンのルート。観察結果は `print` で出力する。追加したらこの一覧に一行で説明を書く。

- `visual_stage_range.gd`: 見た目確認用。射程と素早さを伸ばしてウェーブを始め、射程の端に倒れない的を2体置いて弾を撃たせる（射程の円と飛んでいる弾を撮る）。環境変数 `RANGE` で射程に足す値（既定 200）、`PROJECTILES` で投射物の数（既定 1）、`PIERCE` で貫通（既定 0）
- `hover_node.gd`: ツリー画面で、環境変数 `KIND`（small / notable / keystone、既定 keystone）のいちばん外側のノードにマウスを合わせ、ツールチップの表示状態と文章を出力する。**screenshot.sh で動かす**（下の注意を参照）。環境変数 `NAME`（例: `確実な一撃`）を渡すと、その名前のノードを持つシードでツリーを作り直してから合わせる
- ツリー画面で `key:F3` を送ると、見えない親（ピンク）と全員の遺伝子のアイコンを出す（ウェーブ画面の F3 は湧き方のグラフ）
- `give_points.gd`: ツリー画面に切り替え、スキルポイントを環境変数 `POINTS`（既定 3）だけ持たせる（取得可能なノードの見た目の確認用）
- `hover_node.gd` に `CLICK=1` を付けると、合わせたあとに左クリックし、取得できないときのメッセージの表示状態を出力する
- `hover_stat.gd`: ツリー画面で、右のステータス一覧の環境変数 `STAT`（既定 attack）の行にマウスを合わせ、内訳のツールチップを出力する。**screenshot.sh で動かす**。先に `unlock_random.gd` を流すとノードの効果も内訳に入る
- `finish_stage.gd`: 環境変数 `STAGE`（既定 10＝最後のウェーブ）をクリアした直後の状態を作り、ツリー画面に戻ったあとの次のウェーブ・ルート・メッセージを出力する。ランの完走の確認に使う（ヘッドレスで動く）
- `unlock_random.gd`: 環境変数 `COUNT`（既定 12）個のノードを、取得できるものからランダムに取得する（`SEED` で固定）。ステータス表示の確認に使う
- `loot_stage.gd`: 環境変数 `STAGE`（既定 5）のウェーブを `COUNT` 個（既定 6）のアイテムを拾ってクリアした状態にし、インベントリの中身を出力する。`EQUIP=1` で左上のアイテムをクリックして装備し、ステータスの変化を出力する。`HOVER=x,y` でそのマスのアイテムの説明を出す。`EQUIP_ALL=1` で空いている装備欄にすべて装備する。`DRAG=x1,y1:x2,y2` でマス (x1, y1) のアイテムを掴んで (x2, y2) まで動かしたところで止める（どれもスクショ用）。`SHIFT=1`（`HOVER` と一緒に使う）で最後に Shift を押し、装備中のアイテムとの比較の説明を出す。`SEED` で乱数を変える
- `visual_enemies.gd`: 見た目確認用。ウェーブ（`STAGE`、既定 8）を `SECONDS` 秒（既定 15）湧くに任せ（プレイヤーは倒れない）、突進の溜め・弾を撃つ敵・盲目と毒の敵を近くに置いて F3 のデバッグ表示（湧き方のグラフ）を出す
- `debug_console.gd`: 見た目確認用。ツリー画面で開発用のコマンド欄（`/` で開く）を開き、環境変数 `CMD`（`;` 区切り、既定 `give burst_rifle rare;wave 6;help`）を打った状態にする
- `visual_weapon.gd`: 見た目確認用。環境変数 `WEAPON`（既定 burst_rifle）の武器（`RARITY`、既定 rare）を持ってウェーブを始め、近くに倒れない的を3体置いて撃たせる（連射や散弾の撃ち方を撮る）
- `show_weapons.gd`: 見た目確認用。インベントリに武器を1種類ずつ（入るだけ）並べる。レアリティは `RARITY`（common / uncommon / rare / epic / legendary、既定 legendary）
- `visual_burst.gd`: 見た目確認用。撃破で衝撃波が出る効果を付けて敵に囲まれた状態で始め、衝撃波の輪が出たところで止める
- `zoom_tree.gd`: 見た目確認用。ツリーを `STEPS`（既定 6）目盛り拡大する。`AT=x,y`（ツリーの表示領域に対する割合、既定 0.5,0.5）がカーソルの位置
- `merge_items.gd`: 合成の確認用。合成できるアイテムを入れたインベントリで、`RIGHT=x,y`（既定 0,0）のマスを右クリックし、装備・インベントリ・攻撃力を出力する。`HOLD=x1,y1:x2,y2` なら掴んで動かしたところで止める（スクショ用）
- `sound_log.gd`: 効果音の確認用。ウェーブを環境変数 `SECONDS`（既定 8）秒遊ばせて鳴った効果音の回数を出し、続けてツリー画面のボタン・取得できないノード・装備の変更で鳴る音を出す（ヘッドレスで動く）
- `dpm_growth.gd`: ツリーのノードを取った数（0〜40）ごとに、ランダムに取ったときのプレイヤーの DPM の平均を出す（必要 DPM の曲線を決める材料。ヘッドレスで動く）。`SEEDS`（既定 8）で平均するシードの数
- `hover_skill.gd`: 見た目確認用。ツリー画面で、スキル列の1つ目の枠に環境変数 `SKILL`（既定 slam）を入れて説明を出す。`WEAPON=1` なら先頭の武器の初期スキルの説明を出す。`EQUIP`（例: `sword`）で先にコモンの武器へ持ち替える。**screenshot.sh で動かす**
- `hold_alt.gd`: 見た目確認用。Alt を押したままにし、詳しくなった説明の文章を出す（先に `hover_skill.gd` などで説明を出しておく）。**screenshot.sh で動かす**
- `visual_hud.gd`: 見た目確認用。スキル列に叩きつけ・烙印を入れてウェーブ（`STAGE`、既定 4）を `SECONDS` 秒（既定 6）遊ばせ、画面の下のスキルバー（スキル・HP・EXP）を出す（プレイヤーは倒れない）
- `simulate_runs.gd`: 難しさの調整用（ヘッドレスで動く）。自動操縦でランを `RUNS` 回（既定 10）通しで遊び、ウェーブごとの到達・クリアの数、ウェーブの始めの DPM と必要 DPM の比、画面上の敵の最大数、撃破数と落ちたアイテムの数の平均を出す。`SEED`（既定 1）からランごとにツリーを作り直す。遊んでいる途中のセーブは上書きしない。10回で約2分
- `hover_battle_skill.gd`: 戦闘中のスキルバーの、環境変数 `SLOT`（既定 0）番目の枠にマウスを合わせ、カーソルの下の部品と説明の表示状態・文章を出す。**screenshot.sh で動かす**
- `play_synth.gd`: 合成した曲の確認用。曲を流して時計とテンポの変わり目（BPM 120 → 150）を出し、すべてのパートの16小節を書き出す時間（初めての合成と、使い回すとき）を測る。`OUT`（フォルダの絶対パス）で、楽器が1つずつ増える32小節（synth_demo.wav）と、戦闘 → ショップ → 戦闘の10小節（calm_demo.wav）を書き出す（ヘッドレスで動く）
- `visual_drops.gd`: 見た目確認用。ウェーブ（`STAGE`、既定 5）を始め、プレイヤーの周りにコモンからレジェンダリーまでのアイテムを落とす（レアなほど曲の大きな区切りまで待って現れる。現れるまでは小さな光る点。小節の頭まで待つので、全部そろうのは最大2秒後）。`END=1` で敵を置いて残り時間をほぼ0にし、クリアの演出を見せる

## スクリーンショット（描画の確認）

```bash
tools/screenshot.sh "--do=wait:10;shot:<scratchpad の絶対パス>/tree.png;call:_start_stage;wait:300;shot:<scratchpad の絶対パス>/stage.png" --depth=0
```

- 引数は dump_tree.sh と同じで、`shot:<絶対パス.png>` ステップで画面を保存する（Read で画像を見られる）。1回の起動で何枚でも撮れる。
- Windows では見えない別のデスクトップで起動する（`tools/run_hidden.ps1`）ので、ウィンドウは画面に出ず、フォーカスも奪わない。
- Linux では仮想ディスプレイ（`xvfb-run`）の中で起動する。画面も GPU も要らないので、クラウドの環境でもそのまま撮れる。
- 音は出ない（`--audio-driver Dummy` で起動する）。ヘッドレスの dump_tree.sh・run_tests.sh も同じく無音。
- 解像度は環境変数 `RESOLUTION`（既定 1280x720）。環境変数 `TIMEOUT`（秒、既定 120）を過ぎたら強制終了する。
- 出力（シーンツリーや `print`）はゲームの終了後にまとめて表示される。

## 注意

- 動的に生成したノードは `@Button@327` のような自動名になる。番号は構成が変わるとずれるので、
  一度 `--depth` 付きで出力して名前を確かめてから `moveto:` / `clickon:` に使う。
- ヘッドレスでは描画されない。`_draw()` の実際の見た目は screenshot.sh で確認する。
- **マウス操作はヘッドレスでは確かめられない**。ウィンドウの大きさが 0 になり、マウスの座標が正しく変換されないため。マウスを使う確認は screenshot.sh（描画あり）で動かし、結果は `print` やシーンツリーで見る。
- マウスの入力イベントは **ウィンドウの座標** で送る。画面の伸縮（stretch）があるので、キャンバスの座標には `scene.get_viewport().get_final_transform()` を掛ける（`move:` / `click:` ステップはウィンドウの座標として扱われる）。
- 最初のマウス移動は「ウィンドウに入った」扱いになり、ホバーの判定に届かない。数フレームに分けて何回か送る（`tools/scenarios/hover_node.gd` 参照）。
- 見えないデスクトップでは OS のカーソル位置が壊れた値になるので、`get_global_mouse_position()` に頼るコードはそこで正しく動かない。入力イベントの位置を使う。
- ツール本体は `tools/dump_scene_tree.gd`。足りない機能はそちらに追加する。`tools/*.sh` を変えたら `tools/test/test_tools.sh` を流す（Linux 用）。
- `tools/run_hidden.ps1` は ASCII のみで書くこと（Windows PowerShell 5.1 は BOM なし UTF-8 を読み違える）。


extends GutTest
## 開発用のコマンド（マインクラフトのコマンドに倣う）。開発中の実行（OS.is_debug_build）だけで使え、
## アイテムを手に入れる・次のウェーブを変える・ポイントやクレジットを足す・無敵にする、などを1行で行う。

const SCREEN := Vector2i(1152, 648)
const SAVE := "user://test_run.json"

var main: Control


func before_each():
	RunSave.path = SAVE
	RunSave.remove()
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	viewport.size = SCREEN
	main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	viewport.add_child(main)
	var stage := Stage.new([], 1, 1)
	stage.state = Stage.State.CLEARED
	main._on_stage_finished(stage)
	await wait_process_frames(3)


func after_each():
	RunSave.remove()
	RunSave.path = RunSave.DEFAULT_PATH


func test_giveで指定した種類とレアリティのアイテムがインベントリに入る():
	var result := DebugCommands.run(main, "give burst_rifle rare")

	var item: Item = main._inventory.items.back()
	assert_eq([item.base_id, item.rarity], ["burst_rifle", "rare"])
	assert_string_contains(result, "三連銃")


func test_giveでレアリティを省くとコモン():
	DebugCommands.run(main, "give short_bow")

	assert_eq(main._inventory.items.back().rarity, "common")


func test_giveで知らない種類や出ないレアリティはエラーを返し何も入れない():
	var before: int = main._inventory.items.size()

	assert_string_contains(DebugCommands.run(main, "give nothing"), "nothing")
	assert_string_contains(DebugCommands.run(main, "give double_barrel common"), "common")
	assert_eq(main._inventory.items.size(), before)


func test_waveで次に遊ぶウェーブを変える():
	DebugCommands.run(main, "wave 6")

	assert_eq(main._stage_number, 6)
	assert_eq(main._start_button.text, "GO（ウェーブ 6 / 10）")
	DebugCommands.run(main, "wave 99")
	assert_eq(main._stage_number, StageRoute.LENGTH, "最後のウェーブより先には行かない")


func test_pointsとcreditsで足す():
	var points: int = main._allocation.points
	var credits: int = main._shop.credits

	DebugCommands.run(main, "points 5")
	DebugCommands.run(main, "credits 30")

	assert_eq(main._allocation.points, points + 5)
	assert_eq(main._shop.credits, credits + 30)


func test_godで無敵になり次のウェーブではダメージを受けない():
	DebugCommands.run(main, "god")
	main._start_stage()
	var stage: Stage = main._stage_view.stage

	stage._hurt_player(50.0, {})

	assert_eq(stage.player_hp, stage.player_max_hp)
	assert_string_contains(DebugCommands.run(main, "god"), "解除")
	main._show_tree_screen()


func test_知らないコマンドは使えるコマンドを返す():
	var result := DebugCommands.run(main, "fly")

	for command in DebugCommands.COMMANDS:
		assert_string_contains(result, command)


func test_skillで指定した枠にスキルを入れる():
	var result := DebugCommands.run(main, "skill thorn_wall 2")

	assert_eq(main._skills[1], "thorn_wall")
	assert_string_contains(result, "とげの壁")
	assert_eq(main._skill_bar.entries[1]["skill"], "thorn_wall", "スキルバーの表示も替わる")


func test_skillで枠を省くと2番目の枠に入れる():
	DebugCommands.run(main, "skill blast")

	assert_eq(main._skills[1], "blast")


func test_skillで知らないスキルや枠の外はエラーを返し何も変えない():
	var before: Array[String] = main._skills.duplicate()

	assert_string_contains(DebugCommands.run(main, "skill fireball"), "知らないスキル")
	assert_string_contains(DebugCommands.run(main, "skill blast 5"), "枠")
	assert_eq(main._skills, before)


func test_skillの補完はスキル名を補う():
	assert_eq(DebugCommands.complete("sk"), "skill ")
	assert_eq(DebugCommands.complete("skill th"), "skill thorn_wall ")
	assert_true(DebugCommands.candidates("skill ").has("potion"))


func test_Tabの補完はコマンド名とアイテムの種類とレアリティを補う():
	assert_eq(DebugCommands.complete("gi"), "give ")
	assert_eq(DebugCommands.complete("give burst"), "give burst_rifle ")
	assert_eq(DebugCommands.complete("give burst_rifle le"), "give burst_rifle legendary ")
	assert_eq(DebugCommands.complete("give lo"), "give long_bow ")
	assert_eq(DebugCommands.complete("give l"), "give l", "候補が複数あって共通の続きもなければそのまま")
	assert_true(DebugCommands.candidates("give l").has("lightning_shiv"))


func test_起動時の引数のコマンドをセミコロンで区切って順に実行する():
	DebugCommands.run_args(main, ["--foo", "--cmd=give revolver epic;wave 4"])

	assert_eq(main._inventory.items.back().base_id, "revolver")
	assert_eq(main._stage_number, 4)


func test_スラッシュでコマンド欄が開きEnterで実行してEscで閉じる():
	var console: DebugConsole = main._debug_console
	assert_false(console.visible)

	var slash := InputEventKey.new()
	slash.keycode = KEY_SLASH
	slash.pressed = true
	main._unhandled_input(slash)
	assert_true(console.visible)

	console.submit("points 2")
	assert_string_contains(console.log_text(), "points 2")
	console.close()
	assert_false(console.visible)


func test_Enterで実行したあともコマンド欄で続けて打てる():
	var console: DebugConsole = main._debug_console
	console.open()
	console._line.text = "points 1"
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true

	console.get_viewport().push_input(enter)
	await wait_process_frames(2)

	assert_string_contains(console.log_text(), "points 1", "実行した")
	assert_true(console._line.has_focus(), "フォーカスを残す")
	assert_true(console._line.is_editing(), "クリックし直さなくても打てる")

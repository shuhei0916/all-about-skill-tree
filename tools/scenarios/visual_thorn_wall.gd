extends RefCounted
## 見た目確認用。工学9（一度に4枚）でスキル列をとげの壁・吹き飛ばしにしてウェーブを始め、輪の中と外に敵を置く。
## 輪の中の敵が吹き飛ばされて板に激突し（隙間に飛んだ敵は抜ける）、外の敵が板の外で止まり隙間から入ってくるところを見る。
## 撮る瞬間は引数で選ぶ: 環境変数 THORN_WAIT（フレーム数。既定 50）


func run(scene: Node) -> void:
	scene._start_stage()
	var view: StageView = scene._stage_view
	var stage := Stage.new([{"type": "flat", "stat": "engineering", "value": 9}], 1, 1)
	stage.spawning = false
	stage.skills.assign(["thorn_wall", "blast", "", ""])
	stage.beat_grid = BeatGrid.new(Stage.DEFAULT_BPM, Stage.SKILL_INTERVAL)
	view.start(stage)
	for i in 6:
		var inner := stage.spawn_enemy(stage.player_position + Vector2(70, 0).rotated(TAU * i / 6.0))
		inner.move_speed = 0.0
	for i in 12:
		stage.spawn_enemy(stage.player_position + Vector2(260, 0).rotated(TAU * i / 12.0))
	var wait := int(OS.get_environment("THORN_WAIT")) if OS.has_environment("THORN_WAIT") else 50
	for i in wait:
		await scene.get_tree().physics_frame
	print("[scenario] 壁: %d　倒した数: %d　残り: %d" % [stage.walls.size(), stage.kills, stage.enemies.size()])

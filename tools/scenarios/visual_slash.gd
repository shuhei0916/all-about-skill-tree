extends RefCounted
## 見た目確認用。剣（回転斬り）を持ってウェーブを始め、周りに敵を置いて、三日月の軌跡を撮る。
## 撮る瞬間は環境変数 SLASH_AT（振り始めからの秒数。既定 0.08）で選ぶ。


func run(scene: Node) -> void:
	scene._start_stage()
	var view: StageView = scene._stage_view
	var sword := ItemGenerator.create("sword", "rare")
	var stage := Stage.new([], 1, 1, null, [sword.weapon])
	stage.spawning = false
	stage.skills.assign(["spin_slash", "", "", ""])
	stage.beat_grid = BeatGrid.new(Stage.DEFAULT_BPM, Stage.SKILL_INTERVAL)
	view.start(stage)
	for i in 10:
		var enemy := stage.spawn_enemy(stage.player_position + Vector2(120 + 30 * (i % 2), 0).rotated(TAU * i / 10.0))
		enemy.move_speed = 0.0
		enemy.hp = 100000.0
	var at := float(OS.get_environment("SLASH_AT")) if OS.has_environment("SLASH_AT") else 0.08
	for i in 600:
		await scene.get_tree().process_frame
		if stage.weapon_sweeping[0] and stage.weapon_fired_at[0] >= 0.0 and stage.time - stage.weapon_fired_at[0] >= at:
			break
	# 撮るまでに時間が進まないよう止める
	scene.get_tree().paused = true
	print("[scenario] 振り始めから %.3f 秒" % (stage.time - stage.weapon_fired_at[0]))

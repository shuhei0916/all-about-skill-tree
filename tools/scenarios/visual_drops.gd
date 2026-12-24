extends RefCounted
## 見た目確認用。ウェーブ（環境変数 STAGE、既定 5）を始め、プレイヤーの周りにコモンからレジェンダリーまでのアイテムを落とす。
## END=1 なら、敵を何体か置いたうえで残り時間をほぼ0にし、クリアの演出（敵が消えて見出しが出る）を見せる。


func run(scene: Node) -> void:
	var number := int(OS.get_environment("STAGE")) if OS.has_environment("STAGE") else 5
	scene._stage_number = number
	scene._start_stage()
	var stage: Stage = scene._stage_view.stage
	stage.spawning = false
	# ウェーブの始まりは小節の頭なので、少し進めてから落とす（ちょうど線の上で落とすとすぐ現れる）
	for i in 10:
		await scene.get_tree().physics_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var offsets := [Vector2(-180, -120), Vector2(170, -90), Vector2(-120, 140), Vector2(200, 160), Vector2(60, -150)]
	for i in offsets.size():
		var item := ItemGenerator.generate(rng, number, Item.RARITIES[i])
		stage.drop_item(stage.player_position + offsets[i], item)
	stage.spawn_enemy(stage.player_position + Vector2(-300, 0))
	if OS.get_environment("END") == "1":
		for offset in [Vector2(250, 40), Vector2(-60, 260), Vector2(320, -200)]:
			stage.spawn_enemy(stage.player_position + offset)
		stage.time = stage.duration - 0.05

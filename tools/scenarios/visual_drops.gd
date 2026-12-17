extends RefCounted
## 見た目確認用。ステージ（環境変数 STAGE、既定 5）を始め、プレイヤーの周りにノーマル・マジック・レアのアイテムを落とす。


func run(scene: Node) -> void:
	var number := int(OS.get_environment("STAGE")) if OS.has_environment("STAGE") else 5
	scene._stage_number = number
	scene._start_stage()
	var stage: Stage = scene._stage_view.stage
	stage.spawning = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var offsets := [Vector2(-180, -120), Vector2(170, -90), Vector2(-120, 140), Vector2(200, 160), Vector2(0, -220)]
	for i in offsets.size():
		var item := ItemGenerator.generate(rng, number, ["normal", "magic", "rare"][i % 3])
		stage.drops.append(StageDrop.new(stage.player_position + offsets[i], item))
	stage.spawn_enemy(stage.player_position + Vector2(-300, 0))

extends RefCounted
## 見た目確認用。環境変数 WEAPON（既定 burst_rifle）の武器（RARITY、既定 rare）を持ってウェーブを始め、
## 少し離れた所に倒れない的を並べて撃たせる。連射や散弾の撃ち方を撮るために使う。
## ANGLE（度、既定 0 = 右）で的を置く向きを変える（弓と矢の向きを斜めでも確かめる）。


func run(scene: Node) -> void:
	var id := OS.get_environment("WEAPON") if OS.has_environment("WEAPON") else "burst_rifle"
	var rarity := OS.get_environment("RARITY") if OS.has_environment("RARITY") else "rare"
	var item := ItemGenerator.create(id, rarity)
	scene._start_stage()
	var stage := Stage.new([], 1, 1, null, [item.weapon])
	stage.spawning = false
	scene._stage_view.start(stage)
	var angle := deg_to_rad(float(OS.get_environment("ANGLE"))) if OS.has_environment("ANGLE") else 0.0
	for i in 3:
		var enemy := stage.spawn_enemy(stage.player_position + Vector2(150 + i * 35, (i - 1) * 25).rotated(angle))
		enemy.hp = 100000.0
		enemy.max_hp = enemy.hp
		enemy.move_speed = 0.0
		enemy.attack = 0.0
	print("[scenario] %s（%s）: %s" % [item.base_name, rarity, item.weapon])

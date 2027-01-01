extends RefCounted
## 見た目確認用。スキル列に叩きつけ・烙印を入れてウェーブ（STAGE、既定 4）を SECONDS 秒（既定 6）遊ばせ、
## 画面の下のスキルバー（スキル・HP・EXP）を出した状態で止める（プレイヤーは倒れない）。
## LOOT=数 なら、拾ったアイテム（レアリティを順に）とクレジットを足して、右上の戦績を見る。


func run(scene: Node) -> void:
	var number := int(OS.get_environment("STAGE")) if OS.has_environment("STAGE") else 4
	var seconds := float(OS.get_environment("SECONDS")) if OS.has_environment("SECONDS") else 6.0
	scene._skills[0] = "slam"
	scene._skills[1] = "brand"
	scene._stage_number = number
	scene._start_stage()
	var stage: Stage = scene._stage_view.stage
	if OS.has_environment("LOOT"):
		for i in int(OS.get_environment("LOOT")):
			stage.loot.append(ItemGenerator.create("iron_ring", Item.RARITIES[i % Item.RARITIES.size()]))
		stage.credits = 37
	var frames := roundi(seconds * 60.0)
	for i in frames:
		stage.player_hp = maxf(stage.player_hp, stage.player_max_hp * 0.6)
		await scene.get_tree().physics_frame
	print("[scenario] 画面上の敵 %d 体" % stage.enemies.size())

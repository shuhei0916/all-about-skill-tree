extends RefCounted
## 見た目確認用。回避・被弾・撃破で衝撃波が出る効果を付けてウェーブを始め、周りに敵を置いて衝撃波の輪を出す。


func run(scene: Node) -> void:
	scene._start_stage()
	var view: StageView = scene._stage_view
	var stage := Stage.new([
		{"type": "flat", "stat": "attack", "value": 300},
		{"type": "trigger", "on": "kill", "chance": 100, "do": "burst", "value": 30}], 1, 1)
	stage.spawning = false
	view.start(stage)
	for i in 10:
		stage.spawn_enemy(stage.player_position + Vector2(130, 0).rotated(TAU * i / 10.0))
	for i in 200:
		await scene.get_tree().physics_frame
		if not view._burst_rings.is_empty():
			break
	for i in 4:
		await scene.get_tree().physics_frame
	print("[scenario] 衝撃波の輪: %d　倒した数: %d" % [view._burst_rings.size(), stage.kills])

extends RefCounted
## 環境変数 COUNT（既定 12）個のノードを、取得できるものからランダムに取得する（ステータス表示の確認用）。
## シードを固定したいときは環境変数 SEED（既定 1）。


func run(scene: Node) -> void:
	# ゲームは戦闘から始まるので、ツリー画面に切り替えておく
	scene._show_tree_screen()
	var count := int(OS.get_environment("COUNT")) if OS.has_environment("COUNT") else 12
	var rng := RandomNumberGenerator.new()
	rng.seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 1
	var allocation: SkillAllocation = scene._allocation
	allocation.points += count
	for i in count:
		var options := allocation.tree.nodes.filter(func(n: SkillNode): return allocation.can_unlock(n.id))
		if options.is_empty():
			break
		allocation.unlock(options[rng.randi_range(0, options.size() - 1)].id)
	scene._view.queue_redraw()
	scene._refresh_status()
	print("[scenario] %d 個のノードを取得した" % allocation.unlocked_nodes().size())

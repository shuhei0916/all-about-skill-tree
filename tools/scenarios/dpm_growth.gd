extends RefCounted
## ツリーのノードを取った数ごとに、プレイヤーの DPM がどれだけ伸びるかを出す（ウェーブの必要 DPM の曲線を決める材料）。
## ノードはランダムに取る。シードを SEEDS（既定 8）個変えて平均する。武器は今の装備のまま、スキル列は覚えたスキルを並べる。


func run(scene: Node) -> void:
	var seeds := int(OS.get_environment("SEEDS")) if OS.has_environment("SEEDS") else 8
	var weapons: Array = scene._equipment.weapons()
	print("[scenario] 武器 %s" % [weapons])
	for count in [0, 5, 10, 15, 20, 30, 40]:
		var single := 0.0
		var crowd := 0.0
		for s in seeds:
			var allocation := SkillAllocation.new(scene._allocation.tree, count)
			var rng := RandomNumberGenerator.new()
			rng.seed = s + 1
			for i in count:
				var options := allocation.tree.nodes.filter(func(n: SkillNode): return allocation.can_unlock(n.id))
				if options.is_empty():
					break
				allocation.unlock(options[rng.randi_range(0, options.size() - 1)].id)
			var effects := allocation.all_effects()
			var skills := []
			for effect in effects:
				if effect["type"] == "skill" and skills.size() < Skills.SLOT_COUNT:
					skills.append(effect["skill"])
			if s == 0:
				print("[scenario]   取れた数 %d、スキル %s" % [allocation.unlocked_nodes().size(), skills])
			single += Dpm.total(effects, weapons, skills)
			crowd += Dpm.total(effects, weapons, skills, 5)
		print("[scenario] ノード %2d 個: DPM %6.0f（敵5体なら %6.0f）" % [count, single / seeds, crowd / seeds])

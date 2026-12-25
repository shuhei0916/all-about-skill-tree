extends GutTest

var generator: SkillTreeGenerator


func before_each():
	generator = SkillTreeGenerator.new()


func test_生成されたツリーにはルートノードが1つだけある():
	var tree := generator.generate(1)

	var roots := tree.nodes.filter(func(n: SkillNode): return n.parent_id == -1)
	assert_eq(roots.size(), 1)


func test_ルート以外にもノードが生成される():
	var tree := generator.generate(1)

	assert_gt(tree.nodes.size(), 1)


func test_ルート以外のノードはすべて存在する親を持つ():
	var tree := generator.generate(1)
	var ids := tree.nodes.map(func(n: SkillNode): return n.id)

	for node in tree.nodes:
		if node.parent_id == -1:
			continue
		assert_has(ids, node.parent_id, "ノード%dの親が存在しない" % node.id)


func test_すべてのノードの深さは最大深さ以下である():
	generator.max_depth = 3
	var tree := generator.generate(1)

	for node in tree.nodes:
		assert_lte(node.depth, 3)


func test_同じシードからは同じツリーが生成される():
	var a := generator.generate(42)
	var b := generator.generate(42)

	assert_eq(_structure_of(a), _structure_of(b))


func test_異なるシードからは異なるツリーが生成される():
	var a := generator.generate(1)
	var b := generator.generate(2)

	assert_ne(_structure_of(a), _structure_of(b))


# ツリーの形を比較できるよう、各ノードの親IDの並びに変換する
func _structure_of(tree: SkillTree) -> Array:
	return tree.nodes.map(func(n: SkillNode): return n.parent_id)


func test_ルートは中心に配置される():
	var tree := generator.generate(1)

	assert_eq(tree.root().position, Vector2.ZERO)


func test_ノードは親よりも中心から遠くに配置される():
	var tree := generator.generate(1)

	for node in tree.nodes:
		if node.parent_id == -1:
			continue
		var parent := tree.get_node(node.parent_id)
		assert_gt(node.position.length(), parent.position.length())


func test_ルート以外のノードは効果を持つ():
	var tree := generator.generate(1)

	for node in tree.nodes:
		if node.parent_id == -1:
			continue
		assert_false(node.effects.is_empty(), "ノード%dに効果がない" % node.id)


func test_生成したツリーは読み込み時の検証を通る():
	var serializer := SkillTreeSerializer.new()
	for seed in 20:
		var data := serializer.to_dict(generator.generate(seed))

		assert_not_null(serializer.from_dict(data), "seed %d: %s" % [seed, " / ".join(serializer.errors)])


func test_ルートは効果を持たない():
	var tree := generator.generate(1)

	assert_true(tree.root().effects.is_empty())


## kind のノードのうち、アクティブスキルを強化するノード（遺伝子ではなくスキルの強化を持つ）を除いたもの
func _nodes_of_kind(tree: SkillTree, kind: String) -> Array:
	return tree.nodes.filter(func(n: SkillNode): return n.kind == kind \
		and not n.effects.any(func(e): return e["type"] == "skill_mod"))


func test_生成されたツリーにはsmall・notable・keystoneが含まれる():
	for seed in 20:
		var tree := generator.generate(seed)

		assert_eq(tree.root().kind, "root")
		assert_false(_nodes_of_kind(tree, "small").is_empty(), "seed %d" % seed)
		assert_false(_nodes_of_kind(tree, "notable").is_empty(), "seed %d" % seed)
		assert_false(_nodes_of_kind(tree, "keystone").is_empty(), "seed %d" % seed)


func test_keystoneは枝の末端に置かれる():
	for seed in 20:
		var tree := generator.generate(seed)

		for node in _nodes_of_kind(tree, "keystone"):
			assert_true(tree.children_of(node.id).is_empty(), "seed %d: ノード%dの先にまだノードがある" % [seed, node.id])


func _count_over_seeds(predicate: Callable) -> int:
	var count := 0
	for seed in 20:
		var tree := generator.generate(seed)
		count += tree.nodes.filter(func(n: SkillNode): return predicate.call(tree, n)).size()
	return count


func test_notableは枝の途中にも置かれる():
	var count := _count_over_seeds(func(tree: SkillTree, n: SkillNode):
		return n.kind == "notable" and not tree.children_of(n.id).is_empty())

	assert_gt(count, 0)


func test_末端にはsmallも置かれる():
	var count := _count_over_seeds(func(tree: SkillTree, n: SkillNode):
		return n.kind == "small" and tree.children_of(n.id).is_empty())

	assert_gt(count, 0)


func test_notableはルート以外のノードの3割以下():
	# ツリーごとのばらつきが大きいので、多めのシードで割合を測る
	var notables := 0
	var non_root := 0
	for seed in 300:
		for node in generator.generate(seed).nodes:
			if node.kind != "root":
				non_root += 1
			if node.kind == "notable":
				notables += 1

	assert_lte(float(notables) / non_root, 0.3)


# Brotato のアイテムのように、ステータスは足し算で伸ばす。掛け算（increased・more）は使わない
func test_ツリーには掛け算の効果がない():
	for seed in 30:
		for effect in _all_effects(generator.generate(seed)):
			assert_does_not_have(["increased", "more"], effect["type"], "seed %d: %s" % [seed, effect])


func test_smallは遺伝子のステータスを伸ばし純系は1つ雑種は2つの効果を持つ():
	for seed in 20:
		for node in _nodes_of_kind(generator.generate(seed), "small"):
			assert_eq(node.effects.map(func(e): return e["stat"]), _expressed(node.genes))
			for effect in node.effects:
				assert_eq(effect["type"], "flat")
				assert_gt(effect["value"], 0)


## 遺伝子のうち、効果として現れるステータス（純系は1つ、雑種は両方）
func _expressed(genes: Array) -> Array:
	return [genes[0]] if Genetics.is_pure(genes) else [genes[0], genes[1]]


func test_純系の小ノードは雑種より1つのステータスを大きく伸ばす():
	var sums := {true: 0.0, false: 0.0}
	var counts := {true: 0, false: 0}
	for seed in 60:
		for node in _nodes_of_kind(generator.generate(seed), "small"):
			for effect in node.effects:
				if effect["stat"] == "hp":
					sums[Genetics.is_pure(node.genes)] += effect["value"]
					counts[Genetics.is_pure(node.genes)] += 1

	assert_gt(sums[true] / counts[true], 1.8 * sums[false] / counts[false])


func test_smallのflatにはすべてのステータスが出るが投射物の数は出ない():
	var flat_stats := {}
	for seed in 30:
		for node in _nodes_of_kind(generator.generate(seed), "small"):
			for effect in node.effects:
				flat_stats[effect["stat"]] = true

	for stat in Stats.NAMES:
		if stat == "projectile_count":
			assert_does_not_have(flat_stats, stat, "投射物の数は強すぎるので小ノードには出さない")
		else:
			assert_has(flat_stats, stat)


func test_テーマのないnotableは遺伝子のステータスを小ノードの上限以上に伸ばす():
	var checked := 0
	for seed in 20:
		for node in _nodes_of_kind(generator.generate(seed), "notable").filter(func(n: SkillNode): return n.name == ""):
			checked += 1
			assert_eq(node.effects.map(func(e): return e["stat"]), _expressed(node.genes))
			for effect in node.effects:
				assert_eq(effect["type"], "flat")
				assert_gte(effect["value"], SkillTreeGenerator.FLAT_RANGE[effect["stat"]][1])
	assert_gt(checked, 0)


func test_keystoneは名前を持ちプラスの足し算とマイナスの足し算を両方持つ():
	for seed in 50:
		for node in _nodes_of_kind(generator.generate(seed), "keystone"):
			assert_ne(node.name, "")
			# ルールを変えるキーストーン（override・convert）は、利得と代償が足し算の形をとらない
			if node.effects.any(func(e): return e["type"] in ["override", "convert"]):
				continue
			var flats: Array = node.effects.filter(func(e): return e["type"] == "flat").map(func(e): return e["value"])
			assert_true(flats.any(func(v): return v > 0) or node.effects.any(func(e): return e["type"] == "per"), "%s に利得がない" % node.name)
			assert_true(flats.any(func(v): return v < 0), "%s に代償がない" % node.name)


## どれかのシードで生成されたツリーから、その名前のキーストーンを探す
func _find_keystone(name: String) -> SkillNode:
	for seed in 50:
		for node in _nodes_of_kind(generator.generate(seed), "keystone"):
			if node.name == name:
				return node
	return null


func test_キーストーン散弾は投射物の数を増やし攻撃力を下げる():
	var found := _find_keystone("散弾")
	assert_not_null(found, "どのシードにも散弾が出ない")
	if found == null:
		return

	var stats := Stats.calculate(found.effects)
	assert_gt(stats["projectile_count"], Stats.BASE["projectile_count"])
	assert_lt(stats["attack"], Stats.BASE["attack"])


func test_キーストーン確実な一撃はクリティカル率を0にし攻撃力を上げる():
	var found := _find_keystone("確実な一撃")
	assert_not_null(found, "どのシードにも確実な一撃が出ない")
	if found == null:
		return

	var effects := found.effects.duplicate()
	effects.append({"type": "flat", "stat": "crit_chance", "value": 30})
	var stats := Stats.calculate(effects)
	assert_eq(stats["crit_chance"], 0.0)
	assert_gt(stats["attack"], Stats.BASE["attack"])


func test_キーストーン鉄の反射は回避率を0にしその分防御力を上げる():
	var found := _find_keystone("鉄の反射")
	assert_not_null(found, "どのシードにも鉄の反射が出ない")
	if found == null:
		return

	var effects := found.effects.duplicate()
	effects.append({"type": "flat", "stat": "dodge", "value": 10})
	var stats := Stats.calculate(effects)
	assert_eq(stats["dodge"], 0.0)
	assert_gt(stats["defense"], Stats.BASE["defense"])


func _all_effects(tree: SkillTree) -> Array:
	var effects := []
	for node in tree.nodes:
		effects.append_array(node.effects)
	return effects


func test_生成されたツリーには条件付き効果を持つノードが含まれる():
	for seed in 20:
		var effects := _all_effects(generator.generate(seed))

		assert_true(effects.any(func(e): return e.has("condition")), "seed %d" % seed)


func test_敵の状態異常を条件とする効果があれば付与する手段もある():
	var condition_to_status := {"enemy_blinded": "blind", "enemy_poisoned": "poison"}
	for seed in 30:
		var effects := _all_effects(generator.generate(seed))
		var applied := effects.filter(func(e): return e["type"] == "on_hit").map(func(e): return e["apply"])

		for effect in effects:
			var status = condition_to_status.get(effect.get("condition"))
			if status != null:
				assert_has(applied, status, "seed %d: %s を付与する手段がない" % [seed, status])


func _branch_of(tree: SkillTree, node: SkillNode) -> SkillNode:
	while node.depth > 1:
		node = tree.get_node(node.parent_id)
	return node


func test_ルート以外のノードはすべて系統を持ちルートは持たない():
	var tree := generator.generate(1)

	for node in tree.nodes:
		if node.kind == "root":
			assert_eq(node.archetype, "")
		else:
			assert_has(Archetype.NAMES, node.archetype, "node %d" % node.id)


func test_ルート直下の枝には3つの系統がひとかたまりずつ並ぶ():
	for seed in 20:
		var tree := generator.generate(seed)
		var branches := tree.children_of(tree.root().id)
		var order: Array = branches.map(func(n: SkillNode): return n.archetype)

		# 円周を一周したとき、系統が切り替わるのはちょうど3回（それぞれひとかたまり）
		var changes := 0
		for i in order.size():
			if order[i] != order[(i + 1) % order.size()]:
				changes += 1
		assert_eq(changes, 3, "seed %d: %s" % [seed, order])


func test_枝のノードはすべて根元と同じ系統():
	for seed in 20:
		var tree := generator.generate(seed)
		for node in tree.nodes:
			if node.depth >= 2:
				assert_eq(node.archetype, _branch_of(tree, node).archetype)


func test_枝の根元は家系のステータスの純系で同じ系統の枝どうしは家系が違う():
	for seed in 20:
		var tree := generator.generate(seed)
		var families := []
		for branch in tree.children_of(tree.root().id):
			assert_true(Genetics.is_pure(branch.genes))
			assert_has(Archetype.STAT_WEIGHTS[branch.archetype], branch.genes[0])
			assert_ne(branch.genes[0], "pierce", "貫通の家系は強すぎるので作らない")
			assert_does_not_have(families, branch.genes[0], "seed %d" % seed)
			families.append(branch.genes[0])


func test_子は見えている親と見えない親から遺伝子を1つずつ受け継いでいる():
	for seed in 20:
		var tree := generator.generate(seed)
		for node in tree.nodes:
			if node.depth < 2:
				continue
			var parent := tree.get_node(node.parent_id)
			assert_has(parent.genes, node.genes[0])
			assert_has(parent.partner_genes, node.genes[1])


func test_見えない親は子のいるノードにだけいる():
	var tree := generator.generate(1)

	for node in tree.nodes:
		var has_partner := node.kind != "root" and not tree.children_of(node.id).is_empty()
		assert_eq(node.partner_genes.size(), 2 if has_partner else 0, "node %d" % node.id)


func test_いちばん深いノードの7割以上は家系の遺伝子を持つ():
	var kept := 0
	var total := 0
	for seed in 100:
		var tree := generator.generate(seed)
		for node in tree.nodes:
			if node.depth == generator.max_depth:
				total += 1
				if node.genes.has(_branch_of(tree, node).genes[0]):
					kept += 1

	assert_gt(float(kept) / total, 0.7)


func test_純系の末端のキーストーンは遺伝子に合うものがあれば必ずそれになる():
	var gene_of := {}
	for template in SkillTreeGenerator.KEYSTONES:
		gene_of[template["name"]] = template["gene"]
	var checked := 0
	for seed in 60:
		var keystones := _nodes_of_kind(generator.generate(seed), "keystone")
		var genes_in_tree := keystones.map(func(n: SkillNode): return gene_of[n.name])
		for node in keystones:
			var gene: String = node.genes[0]
			if Genetics.is_pure(node.genes) and gene in gene_of.values():
				checked += 1
				assert_has(genes_in_tree, gene, "seed %d: %s" % [seed, node.name])

	assert_gt(checked, 0)


func test_キーストーンは純系の末端に優先して置く():
	for seed in 60:
		var tree := generator.generate(seed)
		var keystones := _nodes_of_kind(tree, "keystone")
		var pure_leaves := tree.nodes.filter(func(n: SkillNode):
			return tree.children_of(n.id).is_empty() and Genetics.is_pure(n.genes))
		var pure_keystones := keystones.filter(func(n: SkillNode): return Genetics.is_pure(n.genes))

		assert_eq(pure_keystones.size(), mini(keystones.size(), pure_leaves.size()), "seed %d" % seed)


func test_キーストーンはたいていその枝の系統のもの():
	var by_name := {}
	for template in SkillTreeGenerator.KEYSTONES:
		by_name[template["name"]] = template["archetype"]
	var matched := 0
	var total := 0
	for seed in 40:
		for node in generator.generate(seed).nodes:
			if node.kind == "keystone":
				total += 1
				if by_name[node.name] == node.archetype:
					matched += 1

	assert_gt(float(matched) / total, 0.9)


func test_テーマの付与する側は活かす側と同じ枝のより浅いところに置かれる():
	var same_branch := 0
	var total := 0
	for seed in 40:
		var tree := generator.generate(seed)
		for theme in SkillTreeGenerator.THEMES:
			if theme["enabler"].is_empty():
				continue
			var enabler := _find_named(tree, theme["enabler"]["name"])
			if enabler == null:
				continue
			for payoff in theme["payoffs"]:
				var node := _find_named(tree, payoff["name"])
				assert_lte(enabler.depth, node.depth, "seed %d: %s" % [seed, payoff["name"]])
				total += 1
				if _branch_of(tree, enabler) == _branch_of(tree, node):
					same_branch += 1

	assert_gt(total, 0)
	assert_gt(float(same_branch) / total, 0.8)


func _find_named(tree: SkillTree, node_name: String) -> SkillNode:
	for node in tree.nodes:
		if node.name == node_name:
			return node
	return null



func _skill_nodes(tree: SkillTree) -> Array:
	return tree.nodes.filter(func(n: SkillNode): return n.kind == "skill")


func test_どのツリーにもアクティブスキルのノードが決まった数だけあり同じスキルは出ない():
	for seed in 30:
		var skills := _skill_nodes(generator.generate(seed))
		assert_between(skills.size(), generator.skill_count[0], generator.skill_count[1], "シード %d" % seed)
		var ids := skills.map(func(n: SkillNode): return n.effects[0]["skill"])
		for id in ids:
			assert_true(Skills.DEFS.has(id))
			assert_eq(ids.count(id), 1, "シード %d で %s が重複" % [seed, id])


func test_置ける枝が足りないツリーでもアクティブスキルのノードを決まった数だけ置く():
	# シード 175 は、浅いところの候補が少ない枝にかたまり、枝ごとに1つまでだと1つしか置けなかった
	var tree := generator.generate(175)
	var skills := _skill_nodes(tree)

	assert_gte(skills.size(), generator.skill_count[0])
	for node in skills:
		var skill: String = node.effects[0]["skill"]
		for child in tree.children_of(node.id):
			if child.kind != "keystone":
				assert_true(child.effects.any(func(e): return e["type"] == "skill_mod" and e["skill"] == skill),
					"%s の子 %d はそのスキルを強化する" % [skill, child.id])


func test_アクティブスキルのノードは名前がスキル名で取得すると使えるようになる効果を持つ():
	var node: SkillNode = _skill_nodes(generator.generate(3))[0]

	assert_eq(node.effects.size(), 1)
	assert_eq(node.effects[0]["type"], "skill")
	assert_eq(node.name, Skills.label(node.effects[0]["skill"]))


func test_アクティブスキルのノードの子はそのスキルを強化するノードになる():
	for seed in 10:
		var tree := generator.generate(seed)
		for node in _skill_nodes(tree):
			var skill: String = node.effects[0]["skill"]
			for child in tree.children_of(node.id):
				if child.kind == "keystone":
					continue
				assert_true(child.effects.any(func(e): return e["type"] == "skill_mod" and e["skill"] == skill),
					"シード %d: %s の子 %d" % [seed, skill, child.id])


func test_アクティブスキルのノードはなるべく別々の枝の浅いところに置く():
	for seed in 10:
		var tree := generator.generate(seed)
		var branches := []
		for node in _skill_nodes(tree):
			assert_between(node.depth, 2, 3)
			branches.append(generator._branch_of(tree, node).id)
		for b in branches:
			assert_eq(branches.count(b), 1, "シード %d" % seed)

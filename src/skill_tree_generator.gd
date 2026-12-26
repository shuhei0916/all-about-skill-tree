class_name SkillTreeGenerator
extends RefCounted
## シードからスキルツリーを生成する。
## まず木の形を作り、枝の系統と遺伝子（Genetics）を決め、その後で種類と効果を割り当てる。
## keystone は遠い末端に置き、notable は末端と道中の両方に置く（PoE2の配置に倣う）。

var max_depth := 5
var min_branches := 3
var max_branches := 6
var max_children := 2
## 値の範囲から決めた値に掛ける倍率。純系は1つの効果、雑種は2つの効果になるので、合計がだいたいそろうようにする
const SMALL_PURE_SCALE := 1.4
const SMALL_HYBRID_SCALE := 0.6
const NOTABLE_PURE_SCALE := 2.0
## 1つのツリーに置くキーストーンの数 [最小, 最大]
var keystone_count := [1, 2]
## 枝の途中・末端のノードがnotableになる確率
var notable_chance_on_path := 0.15
var notable_chance_at_leaf := 0.45
## ノータブルが、遺伝子に合う名前付きのもの（Notables）になる確率。残りは遺伝子のステータスをそのまま伸ばす
var named_notable_chance := 0.75

## ステータスはすべて足し算（flat）で伸ばす。Brotato のアイテムに倣い、掛け算（increased・more）は使わない。
## 小ノードの flat の値の範囲 [最小, 最大]。投射物の数は +1 で火力がほぼ倍になるので、小ノードには出さずキーストーンで扱う。
const FLAT_RANGE := {
	"hp": [10, 30],
	"attack": [5, 15],
	"defense": [1, 2],
	"speed": [8, 20],
	"crit_chance": [2, 4],
	"crit_damage": [8, 15],
	"move_speed": [10, 20],
	"range": [20, 50],
	"dodge": [2, 5],
	"hp_regen": [5, 15],
	"life_steal": [1, 3],
	"knockback": [2, 5],
	"exp_gain": [5, 10],
	"drop_rate": [1, 3],
	"pierce": [1, 1],
	"melee_damage": [1, 2],
	"ranged_damage": [1, 2],
	"elemental_damage": [1, 2],
	"engineering": [1, 2],
}
## 名前のないノータブルの flat の値の範囲。小ノードの範囲の上限以上にする
const NOTABLE_FLAT_RANGE := {
	"hp": [30, 50],
	"attack": [18, 30],
	"defense": [2, 3],
	"speed": [25, 45],
	"crit_chance": [4, 7],
	"crit_damage": [15, 25],
	"move_speed": [20, 35],
	"range": [50, 80],
	"dodge": [5, 8],
	"hp_regen": [15, 25],
	"life_steal": [3, 5],
	"knockback": [5, 8],
	"exp_gain": [10, 20],
	"drop_rate": [3, 5],
	"pierce": [1, 1],
	"melee_damage": [2, 4],
	"ranged_damage": [2, 4],
	"elemental_damage": [2, 4],
	"engineering": [2, 4],
}

## キーストーンの候補。大きな利得と、それに見合う代償を持つ。
const KEYSTONES := [
	{"name": "肉薄", "archetype": "warrior", "gene": "melee_damage", "effects": [
		{"type": "flat", "stat": "melee_damage", "value": 8},
		{"type": "flat", "stat": "range", "value": -80}]},
	{"name": "弾幕", "archetype": "ranger", "gene": "ranged_damage", "effects": [
		{"type": "flat", "stat": "ranged_damage", "value": 8},
		{"type": "flat", "stat": "crit_chance", "value": -5}]},
	{"name": "元素の器", "archetype": "assassin", "gene": "elemental_damage", "effects": [
		{"type": "flat", "stat": "elemental_damage", "value": 8},
		{"type": "flat", "stat": "defense", "value": -2}]},
	{"name": "狂戦士の誓い", "archetype": "warrior", "gene": "attack", "effects": [
		{"type": "flat", "stat": "attack", "value": 32},
		{"type": "flat", "stat": "defense", "value": -2}]},
	{"name": "不動の構え", "archetype": "warrior", "gene": "defense", "effects": [
		{"type": "flat", "stat": "defense", "value": 4},
		{"type": "flat", "stat": "speed", "value": -30}]},
	{"name": "研ぎ澄まされた刃", "archetype": "assassin", "gene": "crit_chance", "effects": [
		{"type": "flat", "stat": "crit_chance", "value": 15},
		{"type": "flat", "stat": "hp", "value": -30}]},
	{"name": "疾風", "archetype": "assassin", "gene": "speed", "effects": [
		{"type": "flat", "stat": "speed", "value": 50},
		{"type": "flat", "stat": "attack", "value": -12}]},
	{"name": "巨人の血", "archetype": "warrior", "gene": "hp", "effects": [
		{"type": "flat", "stat": "hp", "value": 80},
		{"type": "flat", "stat": "speed", "value": -30}]},
	{"name": "一撃必殺", "archetype": "assassin", "gene": "crit_damage", "effects": [
		{"type": "flat", "stat": "crit_damage", "value": 100},
		{"type": "flat", "stat": "crit_chance", "value": -3}]},
	{"name": "散弾", "archetype": "ranger", "gene": "range", "effects": [
		{"type": "flat", "stat": "projectile_count", "value": 2},
		{"type": "flat", "stat": "attack", "value": -16}]},
	{"name": "ガラスの大砲", "archetype": "warrior", "gene": "attack", "effects": [
		{"type": "flat", "stat": "attack", "value": 40},
		{"type": "flat", "stat": "hp", "value": -50}]},
	# 合う遺伝子を育てるほど強くなるもの
	{"name": "風読み", "archetype": "ranger", "gene": "move_speed", "effects": [
		{"type": "flat", "stat": "move_speed", "value": 30},
		{"type": "per", "from": "dodge", "unit": 1, "stat": "attack", "value": 4},
		{"type": "flat", "stat": "hp", "value": -25}]},
	{"name": "尽きぬ泉", "archetype": "warrior", "gene": "hp_regen", "effects": [
		{"type": "flat", "stat": "hp_regen", "value": 20},
		{"type": "per", "from": "hp_regen", "unit": 1, "stat": "crit_damage", "value": 1},
		{"type": "flat", "stat": "move_speed", "value": -20}]},
	{"name": "山崩し", "archetype": "warrior", "gene": "knockback", "effects": [
		{"type": "flat", "stat": "knockback", "value": 12},
		{"type": "per", "from": "knockback", "unit": 1, "stat": "crit_damage", "value": 3},
		{"type": "flat", "stat": "move_speed", "value": -20}]},
	{"name": "要塞", "archetype": "warrior", "gene": "engineering", "effects": [
		{"type": "flat", "stat": "engineering", "value": 9},
		{"type": "flat", "stat": "move_speed", "value": -30}]},
	{"name": "血の契り", "archetype": "assassin", "gene": "life_steal", "effects": [
		{"type": "flat", "stat": "life_steal", "value": 15},
		{"type": "flat", "stat": "hp", "value": -30}]},
	# ここから下は数値ではなくルールを変えるもの（PoE2の Resolute Technique・Iron Reflexes に倣う）
	{"name": "確実な一撃", "archetype": "warrior", "gene": "attack", "effects": [
		{"type": "override", "stat": "crit_chance", "value": 0},
		{"type": "flat", "stat": "attack", "value": 24}]},
	{"name": "鉄の反射", "archetype": "ranger", "gene": "dodge", "effects": [
		{"type": "convert", "from": "dodge", "to": "defense", "ratio": 30}]},
]


## テーマ。付与する側（enabler）と、その状態を活かす側（payoffs）のノータブルをセットで置く。
## 値は [最小, 最大] の範囲から決める。
const THEMES := [
	{"archetype": "assassin", "enabler": {"name": "目くらまし", "effects": [
		{"type": "on_hit", "chance": [20, 30], "apply": "blind"},
		{"type": "flat", "stat": "speed", "value": [10, 20]}]},
	"payoffs": [
		{"name": "闇討ち", "effects": [
			{"type": "flat", "stat": "crit_chance", "value": [15, 25], "condition": "enemy_blinded"},
			{"type": "flat", "stat": "crit_damage", "value": [30, 50], "condition": "enemy_blinded"}]},
		{"name": "見えざる刃", "effects": [
			{"type": "flat", "stat": "attack", "value": [12, 20], "condition": "enemy_blinded"},
			{"type": "flat", "stat": "defense", "value": [1, 2]}]}]},
	{"archetype": "ranger", "enabler": {"name": "毒塗りの刃", "effects": [
		{"type": "on_hit", "chance": [25, 35], "apply": "poison"},
		{"type": "flat", "stat": "attack", "value": [4, 8]}]},
	"payoffs": [
		{"name": "弱みにつけこむ", "effects": [
			{"type": "flat", "stat": "attack", "value": [12, 24], "condition": "enemy_poisoned"},
			{"type": "flat", "stat": "speed", "value": [10, 20], "condition": "enemy_poisoned"}]},
		{"name": "致死の調合", "effects": [
			{"type": "flat", "stat": "crit_damage", "value": [40, 60], "condition": "enemy_poisoned"},
			{"type": "flat", "stat": "hp", "value": [15, 25]}]}]},
	{"archetype": "warrior", "enabler": {},
	"payoffs": [
		{"name": "背水の陣", "effects": [
			{"type": "flat", "stat": "attack", "value": [16, 28], "condition": "low_hp"},
			{"type": "flat", "stat": "hp", "value": [20, 30]}]},
		{"name": "窮鼠", "effects": [
			{"type": "flat", "stat": "defense", "value": [2, 4], "condition": "low_hp"},
			{"type": "flat", "stat": "speed", "value": [20, 30], "condition": "low_hp"}]}]},
]
## 1つのツリーに入れるテーマの数 [最小, 最大]
var theme_count := [1, 2]
## 1つのツリーに置くアクティブスキルのノードの数 [最小, 最大]。枝ごとに1つまで、深さ SKILL_DEPTHS に置く
var skill_count := [2, 3]
const SKILL_DEPTHS := [2, 3]


func generate(seed: int) -> SkillTree:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var tree := SkillTree.new()
	var root := tree.add_node(-1, 0)
	for i in rng.randi_range(min_branches, max_branches):
		_grow(tree, rng, tree.add_node(root.id, 1))
	_assign_archetypes(tree, rng)
	_assign_genes(tree, rng)
	_assign_kinds(tree, rng)
	_assign_themes(tree, rng)
	_assign_skills(tree, rng)
	RadialTreeLayout.new().apply(tree)
	return tree


func _grow(tree: SkillTree, rng: RandomNumberGenerator, node: SkillNode) -> void:
	if node.depth >= max_depth:
		return
	# 浅い階層で枝が途切れないよう、最初の数段は必ず1本以上伸ばす
	var min_children := 1 if node.depth < 3 else 0
	for i in rng.randi_range(min_children, max_children):
		_grow(tree, rng, tree.add_node(node.id, node.depth + 1))


## ルート直下の枝に系統を、円周上でひとかたまりずつ並ぶように割り当てる。それより深いノードは根元と同じ系統にする。
func _assign_archetypes(tree: SkillTree, rng: RandomNumberGenerator) -> void:
	var names := Archetype.NAMES
	var branches := tree.children_of(tree.root().id)
	var offset := rng.randi_range(0, names.size() - 1)
	for i in branches.size():
		branches[i].archetype = names[(i * names.size() / branches.size() + offset) % names.size()]
	# 親は子より先に追加されているので、順に見れば親の系統は決まっている
	for node in tree.nodes:
		if node.depth >= 2:
			node.archetype = tree.get_node(node.parent_id).archetype


## 枝の根元を家系のステータスの純系にし、そこから先へ遺伝子を受け継がせる。
func _assign_genes(tree: SkillTree, rng: RandomNumberGenerator) -> void:
	var stats := FLAT_RANGE.keys()
	# 貫通は重なると強すぎるので家系にはしない。家系は枝ごとに違うものにする
	var families := stats.filter(func(s): return s != "pierce")
	for node in tree.nodes:
		if node.kind == "root":
			continue
		if node.depth == 1:
			var family := Archetype.pick_stat(node.archetype, families, rng)
			families.erase(family)
			node.genes.assign([family, family])
		else:
			var parent := tree.get_node(node.parent_id)
			node.genes = Genetics.cross(parent.genes, parent.partner_genes, rng)
		if not tree.children_of(node.id).is_empty():
			node.partner_genes = Genetics.make_partner(_branch_of(tree, node).genes[0], node.archetype, stats, rng)


func _assign_kinds(tree: SkillTree, rng: RandomNumberGenerator) -> void:
	var leaves: Array[SkillNode] = []
	var named := Notables.ALL.duplicate()
	_shuffle(named, rng)
	for node in tree.nodes:
		if node.kind == "root":
			continue
		if tree.children_of(node.id).is_empty():
			leaves.append(node)
		elif node.depth >= 2 and rng.randf() < notable_chance_on_path:
			_make_notable(node, named, rng)
		else:
			_make_small(node, rng)

	# キーストーンは純系の末端に優先して置き、その中ではなるべく遠いところにする
	leaves.sort_custom(func(a: SkillNode, b: SkillNode):
		var a_pure := Genetics.is_pure(a.genes)
		return a.depth > b.depth if a_pure == Genetics.is_pure(b.genes) else a_pure)
	var keystones := KEYSTONES.duplicate()
	_shuffle(keystones, rng)
	var count := mini(rng.randi_range(keystone_count[0], keystone_count[1]), leaves.size())
	for i in leaves.size():
		if i < count:
			_make_keystone(leaves[i], _take_keystone(keystones, leaves[i]))
		elif rng.randf() < notable_chance_at_leaf:
			_make_notable(leaves[i], named, rng)
		else:
			_make_small(leaves[i], rng)


## 既存のnotableの一部をテーマのノータブルに置き換える。足りなければ道中の小ノードをnotableに格上げする。
## テーマの系統の枝になるべくまとめ、付与する側を浅いところ、活かす側を奥に置く。
func _assign_themes(tree: SkillTree, rng: RandomNumberGenerator) -> void:
	var themes := THEMES.duplicate()
	_shuffle(themes, rng)
	var candidates := tree.nodes.filter(func(n: SkillNode): return n.kind == "notable")
	var promotable := tree.nodes.filter(func(n: SkillNode): return n.kind == "small" and n.depth >= 2)
	_shuffle(candidates, rng)
	_shuffle(promotable, rng)
	candidates.append_array(promotable)
	for theme in themes.slice(0, rng.randi_range(theme_count[0], theme_count[1])):
		var templates: Array = theme["payoffs"].duplicate()
		if not theme["enabler"].is_empty():
			templates.push_front(theme["enabler"])
		var picked := _theme_nodes(tree, candidates, theme["archetype"], templates.size())
		# 付与する側を置けないなら、活かす側も置かない
		if picked.size() < templates.size():
			continue
		for i in templates.size():
			candidates.erase(picked[i])
			_make_themed_notable(picked[i], templates[i], rng)


## テーマを置くノードを count 個、浅い順に選ぶ。archetype の枝のうち1本からなるべく選び、足りなければほかから補う。
func _theme_nodes(tree: SkillTree, candidates: Array, archetype: String, count: int) -> Array:
	var matching := candidates.filter(func(n: SkillNode): return n.archetype == archetype)
	var picked := []
	if not matching.is_empty():
		var branch := _branch_of(tree, matching[0])
		picked = matching.filter(func(n: SkillNode): return _branch_of(tree, n) == branch)
	for node in matching + candidates:
		if picked.size() >= count:
			break
		if not picked.has(node):
			picked.append(node)
	picked = picked.slice(0, count)
	picked.sort_custom(func(a: SkillNode, b: SkillNode): return a.depth < b.depth)
	return picked


## アクティブスキルのノードを置く。なるべく別々の枝の浅いところの、子を持つ小ノードを選び（違う枝が尽きたら同じ枝のまだ使っていない候補に置く）、
## なるべくスキルの系統に合う枝にする。子はそのスキルを強化するノードにする（小ノードは強化だけ、ノータブルは強化を足す）。
func _assign_skills(tree: SkillTree, rng: RandomNumberGenerator) -> void:
	var candidates := tree.nodes.filter(func(n: SkillNode): return n.kind == "small" and SKILL_DEPTHS.has(n.depth) \
		and not tree.children_of(n.id).is_empty())
	_shuffle(candidates, rng)
	var skills := Skills.DEFS.keys()
	_shuffle(skills, rng)
	var used_branches := []
	var count := rng.randi_range(skill_count[0], skill_count[1])
	for skill in skills.slice(0, count):
		var open := candidates.filter(func(n: SkillNode): return not used_branches.has(_branch_of(tree, n)))
		if open.is_empty():
			# 違う枝の候補が尽きたら、同じ枝でもまだスキルにしていない候補に置く（決まった数を必ず置く）
			# スキルのノードの真下・真上は選ばない（子は親のスキルを強化するノードのままにする）
			open = candidates.filter(func(n: SkillNode): return n.kind == "small" \
				and tree.get_node(n.parent_id).kind != "skill" \
				and not tree.children_of(n.id).any(func(c: SkillNode): return c.kind == "skill"))
		if open.is_empty():
			return
		var matching := open.filter(func(n: SkillNode): return n.archetype == Skills.DEFS[skill]["archetype"])
		var node: SkillNode = (matching if not matching.is_empty() else open)[0]
		used_branches.append(_branch_of(tree, node))
		_make_skill(tree, node, skill, rng)


func _make_skill(tree: SkillTree, node: SkillNode, skill: String, rng: RandomNumberGenerator) -> void:
	node.kind = "skill"
	node.name = Skills.label(skill)
	node.effects.assign([{"type": "skill", "skill": skill}])
	var mods: Array = Skills.DEFS[skill]["mods"].keys()
	for child in tree.children_of(node.id):
		if child.kind == "keystone":
			continue
		var mod: String = _pick(mods, rng)
		var effect := {"type": "skill_mod", "skill": skill, "mod": mod, "value": _roll(Skills.MODS[mod]["range"], rng)}
		if child.kind == "small":
			child.effects.assign([effect])
		else:
			child.effects.append(effect)


## node が属するルート直下の枝（深さ1のノード）
func _branch_of(tree: SkillTree, node: SkillNode) -> SkillNode:
	while node.depth > 1:
		node = tree.get_node(node.parent_id)
	return node


## まだ使っていないキーストーンを1つ取り出す。純系ならその遺伝子のもの、なければ同じ系統のもの、それもなければどれでもよい。
func _take_keystone(keystones: Array, node: SkillNode) -> Dictionary:
	if Genetics.is_pure(node.genes):
		for i in keystones.size():
			if keystones[i]["gene"] == node.genes[0]:
				return keystones.pop_at(i)
	for i in keystones.size():
		if keystones[i]["archetype"] == node.archetype:
			return keystones.pop_at(i)
	return keystones.pop_front()


func _make_themed_notable(node: SkillNode, template: Dictionary, rng: RandomNumberGenerator) -> void:
	node.kind = "notable"
	node.name = template["name"]
	node.effects.clear()
	for effect in template["effects"]:
		var rolled: Dictionary = effect.duplicate()
		for key in ["value", "chance"]:
			if rolled.has(key):
				rolled[key] = _roll(rolled[key], rng)
		node.effects.append(rolled)


func _make_small(node: SkillNode, rng: RandomNumberGenerator) -> void:
	node.kind = "small"
	_express_genes(node, FLAT_RANGE, SMALL_PURE_SCALE, SMALL_HYBRID_SCALE, rng)


## named はまだ使っていない名前付きノータブル。遺伝子に合うものがあれば、そこから取り出して使う。
func _make_notable(node: SkillNode, named: Array, rng: RandomNumberGenerator) -> void:
	node.kind = "notable"
	if rng.randf() < named_notable_chance:
		for i in named.size():
			if node.genes.has(named[i]["gene"]):
				var template: Dictionary = named.pop_at(i)
				node.name = template["name"]
				node.effects.assign(template["effects"].duplicate(true))
				return
	_express_genes(node, NOTABLE_FLAT_RANGE, NOTABLE_PURE_SCALE, 1.0, rng)


## 遺伝子を効果にする。純系は1つのステータスを大きく、雑種は2つのステータスを少しずつ伸ばす。
func _express_genes(node: SkillNode, ranges: Dictionary, pure_scale: float, hybrid_scale: float, rng: RandomNumberGenerator) -> void:
	if Genetics.is_pure(node.genes):
		_add_flat(node, node.genes[0], ceili(_roll(ranges[node.genes[0]], rng) * pure_scale))
		return
	for gene in node.genes:
		_add_flat(node, gene, maxi(roundi(_roll(ranges[gene], rng) * hybrid_scale), 1))


func _add_flat(node: SkillNode, stat: String, value: int) -> void:
	node.effects.append({"type": "flat", "stat": stat, "value": value})


func _make_keystone(node: SkillNode, template: Dictionary) -> void:
	node.kind = "keystone"
	node.name = template["name"]
	for effect in template["effects"]:
		node.effects.append(effect.duplicate())


func _pick(items: Array, rng: RandomNumberGenerator) -> Variant:
	return items[rng.randi_range(0, items.size() - 1)]


func _roll(value_range: Array, rng: RandomNumberGenerator) -> int:
	return rng.randi_range(value_range[0], value_range[1])


## Array.shuffle() はグローバルな乱数を使うため、シードを効かせるには自前で混ぜる。
func _shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = items[i]
		items[i] = items[j]
		items[j] = tmp

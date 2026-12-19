class_name Genetics
extends RefCounted
## スキルツリーのノードの遺伝。遺伝子はステータス名で、ノードは2つ持つ。
## 子は、ツリーに見えている親と、画面に出ない親（partner）から1つずつ受け継ぐ。
## 優性・劣性はなく、違う遺伝子を持つ雑種には両方の効果が現れる（共優性）。

## 見えない親の遺伝子が、枝の家系のステータスになる確率。枝の奥ではこの割合に近づく
const FAMILY_CHANCE := 0.5
## 見えない親の遺伝子が、家系と同じ系統のほかのステータスになる確率。残りはどのステータスにもなりうる
const RELATIVE_CHANCE := 0.3


static func is_pure(genes: Array) -> bool:
	return genes.size() == 2 and genes[0] == genes[1]


## 子の遺伝子。1つ目は見えている親、2つ目は見えない親から受け継いだもの。
static func cross(parent: Array, partner: Array, rng: RandomNumberGenerator) -> Array[String]:
	return [parent[rng.randi_range(0, 1)], partner[rng.randi_range(0, 1)]]


## 家系が family、系統が archetype の枝に入る、見えない親の遺伝子を作る。all_stats は遺伝子になりうるステータス。
static func make_partner(family: String, archetype: String, all_stats: Array, rng: RandomNumberGenerator) -> Array[String]:
	var genes: Array[String] = []
	for i in 2:
		genes.append(_partner_gene(family, archetype, all_stats, rng))
	return genes


static func _partner_gene(family: String, archetype: String, all_stats: Array, rng: RandomNumberGenerator) -> String:
	var roll := rng.randf()
	if roll < FAMILY_CHANCE:
		return family
	if roll < FAMILY_CHANCE + RELATIVE_CHANCE:
		return Archetype.pick_stat(archetype, all_stats.filter(func(s): return s != family), rng)
	return all_stats[rng.randi_range(0, all_stats.size() - 1)]

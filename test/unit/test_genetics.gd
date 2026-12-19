extends GutTest

const STATS := ["attack", "hp", "defense", "crit_chance", "range"]

var rng: RandomNumberGenerator


func before_each():
	rng = RandomNumberGenerator.new()
	rng.seed = 1


func test_同じ遺伝子を2つ持てば純系():
	assert_true(Genetics.is_pure(["attack", "attack"]))
	assert_false(Genetics.is_pure(["attack", "hp"]))
	assert_false(Genetics.is_pure([]), "遺伝子のない古いノードは純系ではない")


func test_子は見えている親と見えない親から1つずつ受け継ぐ():
	for i in 20:
		var child := Genetics.cross(["attack", "hp"], ["range", "defense"], rng)

		assert_eq(child.size(), 2)
		assert_has(["attack", "hp"], child[0], "1つ目は見えている親から")
		assert_has(["range", "defense"], child[1], "2つ目は見えない親から")


func test_雑種どうしの子は1対2対1に分かれる():
	var counts := {0: 0, 1: 0, 2: 0}
	for i in 4000:
		counts[Genetics.cross(["attack", "hp"], ["attack", "hp"], rng).count("attack")] += 1

	assert_almost_eq(counts[2] / 4000.0, 0.25, 0.03)
	assert_almost_eq(counts[1] / 4000.0, 0.5, 0.03)
	assert_almost_eq(counts[0] / 4000.0, 0.25, 0.03)


func test_見えない親の遺伝子は半分が家系で3割が同じ系統で残りはどれでもよい():
	var family := 0
	var relatives := 0
	for i in 2000:
		var genes := Genetics.make_partner("attack", "warrior", STATS, rng)
		assert_eq(genes.size(), 2)
		for gene in genes:
			if gene == "attack":
				family += 1
			elif gene in ["hp", "defense"]:
				relatives += 1

	# 「どれでもよい」の20%は5種類に均等に散る
	assert_almost_eq(family / 4000.0, 0.5 + 0.2 / 5, 0.03)
	assert_almost_eq(relatives / 4000.0, 0.3 + 0.2 * 2 / 5, 0.03)

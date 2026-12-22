extends GutTest
## クレジットの使い道: アイテムの売却とEXPの購入。

var shop: Shop
var inventory: Inventory
var equipment: Equipment


func before_each():
	shop = Shop.new()
	inventory = Inventory.new()
	equipment = Equipment.new()


func test_インベントリのアイテムを売るとなくなりクレジットが増える():
	var ring := ItemGenerator.create("iron_ring", "rare")
	inventory.add(ring)

	shop.sell(ring, inventory, equipment)

	assert_eq(inventory.items.size(), 0)
	assert_eq(shop.credits, Shop.sell_price(ring))
	assert_gt(shop.credits, 0)


func test_装備中のアイテムも売れる():
	var ring := ItemGenerator.create("iron_ring", "common")
	equipment.put("ring2", ring)

	shop.sell(ring, inventory, equipment)

	assert_null(equipment.get_item("ring2"))
	assert_eq(shop.credits, 1)


func test_合成してから売っても値段の合計は変わらない():
	for i in Item.RARITIES.size() - 1:
		assert_eq(Shop.sell_price(ItemGenerator.create("iron_ring", Item.RARITIES[i + 1])),
			Shop.sell_price(ItemGenerator.create("iron_ring", Item.RARITIES[i])) * 2)


func test_クレジットでEXPを買うとレベルが上がった回数を返す():
	shop.credits = Shop.EXP_PRICE * 2 + 1
	var level := PlayerLevel.new()

	assert_eq(shop.buy_exp(level), 0)
	assert_eq(level.exp, Shop.EXP_AMOUNT)
	assert_eq(shop.buy_exp(level), 1)
	assert_eq(level.level, 2)
	assert_eq(shop.credits, 1)


func test_クレジットが足りなければEXPは買えない():
	shop.credits = Shop.EXP_PRICE - 1
	var level := PlayerLevel.new()

	assert_false(shop.can_buy_exp())
	assert_eq(shop.buy_exp(level), 0)
	assert_eq(level.exp, 0)
	assert_eq(shop.credits, Shop.EXP_PRICE - 1)


func _rng(seed := 1) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	return rng


func test_品ぞろえはレベルに合ったレアリティのアイテムが4つ並ぶ():
	shop.restock(_rng(), PlayerLevel.new())

	assert_eq(shop.offers.size(), Shop.OFFER_COUNT)
	for item: Item in shop.offers:
		assert_eq(item.rarity, "common", "レベル1ではコモンだけ")


func test_買値はレアリティが上がるごとに2倍で売値より高い():
	for rarity in Item.RARITIES:
		var item := ItemGenerator.create("iron_ring", rarity)
		assert_gt(Shop.buy_price(item), Shop.sell_price(item), rarity)
	for i in Item.RARITIES.size() - 1:
		assert_eq(Shop.buy_price(ItemGenerator.create("iron_ring", Item.RARITIES[i + 1])),
			Shop.buy_price(ItemGenerator.create("iron_ring", Item.RARITIES[i])) * 2)


func test_買うとインベントリに入りクレジットが減り棚は空になる():
	shop.restock(_rng(), PlayerLevel.new())
	var item: Item = shop.offers[1]
	shop.credits = Shop.buy_price(item) + 1

	assert_true(shop.buy(1, inventory))

	assert_eq(inventory.items, [item])
	assert_eq(shop.credits, 1)
	assert_null(shop.offers[1])
	assert_false(shop.can_buy(1, inventory), "空の棚は買えない")


func test_クレジットが足りなければ買えない():
	shop.restock(_rng(), PlayerLevel.new())
	shop.credits = Shop.buy_price(shop.offers[0]) - 1

	assert_eq(shop.buy_failure(0, inventory), "クレジットが足りない")
	assert_false(shop.buy(0, inventory))
	assert_eq(inventory.items.size(), 0)
	assert_not_null(shop.offers[0])


func test_インベントリに入らなければ買えない():
	for i in 64:
		inventory.add(ItemGenerator.create("iron_ring", "common"))
	shop.restock(_rng(), PlayerLevel.new())
	shop.credits = 999

	assert_eq(shop.buy_failure(0, inventory), "インベントリに空きがない")
	assert_false(shop.buy(0, inventory))
	assert_eq(shop.credits, 999)


func test_リロールすると品ぞろえが変わり値段は1回ごとに上がる():
	shop.restock(_rng(), PlayerLevel.new())
	shop.credits = 100
	var before: Array = shop.offers.map(func(item: Item): return item.base_id)
	var first: int = shop.reroll_price()

	var changed := false
	for i in 3:
		assert_true(shop.reroll(_rng(i + 10), PlayerLevel.new()))
		changed = changed or shop.offers.map(func(item: Item): return item.base_id) != before
	assert_true(changed)
	assert_eq(shop.reroll_price(), first + Shop.REROLL_STEP * 3)
	assert_eq(shop.credits, 100 - (first * 3 + Shop.REROLL_STEP * 3))


func test_ウェーブの後の入れ替えは無料でリロールの値段も戻る():
	shop.restock(_rng(), PlayerLevel.new())
	shop.credits = 10
	shop.reroll(_rng(2), PlayerLevel.new())
	var credits := shop.credits

	shop.restock(_rng(3), PlayerLevel.new())

	assert_eq(shop.credits, credits)
	assert_eq(shop.reroll_price(), Shop.REROLL_BASE)


func test_クレジットが足りなければリロールできない():
	shop.restock(_rng(), PlayerLevel.new())
	shop.credits = Shop.REROLL_BASE - 1
	var before: Array = shop.offers.duplicate()

	assert_false(shop.can_reroll())
	assert_false(shop.reroll(_rng(2), PlayerLevel.new()))
	assert_eq(shop.offers, before)

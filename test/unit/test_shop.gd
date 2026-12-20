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

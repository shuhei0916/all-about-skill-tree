extends GutTest
## 合成: 同じ種類・同じレアリティの2つを、1つ上のレアリティの1つにする。

var inventory: Inventory
var equipment: Equipment


func before_each():
	inventory = Inventory.new()
	equipment = Equipment.new()


func _add(base_id: String, rarity := "common") -> Item:
	var item := ItemGenerator.create(base_id, rarity)
	inventory.add(item)
	return item


func test_同じ種類で同じレアリティの別のアイテムとだけ合成できる():
	var bow := _add("short_bow")

	assert_true(ItemMerge.can_merge(bow, _add("short_bow")))
	assert_false(ItemMerge.can_merge(bow, bow), "自分自身")
	assert_false(ItemMerge.can_merge(bow, _add("short_bow", "rare")), "レアリティが違う")
	assert_false(ItemMerge.can_merge(bow, _add("wand")), "種類が違う")
	assert_false(ItemMerge.can_merge(bow, null))


func test_いちばん上のレアリティは合成できない():
	assert_false(ItemMerge.can_merge(_add("short_bow", "legendary"), _add("short_bow", "legendary")))


func test_合成すると重ねた先の場所に1つ上のレアリティのものができ元の2つは消える():
	var source := _add("iron_ring")
	var target := _add("iron_ring")
	var cell := inventory.position_of(target)

	var result := ItemMerge.merge(source, target, inventory, equipment)

	assert_eq(result.base_id, "iron_ring")
	assert_eq(result.rarity, "uncommon")
	assert_eq(result.effects, ItemGenerator.create("iron_ring", "uncommon").effects)
	assert_eq(inventory.items, [result] as Array[Item])
	assert_eq(inventory.position_of(result), cell)


func test_装備中のものに合成すると装備したままになる():
	var worn := _add("short_bow")
	equipment.equip(worn, inventory)
	var source := _add("short_bow")

	var result := ItemMerge.merge(source, worn, inventory, equipment)

	assert_eq(equipment.get_item("weapon1"), result)
	assert_eq(inventory.items.size(), 0)


func test_装備中のものをインベントリのものに重ねるとインベントリにできる():
	var worn := _add("short_bow")
	equipment.equip(worn, inventory)
	var target := _add("short_bow")

	var result := ItemMerge.merge(worn, target, inventory, equipment)

	assert_null(equipment.get_item("weapon1"))
	assert_eq(inventory.items, [result] as Array[Item])


func test_合成できない組では何も変わらない():
	var a := _add("short_bow")
	var b := _add("wand")

	assert_null(ItemMerge.merge(a, b, inventory, equipment))

	assert_eq(inventory.items, [a, b] as Array[Item])


func test_相手を自動で選ぶと装備中のものを優先しできたものは装備される():
	var worn := _add("iron_ring")
	equipment.equip(worn, inventory, "ring2")
	var clicked := _add("iron_ring")
	_add("iron_ring")

	assert_eq(ItemMerge.partner_of(clicked, inventory, equipment), worn)
	var result := ItemMerge.merge_with_partner(clicked, inventory, equipment)

	assert_eq(equipment.get_item("ring2"), result)
	assert_eq(inventory.items.size(), 1)


func test_装備中のものから選んでもできたものは装備される():
	var worn := _add("iron_ring")
	equipment.equip(worn, inventory)
	_add("iron_ring")

	var result := ItemMerge.merge_with_partner(worn, inventory, equipment)

	assert_eq(equipment.slot_of(result), "ring1")
	assert_eq(inventory.items.size(), 0)


func test_合成できない理由がわかる():
	var bow := _add("short_bow")
	assert_string_contains(ItemMerge.error_for(bow, inventory, equipment), "もう1つ")
	assert_string_contains(ItemMerge.error_for(_add("wand", "legendary"), inventory, equipment), "これ以上")
	_add("short_bow")
	assert_eq(ItemMerge.error_for(bow, inventory, equipment), "")

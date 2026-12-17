extends GutTest

var inventory: Inventory
var equipment: Equipment


func before_each():
	inventory = Inventory.new(4, 3)
	equipment = Equipment.new()


func _weapon(size: Vector2i, attack := 1) -> Item:
	var item := Item.new()
	item.size = size
	item.implicits = [{"type": "flat", "stat": "attack", "value": attack}]
	return item


func test_インベントリの武器を装備するとインベントリから消えて装備欄に入る():
	var bow := _weapon(Vector2i(2, 3))
	inventory.add(bow)

	assert_true(equipment.equip(bow, inventory))

	assert_eq(equipment.weapon, bow)
	assert_false(inventory.items.has(bow))


func test_装備していれば入れ替え外した武器は装備した武器のあった所に戻る():
	var old := _weapon(Vector2i(1, 3))
	var new := _weapon(Vector2i(1, 3))
	inventory.add(old)
	equipment.equip(old, inventory)
	inventory.place(new, Vector2i(2, 0))

	assert_true(equipment.equip(new, inventory))

	assert_eq(equipment.weapon, new)
	assert_eq(inventory.position_of(old), Vector2i(2, 0))


func test_外した武器が元の所に入らなければ空いている所に戻る():
	var old := _weapon(Vector2i(2, 3))
	var new := _weapon(Vector2i(1, 1))
	inventory.add(old)
	equipment.equip(old, inventory)
	inventory.place(new, Vector2i(3, 2))

	assert_true(equipment.equip(new, inventory))

	assert_eq(inventory.position_of(old), Vector2i(0, 0))


func test_外した武器がインベントリに入らなければ入れ替えない():
	var old := _weapon(Vector2i(2, 3))
	var new := _weapon(Vector2i(1, 1))
	inventory.add(old)
	equipment.equip(old, inventory)
	inventory.place(new, Vector2i(0, 0))
	inventory.place(_weapon(Vector2i(3, 3)), Vector2i(1, 0))

	assert_false(equipment.equip(new, inventory))

	assert_eq(equipment.weapon, old)
	assert_eq(inventory.position_of(new), Vector2i(0, 0))


func test_外すとインベントリに戻る():
	var bow := _weapon(Vector2i(2, 3))
	inventory.add(bow)
	equipment.equip(bow, inventory)

	assert_true(equipment.unequip(inventory))

	assert_null(equipment.weapon)
	assert_true(inventory.items.has(bow))


func test_インベントリに入りきらなければ外せない():
	var bow := _weapon(Vector2i(2, 3))
	inventory.add(bow)
	equipment.equip(bow, inventory)
	inventory.add(_weapon(Vector2i(4, 3)))

	assert_false(equipment.unequip(inventory))

	assert_eq(equipment.weapon, bow)


func test_装備している武器の効果を返す():
	assert_eq(equipment.effects(), [])

	var bow := _weapon(Vector2i(2, 3), 5)
	inventory.add(bow)
	equipment.equip(bow, inventory)

	assert_eq(equipment.effects(), [{"type": "flat", "stat": "attack", "value": 5}])

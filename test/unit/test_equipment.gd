extends GutTest

var inventory: Inventory
var equipment: Equipment


func before_each():
	inventory = Inventory.new(4, 3)
	equipment = Equipment.new()


func _item(slot: String, size: Vector2i, attack := 1) -> Item:
	var item := Item.new()
	item.slot = slot
	item.size = size
	item.effects = [{"type": "flat", "stat": "attack", "value": attack}]
	return item


func _weapon(size: Vector2i, attack := 1) -> Item:
	return _item("weapon", size, attack)


func _ring(attack := 1) -> Item:
	return _item("ring", Vector2i.ONE, attack)


func test_インベントリの武器を装備するとインベントリから消えて武器欄に入る():
	var bow := _weapon(Vector2i(2, 3))
	inventory.add(bow)

	assert_true(equipment.equip(bow, inventory))

	assert_eq(equipment.get_item("weapon"), bow)
	assert_eq(equipment.slot_of(bow), "weapon")
	assert_false(inventory.items.has(bow))


func test_防具は防具欄に入る():
	var armor := _item("armor", Vector2i(2, 3))
	inventory.add(armor)

	equipment.equip(armor, inventory)

	assert_eq(equipment.get_item("armor"), armor)
	assert_null(equipment.get_item("weapon"))


func test_指輪は空いている指輪欄に入り両方埋まっていれば1つ目と入れ替える():
	var a := _ring()
	var b := _ring()
	var c := _ring()
	for ring in [a, b, c]:
		inventory.add(ring)

	equipment.equip(a, inventory)
	equipment.equip(b, inventory)
	assert_eq(equipment.get_item("ring1"), a)
	assert_eq(equipment.get_item("ring2"), b)

	equipment.equip(c, inventory)
	assert_eq(equipment.get_item("ring1"), c)
	assert_true(inventory.items.has(a))


func test_スロットを指定して装備でき合わないスロットには入らない():
	var a := _ring()
	inventory.add(a)

	assert_false(equipment.equip(a, inventory, "weapon"))
	assert_true(inventory.items.has(a))

	assert_true(equipment.equip(a, inventory, "ring2"))
	assert_eq(equipment.get_item("ring2"), a)
	assert_null(equipment.get_item("ring1"))


func test_指輪1の指輪を指輪2に動かすと入れ替わる():
	var a := _ring()
	var b := _ring()
	inventory.add(a)
	inventory.add(b)
	equipment.equip(a, inventory, "ring1")
	equipment.equip(b, inventory, "ring2")

	assert_true(equipment.equip(a, inventory, "ring2"))

	assert_eq(equipment.get_item("ring1"), b)
	assert_eq(equipment.get_item("ring2"), a)


func test_装備していれば入れ替え外した武器は装備した武器のあった所に戻る():
	var old := _weapon(Vector2i(1, 3))
	var new := _weapon(Vector2i(1, 3))
	inventory.add(old)
	equipment.equip(old, inventory)
	inventory.place(new, Vector2i(2, 0))

	assert_true(equipment.equip(new, inventory))

	assert_eq(equipment.get_item("weapon"), new)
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

	assert_eq(equipment.get_item("weapon"), old)
	assert_eq(inventory.position_of(new), Vector2i(0, 0))


func test_外すとインベントリに戻る():
	var bow := _weapon(Vector2i(2, 3))
	inventory.add(bow)
	equipment.equip(bow, inventory)

	assert_true(equipment.unequip("weapon", inventory))

	assert_null(equipment.get_item("weapon"))
	assert_true(inventory.items.has(bow))


func test_外す先のマスを指定できて置けなければ外さない():
	var bow := _weapon(Vector2i(2, 3))
	inventory.add(bow)
	equipment.equip(bow, inventory)

	assert_false(equipment.unequip("weapon", inventory, Vector2i(3, 0)))
	assert_eq(equipment.get_item("weapon"), bow)

	assert_true(equipment.unequip("weapon", inventory, Vector2i(2, 0)))
	assert_eq(inventory.position_of(bow), Vector2i(2, 0))


func test_インベントリに入りきらなければ外せない():
	var bow := _weapon(Vector2i(2, 3))
	inventory.add(bow)
	equipment.equip(bow, inventory)
	inventory.add(_weapon(Vector2i(4, 3)))

	assert_false(equipment.unequip("weapon", inventory))

	assert_eq(equipment.get_item("weapon"), bow)


func test_すべてのスロットの効果を返す():
	assert_eq(equipment.effects(), [])

	var bow := _weapon(Vector2i(2, 3), 5)
	var ring := _ring(2)
	inventory.add(bow)
	inventory.add(ring)
	equipment.equip(bow, inventory)
	equipment.equip(ring, inventory)

	assert_eq(equipment.effects(), [
		{"type": "flat", "stat": "attack", "value": 5},
		{"type": "flat", "stat": "attack", "value": 2},
	])


func test_あるアイテムを装備した場合の効果を返す():
	var bow := _weapon(Vector2i(2, 3), 5)
	var ring := _ring(2)
	var other_bow := _weapon(Vector2i(2, 3), 9)
	inventory.add(bow)
	inventory.add(ring)
	equipment.equip(bow, inventory)

	# 指輪は空いている指輪欄に入る
	assert_eq(equipment.effects_if_equipped(ring).size(), 2)
	# 武器は今の武器と入れ替わる
	assert_eq(equipment.effects_if_equipped(other_bow), [{"type": "flat", "stat": "attack", "value": 9}])
	# 装備中のものは今のまま
	assert_eq(equipment.effects_if_equipped(bow), equipment.effects())


func test_初期装備はコモンの短弓と革の鎧で指輪欄は空き():
	var starter := Equipment.starter()

	assert_eq(starter.get_item("weapon").base_id, "short_bow")
	assert_eq(starter.get_item("weapon").rarity, "common")
	assert_eq(starter.get_item("armor").base_id, "leather_armor")
	assert_null(starter.get_item("ring1"))
	assert_null(starter.get_item("ring2"))


func test_装備中のアイテムの名前と効果を出どころとして返す():
	var bow := _weapon(Vector2i(2, 3), 5)
	bow.base_name = "短弓"
	inventory.add(bow)
	equipment.equip(bow, inventory)

	assert_eq(equipment.sources(), [
		{"label": "短弓", "effects": [{"type": "flat", "stat": "attack", "value": 5}]},
	])


func test_比べる相手は同じ欄に装備しているアイテムで指輪なら両方の指輪():
	var inventory := Inventory.new()
	var equipment := Equipment.new()
	var bow := ItemGenerator.create("short_bow", "common")
	var ring_a := _ring()
	var ring_b := _ring()
	for item in [bow, ring_a, ring_b]:
		inventory.add(item)
		equipment.equip(item, inventory)

	assert_eq(equipment.compare_targets(ItemGenerator.create("short_bow", "common")), [bow])
	assert_eq(equipment.compare_targets(_ring()), [ring_a, ring_b])
	assert_eq(equipment.compare_targets(bow), [], "装備中のアイテムは比べない")
	assert_eq(Equipment.new().compare_targets(bow), [], "何も装備していなければ比べない")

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

	assert_eq(equipment.get_item("weapon1"), bow)
	assert_eq(equipment.slot_of(bow), "weapon1")
	assert_false(inventory.items.has(bow))


func test_防具は防具欄に入る():
	var armor := _item("armor", Vector2i(2, 3))
	inventory.add(armor)

	equipment.equip(armor, inventory)

	assert_eq(equipment.get_item("armor"), armor)
	assert_null(equipment.get_item("weapon1"))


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

	assert_false(equipment.equip(a, inventory, "weapon1"))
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

	assert_true(equipment.equip(new, inventory, "weapon1"))

	assert_eq(equipment.get_item("weapon1"), new)
	assert_eq(inventory.position_of(old), Vector2i(2, 0))


func test_外した武器が元の所に入らなければ空いている所に戻る():
	var old := _weapon(Vector2i(2, 3))
	var new := _weapon(Vector2i(1, 1))
	inventory.add(old)
	equipment.equip(old, inventory)
	inventory.place(new, Vector2i(3, 2))

	assert_true(equipment.equip(new, inventory, "weapon1"))

	assert_eq(inventory.position_of(old), Vector2i(0, 0))


func test_外した武器がインベントリに入らなければ入れ替えない():
	var old := _weapon(Vector2i(2, 3))
	var new := _weapon(Vector2i(1, 1))
	inventory.add(old)
	equipment.equip(old, inventory)
	inventory.place(new, Vector2i(0, 0))
	inventory.place(_weapon(Vector2i(3, 3)), Vector2i(1, 0))

	assert_false(equipment.equip(new, inventory, "weapon1"))

	assert_eq(equipment.get_item("weapon1"), old)
	assert_eq(inventory.position_of(new), Vector2i(0, 0))


func test_外すとインベントリに戻る():
	var bow := _weapon(Vector2i(2, 3))
	inventory.add(bow)
	equipment.equip(bow, inventory)

	assert_true(equipment.unequip("weapon1", inventory))

	assert_null(equipment.get_item("weapon1"))
	assert_true(inventory.items.has(bow))


func test_外す先のマスを指定できて置けなければ外さない():
	var bow := _weapon(Vector2i(2, 3))
	inventory.add(bow)
	equipment.equip(bow, inventory)

	assert_false(equipment.unequip("weapon1", inventory, Vector2i(3, 0)))
	assert_eq(equipment.get_item("weapon1"), bow)

	assert_true(equipment.unequip("weapon1", inventory, Vector2i(2, 0)))
	assert_eq(inventory.position_of(bow), Vector2i(2, 0))


func test_インベントリに入りきらなければ外せない():
	var bow := _weapon(Vector2i(2, 3))
	inventory.add(bow)
	equipment.equip(bow, inventory)
	inventory.add(_weapon(Vector2i(4, 3)))

	assert_false(equipment.unequip("weapon1", inventory))

	assert_eq(equipment.get_item("weapon1"), bow)


func test_初期装備はコモンの短弓と革の鎧で指輪欄は空き():
	var starter := Equipment.starter()

	assert_eq(starter.get_item("weapon1").base_id, "short_bow")
	assert_eq(starter.get_item("weapon1").rarity, "common")
	assert_eq(starter.get_item("armor").base_id, "leather_armor")
	assert_null(starter.get_item("weapon2"))
	assert_null(starter.get_item("ring1"))
	assert_null(starter.get_item("ring2"))


func test_装備中のアイテムの名前と効果を出どころとして返す():
	var ring := _ring(5)
	ring.base_name = "紅玉の指輪"
	inventory.add(ring)
	equipment.equip(ring, inventory)

	assert_eq(equipment.sources(), [
		{"label": "紅玉の指輪", "effects": [{"type": "flat", "stat": "attack", "value": 5}]},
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


func test_武器は2つまで装備でき両方埋まっていれば1つ目と入れ替える():
	var weapons := [_weapon(Vector2i.ONE), _weapon(Vector2i.ONE), _weapon(Vector2i.ONE)]
	for weapon in weapons:
		inventory.add(weapon)
		equipment.equip(weapon, inventory)

	assert_eq(equipment.get_item("weapon1"), weapons[2])
	assert_eq(equipment.get_item("weapon2"), weapons[1])
	assert_eq(inventory.items, [weapons[0]] as Array[Item])


func _equip(base_id: String) -> Item:
	var item := ItemGenerator.create(base_id, "common")
	inventory.add(item)
	equipment.equip(item, inventory)
	return item


func test_武器の攻撃の効果は武器ごとに分け体の効果だけを全体の出どころにする():
	inventory = Inventory.new()
	var shield := _equip("shield_bow")
	var bow := _equip("short_bow")
	_equip("ruby_ring")

	assert_eq(equipment.weapons(), [shield.weapon_effects(), bow.weapon_effects()])
	assert_eq(equipment.sources(), [
		{"label": "大盾弩", "effects": [{"type": "flat", "stat": "defense", "value": 6}]},
		{"label": "紅玉の指輪", "effects": [{"type": "flat", "stat": "attack", "value": 2}]},
	])
	for effect in shield.weapon_effects():
		assert_ne(effect["stat"], "defense")


func test_武器を装備したときにその武器の攻撃に効く効果を返す():
	inventory = Inventory.new()
	_equip("shield_bow")
	var needle := ItemGenerator.create("keen_needle", "common")

	var stats := Stats.calculate(equipment.effects_if_equipped(needle))

	assert_eq(stats["attack"], 11.0, "もう1つの武器の攻撃力は足さない")
	assert_eq(stats["defense"], 16.0, "もう1つの武器の防御力は体に効くので足す")


func test_武器を何も装備していなければ武器の一覧は空():
	assert_eq(equipment.weapons(), [])

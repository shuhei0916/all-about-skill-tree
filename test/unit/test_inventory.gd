extends GutTest


func _item(size: Vector2i) -> Item:
	var item := Item.new()
	item.size = size
	return item


func test_空いていれば左上から入る():
	var inventory := Inventory.new(4, 3)
	var item := _item(Vector2i(1, 2))

	assert_true(inventory.add(item))
	assert_eq(inventory.position_of(item), Vector2i(0, 0))
	assert_eq(inventory.items, [item])


func test_次のアイテムは同じ列の空いている所から順に入る():
	# PoE と同じく、左の列を上から埋めてから右の列へ進む
	var inventory := Inventory.new(4, 3)
	var a := _item(Vector2i(1, 2))
	var b := _item(Vector2i(1, 1))
	var c := _item(Vector2i(1, 2))
	inventory.add(a)
	inventory.add(b)
	inventory.add(c)

	assert_eq(inventory.position_of(b), Vector2i(0, 2))
	assert_eq(inventory.position_of(c), Vector2i(1, 0))


func test_アイテムは大きさの分だけマスを使いほかのアイテムと重ならない():
	var inventory := Inventory.new(4, 3)
	var big := _item(Vector2i(2, 3))
	var small := _item(Vector2i(1, 1))
	inventory.add(big)

	assert_false(inventory.place(small, Vector2i(1, 2)))
	assert_true(inventory.place(small, Vector2i(2, 2)))


func test_枠からはみ出す所には置けない():
	var inventory := Inventory.new(4, 3)

	assert_false(inventory.place(_item(Vector2i(2, 2)), Vector2i(3, 0)))
	assert_false(inventory.place(_item(Vector2i(1, 2)), Vector2i(0, 2)))
	assert_false(inventory.place(_item(Vector2i(1, 1)), Vector2i(-1, 0)))


func test_入りきらなければ入らない():
	var inventory := Inventory.new(2, 2)
	inventory.add(_item(Vector2i(2, 1)))
	var tall := _item(Vector2i(1, 2))

	assert_false(inventory.add(tall))
	assert_false(inventory.items.has(tall))


func test_マスからアイテムを引ける大きいアイテムはどのマスからでも():
	var inventory := Inventory.new(4, 3)
	var big := _item(Vector2i(2, 3))
	inventory.add(big)

	assert_eq(inventory.item_at(Vector2i(0, 0)), big)
	assert_eq(inventory.item_at(Vector2i(1, 2)), big)
	assert_null(inventory.item_at(Vector2i(2, 0)))


func test_取り出すとマスが空く():
	var inventory := Inventory.new(2, 2)
	var big := _item(Vector2i(2, 2))
	inventory.add(big)

	inventory.remove(big)

	assert_null(inventory.item_at(Vector2i(1, 1)))
	assert_eq(inventory.items, [])
	assert_true(inventory.add(_item(Vector2i(2, 2))))


func test_既定の大きさは画面の右の列に収まる8かける8():
	var inventory := Inventory.new()

	assert_eq(inventory.columns, 8)
	assert_eq(inventory.rows, 8)

extends GutTest

var view: InventoryView
var inventory: Inventory
var equipment: Equipment


func before_each():
	inventory = Inventory.new()
	equipment = Equipment.new()
	view = autofree(InventoryView.new())
	view.show_items(inventory, equipment)


func _item(size: Vector2i, slot := "weapon") -> Item:
	var item := Item.new()
	item.size = size
	item.slot = slot
	return item


func _button(position: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = position
	view._gui_input(event)


func _move(position: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = position
	view._gui_input(event)


func _click(position: Vector2) -> void:
	_button(position, true)
	_button(position, false)


## from で押して to まで動かして離す。
func _drag(from: Vector2, to: Vector2) -> void:
	_button(from, true)
	_move(from.lerp(to, 0.5))
	_move(to)
	_button(to, false)


func test_マスの位置からインベントリのアイテムを引ける():
	var big := _item(Vector2i(2, 3))
	inventory.place(big, Vector2i(3, 1))

	assert_eq(view.item_at(view.cell_center(Vector2i(4, 3))), big)
	assert_null(view.item_at(view.cell_center(Vector2i(5, 3))))


func test_装備欄の位置から装備中のアイテムを引ける():
	var bow := _item(Vector2i(2, 3))
	var ring := _item(Vector2i.ONE, "ring")
	inventory.add(bow)
	inventory.add(ring)
	equipment.equip(bow, inventory)
	equipment.equip(ring, inventory, "ring2")

	assert_eq(view.item_at(view.slot_rect("weapon").get_center()), bow)
	assert_eq(view.item_at(view.slot_rect("ring2").get_center()), ring)
	assert_null(view.item_at(view.slot_rect("ring1").get_center()))
	assert_eq(view.slot_at(view.slot_rect("armor").get_center()), "armor")


func test_装備欄どうしは重ならずマス目とも重ならない():
	var rects: Array[Rect2] = []
	for slot in Equipment.SLOTS:
		rects.append(view.slot_rect(slot))
	rects.append(Rect2(view.cell_center(Vector2i.ZERO) - Vector2.ONE * InventoryView.CELL / 2.0,
		Vector2(inventory.columns, inventory.rows) * InventoryView.CELL))
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			assert_false(rects[i].intersects(rects[j]), "%d と %d が重なる" % [i, j])


func test_インベントリのアイテムをクリックすると装備する():
	var bow := _item(Vector2i(2, 3))
	inventory.add(bow)
	watch_signals(view)

	_click(view.cell_center(Vector2i(0, 0)))

	assert_eq(equipment.get_item("weapon"), bow)
	assert_signal_emitted(view, "equipment_changed")


func test_装備欄をクリックすると外す():
	var bow := _item(Vector2i(2, 3))
	inventory.add(bow)
	equipment.equip(bow, inventory)
	watch_signals(view)

	_click(view.slot_rect("weapon").get_center())

	assert_null(equipment.get_item("weapon"))
	assert_true(inventory.items.has(bow))
	assert_signal_emitted(view, "equipment_changed")


func test_何もない所をクリックしても何も起きない():
	watch_signals(view)

	_click(view.cell_center(Vector2i(6, 2)))

	assert_signal_not_emitted(view, "equipment_changed")


func test_ドラッグしてマス目の中の別の所へ動かせる():
	var bow := _item(Vector2i(2, 3))
	inventory.add(bow)

	# 左上のマスを掴んで、左上が (5, 1) に来るように動かす
	_drag(view.cell_center(Vector2i(0, 0)), view.cell_center(Vector2i(5, 1)))

	assert_eq(inventory.position_of(bow), Vector2i(5, 1))
	assert_null(equipment.get_item("weapon"))


func test_掴んだ位置を保ったまま動かす():
	var bow := _item(Vector2i(2, 3))
	inventory.add(bow)

	# 右下のマス (1, 2) を掴んで (6, 4) で離すと、左上は (5, 2)
	_drag(view.cell_center(Vector2i(1, 2)), view.cell_center(Vector2i(6, 4)))

	assert_eq(inventory.position_of(bow), Vector2i(5, 2))


func test_置けない所へドラッグしても元のまま():
	var bow := _item(Vector2i(2, 3))
	var other := _item(Vector2i(1, 1))
	inventory.add(bow)
	inventory.place(other, Vector2i(6, 1))

	_drag(view.cell_center(Vector2i(0, 0)), view.cell_center(Vector2i(5, 1)))
	assert_eq(inventory.position_of(bow), Vector2i(0, 0))

	# マス目からはみ出す所も同じ
	_drag(view.cell_center(Vector2i(0, 0)), view.cell_center(Vector2i(7, 7)))
	assert_eq(inventory.position_of(bow), Vector2i(0, 0))


func test_装備欄へドラッグすると装備する():
	var ring := _item(Vector2i.ONE, "ring")
	inventory.add(ring)
	watch_signals(view)

	_drag(view.cell_center(Vector2i(0, 0)), view.slot_rect("ring2").get_center())

	assert_eq(equipment.get_item("ring2"), ring)
	assert_signal_emitted(view, "equipment_changed")


func test_合わない装備欄へドラッグしても装備しない():
	var ring := _item(Vector2i.ONE, "ring")
	inventory.add(ring)

	_drag(view.cell_center(Vector2i(0, 0)), view.slot_rect("weapon").get_center())

	assert_null(equipment.get_item("weapon"))
	assert_eq(inventory.position_of(ring), Vector2i(0, 0))


func test_装備欄からマス目へドラッグすると外してそこに置く():
	var bow := _item(Vector2i(2, 3))
	inventory.add(bow)
	equipment.equip(bow, inventory)
	watch_signals(view)

	# 装備欄では中央に描くので、中央を掴むと左上までのずれは (1, 1.5) マス分。
	# (3, 0) を左上にするには、(3, 1) のマスの中央から半マス右で離す
	var grab: Vector2 = view.slot_rect("weapon").get_center()
	var drop: Vector2 = view.cell_center(Vector2i(3, 1)) + Vector2(InventoryView.CELL / 2.0, 0)
	_drag(grab, drop)

	assert_null(equipment.get_item("weapon"))
	assert_eq(inventory.position_of(bow), Vector2i(3, 0))
	assert_signal_emitted(view, "equipment_changed")


func test_ドラッグ中は掴んだアイテムを覚えていて離すと放す():
	var bow := _item(Vector2i(2, 3))
	inventory.add(bow)

	_button(view.cell_center(Vector2i(0, 0)), true)
	_move(view.cell_center(Vector2i(3, 0)))
	assert_eq(view.dragging_item(), bow)

	_button(view.cell_center(Vector2i(3, 0)), false)
	assert_null(view.dragging_item())


func test_装備欄はマス目の上にあり幅はマス目に収まる():
	var grid_top := view.cell_center(Vector2i.ZERO).y - InventoryView.CELL / 2.0
	var width := inventory.columns * InventoryView.CELL

	for slot in Equipment.SLOTS:
		assert_lt(view.slot_rect(slot).end.y, grid_top, slot)
		assert_between(view.slot_rect(slot).position.x, 0.0, width, slot)
		assert_between(view.slot_rect(slot).end.x, 0.0, width, slot)
	assert_eq(view.custom_minimum_size.x, width)


func test_カーソルが外に出たあと同じアイテムに戻ると説明をもう一度出す():
	var bow := _item(Vector2i(2, 3))
	inventory.add(bow)
	_move(view.cell_center(Vector2i.ZERO))
	view.notification(Control.NOTIFICATION_MOUSE_EXIT)
	watch_signals(view)

	_move(view.cell_center(Vector2i.ZERO))

	assert_signal_emitted_with_parameters(view, "item_hovered", [bow])


func _right_click(position: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = true
	event.position = position
	view._gui_input(event)


func _add_rings(count: int) -> void:
	for i in count:
		inventory.add(ItemGenerator.create("iron_ring", "common"))


func test_同じアイテムに重ねて離すと合成する():
	_add_rings(2)
	watch_signals(view)

	_drag(view.cell_center(Vector2i(0, 0)), view.cell_center(Vector2i(0, 1)))

	assert_eq(inventory.items.size(), 1)
	assert_eq(inventory.item_at(Vector2i(0, 1)).rarity, "uncommon")
	assert_signal_emitted(view, "items_merged")
	assert_signal_not_emitted(view, "equipment_changed", "装備の音は鳴らさない")


func test_装備中の同じアイテムに重ねて離すと入れ替えずに合成する():
	_add_rings(2)
	equipment.equip(inventory.items[0], inventory, "ring1")

	_drag(view.cell_center(Vector2i(0, 1)), view.slot_rect("ring1").get_center())

	assert_eq(equipment.get_item("ring1").rarity, "uncommon")
	assert_eq(inventory.items.size(), 0)


func test_右クリックで同じアイテムと合成する():
	_add_rings(2)
	watch_signals(view)

	_right_click(view.cell_center(Vector2i(0, 0)))

	assert_eq(inventory.items.size(), 1)
	assert_eq(inventory.item_at(Vector2i(0, 0)).rarity, "uncommon")
	assert_signal_emitted(view, "items_merged")


func test_右クリックで合成できなければ理由を知らせる():
	_add_rings(1)
	watch_signals(view)

	_right_click(view.cell_center(Vector2i(0, 0)))

	assert_signal_emitted(view, "merge_failed")
	assert_signal_not_emitted(view, "items_merged")
	assert_eq(inventory.items.size(), 1)


func test_ドラッグ中の右クリックでは合成しない():
	_add_rings(2)
	_button(view.cell_center(Vector2i(0, 0)), true)
	_move(view.cell_center(Vector2i(3, 0)))

	_right_click(view.cell_center(Vector2i(0, 1)))

	assert_eq(inventory.items.size(), 2)


func test_売却の欄へドラッグするとそのアイテムの売却を知らせる():
	_add_rings(1)
	var ring := inventory.items[0]
	watch_signals(view)

	_drag(view.cell_center(Vector2i(0, 0)), view.sell_rect().get_center())

	assert_signal_emitted_with_parameters(view, "sell_requested", [ring])
	assert_null(view.dragging_item())


func test_Ctrlを押しながらクリックすると装備せずに売却を知らせる():
	_add_rings(1)
	var ring := inventory.items[0]
	watch_signals(view)
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.ctrl_pressed = true
	event.position = view.cell_center(Vector2i(0, 0))

	view._gui_input(event)
	_button(event.position, false)

	assert_signal_emitted_with_parameters(view, "sell_requested", [ring])
	assert_eq(equipment.slot_of(ring), "")


func test_売却の欄をクリックしただけでは何も売らない():
	_add_rings(1)
	watch_signals(view)

	_click(view.sell_rect().get_center())

	assert_signal_not_emitted(view, "sell_requested")


func test_売却の欄はマス目の下にあり大きさに含まれる():
	assert_gt(view.sell_rect().position.y, view.cell_center(Vector2i(0, 7)).y + InventoryView.CELL / 2.0)
	assert_true(Rect2(Vector2.ZERO, view.custom_minimum_size).encloses(view.sell_rect()))


func test_武器と防具と指輪の欄はまとめて左右の真ん中に置く():
	var group := Rect2()
	for slot in Equipment.SLOTS:
		group = view.slot_rect(slot) if group.has_area() == false else group.merge(view.slot_rect(slot))

	assert_almost_eq(group.get_center().x, view.custom_minimum_size.x / 2.0, 0.5)

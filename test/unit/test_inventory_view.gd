extends GutTest

var view: InventoryView
var inventory: Inventory
var equipment: Equipment


func before_each():
	inventory = Inventory.new()
	equipment = Equipment.new()
	view = autofree(InventoryView.new())
	view.show_items(inventory, equipment)


func _item(size: Vector2i) -> Item:
	var item := Item.new()
	item.size = size
	return item


func _click(position: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = position
	view._gui_input(event)


func test_マスの位置からインベントリのアイテムを引ける():
	var big := _item(Vector2i(2, 3))
	inventory.place(big, Vector2i(3, 1))

	assert_eq(view.item_at(view.cell_center(Vector2i(4, 3))), big)
	assert_null(view.item_at(view.cell_center(Vector2i(5, 3))))


func test_装備欄の位置から装備中の武器を引ける():
	var bow := _item(Vector2i(2, 3))
	inventory.add(bow)
	equipment.equip(bow, inventory)

	assert_eq(view.item_at(view.weapon_slot_rect().get_center()), bow)


func test_インベントリのアイテムをクリックすると装備する():
	var bow := _item(Vector2i(2, 3))
	inventory.add(bow)
	watch_signals(view)

	_click(view.cell_center(Vector2i(0, 0)))

	assert_eq(equipment.weapon, bow)
	assert_signal_emitted(view, "equipment_changed")


func test_装備欄をクリックすると外す():
	var bow := _item(Vector2i(2, 3))
	inventory.add(bow)
	equipment.equip(bow, inventory)
	watch_signals(view)

	_click(view.weapon_slot_rect().get_center())

	assert_null(equipment.weapon)
	assert_true(inventory.items.has(bow))
	assert_signal_emitted(view, "equipment_changed")


func test_何もない所をクリックしても何も起きない():
	watch_signals(view)

	_click(view.cell_center(Vector2i(6, 2)))

	assert_signal_not_emitted(view, "equipment_changed")

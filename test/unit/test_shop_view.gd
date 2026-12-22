extends GutTest
## 店の棚の表示。棚にカーソルを合わせると説明を出し、クリックで買うことを知らせる。

var view: ShopView
var shop: Shop


func before_each():
	view = add_child_autofree(ShopView.new())
	view.size = Vector2(560, ShopView.HEIGHT)
	shop = Shop.new()
	shop.offers = [ItemGenerator.create("wand", "common"), null, ItemGenerator.create("robe", "rare"), ItemGenerator.create("iron_ring", "common")]
	view.show_shop(shop)


func _mouse(event: InputEventMouse, position: Vector2) -> void:
	event.position = position
	view._gui_input(event)


func _click(position: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		_mouse(event, position)


func test_棚は横に並び重ならず欄に収まる():
	for i in Shop.OFFER_COUNT:
		var rect := view.card_rect(i)
		assert_true(Rect2(Vector2.ZERO, view.size).encloses(rect), str(rect))
		if i > 0:
			assert_lt(view.card_rect(i - 1).end.x, rect.position.x)


func test_棚にカーソルを合わせるとその品の説明を出す():
	watch_signals(view)

	_mouse(InputEventMouseMotion.new(), view.card_rect(2).get_center())

	assert_signal_emitted_with_parameters(view, "item_hovered", [shop.offers[2]])


func test_棚をクリックするとその棚を買うことを知らせる():
	watch_signals(view)

	_click(view.card_rect(3).get_center())

	assert_signal_emitted_with_parameters(view, "buy_requested", [3])


func test_売り切れの棚は説明もクリックも反応しない():
	watch_signals(view)

	_mouse(InputEventMouseMotion.new(), view.card_rect(1).get_center())
	_click(view.card_rect(1).get_center())

	assert_signal_not_emitted(view, "buy_requested")
	assert_eq(view.index_at(view.card_rect(1).get_center()), -1)

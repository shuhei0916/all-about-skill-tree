class_name InventoryView
extends Control
## 装備欄（武器×2・防具・指輪×2）を上に、インベントリのマス目を下に描く。PoE のインベントリ画面に倣う。
## アイテムはドラッグ＆ドロップで、マス目の中で動かす・装備欄に入れる・装備欄から外すことができる。
## 動かさずに離したとき（クリック）は、インベントリのアイテムなら装備し、装備中のアイテムなら外す。
## 同じ種類・同じレアリティのアイテムに重ねて離すか、右クリックすると合成する（ItemMerge）。
## 下の売却の欄へドラッグするか、Ctrl を押しながらクリックすると売却を知らせる。

signal item_hovered(item: Item)
## 装備かインベントリの中身が変わった
signal equipment_changed
## 合成して item ができた（equipment_changed は出さない）
signal items_merged(item: Item)
## 右クリックしたアイテムを合成できなかった。reason はその理由
signal merge_failed(reason: String)
## item を売ろうとした。取り除くのは受け取った側
signal sell_requested(item: Item)

## 1マスの大きさ。基準の画面（1152×648）の右の列に、装備欄・マス目・次へ進むボタンが縦に収まるようにする
const CELL := 36.0
## 装備欄どうしの間
const SLOT_GAP := 8.0
## 装備欄とマス目の見出しの間
const GAP := 6.0
## 「装備」「インベントリ」の見出しの高さ
const HEADER := 30.0
## マス目の下の、売却の欄の高さ
const SELL_HEIGHT := 26.0
## これより動かしたらクリックではなくドラッグとみなす（ピクセル）
const DRAG_THRESHOLD := 6.0
const COLOR_CELL := Color("1d1f26")
const COLOR_CELL_LINE := Color("2c2f38")
const COLOR_SLOT := Color("23252d")
const COLOR_ITEM_BACK := Color("2a2633")
const COLOR_HOVER := Color(1, 1, 1, 0.08)
const COLOR_TEXT := Color("b8bcc8")
const COLOR_SLOT_LABEL := Color("4a4e5a")
const COLOR_CREDIT := Color("f2c14e")
const COLOR_DROP_OK := Color(0.3, 0.9, 0.4, 0.25)
const COLOR_DROP_NG := Color(0.9, 0.3, 0.3, 0.25)
const COLOR_DROP_MERGE := Color(1.0, 0.85, 0.3, 0.45)

var inventory: Inventory
var equipment: Equipment
var _hovered: Item
## 押している間のアイテムと、押した位置・アイテムの左上から押した位置までのずれ
var _held: Item
var _press_position := Vector2.ZERO
var _grab_offset := Vector2.ZERO
var _dragging := false
var _cursor := Vector2.ZERO


func _init() -> void:
	_update_minimum_size(8, 8)


func show_items(p_inventory: Inventory, p_equipment: Equipment) -> void:
	inventory = p_inventory
	equipment = p_equipment
	_held = null
	_dragging = false
	_update_minimum_size(inventory.columns, inventory.rows)
	queue_redraw()


func _update_minimum_size(columns: int, rows: int) -> void:
	custom_minimum_size = Vector2(columns * CELL, _grid_origin().y + rows * CELL + GAP + SELL_HEIGHT)


## 装備欄の位置。PoE に倣い、防具（2×3）と指輪2つを中央に縦に並べ、その左右に武器（2×4）を置く。
func slot_rect(slot: String) -> Rect2:
	var center_width := 2 * CELL + SLOT_GAP
	var center_x := (custom_minimum_size.x - center_width) / 2.0
	match slot:
		"weapon1":
			return Rect2(Vector2(center_x - SLOT_GAP - 2 * CELL, HEADER), Vector2(2, 4) * CELL)
		"weapon2":
			return Rect2(Vector2(center_x + center_width + SLOT_GAP, HEADER), Vector2(2, 4) * CELL)
		"armor":
			return Rect2(Vector2(center_x, HEADER), Vector2(center_width, 3 * CELL))
		"ring1":
			return Rect2(Vector2(center_x, HEADER + 3 * CELL + SLOT_GAP), Vector2.ONE * CELL)
		"ring2":
			return Rect2(Vector2(center_x + CELL + SLOT_GAP, HEADER + 3 * CELL + SLOT_GAP), Vector2.ONE * CELL)
	return Rect2()


## マス目の下の、ドラッグしてくると売れる欄。
func sell_rect() -> Rect2:
	return Rect2(0, custom_minimum_size.y - SELL_HEIGHT, custom_minimum_size.x, SELL_HEIGHT)


func _grid_origin() -> Vector2:
	return Vector2(0, HEADER + 4 * CELL + SLOT_GAP + GAP + HEADER)


func cell_center(cell: Vector2i) -> Vector2:
	return _grid_origin() + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


func _cell_at(position: Vector2) -> Vector2i:
	var local := (position - _grid_origin()) / CELL
	return Vector2i(floori(local.x), floori(local.y))


func _on_grid(position: Vector2) -> bool:
	return Rect2(_grid_origin(), Vector2(inventory.columns, inventory.rows) * CELL).has_point(position)


## position にある装備欄。なければ ""。
func slot_at(position: Vector2) -> String:
	for slot in Equipment.SLOTS:
		if slot_rect(slot).has_point(position):
			return slot
	return ""


## position（このコントロールの座標）にあるアイテム。装備欄なら装備中のアイテム。なければ null。
func item_at(position: Vector2) -> Item:
	if inventory == null:
		return null
	var slot := slot_at(position)
	if slot != "":
		return equipment.get_item(slot)
	return inventory.item_at(_cell_at(position))


## アイテムが描かれている範囲。装備欄では欄の中央に描く。
func item_rect(item: Item) -> Rect2:
	var item_size := Vector2(item.size) * CELL
	var slot := equipment.slot_of(item)
	if slot != "":
		return Rect2(slot_rect(slot).get_center() - item_size / 2.0, item_size)
	return Rect2(_grid_origin() + Vector2(inventory.position_of(item)) * CELL, item_size)


## ドラッグ中のアイテム。ドラッグしていなければ null。
func dragging_item() -> Item:
	return _held if _dragging else null


func _gui_input(event: InputEvent) -> void:
	if inventory == null:
		return
	if event is InputEventMouseMotion:
		_cursor = event.position
		if _held != null and not _dragging and event.position.distance_to(_press_position) > DRAG_THRESHOLD:
			_dragging = true
			_set_hovered(null)
		if not _dragging:
			_set_hovered(item_at(event.position))
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_cursor = event.position
		if event.pressed and event.ctrl_pressed:
			_sell(item_at(event.position))
		elif event.pressed:
			_held = item_at(event.position)
			if _held != null:
				_press_position = event.position
				_grab_offset = event.position - item_rect(_held).position
				_dragging = false
		elif _dragging and sell_rect().has_point(event.position):
			_sell(_held)
		elif _held != null:
			var merged := ItemMerge.merge(_held, item_at(event.position), inventory, equipment) if _dragging else null
			var changed := false
			if merged == null:
				changed = _drop(event.position) if _dragging else _click(_held)
			_held = null
			_dragging = false
			if merged != null:
				items_merged.emit(merged)
			elif changed:
				equipment_changed.emit()
			_refresh_hovered(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and _held == null:
		_merge_at(event.position)


func _sell(item: Item) -> void:
	_held = null
	_dragging = false
	if item != null:
		sell_requested.emit(item)
	_refresh_hovered(_cursor)


## 右クリック: position のアイテムを、同じアイテムと合成する。
func _merge_at(position: Vector2) -> void:
	var item := item_at(position)
	if item == null:
		return
	var reason := ItemMerge.error_for(item, inventory, equipment)
	if reason != "":
		merge_failed.emit(reason)
		return
	items_merged.emit(ItemMerge.merge_with_partner(item, inventory, equipment))
	_refresh_hovered(position)


## 同じ位置にあるアイテムが入れ替わったあとに、説明を出し直す。
func _refresh_hovered(position: Vector2) -> void:
	_hovered = null
	item_hovered.emit(null)
	_set_hovered(item_at(position))
	queue_redraw()


func _set_hovered(item: Item) -> void:
	if item != _hovered:
		_hovered = item
		item_hovered.emit(item)
		queue_redraw()


## クリック: インベントリのアイテムなら装備し、装備中なら外す。
func _click(item: Item) -> bool:
	var slot := equipment.slot_of(item)
	if slot != "":
		return equipment.unequip(slot, inventory)
	return equipment.equip(item, inventory)


## ドラッグしていたアイテムを position で放す。何か変わったら true。
func _drop(position: Vector2) -> bool:
	var slot := slot_at(position)
	if slot != "":
		if equipment.slot_of(_held) == slot:
			return false
		return equipment.equip(_held, inventory, slot)
	if not _on_grid(position):
		return false
	var cell := _drop_cell(position)
	var from := equipment.slot_of(_held)
	if from != "":
		return equipment.unequip(from, inventory, cell)
	var before := inventory.position_of(_held)
	return inventory.place(_held, cell) and cell != before


## 掴んでいるアイテムを position で放したときに、左上が来るマス（いちばん近いマス）。
func _drop_cell(position: Vector2) -> Vector2i:
	var top_left := (position - _grab_offset - _grid_origin()) / CELL
	return Vector2i(roundi(top_left.x), roundi(top_left.y))


## カーソルが外に出たら忘れる。同じアイテムに戻ってきたときに、説明をもう一度出せるようにする。
func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_set_hovered(null)


func _draw() -> void:
	if inventory == null:
		return
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(0, HEADER - 10), "装備", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, COLOR_TEXT)
	draw_string(font, Vector2(0, HEADER - 10), "Shift で装備中と比較",
		HORIZONTAL_ALIGNMENT_RIGHT, custom_minimum_size.x, 11, COLOR_TEXT)
	draw_string(font, _grid_origin() + Vector2(0, -10), "インベントリ",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 18, COLOR_TEXT)
	draw_string(font, _grid_origin() + Vector2(0, -10), "クリックで装備・右クリックで合成",
		HORIZONTAL_ALIGNMENT_RIGHT, custom_minimum_size.x, 11, COLOR_TEXT)

	for slot in Equipment.SLOTS:
		var rect := slot_rect(slot)
		draw_rect(rect, COLOR_SLOT)
		draw_rect(rect, COLOR_CELL_LINE, false, 2.0)
		if equipment.get_item(slot) == null:
			draw_string(font, rect.get_center() + Vector2(-rect.size.x / 2.0, 6), Equipment.SLOT_LABELS[slot],
				HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 16, COLOR_SLOT_LABEL)

	for x in inventory.columns:
		for y in inventory.rows:
			var cell := Rect2(_grid_origin() + Vector2(x, y) * CELL, Vector2.ONE * CELL)
			draw_rect(cell, COLOR_CELL)
			draw_rect(cell, COLOR_CELL_LINE, false, 1.0)

	for slot in Equipment.SLOTS:
		var item := equipment.get_item(slot)
		if item != null:
			_draw_item(item, item_rect(item), 0.35 if item == dragging_item() else 1.0)
	for item in inventory.items:
		_draw_item(item, item_rect(item), 0.35 if item == dragging_item() else 1.0)

	if _dragging:
		_draw_item(_held, Rect2(_cursor - _grab_offset, Vector2(_held.size) * CELL), 0.85)
		# 掴んだアイテムに隠れないよう、置ける所の印は最後に重ねる
		_draw_drop_target()
	# 掴んだアイテムに文字が隠れないよう、最後に描く
	_draw_sell_area(font)


## 売却の欄。カーソルを合わせたか掴んでいるアイテムがあれば、その売値も書く。
func _draw_sell_area(font: Font) -> void:
	var rect := sell_rect()
	var item := _held if _dragging else _hovered
	draw_rect(rect, COLOR_SLOT)
	if _dragging and rect.has_point(_cursor):
		draw_rect(rect, COLOR_DROP_MERGE)
	draw_rect(rect, COLOR_CELL_LINE, false, 2.0)
	var text := "ここで離すと売却" if _dragging else "ドラッグか Ctrl+クリックで売却"
	if item != null:
		text += "　+%d" % Shop.sell_price(item)
	draw_string(font, rect.position + Vector2(0, 18), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 13,
		COLOR_TEXT if item == null else COLOR_CREDIT)


## ドラッグ中に、放したら入る所を緑（入らなければ赤、合成できる相手なら黄）で示す。
func _draw_drop_target() -> void:
	var slot := slot_at(_cursor)
	var target := item_at(_cursor)
	if ItemMerge.can_merge(_held, target):
		draw_rect(item_rect(target), COLOR_DROP_MERGE)
	elif slot != "":
		var ok := Equipment.slots_for(_held).has(slot)
		draw_rect(slot_rect(slot), COLOR_DROP_OK if ok else COLOR_DROP_NG)
	elif _on_grid(_cursor):
		var cell := _drop_cell(_cursor)
		var ok := inventory.can_place(_held, cell, _held)
		var area := Rect2(_grid_origin() + Vector2(cell) * CELL, Vector2(_held.size) * CELL)
		area = area.intersection(Rect2(_grid_origin(), Vector2(inventory.columns, inventory.rows) * CELL))
		draw_rect(area, COLOR_DROP_OK if ok else COLOR_DROP_NG)


func _draw_item(item: Item, rect: Rect2, alpha := 1.0) -> void:
	var inner := rect.grow(-2.0)
	draw_rect(inner, Color(COLOR_ITEM_BACK, alpha))
	if item == _hovered:
		draw_rect(inner, COLOR_HOVER)
	draw_rect(inner, Color(Item.RARITY_COLORS[item.rarity], alpha), false, 2.0)
	ItemGlyph.draw(self, item.base_id, inner.grow(-minf(8.0, inner.size.x * 0.18)), alpha)
	if ItemMerge.partner_of(item, inventory, equipment) != null:
		_draw_merge_mark(inner, Item.RARITY_COLORS[Item.RARITIES[Item.RARITIES.find(item.rarity) + 1]])


## 合成できるアイテムの右上に付ける、できるもののレアリティの色の三角。
func _draw_merge_mark(rect: Rect2, color: Color) -> void:
	var corner := Vector2(rect.end.x - 3.0, rect.position.y + 3.0)
	var mark := PackedVector2Array([corner + Vector2(-10, 10), corner + Vector2(-5, 0), corner + Vector2(0, 10)])
	draw_colored_polygon(mark, color)
	draw_polyline(mark + PackedVector2Array([mark[0]]), Color.BLACK, 1.0)

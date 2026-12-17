class_name InventoryView
extends Control
## 装備欄（武器）とインベントリのマス目を描く。PoE のインベントリ画面に倣う。
## インベントリのアイテムをクリックすると装備し、装備欄の武器をクリックすると外す。

signal item_hovered(item: Item)
signal equipment_changed

const CELL := 52.0
## 装備欄の大きさ（マス）。PoE の武器欄と同じ 2×4
const WEAPON_SLOT_CELLS := Vector2i(2, 4)
## 装備欄とマス目の間
const GAP := 28.0
## 「武器」「インベントリ」の見出しの高さ
const HEADER := 30.0
const COLOR_CELL := Color("1d1f26")
const COLOR_CELL_LINE := Color("2c2f38")
const COLOR_SLOT := Color("23252d")
const COLOR_ITEM_BACK := Color("2a2633")
const COLOR_GLYPH := Color("d9d2c3")
const COLOR_HOVER := Color(1, 1, 1, 0.08)
const COLOR_TEXT := Color("b8bcc8")

var inventory: Inventory
var equipment: Equipment
var _hovered: Item


func _init() -> void:
	custom_minimum_size = Vector2(_grid_origin().x + 12 * CELL, HEADER + 5 * CELL)


func show_items(p_inventory: Inventory, p_equipment: Equipment) -> void:
	inventory = p_inventory
	equipment = p_equipment
	custom_minimum_size = Vector2(_grid_origin().x + inventory.columns * CELL, HEADER + inventory.rows * CELL)
	queue_redraw()


func weapon_slot_rect() -> Rect2:
	return Rect2(Vector2(0, HEADER), Vector2(WEAPON_SLOT_CELLS) * CELL)


func _grid_origin() -> Vector2:
	return Vector2(WEAPON_SLOT_CELLS.x * CELL + GAP, HEADER)


func cell_center(cell: Vector2i) -> Vector2:
	return _grid_origin() + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


func _cell_at(position: Vector2) -> Vector2i:
	var local := (position - _grid_origin()) / CELL
	return Vector2i(floori(local.x), floori(local.y))


## position（このコントロールの座標）にあるアイテム。装備欄なら装備中の武器。なければ null。
func item_at(position: Vector2) -> Item:
	if inventory == null:
		return null
	if weapon_slot_rect().has_point(position):
		return equipment.weapon
	return inventory.item_at(_cell_at(position))


func _gui_input(event: InputEvent) -> void:
	if inventory == null:
		return
	if event is InputEventMouseMotion:
		var hovered := item_at(event.position)
		if hovered != _hovered:
			_hovered = hovered
			item_hovered.emit(hovered)
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var clicked := item_at(event.position)
		if clicked == null:
			return
		var changed := equipment.unequip(inventory) if clicked == equipment.weapon else equipment.equip(clicked, inventory)
		if changed:
			equipment_changed.emit()
			# 同じ位置にある（入れ替わった）アイテムの説明を出し直す
			_hovered = item_at(event.position)
			item_hovered.emit(_hovered)
			queue_redraw()


func _draw() -> void:
	if inventory == null:
		return
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(0, HEADER - 10), "武器", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, COLOR_TEXT)
	draw_string(font, _grid_origin() + Vector2(0, -10), "インベントリ（クリックで装備）", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, COLOR_TEXT)

	var slot := weapon_slot_rect()
	draw_rect(slot, COLOR_SLOT)
	draw_rect(slot, COLOR_CELL_LINE, false, 2.0)
	if equipment.weapon != null:
		# 装備欄の中央に、アイテムの大きさで描く
		var item_size := Vector2(equipment.weapon.size) * CELL
		_draw_item(equipment.weapon, Rect2(slot.get_center() - item_size / 2.0, item_size))

	for x in inventory.columns:
		for y in inventory.rows:
			var cell := Rect2(_grid_origin() + Vector2(x, y) * CELL, Vector2.ONE * CELL)
			draw_rect(cell, COLOR_CELL)
			draw_rect(cell, COLOR_CELL_LINE, false, 1.0)
	for item in inventory.items:
		_draw_item(item, Rect2(_grid_origin() + Vector2(inventory.position_of(item)) * CELL, Vector2(item.size) * CELL))


func _draw_item(item: Item, rect: Rect2) -> void:
	var inner := rect.grow(-2.0)
	draw_rect(inner, COLOR_ITEM_BACK)
	if item == _hovered:
		draw_rect(inner, COLOR_HOVER)
	draw_rect(inner, Item.RARITY_COLORS[item.rarity], false, 2.0)
	_draw_glyph(item.base_id, inner.grow(-8.0))


## ベースごとの簡単な絵。
func _draw_glyph(base_id: String, rect: Rect2) -> void:
	var c := rect.get_center()
	var w := rect.size.x
	var h := rect.size.y
	match base_id:
		"short_bow", "long_bow":
			# 弓: 左に張り出した弧と、まっすぐな弦
			var top := Vector2(c.x + w * 0.15, rect.position.y)
			var bottom := Vector2(c.x + w * 0.15, rect.end.y)
			draw_arc(Vector2(top.x + h * 0.1, c.y), h * 0.55, PI * 0.62, PI * 1.38, 24, COLOR_GLYPH, 4.0)
			draw_line(top, bottom, COLOR_GLYPH, 1.5)
		"wand":
			draw_line(Vector2(c.x, rect.end.y), Vector2(c.x, rect.position.y + 10), COLOR_GLYPH, 5.0)
			draw_circle(Vector2(c.x, rect.position.y + 8), 7.0, Color("9fd3ff"))
		"crossbow":
			draw_line(Vector2(c.x, rect.position.y), Vector2(c.x, rect.end.y), COLOR_GLYPH, 5.0)
			draw_arc(Vector2(c.x, rect.position.y + h * 0.45), w * 0.45, PI * 1.1, PI * 1.9, 16, COLOR_GLYPH, 4.0)
		"throwing_knives":
			for i in 2:
				var x := c.x + (i - 0.5) * w * 0.4
				draw_colored_polygon(PackedVector2Array([
					Vector2(x, rect.position.y), Vector2(x + 6, c.y), Vector2(x - 6, c.y)]), COLOR_GLYPH)
				draw_line(Vector2(x, c.y), Vector2(x, rect.end.y), Color("8a6a4a"), 4.0)
		_:
			draw_rect(rect.grow(-rect.size.x * 0.3), COLOR_GLYPH)

class_name ShopView
extends Control
## 店の棚。並んでいるアイテムを横に並べ、絵と買値を描く。名前や性能はカーソルを合わせたときの説明に出す。
## クリックすると買うことを知らせる（買うのは受け取った側）。

signal item_hovered(item: Item)
signal buy_requested(index: int)

## 欄の高さ。見出しと棚
const HEIGHT := 92.0
const HEADER := 22.0
const GAP := 8.0
const COLOR_CARD := Color("1d1f26")
const COLOR_ITEM_BACK := Color("2a2633")
const COLOR_HOVER := Color(1, 1, 1, 0.08)
const COLOR_LINE := Color("2c2f38")
const COLOR_TEXT := Color("b8bcc8")
const COLOR_EMPTY := Color("4a4e5a")
const COLOR_CREDIT := Color("f2c14e")
const COLOR_SHORT := Color("d0605a")

var shop: Shop
var _hovered := -1


func _init() -> void:
	custom_minimum_size.y = HEIGHT


func show_shop(p_shop: Shop) -> void:
	shop = p_shop
	_hovered = -1
	queue_redraw()


func card_rect(index: int) -> Rect2:
	var width := (size.x - GAP * (Shop.OFFER_COUNT - 1)) / Shop.OFFER_COUNT
	return Rect2(index * (width + GAP), HEADER, width, size.y - HEADER)


## position にある、品の並んでいる棚。なければ -1。
func index_at(position: Vector2) -> int:
	if shop == null:
		return -1
	for i in mini(Shop.OFFER_COUNT, shop.offers.size()):
		if shop.offers[i] != null and card_rect(i).has_point(position):
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_set_hovered(index_at(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var index := index_at(event.position)
		if index >= 0:
			buy_requested.emit(index)
			# 買ったら棚が空くので、説明を消す
			_set_hovered(index_at(event.position))
			queue_redraw()


func _set_hovered(index: int) -> void:
	if index == _hovered:
		return
	_hovered = index
	item_hovered.emit(shop.offers[index] if index >= 0 else null)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_set_hovered(-1)


## 見出しの横に出す、持っているクレジット
func credits_text() -> String:
	return "クレジット %d" % shop.credits


func _draw() -> void:
	if shop == null:
		return
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(0, HEADER - 6), "ショップ", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, COLOR_TEXT)
	var title_width := font.get_string_size("ショップ", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_string(font, Vector2(title_width + 12, HEADER - 6), credits_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, COLOR_CREDIT)
	draw_string(font, Vector2(0, HEADER - 6), "クリックで購入", HORIZONTAL_ALIGNMENT_RIGHT, size.x, 11, COLOR_TEXT)
	for i in Shop.OFFER_COUNT:
		var rect := card_rect(i)
		draw_rect(rect, COLOR_CARD)
		var item: Item = shop.offers[i] if i < shop.offers.size() else null
		if item == null:
			draw_rect(rect, COLOR_LINE, false, 1.0)
			draw_string(font, Vector2(rect.position.x, rect.get_center().y + 5), "売り切れ",
				HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 13, COLOR_EMPTY)
			continue
		_draw_offer(font, item, rect, i == _hovered)


## 左に絵、右に買値。買えない値段は赤くする。
func _draw_offer(font: Font, item: Item, rect: Rect2, hovered: bool) -> void:
	var inner := rect.grow(-2.0)
	draw_rect(inner, COLOR_ITEM_BACK)
	if hovered:
		draw_rect(inner, COLOR_HOVER)
	draw_rect(inner, Item.RARITY_COLORS[item.rarity], false, 2.0)
	var picture := minf(inner.size.y - 12.0, inner.size.x * 0.5)
	var aspect := Vector2(item.size) / maxf(item.size.x, item.size.y)
	var glyph_size := aspect * picture
	var glyph_box := Rect2(inner.position + Vector2(8, (inner.size.y - glyph_size.y) / 2.0), glyph_size)
	ItemGlyph.draw(self, item.base_id, glyph_box)
	var price := Shop.buy_price(item)
	var price_x := inner.position.x + 8 + picture
	draw_string(font, Vector2(price_x, inner.get_center().y + 8), str(price), HORIZONTAL_ALIGNMENT_CENTER,
		inner.end.x - price_x, 22, COLOR_CREDIT if shop.credits >= price else COLOR_SHORT)

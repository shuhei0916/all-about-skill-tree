class_name Inventory
extends RefCounted
## PoE と同じマス目のインベントリ。アイテムは大きさ（横×縦）の分だけマスを使い、ほかのアイテムと重ならない。

var columns: int
var rows: int
## 入っているアイテム（入れた順）
var items: Array[Item] = []
## アイテム -> 左上のマス
var _positions := {}


func _init(p_columns := 12, p_rows := 5) -> void:
	columns = p_columns
	rows = p_rows


## 空いている所に入れる。PoE と同じく、左の列を上から埋めてから右の列へ進む。入らなければ false。
func add(item: Item) -> bool:
	for x in columns:
		for y in rows:
			if place(item, Vector2i(x, y)):
				return true
	return false


## cell を左上にして置く。はみ出すか、ほかのアイテムと重なるなら置かずに false。
func place(item: Item, cell: Vector2i) -> bool:
	if not can_place(item, cell):
		return false
	if not items.has(item):
		items.append(item)
	_positions[item] = cell
	return true


## ignore のアイテムは無いものとして判定する（同じアイテムを動かすとき用）。
func can_place(item: Item, cell: Vector2i, ignore: Item = null) -> bool:
	var area := Rect2i(cell, item.size)
	if area.position.x < 0 or area.position.y < 0 or area.end.x > columns or area.end.y > rows:
		return false
	for other in items:
		if other == item or other == ignore:
			continue
		if area.intersects(Rect2i(_positions[other], other.size)):
			return false
	return true


func remove(item: Item) -> void:
	items.erase(item)
	_positions.erase(item)


func position_of(item: Item) -> Vector2i:
	return _positions[item]


## cell を含むアイテム。なければ null。
func item_at(cell: Vector2i) -> Item:
	for item in items:
		if Rect2i(_positions[item], item.size).has_point(cell):
			return item
	return null

class_name Equipment
extends RefCounted
## 装備欄: 武器×2・防具・指輪×2。武器の攻撃の値は武器ごとに（weapons）、装備の効果は
## スキルツリーの効果に足して（sources）ウェーブに渡す。

const SLOTS: Array[String] = ["weapon1", "weapon2", "armor", "ring1", "ring2"]
const SLOT_LABELS := {"weapon1": "武器", "weapon2": "武器", "armor": "防具", "ring1": "指輪", "ring2": "指輪"}
## ランの開始時に装備しているアイテムのベース
const STARTER_BASES := {"weapon1": "short_bow", "armor": "leather_armor"}

## スロット -> アイテム
var _items := {}


## 初期装備（コモンの短弓と革の鎧）を装備した状態。
static func starter() -> Equipment:
	var equipment := Equipment.new()
	for slot in STARTER_BASES:
		equipment._items[slot] = ItemGenerator.create(STARTER_BASES[slot], "common")
	return equipment


func get_item(slot: String) -> Item:
	return _items.get(slot)


## slot の中身を item（空にするなら null）に置き換える。元のアイテムはなくなる（合成用）。
func put(slot: String, item: Item) -> void:
	_items[slot] = item


## item を、装備欄かインベントリのあった所から取り除く（合成・売却用）。
func take(item: Item, inventory: Inventory) -> void:
	var slot := slot_of(item)
	if slot != "":
		put(slot, null)
	else:
		inventory.remove(item)


## item を装備しているスロット。装備していなければ ""。
func slot_of(item: Item) -> String:
	for slot in SLOTS:
		if _items.get(slot) == item:
			return slot
	return ""


## item が入れるスロット。武器と指輪は、2つある欄のどちらにも入る。
static func slots_for(item: Item) -> Array[String]:
	if item.slot == "weapon" or item.slot == "ring":
		return [item.slot + "1", item.slot + "2"]
	return [item.slot]


## スロットを指定せずに装備したときに入るスロット。空いている所を優先し、埋まっていれば最初のスロット。
func default_slot(item: Item) -> String:
	var slots := slots_for(item)
	for slot in slots:
		if get_item(slot) == null:
			return slot
	return slots[0]


## item を slot（省くと default_slot）に装備する。item はインベントリにあるか、別のスロットに装備中のもの。
## slot にアイテムがあれば外して、item のあった所に戻す（インベントリなら同じマス、入らなければ空いている所）。
## 戻せないときや合わないスロットのときは、何も変えずに false を返す。
func equip(item: Item, inventory: Inventory, slot := "") -> bool:
	if slot == "":
		slot = default_slot(item)
	if not slots_for(item).has(slot):
		return false
	var old := get_item(slot)
	if old == item:
		return true
	var from := slot_of(item)
	if from != "":
		# 装備欄どうしの入れ替え（指輪1 ⇔ 指輪2、武器1 ⇔ 武器2）
		if old != null and not slots_for(old).has(from):
			return false
		_items[from] = old
		_items[slot] = item
		return true
	var cell := inventory.position_of(item)
	inventory.remove(item)
	if old != null and not inventory.place(old, cell) and not inventory.add(old):
		inventory.place(item, cell)
		return false
	_items[slot] = item
	return true


## slot のアイテムを外してインベントリに戻す。cell を指定すればそこへ、省けば空いている所へ。
## 入らなければ外さずに false。
func unequip(slot: String, inventory: Inventory, cell := Vector2i(-1, -1)) -> bool:
	var item := get_item(slot)
	if item == null:
		return false
	var stored := inventory.place(item, cell) if cell != Vector2i(-1, -1) else inventory.add(item)
	if not stored:
		return false
	_items[slot] = null
	return true


## 装備中の武器ごとの、攻撃の値（Item.weapon）。
func weapons() -> Array:
	var result := []
	for slot in SLOTS:
		var item := get_item(slot)
		if item != null and item.slot == "weapon":
			result.append(item.weapon)
	return result


## 装備中のアイテムごとの名前と効果。ステータスの内訳に使う。
func sources() -> Array:
	var result := []
	for slot in SLOTS:
		var item := get_item(slot)
		if item != null and not item.effects.is_empty():
			result.append({"label": item.base_name, "effects": item.effects})
	return result


## item と比べる、同じ欄に装備しているアイテム（武器と指輪は両方の欄）。item が装備中なら空。
func compare_targets(item: Item) -> Array[Item]:
	var result: Array[Item] = []
	if slot_of(item) != "":
		return result
	for slot in slots_for(item):
		var equipped := get_item(slot)
		if equipped != null:
			result.append(equipped)
	return result


## item を default_slot に装備したときの、装備全体の効果。装備中なら今のスロットのまま。
func effects_if_equipped(item: Item) -> Array:
	var target := slot_of(item)
	if target == "":
		target = default_slot(item)
	var result := item.effects.duplicate()
	for slot in SLOTS:
		if slot != target and get_item(slot) != null:
			result.append_array(get_item(slot).effects)
	return result

class_name ItemMerge
extends RefCounted
## アイテムの合成。同じ種類・同じレアリティの2つを、1つ上のレアリティの1つにする（Brotato の武器の合成に倣う）。


static func can_merge(a: Item, b: Item) -> bool:
	return a != null and b != null and a != b and a.base_id != "" \
		and a.base_id == b.base_id and a.rarity == b.rarity and not _is_top(a)


static func _is_top(item: Item) -> bool:
	return item.rarity == Item.RARITIES.back()


## source を target に重ねて合成し、できたアイテムを返す。できたものは target のあった所（装備欄かマス目）に入る。
## 合成できない組なら、何も変えずに null を返す。
static func merge(source: Item, target: Item, inventory: Inventory, equipment: Equipment) -> Item:
	if not can_merge(source, target):
		return null
	var result := ItemGenerator.create(target.base_id, Item.RARITIES[Item.RARITIES.find(target.rarity) + 1])
	_take(source, inventory, equipment)
	var slot := equipment.slot_of(target)
	if slot != "":
		equipment.put(slot, result)
	else:
		var cell := inventory.position_of(target)
		inventory.remove(target)
		# 同じ種類は同じ大きさなので、必ず同じマスに入る
		inventory.place(result, cell)
	return result


static func _take(item: Item, inventory: Inventory, equipment: Equipment) -> void:
	var slot := equipment.slot_of(item)
	if slot != "":
		equipment.put(slot, null)
	else:
		inventory.remove(item)


## item と合成できる相手。装備中のものを優先する。なければ null。
static func partner_of(item: Item, inventory: Inventory, equipment: Equipment) -> Item:
	for slot in Equipment.SLOTS:
		if can_merge(item, equipment.get_item(slot)):
			return equipment.get_item(slot)
	for other in inventory.items:
		if can_merge(item, other):
			return other
	return null


## item を、相手を自動で選んで合成する。どちらかを装備していれば、できたものを装備する。
static func merge_with_partner(item: Item, inventory: Inventory, equipment: Equipment) -> Item:
	var partner := partner_of(item, inventory, equipment)
	if partner != null and equipment.slot_of(partner) != "" and equipment.slot_of(item) == "":
		return merge(item, partner, inventory, equipment)
	return merge(partner, item, inventory, equipment)


## item を合成できない理由。合成できるなら ""。
static func error_for(item: Item, inventory: Inventory, equipment: Equipment) -> String:
	if _is_top(item):
		return "これ以上は合成できません"
	if partner_of(item, inventory, equipment) == null:
		return "合成には同じ種類・同じレアリティのものがもう1つ必要です"
	return ""

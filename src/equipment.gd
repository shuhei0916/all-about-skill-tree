class_name Equipment
extends RefCounted
## 装備欄。今は武器だけ。装備した武器の効果は、スキルツリーの効果に足してステージに渡す。

var weapon: Item


## インベントリの item を装備する。すでに装備していれば外して、item のあった所（入らなければ空いている所）に戻す。
## 外した武器がインベントリに入らなければ、何も変えずに false を返す。
func equip(item: Item, inventory: Inventory) -> bool:
	var old := weapon
	var cell := inventory.position_of(item)
	inventory.remove(item)
	if old != null and not inventory.place(old, cell) and not inventory.add(old):
		inventory.place(item, cell)
		return false
	weapon = item
	return true


## 外してインベントリの空いている所に戻す。入らなければ外さずに false。
func unequip(inventory: Inventory) -> bool:
	if weapon == null or not inventory.add(weapon):
		return false
	weapon = null
	return true


func effects() -> Array:
	return weapon.effects() if weapon != null else []

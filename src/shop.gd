class_name Shop
extends RefCounted
## クレジットと、その使い道。アイテムを売ってクレジットにし、クレジットでEXPを買う（TFT に倣う）。

## 1回に買えるEXPと、その値段。レベルはスキルポイントとレアリティの両方を良くするので、敵を倒して得る分より少し足せる程度の値段にする
const EXP_AMOUNT := 4
const EXP_PRICE := 8
## レアリティごとの売値。2つを合成すると1つ上になるので、1つ上がるごとに2倍にして、合成の前後で損得が出ないようにする
const SELL_PRICES := {"common": 1, "uncommon": 2, "rare": 4, "epic": 8, "legendary": 16}

var credits := 0


static func sell_price(item: Item) -> int:
	return SELL_PRICES[item.rarity]


## インベントリか装備欄にある item を売る。
func sell(item: Item, inventory: Inventory, equipment: Equipment) -> void:
	equipment.take(item, inventory)
	credits += sell_price(item)


func can_buy_exp() -> bool:
	return credits >= EXP_PRICE


## EXPを買い、レベルが上がった回数を返す。クレジットが足りなければ何もしない。
func buy_exp(level: PlayerLevel) -> int:
	if not can_buy_exp():
		return 0
	credits -= EXP_PRICE
	return level.add_exp(EXP_AMOUNT)

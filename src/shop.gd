class_name Shop
extends RefCounted
## クレジットと、その使い道。アイテムを売ってクレジットにし、クレジットでEXPとアイテムを買う（TFT に倣う）。
## 店にはウェーブの合間にアイテムが並ぶ。ウェーブをクリアするたびに無料で入れ替わり、クレジットを払えばリロール（引き直し）できる。

## 1回に買えるEXPと、その値段。レベルはスキルポイントとレアリティの両方を良くするので、敵を倒して得る分より少し足せる程度の値段にする
const EXP_AMOUNT := 4
const EXP_PRICE := 8
## レアリティごとの売値。2つを合成すると1つ上になるので、1つ上がるごとに2倍にして、合成の前後で損得が出ないようにする
const SELL_PRICES := {"common": 1, "uncommon": 2, "rare": 4, "epic": 8, "legendary": 16}
## 店に並ぶアイテムの数
const OFFER_COUNT := 4
## 買値は売値のこの倍。買ってすぐ売ると損をする
const BUY_RATIO := 3
## リロールの値段。最初は REROLL_BASE で、同じ合間にリロールするたびに REROLL_STEP ずつ上がる（Brotato に倣う）
const REROLL_BASE := 1
const REROLL_STEP := 1

var credits := 0
## 店に並んでいるアイテム。買った棚は null
var offers: Array = []
## 今の合間にリロールした回数
var rerolls := 0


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


static func buy_price(item: Item) -> int:
	return sell_price(item) * BUY_RATIO


## ウェーブの後の入れ替え。品ぞろえを無料で作り直し、リロールの値段を最初に戻す。
func restock(rng: RandomNumberGenerator, level: PlayerLevel) -> void:
	rerolls = 0
	_fill(rng, level)


func reroll_price() -> int:
	return REROLL_BASE + REROLL_STEP * rerolls


func can_reroll() -> bool:
	return credits >= reroll_price()


## クレジットを払って品ぞろえを作り直す。足りなければ何もせず false。
func reroll(rng: RandomNumberGenerator, level: PlayerLevel) -> bool:
	if not can_reroll():
		return false
	credits -= reroll_price()
	rerolls += 1
	_fill(rng, level)
	return true


## index の棚のアイテムを買えない理由。買えるなら ""。
func buy_failure(index: int, inventory: Inventory) -> String:
	var item: Item = offers[index] if index < offers.size() else null
	if item == null:
		return "売り切れ"
	if credits < buy_price(item):
		return "クレジットが足りない"
	if not _fits(item, inventory):
		return "インベントリに空きがない"
	return ""


func can_buy(index: int, inventory: Inventory) -> bool:
	return buy_failure(index, inventory) == ""


## index の棚のアイテムを買ってインベントリに入れる。買えなければ何もせず false。
func buy(index: int, inventory: Inventory) -> bool:
	if not can_buy(index, inventory):
		return false
	var item: Item = offers[index]
	inventory.add(item)
	credits -= buy_price(item)
	offers[index] = null
	return true


func _fill(rng: RandomNumberGenerator, level: PlayerLevel) -> void:
	offers = []
	for i in OFFER_COUNT:
		offers.append(ItemGenerator.generate(rng, level.level))


static func _fits(item: Item, inventory: Inventory) -> bool:
	for x in inventory.columns:
		for y in inventory.rows:
			if inventory.can_place(item, Vector2i(x, y)):
				return true
	return false

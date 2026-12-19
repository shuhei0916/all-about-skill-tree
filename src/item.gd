class_name Item
extends RefCounted
## 拾ったり装備したりするアイテム1つ。性能は種類とレアリティで決まる（ItemGenerator）。
## 効果の書き方はスキルツリーのノードと同じ（Stats を参照）。

## レアリティ。低い順
const RARITIES: Array[String] = ["common", "uncommon", "rare", "epic", "legendary"]
const RARITY_LABELS := {
	"common": "コモン", "uncommon": "アンコモン", "rare": "レア", "epic": "エピック", "legendary": "レジェンダリー",
}
const RARITY_COLORS := {
	"common": Color("c8c8c8"), "uncommon": Color("2fc98f"), "rare": Color("5aa9ff"), "epic": Color("b876ff"), "legendary": Color("ff9d1e"),
}

## 装備欄の種類の表示名
const SLOT_LABELS := {"weapon": "武器", "armor": "防具", "ring": "指輪"}

var base_id := ""
var base_name := ""
var rarity := "common"
## 入る装備欄の種類: weapon / armor / ring
var slot := "weapon"
## インベントリで使うマスの数（横×縦）
var size := Vector2i.ONE
var effects: Array = []


## この武器の攻撃だけに効く効果。武器でなければ空。
func weapon_effects() -> Array:
	return effects.filter(_is_weapon_effect)


## 装備している間、体（どの武器にも）に効く効果。
func player_effects() -> Array:
	return effects.filter(func(e: Dictionary): return not _is_weapon_effect(e))


func _is_weapon_effect(effect: Dictionary) -> bool:
	return slot == "weapon" and Stats.WEAPON_STATS.has(Stats.effect_stat(effect))

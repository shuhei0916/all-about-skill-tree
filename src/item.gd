class_name Item
extends RefCounted
## 拾ったり装備したりするアイテム1つ。性能は種類とレアリティで決まる（ItemGenerator）。
## 効果の書き方はスキルツリーのノードと同じ（Stats を参照）。

## レアリティ。低い順
const RARITIES: Array[String] = ["common", "uncommon", "rare", "legendary"]
const RARITY_LABELS := {"common": "コモン", "uncommon": "アンコモン", "rare": "レア", "legendary": "レジェンダリー"}
const RARITY_COLORS := {
	"common": Color("c8c8c8"), "uncommon": Color("5aa9ff"), "rare": Color("b876ff"), "legendary": Color("ff5c5c"),
}

var base_id := ""
var base_name := ""
var rarity := "common"
## 入る装備欄の種類: weapon / armor / ring
var slot := "weapon"
## インベントリで使うマスの数（横×縦）
var size := Vector2i.ONE
var effects: Array = []

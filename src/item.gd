class_name Item
extends RefCounted
## 拾ったり装備したりするアイテム1つ。PoE2 に倣い、ベース（武器の種類）・レアリティ・暗黙の効果・接辞を持つ。
## 効果の書き方はスキルツリーのノードと同じ（Stats を参照）。

## レアリティの表示名と色
const RARITY_LABELS := {"normal": "ノーマル", "magic": "マジック", "rare": "レア"}
const RARITY_COLORS := {"normal": Color("c8c8c8"), "magic": Color("8888ff"), "rare": Color("ffff77")}

var base_id := ""
var base_name := ""
var rarity := "normal"
## 入る装備欄の種類: weapon / armor / ring
var slot := "weapon"
## 何ステージ目で落ちたか。出る接辞の段階はこれで決まる
var item_level := 1
## インベントリで使うマスの数（横×縦）
var size := Vector2i.ONE
## ベースが持つ効果
var implicits: Array = []
## 接辞: {id, kind（prefix / suffix）, name, effect}
var affixes: Array = []
## レアのときだけ使う、ベース名の前に付く名前
var rare_name := ""


## 暗黙の効果と接辞の効果を合わせたもの。
func effects() -> Array:
	var result := implicits.duplicate(true)
	for affix in affixes:
		result.append(affix["effect"])
	return result


## ノーマルはベース名、マジックは「サフィックス＋プレフィックス＋ベース名」（例: 疾風の鋭い短弓）、レアは別の名前。
func display_name() -> String:
	if rarity == "rare":
		return rare_name
	var name := ""
	for kind in ["suffix", "prefix"]:
		for affix in affixes:
			if affix["kind"] == kind:
				name += affix["name"]
	return name + base_name

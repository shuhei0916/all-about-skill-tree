class_name ItemGenerator
extends RefCounted
## アイテムを作る。性能は種類（BASES）とレアリティだけで決まる（Brotato の武器のティアに倣う）。
## 同じ種類・同じレアリティなら性能はいつも同じ。進んだウェーブほど、高いレアリティが落ちやすい。

## アイテムの種類。slot はどの装備欄に入るか（weapon / armor / ring）、size はインベントリで使うマス（横×縦）。
## from_rarity はいちばん低いレアリティ。これより低いレアリティでは出ない。
## effects の数値を配列にすると、from_rarity から順のレアリティごとの値になる。配列でなければどのレアリティでも同じ。
const BASES := [
	{"id": "short_bow", "name": "短弓", "slot": "weapon", "from_rarity": "common", "size": Vector2i(2, 3), "effects": [
		{"type": "flat", "stat": "range", "value": [60, 75, 90, 110]},
		{"type": "flat", "stat": "attack", "value": [0, 4, 9, 17]}]},
	{"id": "wand", "name": "ワンド", "slot": "weapon", "from_rarity": "common", "size": Vector2i(1, 3), "effects": [
		{"type": "increased", "stat": "speed", "value": [15, 25, 35, 50]},
		{"type": "flat", "stat": "attack", "value": [0, 2, 5, 9]}]},
	{"id": "crossbow", "name": "クロスボウ", "slot": "weapon", "from_rarity": "common", "size": Vector2i(2, 3), "effects": [
		{"type": "flat", "stat": "attack", "value": [6, 11, 18, 29]},
		{"type": "flat", "stat": "pierce", "value": [1, 1, 2, 3]},
		{"type": "more", "stat": "speed", "value": -25}]},
	{"id": "throwing_knives", "name": "投げナイフ", "slot": "weapon", "from_rarity": "uncommon", "size": Vector2i(1, 2), "effects": [
		{"type": "flat", "stat": "projectile_count", "value": 1},
		{"type": "flat", "stat": "attack", "value": [2, 7, 14]},
		{"type": "more", "stat": "attack", "value": -30}]},
	{"id": "long_bow", "name": "長弓", "slot": "weapon", "from_rarity": "uncommon", "size": Vector2i(2, 4), "effects": [
		{"type": "flat", "stat": "attack", "value": [6, 12, 21]},
		{"type": "flat", "stat": "range", "value": [120, 150, 190]}]},
	# ここから8つは、攻撃の強さの元になるステータスがそれぞれ違う武器
	{"id": "shield_bow", "name": "大盾弩", "slot": "weapon", "from_rarity": "common", "size": Vector2i(2, 3), "effects": [
		{"type": "flat", "stat": "attack", "value": [5, 10, 16, 25]},
		{"type": "flat", "stat": "defense", "value": [6, 8, 11, 15]},
		{"type": "flat", "stat": "speed", "value": -3},
		{"type": "per", "from": "defense", "unit": [6, 5, 4, 3], "stat": "attack", "value": 1}]},
	{"id": "wind_ring", "name": "風切り輪", "slot": "weapon", "from_rarity": "common", "size": Vector2i(2, 2), "effects": [
		{"type": "flat", "stat": "move_speed", "value": [20, 30, 40, 55]},
		{"type": "flat", "stat": "attack", "value": [1, 2, 5, 9]},
		{"type": "flat", "stat": "range", "value": -60},
		{"type": "per", "from": "move_speed", "unit": [12, 10, 8, 6], "stat": "attack", "value": 1}]},
	{"id": "pulse_staff", "name": "脈打つ杖", "slot": "weapon", "from_rarity": "common", "size": Vector2i(1, 3), "effects": [
		{"type": "flat", "stat": "hp_regen", "value": [20, 30, 45, 65]},
		{"type": "flat", "stat": "attack", "value": [0, 2, 4, 7]},
		{"type": "per", "from": "hp_regen", "unit": [8, 7, 6, 5], "stat": "attack", "value": 1}]},
	{"id": "mist_dagger", "name": "霞の短剣", "slot": "weapon", "from_rarity": "common", "size": Vector2i(1, 2), "effects": [
		{"type": "flat", "stat": "dodge", "value": [4, 6, 8, 11]},
		{"type": "flat", "stat": "attack", "value": [2, 5, 10, 17]},
		{"type": "flat", "stat": "range", "value": -60},
		{"type": "per", "from": "dodge", "unit": 3, "stat": "crit_chance", "value": [2, 3, 4, 5]}]},
	{"id": "blood_sickle", "name": "血吸いの鎌", "slot": "weapon", "from_rarity": "common", "size": Vector2i(2, 2), "effects": [
		{"type": "flat", "stat": "life_steal", "value": [4, 5, 6, 8]},
		{"type": "flat", "stat": "attack", "value": [1, 2, 5, 8]},
		{"type": "flat", "stat": "range", "value": -80},
		{"type": "per", "from": "life_steal", "unit": 2, "stat": "attack", "value": [1, 2, 2, 3]}]},
	{"id": "giant_sling", "name": "巨人の投石器", "slot": "weapon", "from_rarity": "common", "size": Vector2i(2, 3), "effects": [
		{"type": "flat", "stat": "hp", "value": [20, 30, 45, 65]},
		{"type": "flat", "stat": "attack", "value": [6, 10, 15, 21]},
		{"type": "flat", "stat": "speed", "value": -3},
		{"type": "per", "from": "hp", "unit": [15, 12, 10, 8], "stat": "attack", "value": 1}]},
	{"id": "far_bow", "name": "千里弓", "slot": "weapon", "from_rarity": "uncommon", "size": Vector2i(2, 4), "effects": [
		{"type": "flat", "stat": "range", "value": [140, 180, 230]},
		{"type": "flat", "stat": "attack", "value": [6, 11, 19]},
		{"type": "flat", "stat": "speed", "value": -2},
		{"type": "per", "from": "range", "unit": [40, 35, 30], "stat": "attack", "value": 1}]},
	{"id": "keen_needle", "name": "見切りの針", "slot": "weapon", "from_rarity": "common", "size": Vector2i(1, 2), "effects": [
		{"type": "flat", "stat": "crit_chance", "value": [8, 12, 17, 25]},
		{"type": "flat", "stat": "attack", "value": [1, 3, 5, 8]},
		{"type": "per", "from": "crit_chance", "unit": 5, "stat": "speed", "value": 1}]},
	{"id": "leather_armor", "name": "革の鎧", "slot": "armor", "from_rarity": "common", "size": Vector2i(2, 3), "effects": [
		{"type": "flat", "stat": "defense", "value": [8, 13, 20, 30]}]},
	{"id": "robe", "name": "ローブ", "slot": "armor", "from_rarity": "common", "size": Vector2i(2, 3), "effects": [
		{"type": "flat", "stat": "dodge", "value": [8, 11, 15, 20]}]},
	{"id": "chainmail", "name": "鎖帷子", "slot": "armor", "from_rarity": "uncommon", "size": Vector2i(2, 3), "effects": [
		{"type": "flat", "stat": "defense", "value": [22, 32, 45]},
		{"type": "more", "stat": "move_speed", "value": -10}]},
	{"id": "iron_ring", "name": "鉄の指輪", "slot": "ring", "from_rarity": "common", "size": Vector2i(1, 1), "effects": [
		{"type": "flat", "stat": "hp", "value": [10, 20, 35, 55]}]},
	{"id": "ruby_ring", "name": "紅玉の指輪", "slot": "ring", "from_rarity": "common", "size": Vector2i(1, 1), "effects": [
		{"type": "flat", "stat": "attack", "value": [2, 4, 6, 9]}]},
	{"id": "gold_ring", "name": "金の指輪", "slot": "ring", "from_rarity": "common", "size": Vector2i(1, 1), "effects": [
		{"type": "increased", "stat": "exp_gain", "value": [10, 15, 22, 32]}]},
]

## レアリティごとの落ちやすさ。ウェーブ from_wave から出始め、1ウェーブごとに per_wave ずつ、max まで上がる。
## 高いレアリティから順に抽選し、どれも外れたらコモンになる（Brotato のショップに倣う。20ウェーブの値を10ウェーブに縮めた）。
const RARITY_ODDS := {
	"legendary": {"from_wave": 7, "per_wave": 0.02, "max": 0.08},
	"rare": {"from_wave": 4, "per_wave": 0.04, "max": 0.25},
	"uncommon": {"from_wave": 2, "per_wave": 0.1, "max": 0.6},
}


## 種類 base_id、レアリティ rarity のアイテムを作る。
static func create(base_id: String, rarity: String) -> Item:
	var base := find_base(base_id)
	var item := Item.new()
	item.base_id = base["id"]
	item.base_name = base["name"]
	item.slot = base["slot"]
	item.size = base["size"]
	item.rarity = rarity
	item.effects = _effects_for(base, rarity)
	return item


## base が出るレアリティ。低い順。
static func rarities_of(base: Dictionary) -> Array:
	return Item.RARITIES.slice(Item.RARITIES.find(base["from_rarity"]))


## base の効果の、レアリティごとの配列から rarity の値を選んだもの。0 になった効果は除く。
static func _effects_for(base: Dictionary, rarity: String) -> Array:
	var index := rarities_of(base).find(rarity)
	var result := []
	for template in base["effects"]:
		var effect: Dictionary = template.duplicate()
		for key in effect:
			if effect[key] is Array:
				effect[key] = effect[key][index]
		if effect["value"] != 0:
			result.append(effect)
	return result


## ウェーブ wave で落ちるアイテムの、レアリティごとの確率。
static func rarity_chances(wave: int) -> Dictionary:
	var result := {}
	var rest := 1.0
	for rarity in RARITY_ODDS:
		var odds: Dictionary = RARITY_ODDS[rarity]
		var chance := clampf((wave - odds["from_wave"] + 1) * odds["per_wave"], 0.0, odds["max"])
		result[rarity] = rest * chance
		rest -= result[rarity]
	result["common"] = rest
	return result


## ウェーブ wave で落ちるアイテムを1つ作る。rarity を省くと rarity_chances で決める。
static func generate(rng: RandomNumberGenerator, wave: int, rarity := "") -> Item:
	if rarity == "":
		rarity = _pick_rarity(rng, rarity_chances(wave))
	# 先に装備欄の種類を等しい確率で選んでから、その種類を選ぶ（種類の数で出やすさが偏らないように）
	var bases := BASES.filter(func(b: Dictionary): return rarities_of(b).has(rarity))
	var slots: Array = []
	for b in bases:
		if not slots.has(b["slot"]):
			slots.append(b["slot"])
	var slot: String = slots[rng.randi_range(0, slots.size() - 1)]
	bases = bases.filter(func(b: Dictionary): return b["slot"] == slot)
	return create(bases[rng.randi_range(0, bases.size() - 1)]["id"], rarity)


static func find_base(id: String) -> Dictionary:
	for base in BASES:
		if base["id"] == id:
			return base
	return {}


static func _pick_rarity(rng: RandomNumberGenerator, chances: Dictionary) -> String:
	var roll := rng.randf()
	for rarity in chances:
		roll -= chances[rarity]
		if roll < 0.0:
			return rarity
	return "common"
